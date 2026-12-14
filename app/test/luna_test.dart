import 'package:flutter_test/flutter_test.dart';
import 'package:ribartes/models/luna.dart';

void main() {
  test('ščip in mlaj na znana datuma', () {
    // Ščip 15. 12. 2024 ob 9.02 UTC, mlaj 30. 12. 2024 ob 22.27 UTC.
    final scip = LuninaMena.za(DateTime.utc(2024, 12, 15, 9, 2));
    expect(scip.ime, 'ščip');
    expect(scip.osvetljenost, greaterThan(0.97));

    final mlaj = LuninaMena.za(DateTime.utc(2024, 12, 30, 22, 27));
    expect(mlaj.ime, 'mlaj');
    expect(mlaj.osvetljenost, lessThan(0.03));
  });

  test('prvi krajec je približno teden po mlaju', () {
    final krajec = LuninaMena.za(DateTime.utc(2025, 1, 6, 23, 56));
    expect(krajec.ime, 'prvi krajec');
    expect(krajec.osvetljenost, closeTo(0.5, 0.1));
  });
}
