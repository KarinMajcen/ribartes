import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/revir.dart';
import 'deljeni_tok.dart';

/// Repozitorij za revirje: zasloni dobijo seznam objektov Revir,
/// ne da bi vedeli, da so podatki v Firestore.
class RevirService {
  final _zbirka = FirebaseFirestore.instance.collection('revirji');

  /// Tok vseh revirjev, urejenih po imenu. Firestore podatke shrani v
  /// predpomnilnik, zato se brez povezave prikažejo zadnji naloženi.
  /// Deljen tok: revirji, zemljevid, lestvica, »Nov ulov« in čuvaj
  /// uporabljajo isto naročnino.
  Stream<List<Revir>> vsiRevirji() => DeljeniTok.za(
    'revirji',
    () => _zbirka
        .orderBy('ime')
        .snapshots()
        .map((snap) => snap.docs.map(Revir.izFirestore).toList()),
  );
}
