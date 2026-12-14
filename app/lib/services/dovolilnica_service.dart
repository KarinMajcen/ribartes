import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/dovolilnica.dart';
import '../models/revir.dart';
import 'auth_service.dart';
import 'deljeni_tok.dart';

/// Napaka pri nakupu z že prevedenim sporočilom.
class NakupNapaka implements Exception {
  final String sporocilo;
  NakupNapaka(this.sporocilo);

  @override
  String toString() => sporocilo;
}

/// Izid branja za čuvaja: [dovolilnica] je null, če ne obstaja;
/// [izShrambe] pove, da strežnik ni bil dosegljiv in je podatek iz
/// lokalne shrambe (prenesen ob izbiri revirja).
typedef PreverjenaDovolilnica = ({Dovolilnica? dovolilnica, bool izShrambe});

/// Repozitorij za dovolilnice.
class DovolilnicaService {
  final _db = FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _zbirka =>
      _db.collection('dovolilnice');

  static const _niPovezave =
      'Nakup ni uspel, ni povezave. Denar ni bil bremenjen.';

  /// Trenutno stanje točk prijavljenega ribiča (v živo).
  /// Bere isti deljen tok profila kot [AuthService.mojProfil].
  Stream<int> mojeTocke() => AuthService().mojProfil().map(
    (doc) => (doc.data()?['tocke'] as num?)?.toInt() ?? 0,
  );

  /// US-05 (+ US-10): ustvari dovolilnico in vrne njen ID.
  ///
  /// Vse poteka v eni transakciji:
  /// - transakcija brez povezave NE uspe, zato ribič ne dobi neplačane dovolilnice;
  /// - točke se preberejo in odštejejo v isti transakciji, zato jih ni mogoče
  ///   porabiti dvakrat (npr. dva hkratna nakupa na dveh telefonih).
  ///
  /// [popust] je popust, ki ga je ribič videl in potrdil. Če se točke
  /// medtem spremenijo (npr. nakup na drugem telefonu), nakup ne uspe,
  /// namesto da bi ribič plačal drug znesek, kot ga je potrdil.
  Future<String> kupi({
    required Revir revir,
    required VrstaDovolilnice vrsta,
    required DateTime datum,
    int popust = 0,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw NakupNapaka('Za nakup se prijavi.');

    final zdaj = DateTime.now();
    final danes = DateTime(zdaj.year, zdaj.month, zdaj.day);
    if (datum.isBefore(danes)) {
      throw NakupNapaka('Datum ne sme biti v preteklosti.');
    }

    final (veljaOd, veljaDo) = vrsta.veljavnost(datum);
    final polnaCena = vrsta.cena(revir);
    final ref = _zbirka.doc(); // nov dokument z naključnim ID-jem
    final uporabnikRef = _db.collection('uporabniki').doc(user.uid);

    try {
      await _db
          .runTransaction((tx) async {
            if (popust > 0) {
              // Točke preberemo znotraj transakcije – vedno najnovejše stanje.
              final uporabnik = await tx.get(uporabnikRef);
              final tocke = (uporabnik.data()?['tocke'] as num?)?.toInt() ?? 0;
              if (Popust.izracunaj(tocke: tocke, cena: polnaCena) != popust) {
                throw NakupNapaka(
                  'Stanje točk se je medtem spremenilo. '
                  'Preveri znesek in poskusi znova.',
                );
              }
              tx.update(uporabnikRef, {
                'tocke': FieldValue.increment(-popust * Popust.tockNaEvro),
              });
            }

            tx.set(ref, {
              'uid': user.uid,
              'imeRibica': user.displayName ?? user.email ?? '',
              'revirId': revir.id,
              'revirIme': revir.ime,
              'reka': revir.reka,
              'vrsta': vrsta.name,
              'veljaOd': Timestamp.fromDate(veljaOd),
              'veljaDo': Timestamp.fromDate(veljaDo),
              'polnaCena': polnaCena,
              'popust': popust,
              'porabljeneTocke': popust * Popust.tockNaEvro,
              'cena': polnaCena - popust,
              'ustvarjena': FieldValue.serverTimestamp(),
            });
          })
          .timeout(const Duration(seconds: 15));
      return ref.id;
    } on NakupNapaka {
      rethrow;
    } on TimeoutException {
      throw NakupNapaka(_niPovezave);
    } on FirebaseException catch (e) {
      if (e.code == 'unavailable') throw NakupNapaka(_niPovezave);
      throw NakupNapaka('Nakup ni uspel (${e.code}). Poskusi znova.');
    }
  }

  /// US-06: vse dovolilnice prijavljenega ribiča.
  /// Razvrščanje je na napravi, da Firestore ne potrebuje sestavljenega indeksa.
  /// Deljen tok: domači zaslon, zavihek Dovolilnice in profil.
  Stream<List<Dovolilnica>> mojeDovolilnice() {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    return DeljeniTok.za(
      'dovolilnice:$uid',
      () => _zbirka
          .where('uid', isEqualTo: uid)
          .snapshots()
          .map((snap) => snap.docs.map(Dovolilnica.izFirestore).toList()),
    );
  }

  /// US-11: čuvaj prebere dovolilnico. Najprej s strežnika (trenutno
  /// stanje); če ta ni dosegljiv, iz lokalne shrambe, kamor je
  /// [prenesiZaRevir] vnaprej shranil dovolilnice revirja. Če je ni niti
  /// tam, vrže napako (ni povezave).
  Future<PreverjenaDovolilnica> preberiZaPreverjanje(String id) async {
    try {
      final doc = await _zbirka
          .doc(id)
          .get(const GetOptions(source: Source.server))
          .timeout(const Duration(seconds: 8));
      return (
        dovolilnica: doc.exists ? Dovolilnica.izFirestore(doc) : null,
        izShrambe: false,
      );
    } on Object catch (napaka, sled) {
      final brezPovezave =
          napaka is TimeoutException ||
          (napaka is FirebaseException && napaka.code == 'unavailable');
      if (!brezPovezave) rethrow;
      final DocumentSnapshot<Map<String, dynamic>> doc;
      try {
        doc = await _zbirka.doc(id).get(const GetOptions(source: Source.cache));
      } on FirebaseException {
        Error.throwWithStackTrace(
          napaka,
          sled,
        ); // ni v shrambi: ostane "ni povezave"
      }
      // Neobstoja brez strežnika ne moremo potrditi.
      if (!doc.exists) Error.throwWithStackTrace(napaka, sled);
      return (dovolilnica: Dovolilnica.izFirestore(doc), izShrambe: true);
    }
  }

  /// US-11 brez signala: prenese vse dovolilnice revirja v lokalno shrambo
  /// Firestore, da jih čuvaj lahko preveri tudi ob vodi brez povezave.
  /// Pravila dovolijo čuvaju poizvedbo po revirju. Vrne število dovolilnic.
  Future<int> prenesiZaRevir(String revirId) async {
    final snap = await _zbirka
        .where('revirId', isEqualTo: revirId)
        .get(const GetOptions(source: Source.server))
        .timeout(const Duration(seconds: 15));
    return snap.size;
  }

  /// Ena dovolilnica po ID-ju (za zaslon s QR kodo).
  Stream<Dovolilnica?> dovolilnica(String id) {
    return _zbirka
        .doc(id)
        .snapshots()
        .map((doc) => doc.exists ? Dovolilnica.izFirestore(doc) : null);
  }
}
