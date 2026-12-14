import 'dovolilnica.dart';

/// Poraba za dovolilnice (US-15): skupni znesek, prihranek s točkami ter
/// razčlenitev po letih in revirjih. Izračuna se na napravi iz seznama
/// ribičevih dovolilnic, nič se ne shranjuje.
class PorabaDovolilnic {
  /// Plačano skupaj (po popustu), v evrih.
  final double skupaj;

  /// Prihranjeno s točkami (vsota popustov), v evrih.
  final int prihranek;

  /// Leto → plačan znesek; najnovejše leto prvo.
  final Map<int, double> poLetih;

  /// Revir → (število dovolilnic, plačan znesek); največji znesek prvi.
  final List<(String revir, int stevilo, double znesek)> poRevirjih;

  const PorabaDovolilnic._({
    required this.skupaj,
    required this.prihranek,
    required this.poLetih,
    required this.poRevirjih,
  });

  factory PorabaDovolilnic.izracunaj(List<Dovolilnica> dovolilnice) {
    var skupaj = 0.0;
    var prihranek = 0;
    final leta = <int, double>{};
    final revirji = <String, (int, double)>{};
    for (final d in dovolilnice) {
      skupaj += d.cena;
      prihranek += d.popust;
      leta.update(d.veljaOd.year, (z) => z + d.cena, ifAbsent: () => d.cena);
      final (n, z) = revirji[d.revirIme] ?? (0, 0.0);
      revirji[d.revirIme] = (n + 1, z + d.cena);
    }
    final kljuciLet = leta.keys.toList()..sort((a, b) => b.compareTo(a));
    final poRevirjih = [
      for (final e in revirji.entries) (e.key, e.value.$1, e.value.$2),
    ]..sort((a, b) => b.$3.compareTo(a.$3));
    return PorabaDovolilnic._(
      skupaj: skupaj,
      prihranek: prihranek,
      poLetih: {for (final l in kljuciLet) l: leta[l]!},
      poRevirjih: poRevirjih,
    );
  }
}
