import 'dart:async';
import 'dart:math';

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
  CollectionReference<Map<String, dynamic>> get _kode =>
      _db.collection('kode_dovolilnic');

  static final _nakljucno = Random.secure();

  /// Koda se ponovno dodeli šele, ko je prejšnja dovolilnica s to kodo
  /// potekla pred več kot 30 dnevi (pravila; tu dan rezerve za uro naprave).
  static const _premorKode = Duration(days: 31);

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
  ///   porabiti dvakrat (npr. dva hkratna nakupa na dveh telefonih);
  /// - kratka koda za čuvaja (npr. »ID4821«) se zasede v isti transakciji,
  ///   zato je dve hkrati veljavni dovolilnici ne moreta dobiti (8.12).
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
            // V transakciji so vsa branja pred zapisi.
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
            }

            final kodaRef = await _prostaKoda(tx);

            if (popust > 0) {
              tx.update(uporabnikRef, {
                'tocke': FieldValue.increment(-popust * Popust.tockNaEvro),
              });
            }
            tx.set(kodaRef, {
              'dovolilnicaId': ref.id,
              'veljaDo': Timestamp.fromDate(veljaDo),
            });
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
              'koda': kodaRef.id,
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

  /// Poišče prosto kratko kodo (8.12): nikoli uporabljeno ali tako, katere
  /// prejšnja dovolilnica je potekla pred več kot 30 dnevi. Kliče se v
  /// transakciji pred vsemi zapisi.
  Future<DocumentReference<Map<String, dynamic>>> _prostaKoda(
    Transaction tx,
  ) async {
    final meja = DateTime.now().subtract(_premorKode);
    for (var poskus = 0; poskus < 10; poskus++) {
      final kandidat = _kode.doc(Dovolilnica.novaKoda(_nakljucno));
      final zasedba = await tx.get(kandidat);
      final doKdaj = (zasedba.data()?['veljaDo'] as Timestamp?)?.toDate();
      if (!zasedba.exists || (doKdaj != null && doKdaj.isBefore(meja))) {
        return kandidat;
      }
    }
    throw NakupNapaka('Nakup ni uspel. Poskusi znova.');
  }

  /// Dovolilnice v obdelavi – isti seznam pride večkrat (npr. ob zapisu kode).
  static final _vTeku = <String>{};

  /// Dovolilnice, kupljene pred uvedbo kratkih kod, dobijo kodo, ko se
  /// ribiču naložijo (US-11). Potekle je ne potrebujejo. Brez povezave ali
  /// ob napaki tiho ne naredi ničesar – zaslon pokaže dolgo številko,
  /// poskus pa se ponovi ob naslednjem nalaganju.
  void dodeliManjkajoceKode(List<Dovolilnica> dovolilnice) {
    for (final d in dovolilnice) {
      if (d.koda != null || d.stanje == StanjeDovolilnice.potekla) continue;
      if (!_vTeku.add(d.id)) continue;
      unawaited(_dodeliKodo(d.id).whenComplete(() => _vTeku.remove(d.id)));
    }
  }

  Future<void> _dodeliKodo(String id) async {
    final ref = _zbirka.doc(id);
    try {
      await _db
          .runTransaction((tx) async {
            final trenutna = await tx.get(ref);
            if (!trenutna.exists || trenutna.data()?['koda'] != null) return;
            final kodaRef = await _prostaKoda(tx);
            tx.set(kodaRef, {
              'dovolilnicaId': id,
              'veljaDo': trenutna.data()!['veljaDo'],
            });
            tx.update(ref, {'koda': kodaRef.id});
          })
          .timeout(const Duration(seconds: 15));
    } catch (_) {
      // Ni nujno: čuvaj lahko še vedno skenira QR kodo ali vpiše številko.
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

  /// US-11, ročni vnos kratke kode (npr. »ID4821«): poišče dovolilnico s
  /// to kodo. Najprej na strežniku, brez povezave v lokalni shrambi (kamor
  /// jih je [prenesiZaRevir] shranil ob izbiri revirja).
  Future<PreverjenaDovolilnica> preberiPoKodi(String koda) async {
    final poizvedba = _zbirka.where('koda', isEqualTo: koda);
    try {
      final snap = await poizvedba
          .get(const GetOptions(source: Source.server))
          .timeout(const Duration(seconds: 8));
      return (dovolilnica: _najnovejsa(snap.docs), izShrambe: false);
    } on Object catch (napaka, sled) {
      final brezPovezave =
          napaka is TimeoutException ||
          (napaka is FirebaseException && napaka.code == 'unavailable');
      if (!brezPovezave) rethrow;
      final snap = await poizvedba.get(const GetOptions(source: Source.cache));
      final d = _najnovejsa(snap.docs);
      // Neobstoja brez strežnika ne moremo potrditi.
      if (d == null) Error.throwWithStackTrace(napaka, sled);
      return (dovolilnica: d, izShrambe: true);
    }
  }

  /// Ista koda ima lahko več dovolilnic le, če so starejše potekle več kot
  /// 30 dni pred nakupom novejše – prava je tista z najpoznejšim koncem.
  static Dovolilnica? _najnovejsa(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    if (docs.isEmpty) return null;
    final vse = docs.map(Dovolilnica.izFirestore).toList()
      ..sort((a, b) => b.veljaDo.compareTo(a.veljaDo));
    return vse.first;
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
