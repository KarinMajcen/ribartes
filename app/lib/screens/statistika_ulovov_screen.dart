import 'package:material_ui/material_ui.dart';

import '../models/statistika.dart';
import '../models/ulov.dart';
import '../services/ulov_service.dart';
import '../tema/tema.dart';
import '../widgets/prazno_stanje.dart';
import '../widgets/skupno.dart';

/// Zaslon "Statistika ulovov" – pokriva US-16: ulovi po mesecih, ulovi po
/// urah dneva z najboljšim časom za ribolov, povprečna dolžina, delež
/// vrnjenih rib in najpogostejše vrste.
class StatistikaUlovovScreen extends StatefulWidget {
  const StatistikaUlovovScreen({super.key, this.tok});

  /// Vir ulovov za teste (privzeto ulovi prijavljenega ribiča).
  @visibleForTesting
  final Stream<List<Ulov>>? tok;

  @override
  State<StatistikaUlovovScreen> createState() => _StatistikaUlovovScreenState();
}

class _StatistikaUlovovScreenState extends State<StatistikaUlovovScreen> {
  late final Stream<List<Ulov>> _tok = widget.tok ?? UlovService().mojiUlovi();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Statistika ulovov')),
      body: StreamBuilder<List<Ulov>>(
        stream: _tok,
        builder: (context, snap) {
          if (snap.hasError) return const NapakaNalaganja('Ulovov');
          if (!snap.hasData) return const Nalaganje();
          if (snap.data!.isEmpty) {
            return const PraznoStanje(
              ikona: Icons.insights_outlined,
              naslov: 'Še ni ulovov za statistiko',
              razlaga:
                  'Vpiši prvi ulov in tukaj se pokaže, kdaj ti gre najbolje.',
            );
          }
          return _Vsebina(StatistikaUlovov.izracunaj(snap.data!));
        },
      ),
    );
  }
}

const _meseci = [
  'jan',
  'feb',
  'mar',
  'apr',
  'maj',
  'jun',
  'jul',
  'avg',
  'sep',
  'okt',
  'nov',
  'dec',
];

class _Vsebina extends StatelessWidget {
  final StatistikaUlovov s;
  const _Vsebina(this.s);

  @override
  Widget build(BuildContext context) {
    final besedilo = Theme.of(context).textTheme;
    final rb = context.ribartes;
    final ura = s.najboljsaUra;
    final skupajZadnjeLeto = s.poMesecih.fold(0, (v, m) => v + m.$2);

    return ListView(
      padding: Odmik.zaslonDoRoba(context),
      children: [
        // --- Najboljši čas: edini jantarni (nagradni) element ---
        if (ura != null)
          Card(
            margin: EdgeInsets.zero,
            color: rb.nagradaOzadje,
            child: Padding(
              padding: const EdgeInsets.all(Razmik.l),
              child: Row(
                children: [
                  IkonaVKrogu(Icons.schedule, barva: rb.nagrada),
                  const SizedBox(width: Razmik.m),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tvoj najboljši čas',
                          style: besedilo.labelMedium?.copyWith(
                            color: rb.nagradaBesedilo,
                          ),
                        ),
                        Text(
                          '$ura.00 – ${(ura + 2) % 24}.00',
                          style: besedilo.headlineSmall?.copyWith(
                            color: rb.nagradaBesedilo,
                          ),
                        ),
                        Text(
                          'Takrat je prijelo največ rib.',
                          style: besedilo.bodySmall?.copyWith(
                            color: rb.nagradaBesedilo,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: Razmik.m),

        Row(
          children: [
            Expanded(
              child: _Stevilka(
                '${s.povprecnaDolzina.toStringAsFixed(0)} cm',
                'povprečna dolžina',
              ),
            ),
            const SizedBox(width: Razmik.s),
            Expanded(
              child: _Stevilka(
                '${(s.delezSpuscenih * 100).round()} %',
                'vrnjenih v reko',
              ),
            ),
          ],
        ),
        const SizedBox(height: Razmik.xl),

        NaslovOdseka(
          'Zadnjih 12 mesecev',
          podnaslov: '$skupajZadnjeLeto ulovov',
        ),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              Razmik.m,
              Razmik.l,
              Razmik.m,
              Razmik.m,
            ),
            child: _Stolpci(
              vrednosti: [for (final m in s.poMesecih) m.$2],
              oznake: [for (final m in s.poMesecih) _meseci[m.$1.month - 1]],
              opis: (i) =>
                  '${_meseci[s.poMesecih[i].$1.month - 1]} '
                  '${s.poMesecih[i].$1.year}: ${s.poMesecih[i].$2} ulovov',
            ),
          ),
        ),
        const SizedBox(height: Razmik.xl),

        const NaslovOdseka('Ulovi po urah dneva'),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              Razmik.m,
              Razmik.l,
              Razmik.m,
              Razmik.m,
            ),
            child: _Stolpci(
              vrednosti: s.poUrah,
              // Oznaka le vsake 6 ure, da je os berljiva.
              oznake: [for (var h = 0; h < 24; h++) h % 6 == 0 ? '$h' : ''],
              poudarjeni: ura == null ? const {} : {ura, (ura + 1) % 24},
              opis: (h) => 'Ob $h. uri: ${s.poUrah[h]} ulovov',
            ),
          ),
        ),
        const SizedBox(height: Razmik.xl),

        const NaslovOdseka('Najpogostejše vrste'),
        Card(
          margin: EdgeInsets.zero,
          child: Column(
            children: [
              for (final (i, (vrsta, n)) in s.najpogostejseVrste.indexed)
                ListTile(
                  leading: CircleAvatar(
                    radius: 14,
                    child: Text('${i + 1}', style: besedilo.labelMedium),
                  ),
                  title: Text(vrsta),
                  trailing: Text('$n×', style: besedilo.titleSmall),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Stevilka extends StatelessWidget {
  final String vrednost;
  final String oznaka;
  const _Stevilka(this.vrednost, this.oznaka);

  @override
  Widget build(BuildContext context) {
    final besedilo = Theme.of(context).textTheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(Razmik.l),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(child: Text(vrednost, style: besedilo.headlineSmall)),
            Text(oznaka, style: besedilo.bodySmall),
          ],
        ),
      ),
    );
  }
}

/// Preprost stolpčni diagram: stolpci v glavni barvi, poudarjeni v jantarni.
class _Stolpci extends StatelessWidget {
  final List<int> vrednosti;
  final List<String> oznake;
  final Set<int> poudarjeni;
  final String Function(int i) opis;

  const _Stolpci({
    required this.vrednosti,
    required this.oznake,
    required this.opis,
    this.poudarjeni = const {},
  });

  static const _visina = 120.0;

  @override
  Widget build(BuildContext context) {
    final najvec = vrednosti.fold(0, (a, b) => a > b ? a : b);
    final barve = Theme.of(context).colorScheme;
    final rb = context.ribartes;
    final oznaka = Theme.of(context).textTheme.labelSmall;
    final razmik = vrednosti.length > 12 ? 2.0 : Razmik.xs;

    return Column(
      children: [
        SizedBox(
          height: _visina,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < vrednosti.length; i++)
                Expanded(
                  child: Semantics(
                    label: opis(i),
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: razmik / 2),
                      child: Container(
                        // Ničelni stolpec ostane kot tanka črta (os).
                        height: najvec == 0
                            ? 2
                            : 2 + (_visina - 2) * vrednosti[i] / najvec,
                        decoration: BoxDecoration(
                          color: vrednosti[i] == 0
                              ? rb.rob
                              : poudarjeni.contains(i)
                              ? rb.nagrada
                              : barve.primary,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(4),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: Razmik.xs),
        ExcludeSemantics(
          child: Row(
            children: [
              for (final o in oznake)
                Expanded(
                  child: Text(
                    o,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.visible,
                    softWrap: false,
                    style: oznaka,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
