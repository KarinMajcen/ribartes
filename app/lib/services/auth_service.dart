import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show ValueNotifier;

import 'deljeni_tok.dart';
import 'obvestila_service.dart';

/// Napaka z že prevedenim sporočilom, ki ga zaslon prikaže uporabniku.
class AuthNapaka implements Exception {
  final String sporocilo;
  AuthNapaka(this.sporocilo);

  @override
  String toString() => sporocilo;
}

/// Plast "repozitorij" za prijavo: zasloni ne kličejo Firebase neposredno,
/// ampak samo te metode. Tako je UI ločen od vira podatkov (glej 5.3 v specifikaciji).
class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Tok, ki sporoči vsako spremembo prijave (prijava, odjava, zagon aplikacije).
  Stream<User?> get spremembePrijave => _auth.authStateChanges();

  User? get trenutniUporabnik => _auth.currentUser;

  /// Tok profila prijavljenega uporabnika (ime, točke, vloga) iz zbirke "uporabniki".
  /// Deljen tok – iz istega dokumenta bereta tudi domači zaslon in nakup.
  Stream<DocumentSnapshot<Map<String, dynamic>>> mojProfil() {
    final uid = _auth.currentUser!.uid;
    return DeljeniTok.za(
      'uporabnik:$uid',
      () => _db.collection('uporabniki').doc(uid).snapshots(),
    );
  }

  /// Med registracijo je ribič za trenutek prijavljen (Firebase ob ustvarjanju
  /// računa prijavi samodejno). AuthGate takrat ne preklopi v aplikacijo.
  static final registracijaVTeku = ValueNotifier<bool>(false);

  /// US-01: ustvari račun in profil ribiča v zbirki "uporabniki", nato ga
  /// odjavi – ribič se prijavi sam na zaslonu »Prijava«.
  Future<void> registracija({
    required String ime,
    required String email,
    required String geslo,
  }) async {
    registracijaVTeku.value = true;
    try {
      final rezultat = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: geslo,
      );
      final user = rezultat.user!;
      try {
        await user.updateDisplayName(ime.trim());
        await _db
            .collection('uporabniki')
            .doc(user.uid)
            .set({
              'ime': ime.trim(),
              'email': email.trim(),
              'tocke': 0,
              'vloga': 'ribic',
              'ustvarjen': FieldValue.serverTimestamp(),
            })
            .timeout(const Duration(seconds: 15));
      } catch (napaka) {
        // Račun brez profila ne bi deloval (točke, vloga), ponovna
        // registracija pa bi javila »račun že obstaja«. Zato ga izbrišemo,
        // da ribič lahko poskusi znova.
        try {
          await user.delete();
        } catch (_) {}
        if (napaka is FirebaseAuthException) rethrow;
        throw AuthNapaka(
          'Profila ni bilo mogoče shraniti. Preveri povezavo in poskusi znova.',
        );
      }
    } on FirebaseAuthException catch (e) {
      throw AuthNapaka(_prevediNapako(e.code));
    } finally {
      if (_auth.currentUser != null) await _auth.signOut();
      registracijaVTeku.value = false;
    }
  }

  /// US-02: prijava z e-pošto in geslom.
  Future<void> prijava({required String email, required String geslo}) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: geslo,
      );
    } on FirebaseAuthException catch (e) {
      throw AuthNapaka(_prevediNapako(e.code));
    }
  }

  /// US-02: odjava. Najprej zapre deljene poizvedbe, da ne čakajo na
  /// zavrnitev pravil (po odjavi bi bile prepovedane).
  Future<void> odjava() async {
    DeljeniTok.pocistiVse();
    // Opomniki prejšnjega ribiča ne smejo ostati na telefonu (US-14).
    await ObvestilaService.instance.preklociVse();
    await _auth.signOut();
  }

  /// Pozabljeno geslo: Firebase pošlje e-pošto s povezavo za novo geslo.
  Future<void> ponastaviGeslo(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw AuthNapaka(_prevediNapako(e.code));
    }
  }

  /// Kode napak Firebase prevede v sporočila iz scenarijev v specifikaciji.
  String _prevediNapako(String koda) {
    switch (koda) {
      case 'email-already-in-use':
        return 'Račun s to e-pošto že obstaja.';
      case 'invalid-email':
        return 'E-poštni naslov ni veljaven.';
      case 'weak-password':
        return 'Geslo mora imeti vsaj 6 znakov.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
      case 'INVALID_LOGIN_CREDENTIALS':
        return 'Napačna e-pošta ali geslo.';
      case 'network-request-failed':
        return 'Ni povezave. Preveri internet in poskusi znova.';
      case 'too-many-requests':
        return 'Preveč poskusov. Poskusi znova čez nekaj minut.';
      case 'user-disabled':
        return 'Ta račun je onemogočen.';
      default:
        return 'Prišlo je do napake ($koda). Poskusi znova.';
    }
  }
}
