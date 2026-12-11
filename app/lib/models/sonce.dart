import 'dart:math' as math;

/// Sončni vzhod in zahod za izbrani dan, izračunana na napravi
/// (sončna enačba, natančnost približno 1 minuta) – brez povezave in brez
/// dovoljenja za lokacijo. Privzeta lega je Ljubljana; drugje po Sloveniji
/// se časi razlikujejo za največ nekaj minut.
class SoncniCas {
  final DateTime vzhod; // lokalni čas
  final DateTime zahod; // lokalni čas

  const SoncniCas({required this.vzhod, required this.zahod});

  static const _ljubljana = (46.05, 14.51);

  /// "Zlata ura" (enako kot v modelu Vreme): prva ura po vzhodu in zadnja
  /// ura pred zahodom – takrat ribe po izkušnjah ribičev najbolje prijemajo.
  DateTime get konecJutranjeZlateUre => vzhod.add(const Duration(hours: 1));
  DateTime get zacetekVecerneZlateUre =>
      zahod.subtract(const Duration(hours: 1));

  /// Vzhod in zahod za koledarski [dan]. Vrne null, če sonce ta dan ne vzide
  /// ali ne zaide (polarni dan/noč – v Sloveniji se ne zgodi).
  static SoncniCas? izracunaj(
    DateTime dan, {
    double sirina = 46.05,
    double dolzina = 14.51,
  }) {
    const stopinja = math.pi / 180;

    // Julijanski dan za poldne UTC izbranega dne.
    final poldne = DateTime.utc(dan.year, dan.month, dan.day, 12);
    final jd = poldne.millisecondsSinceEpoch / 86400000 + 2440587.5;

    // Srednji sončni čas in prava anomalija Sonca.
    final jZvezda = jd - 2451545.0 - dolzina / 360;
    final m = (357.5291 + 0.98560028 * jZvezda) % 360;
    final mr = m * stopinja;
    final c =
        1.9148 * math.sin(mr) +
        0.02 * math.sin(2 * mr) +
        0.0003 * math.sin(3 * mr);
    final lambda = ((m + c + 180 + 102.9372) % 360) * stopinja;

    // Sončno poldne in deklinacija Sonca.
    final jTranzit =
        2451545.0 +
        jZvezda +
        0.0053 * math.sin(mr) -
        0.0069 * math.sin(2 * lambda);
    final sinDekl = math.sin(lambda) * math.sin(23.4397 * stopinja);
    final cosDekl = math.cos(math.asin(sinDekl));

    // Urni kot ob vzhodu/zahodu (-0,833° = lom svetlobe + polmer Sonca).
    final fi = sirina * stopinja;
    final cosOmega =
        (math.sin(-0.833 * stopinja) - math.sin(fi) * sinDekl) /
        (math.cos(fi) * cosDekl);
    if (cosOmega < -1 || cosOmega > 1) return null;
    final omega = math.acos(cosOmega) / stopinja;

    DateTime izJd(double j) => DateTime.fromMillisecondsSinceEpoch(
      ((j - 2440587.5) * 86400000).round(),
      isUtc: true,
    ).toLocal();

    return SoncniCas(
      vzhod: izJd(jTranzit - omega / 360),
      zahod: izJd(jTranzit + omega / 360),
    );
  }

  /// Za Ljubljano.
  static SoncniCas? zaDan(DateTime dan) =>
      izracunaj(dan, sirina: _ljubljana.$1, dolzina: _ljubljana.$2);
}
