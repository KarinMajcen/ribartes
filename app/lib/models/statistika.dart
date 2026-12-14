import 'dovolilnica.dart';
import 'ulov.dart';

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

/// Statistika ulovov (US-16): ulovi po mesecih in urah dneva, najboljši
/// čas za ribolov iz lastnih ulovov, povprečna dolžina in najpogostejše vrste.
class StatistikaUlovov {
  /// Zadnjih 12 mesecev (najstarejši prvi): (prvi dan meseca, število ulovov).
  final List<(DateTime mesec, int stevilo)> poMesecih;

  /// Število ulovov po urah dneva (indeks 0–23).
  final List<int> poUrah;

  /// Začetna ura dvournega okna z največ ulovi (npr. 6 = 6.00–8.00);
  /// null, če ulovov ni.
  final int? najboljsaUra;

  final double povprecnaDolzina;

  /// Delež rib, vrnjenih v reko (0–1).
  final double delezSpuscenih;

  /// Največ tri najpogostejše vrste: (ime, število).
  final List<(String vrsta, int stevilo)> najpogostejseVrste;

  const StatistikaUlovov._({
    required this.poMesecih,
    required this.poUrah,
    required this.najboljsaUra,
    required this.povprecnaDolzina,
    required this.delezSpuscenih,
    required this.najpogostejseVrste,
  });

  factory StatistikaUlovov.izracunaj(List<Ulov> ulovi, {DateTime? zdaj}) {
    final z = zdaj ?? DateTime.now();

    // Zadnjih 12 mesecev, vključno s tekočim.
    final meseci = [
      for (var i = 11; i >= 0; i--) DateTime(z.year, z.month - i),
    ];
    final steviloPoMesecu = {for (final m in meseci) m: 0};
    final poUrah = List.filled(24, 0);
    final vrste = <String, int>{};
    var dolzine = 0.0;
    var spuscenih = 0;

    for (final u in ulovi) {
      final m = DateTime(u.datum.year, u.datum.month);
      if (steviloPoMesecu.containsKey(m)) {
        steviloPoMesecu[m] = steviloPoMesecu[m]! + 1;
      }
      poUrah[u.datum.hour]++;
      vrste.update(u.vrstaIme, (n) => n + 1, ifAbsent: () => 1);
      dolzine += u.dolzinaCm;
      if (u.spuscena) spuscenih++;
    }

    // Dvourno okno (tudi čez polnoč, npr. 23–01) z največ ulovi.
    int? najboljsa;
    var najvec = 0;
    for (var h = 0; h < 24; h++) {
      final vOknu = poUrah[h] + poUrah[(h + 1) % 24];
      if (vOknu > najvec) {
        najvec = vOknu;
        najboljsa = h;
      }
    }

    final razvrscene = vrste.entries.toList()
      ..sort((a, b) {
        final po = b.value.compareTo(a.value);
        return po != 0 ? po : a.key.compareTo(b.key);
      });

    return StatistikaUlovov._(
      poMesecih: [for (final m in meseci) (m, steviloPoMesecu[m]!)],
      poUrah: poUrah,
      najboljsaUra: najboljsa,
      povprecnaDolzina: ulovi.isEmpty ? 0 : dolzine / ulovi.length,
      delezSpuscenih: ulovi.isEmpty ? 0 : spuscenih / ulovi.length,
      najpogostejseVrste: [
        for (final e in razvrscene.take(3)) (e.key, e.value),
      ],
    );
  }
}
