import 'dovolilnica.dart';
import 'sonce.dart';

/// Eno načrtovano obvestilo na napravi (US-14).
class Opomnik {
  final int id;
  final DateTime cas;
  final String naslov;
  final String besedilo;

  /// Kaj odpre dotik obvestila: `dovolilnica:<id>` ali `zlata`.
  final String vsebina;

  const Opomnik({
    required this.id,
    required this.cas,
    required this.naslov,
    required this.besedilo,
    required this.vsebina,
  });

  @override
  String toString() => 'Opomnik($id, $cas, $naslov)';
}

/// Pravila za opomnike (US-14). Čista funkcija brez vtičnikov, zato jo je
/// mogoče testirati: iz dovolilnic in nastavitev izračuna, kdaj se kaj prikaže.
abstract final class NacrtOpomnikov {
  /// Opomnik pred potekom dovolilnice.
  static const predPotekom = Duration(hours: 1);

  /// Opomnik pred začetkom zlate ure.
  static const predZlatoUro = Duration(minutes: 15);

  /// Koliko dni naprej načrtujemo zlate ure (ob vsakem odprtju aplikacije
  /// se načrt obnovi).
  static const dniZlateUre = 2;

  /// Največ toliko opomnikov za dovolilnice (Android omejuje število
  /// čakajočih alarmov na aplikacijo).
  static const najvecDovolilnic = 20;

  static const idDovolilnic = 1000;
  static const idZlateUre = 2000;

  static List<Opomnik> izracunaj({
    required List<Dovolilnica> dovolilnice,
    required bool potek,
    required bool zlataUra,
    required DateTime zdaj,
  }) {
    final opomniki = <Opomnik>[];

    if (potek) {
      final kandidati =
          dovolilnice
              .map((d) => (d, d.veljaDo.subtract(predPotekom)))
              .where((p) => p.$2.isAfter(zdaj))
              .toList()
            ..sort((a, b) => a.$2.compareTo(b.$2));
      for (final (i, (d, cas)) in kandidati.take(najvecDovolilnic).indexed) {
        opomniki.add(
          Opomnik(
            id: idDovolilnic + i,
            cas: cas,
            naslov: 'Dovolilnica poteče čez 1 uro',
            besedilo:
                '${d.revirIme} · ${d.vrsta.naziv.toLowerCase()} dovolilnica '
                'velja do ${d.veljaDo.hour}:'
                '${d.veljaDo.minute.toString().padLeft(2, '0')}.',
            vsebina: 'dovolilnica:${d.id}',
          ),
        );
      }
    }

    if (zlataUra) {
      var n = 0;
      for (var dan = 0; dan <= dniZlateUre; dan++) {
        final datum = DateTime(zdaj.year, zdaj.month, zdaj.day + dan);
        final sonce = SoncniCas.zaDan(datum);
        if (sonce == null) continue;
        for (final (zacetek, kdaj) in [
          (sonce.vzhod, 'Jutranja'),
          (sonce.zacetekVecerneZlateUre, 'Večerna'),
        ]) {
          final cas = zacetek.subtract(predZlatoUro);
          if (!cas.isAfter(zdaj)) continue;
          opomniki.add(
            Opomnik(
              id: idZlateUre + n++,
              cas: cas,
              naslov: '$kdaj zlata ura čez 15 minut',
              besedilo:
                  'Od ${zacetek.hour}:'
                  '${zacetek.minute.toString().padLeft(2, '0')} ribe '
                  'najbolje prijemajo. Dober prijem!',
              vsebina: 'zlata',
            ),
          );
        }
      }
    }
    return opomniki;
  }
}
