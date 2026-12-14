import 'dart:math' as math;

/// Lunina mena za izbrani trenutek, izračunana na napravi iz povprečne dolžine
/// luninega meseca (natančnost približno pol dneva – dovolj za ribiški
/// koledar: ribiči lovijo raje ob mlaju in ščipu).
class LuninaMena {
  /// Dni od zadnjega mlaja (0–29,5).
  final double starost;

  const LuninaMena._(this.starost);

  /// Povprečni lunin (sinodski) mesec v dneh.
  static const mesec = 29.530588853;

  /// Znan mlaj: 6. 1. 2000 ob 18.14 UTC.
  static final _mlaj = DateTime.utc(2000, 1, 6, 18, 14);

  factory LuninaMena.za(DateTime t) {
    final dni = t.toUtc().difference(_mlaj).inMinutes / 1440;
    return LuninaMena._(dni % mesec);
  }

  /// Osvetljeni del lune (0 = mlaj, 1 = ščip).
  double get osvetljenost => (1 - math.cos(2 * math.pi * starost / mesec)) / 2;

  /// Ime mene v slovenščini.
  String get ime {
    const osmina = mesec / 8;
    return const [
      'mlaj',
      'rastoči srp',
      'prvi krajec',
      'rastoča luna',
      'ščip',
      'padajoča luna',
      'zadnji krajec',
      'padajoči srp',
    ][((starost + osmina / 2) / osmina).floor() % 8];
  }
}
