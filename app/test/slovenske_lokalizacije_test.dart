import 'package:flutter_test/flutter_test.dart';
import 'package:ribartes/utils/slovenske_lokalizacije.dart';

void main() {
  const l = SlovenskeLokalizacije();

  test('teden se začne s ponedeljkom', () {
    expect(l.narrowWeekdays[l.firstDayOfWeekIndex], 'P');
    expect(l.narrowWeekdays[0], 'N'); // Flutter: indeks 0 je nedelja
  });

  test('datumi so v slovenščini', () {
    final d = DateTime(2026, 12, 14); // ponedeljek
    expect(l.formatMonthYear(d), 'december 2026');
    expect(l.formatFullDate(d), 'ponedeljek, 14. decembra 2026');
    expect(l.formatMediumDate(d), 'pon., 14. dec.');
    expect(l.formatCompactDate(d), '14. 12. 2026');
  });

  test('ročni vnos datuma', () {
    expect(l.parseCompactDate('14. 12. 2026'), DateTime(2026, 12, 14));
    expect(l.parseCompactDate('1.2.2027'), DateTime(2027, 2, 1));
    expect(l.parseCompactDate('31. 2. 2027'), isNull);
    expect(l.parseCompactDate('12/14/2026'), isNull);
  });
}
