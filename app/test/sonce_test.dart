import 'package:flutter_test/flutter_test.dart';
import 'package:ribartes/models/sonce.dart';

/// Primerjava z uradnimi časi za Ljubljano (ARSO / timeanddate.com).
/// Časi so v UTC, da test ni odvisen od časovnega pasu računalnika.
void main() {
  void preveri(DateTime dan, DateTime vzhodUtc, DateTime zahodUtc) {
    final s = SoncniCas.zaDan(dan)!;
    expect(
      s.vzhod.toUtc().difference(vzhodUtc).inMinutes.abs(),
      lessThanOrEqualTo(2),
      reason: 'vzhod ${s.vzhod.toUtc()} namesto $vzhodUtc',
    );
    expect(
      s.zahod.toUtc().difference(zahodUtc).inMinutes.abs(),
      lessThanOrEqualTo(2),
      reason: 'zahod ${s.zahod.toUtc()} namesto $zahodUtc',
    );
  }

  test('zima: 12. 12. 2026 – vzhod 7:34, zahod 16:15 (CET)', () {
    preveri(
      DateTime(2026, 12, 12),
      DateTime.utc(2026, 12, 12, 6, 34),
      DateTime.utc(2026, 12, 12, 15, 15),
    );
  });

  test('poletje: 21. 6. 2026 – vzhod 5:12, zahod 20:57 (CEST)', () {
    preveri(
      DateTime(2026, 6, 21),
      DateTime.utc(2026, 6, 21, 3, 12),
      DateTime.utc(2026, 6, 21, 18, 57),
    );
  });

  test('zlata ura je prva ura po vzhodu in zadnja pred zahodom', () {
    final s = SoncniCas.zaDan(DateTime(2026, 12, 12))!;
    expect(s.konecJutranjeZlateUre.difference(s.vzhod).inMinutes, 60);
    expect(s.zahod.difference(s.zacetekVecerneZlateUre).inMinutes, 60);
  });
}
