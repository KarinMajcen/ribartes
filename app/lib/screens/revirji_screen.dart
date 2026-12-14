import 'package:material_ui/material_ui.dart';

import '../data/slike_revirjev.dart';
import '../models/revir.dart';
import '../services/lokacija_service.dart';
import '../services/revir_service.dart';
import '../tema/tema.dart';
import '../utils/format.dart';
import '../widgets/prazno_stanje.dart';
import '../widgets/reka_glava.dart';
import '../widgets/skupno.dart';
import 'revir_detail_screen.dart';
import 'zemljevid_screen.dart';

/// Zaslon "Revirji" – pokriva US-03.
class RevirjiScreen extends StatefulWidget {
  const RevirjiScreen({super.key});

  @override
  State<RevirjiScreen> createState() => _RevirjiScreenState();
}

class _RevirjiScreenState extends State<RevirjiScreen> {
  final _service = RevirService();
  late final Stream<List<Revir>> _tok = _service.vsiRevirji();
  final _lokacija = LokacijaService();
  String _iskanje = '';

  /// US-17: lega ribiča, ko je vklopljeno »Blizu mene« (sicer null).
  (double, double)? _blizu;
  bool _iscemLokacijo = false;

  Future<void> _preklopiBlizu(bool vklopi) async {
    if (!vklopi) {
      setState(() => _blizu = null);
      return;
    }
    setState(() => _iscemLokacijo = true);
    try {
      final tocka = await _lokacija.trenutna();
      if (mounted) setState(() => _blizu = tocka);
    } on LokacijaNapaka catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.vzrok.sporocilo),
          action: e.vzrok == NapakaLokacije.trajnoZavrnjena
              ? SnackBarAction(
                  label: 'Nastavitve',
                  onPressed: _lokacija.odpriNastavitve,
                )
              : null,
        ),
      );
    } finally {
      if (mounted) setState(() => _iscemLokacijo = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Revirji')),
      // Zemljevid je glavni drugi pogled na revirje, zato velik gumb z napisom.
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'zemljevid',
        icon: const Icon(Icons.map_outlined),
        label: const Text('Zemljevid'),
        onPressed: () => Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => const ZemljevidScreen())),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Razmik.l,
              Razmik.s,
              Razmik.l,
              Razmik.s,
            ),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Išči po reki ali vrsti ribe',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (v) => setState(() => _iskanje = v),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(Razmik.l, 0, Razmik.l, Razmik.s),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FilterChip(
                avatar: _iscemLokacijo
                    ? const SizedBox.square(dimension: 16, child: Vrtavka())
                    : Icon(
                        _blizu == null ? Icons.near_me_outlined : Icons.near_me,
                      ),
                label: const Text('Blizu mene'),
                selected: _blizu != null,
                showCheckmark: false,
                onSelected: _iscemLokacijo ? null : _preklopiBlizu,
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<Revir>>(
              stream: _tok,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const NapakaNalaganja('Revirjev');
                }
                if (!snapshot.hasData) return const Nalaganje();

                final revirji = snapshot.data!
                    .where((r) => r.ustreza(_iskanje))
                    .toList();
                final blizu = _blizu;
                final razdalje = <String, double?>{
                  if (blizu != null)
                    for (final r in revirji)
                      r.id: r.razdaljaKm(blizu.$1, blizu.$2),
                };
                if (blizu != null) {
                  // Najbližji zgoraj; revirji brez koordinat na koncu.
                  revirji.sort(
                    (a, b) => (razdalje[a.id] ?? double.infinity).compareTo(
                      razdalje[b.id] ?? double.infinity,
                    ),
                  );
                }

                if (revirji.isEmpty) {
                  // Scenarij "ni zadetkov" iz US-03.
                  return const PraznoStanje(
                    ikona: Icons.search_off,
                    naslov: 'Ni revirjev, ki ustrezajo iskanju',
                    razlaga:
                        'Poskusi z imenom reke ali vrste ribe, '
                        'npr. »Soča« ali »lipan«.',
                  );
                }

                return ListView.separated(
                  padding: Odmik.zaslonSFab,
                  itemCount: revirji.length,
                  separatorBuilder: (_, _) => const SizedBox(height: Razmik.s),
                  itemBuilder: (context, i) => _RevirKartica(
                    revirji[i],
                    razdaljaKm: razdalje[revirji[i].id],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Vrstica revirja: barvni "kamenček" reke, ime, kraj in vrste rib, cena desno.
/// Barva je le majhen poudarek, ki loči reke; ostalo je mirno in berljivo.
class _RevirKartica extends StatelessWidget {
  final Revir revir;

  /// US-17: razdalja od ribiča (le pri »Blizu mene«).
  final double? razdaljaKm;
  const _RevirKartica(this.revir, {this.razdaljaKm});

  String get _vrste {
    final prve = revir.vrste.take(3).join(', ');
    final ostale = revir.vrste.length - 3;
    return ostale > 0 ? '$prve in še $ostale' : prve;
  }

  @override
  Widget build(BuildContext context) {
    final besedilo = Theme.of(context).textTheme;
    final barve = Theme.of(context).colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => RevirDetailScreen(revir: revir)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(Razmik.m),
          child: Row(
            children: [
              // Fotografija revirja – ob tapu se razširi v glavo podrobnosti.
              SizedBox(
                width: 60,
                height: 60,
                child: Hero(
                  tag: 'revir-${revir.id}',
                  child: RekaGlava(
                    reka: revir.reka,
                    visina: 60,
                    zaobljenost: BorderRadius.circular(Zaobljenost.gumb),
                    slika: slikeRevirjev[revir.id]?.pot,
                    // Ikona samo, če revir nima fotografije.
                    otrok: slikeRevirjev.containsKey(revir.id)
                        ? null
                        : const Center(
                            child: Icon(
                              Icons.phishing,
                              color: Paleta.naBarvi,
                              size: 26,
                            ),
                          ),
                  ),
                ),
              ),
              const SizedBox(width: Razmik.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(revir.ime, style: besedilo.titleMedium),
                    const SizedBox(height: Razmik.xs),
                    Text(
                      razdaljaKm == null
                          ? revir.ribiskaDruzina
                          : '${formatRazdalja(razdaljaKm!)} · '
                                '${revir.ribiskaDruzina}',
                      style: besedilo.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      _vrste,
                      style: besedilo.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Razmik.s),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatCena(revir.cenaDnevna),
                    style: besedilo.titleMedium?.copyWith(color: barve.primary),
                  ),
                  Text('na dan', style: besedilo.bodySmall),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
