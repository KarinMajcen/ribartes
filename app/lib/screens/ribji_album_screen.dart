import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../models/ulov.dart';
import '../models/vrsta_ribe.dart';
import '../services/ulov_service.dart';
import '../tema/tema.dart';
import '../utils/format.dart';
import '../widgets/deljenje_ulova.dart';
import '../widgets/prazno_stanje.dart';
import '../widgets/skupno.dart';
import 'nov_ulov_screen.dart';

/// Zaslon "Ribji album" – zavihka Album (US-08) in Moji ulovi (US-07).
class RibjiAlbumScreen extends StatefulWidget {
  const RibjiAlbumScreen({super.key});

  @override
  State<RibjiAlbumScreen> createState() => _RibjiAlbumScreenState();
}

class _RibjiAlbumScreenState extends State<RibjiAlbumScreen> {
  final _service = UlovService();
  late final Stream<List<VrstaRibe>> _vrsteTok = _service.vrsteRib();
  late final Stream<List<Ulov>> _uloviTok = _service.mojiUlovi();

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Ribji album'),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.grid_view), text: 'Album'),
              Tab(icon: Icon(Icons.list), text: 'Moji ulovi'),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          icon: const Icon(Icons.add),
          label: const Text('Nov ulov'),
          onPressed: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const NovUlovScreen())),
        ),
        body: StreamBuilder<List<VrstaRibe>>(
          stream: _vrsteTok,
          builder: (context, vrsteSnap) {
            return StreamBuilder<List<Ulov>>(
              stream: _uloviTok,
              builder: (context, uloviSnap) {
                if (vrsteSnap.hasError || uloviSnap.hasError) {
                  return const NapakaNalaganja('Albuma');
                }
                if (!vrsteSnap.hasData || !uloviSnap.hasData) {
                  return const Nalaganje();
                }
                final vrste = vrsteSnap.data!;
                final ulovi = uloviSnap.data!;
                return TabBarView(
                  children: [
                    _Album(vrste: vrste, ulovi: ulovi),
                    _SeznamUlovov(ulovi: ulovi),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- Album (US-08)

class _Album extends StatelessWidget {
  final List<VrstaRibe> vrste;
  final List<Ulov> ulovi;
  const _Album({required this.vrste, required this.ulovi});

  @override
  Widget build(BuildContext context) {
    // Za vsako vrsto: koliko ulovov in največja dolžina.
    final steviloPoVrsti = <String, int>{};
    final najdaljsiPoVrsti = <String, double>{};
    for (final u in ulovi) {
      steviloPoVrsti[u.vrstaId] = (steviloPoVrsti[u.vrstaId] ?? 0) + 1;
      final dosedanji = najdaljsiPoVrsti[u.vrstaId] ?? 0;
      if (u.dolzinaCm > dosedanji) najdaljsiPoVrsti[u.vrstaId] = u.dolzinaCm;
    }
    final zbranih = vrste.where((v) => steviloPoVrsti.containsKey(v.id)).length;

    return ListView(
      padding: Odmik.zaslonSFab.copyWith(top: Razmik.l),
      children: [
        NaslovOdseka(
          'Zbranih $zbranih / ${vrste.length}',
          podnaslov: 'Prva riba vsake vrste odklene kartico.',
        ),
        LinearProgressIndicator(
          value: vrste.isEmpty ? 0 : zbranih / vrste.length,
          minHeight: 6,
          borderRadius: BorderRadius.circular(Zaobljenost.majhna),
        ),
        const SizedBox(height: Razmik.l),
        GridView.count(
          padding: EdgeInsets.zero, // odmik ima že zunanji seznam
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: Razmik.s,
          crossAxisSpacing: Razmik.s,
          childAspectRatio: 0.8,
          children: [
            for (final v in vrste)
              _Kartica(
                vrsta: v,
                stevilo: steviloPoVrsti[v.id] ?? 0,
                najdaljsi: najdaljsiPoVrsti[v.id],
                ulovi: ulovi.where((u) => u.vrstaId == v.id).toList(),
              ),
          ],
        ),
      ],
    );
  }
}

class _Kartica extends StatelessWidget {
  final VrstaRibe vrsta;
  final int stevilo;
  final double? najdaljsi;
  final List<Ulov> ulovi;
  const _Kartica({
    required this.vrsta,
    required this.stevilo,
    this.najdaljsi,
    required this.ulovi,
  });

  void _podrobnosti(BuildContext context) {
    if (stevilo == 0) {
      // Ime vrste ostane v imenovalniku (»Ujemi lipan« bi bilo slovnično
      // napačno), zato je na začetku stavka.
      final ime = vrsta.ime.isEmpty
          ? 'Ta vrsta'
          : '${vrsta.ime[0].toUpperCase()}${vrsta.ime.substring(1)}';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$ime: kartica se odklene ob prvem ulovu te vrste.'),
        ),
      );
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => _PodrobnostiVrste(vrsta: vrsta, ulovi: ulovi),
    );
  }

  @override
  Widget build(BuildContext context) {
    final barve = Theme.of(context).colorScheme;
    final rb = context.ribartes;
    final odklenjena = stevilo > 0;

    return GestureDetector(
      onTap: () => _podrobnosti(context),
      child: Semantics(
        button: true,
        label: odklenjena
            ? '${vrsta.ime}, število ulovov: $stevilo'
            : '${vrsta.ime}, zaklenjena kartica',
        child: Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          // Odklenjena kartica je bela; jantarno ozadje ima le redka (nagrada).
          color: odklenjena
              ? (vrsta.redka ? rb.nagradaOzadje : null)
              : barve.surfaceContainerHighest,
          // Redka kartica: zlat rob
          shape: vrsta.redka
              ? RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(Zaobljenost.kartica),
                  side: BorderSide(
                    color: odklenjena
                        ? rb.nagrada
                        : rb.nagrada.withValues(alpha: 0.4),
                    width: 2.5,
                  ),
                )
              : null,
          child: Stack(
            children: [
              if (odklenjena && vrsta.redka)
                const Positioned.fill(child: IgnorePointer(child: _Lesk())),
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.all(Razmik.s),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        odklenjena ? Icons.phishing : Icons.lock,
                        size: 40,
                        color: odklenjena
                            ? (vrsta.redka ? rb.nagradaBesedilo : barve.primary)
                            : barve.outline,
                      ),
                      const SizedBox(height: Razmik.s),
                      Text(
                        vrsta.ime,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: odklenjena
                              ? (vrsta.redka ? rb.nagradaBesedilo : null)
                              : barve.outline,
                        ),
                      ),
                      if (odklenjena) ...[
                        const SizedBox(height: Razmik.xs),
                        Text(
                          '×$stevilo · ${najdaljsi!.toStringAsFixed(0)} cm',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: vrsta.redka ? rb.nagradaBesedilo : null,
                              ),
                        ),
                      ],
                      if (vrsta.redka)
                        Text(
                          '✨ redka',
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: odklenjena
                                    ? rb.nagradaBesedilo
                                    : barve.outline,
                              ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Spodnji list s podrobnostmi odklenjene vrste.
class _PodrobnostiVrste extends StatelessWidget {
  final VrstaRibe vrsta;
  final List<Ulov> ulovi;
  const _PodrobnostiVrste({required this.vrsta, required this.ulovi});

  @override
  Widget build(BuildContext context) {
    final besedilo = Theme.of(context).textTheme;
    final razvrsceni = [...ulovi]
      ..sort((a, b) => b.dolzinaCm.compareTo(a.dolzinaCm));
    final spuscenih = ulovi.where((u) => u.spuscena).length;
    final prvi = ulovi
        .map((u) => u.datum)
        .reduce((a, b) => a.isBefore(b) ? a : b);

    return SafeArea(
      child: Padding(
        padding: Odmik.list,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const IkonaVKrogu(Icons.phishing, velikost: 56),
                const SizedBox(width: Razmik.l),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${vrsta.ime[0].toUpperCase()}${vrsta.ime.substring(1)}',
                        style: besedilo.headlineSmall,
                      ),
                      Text(
                        vrsta.latinsko,
                        style: besedilo.bodyMedium?.copyWith(
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: Razmik.l),
            Text(
              'Kartica odklenjena ${formatDatum(prvi)} · '
              'ulovov: ${ulovi.length} · vrnjenih v reko: $spuscenih',
              style: besedilo.bodySmall,
            ),
            const SizedBox(height: Razmik.xl),
            const NaslovOdseka('Moji ulovi te vrste', majhen: true),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.35,
              ),
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (var i = 0; i < razvrsceni.length; i++)
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Text(
                        i == 0 ? '🏆' : '${i + 1}.',
                        style: const TextStyle(fontSize: 18),
                      ),
                      title: Text(
                        '${razvrsceni[i].dolzinaCm.toStringAsFixed(0)} cm'
                        '${razvrsceni[i].tezaKg == null ? '' : ' · ${formatKg(razvrsceni[i].tezaKg!)}'}',
                      ),
                      subtitle: Text(
                        '${formatDatum(razvrsceni[i].datum)}'
                        '${razvrsceni[i].revirIme == null ? '' : ' · ${razvrsceni[i].revirIme}'}',
                      ),
                      trailing: razvrsceni[i].spuscena
                          ? Icon(Icons.eco, color: context.ribartes.narava)
                          : null,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------- Moji ulovi (US-07)

class _SeznamUlovov extends StatelessWidget {
  final List<Ulov> ulovi;
  const _SeznamUlovov({required this.ulovi});

  @override
  Widget build(BuildContext context) {
    if (ulovi.isEmpty) {
      return PraznoStanje(
        ikona: Icons.phishing,
        naslov: 'Še ni ulovov',
        razlaga:
            'Ko kaj ujameš, vpiši ulov. Prva riba vsake vrste '
            'odklene kartico v albumu.',
        gumb: 'Vpiši ulov',
        onGumb: () =>
            Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const NovUlovScreen())),
      );
    }
    return ListView.builder(
      padding: Odmik.zaslonSFab.copyWith(top: Razmik.l),
      itemCount: ulovi.length + 1,
      itemBuilder: (context, i) {
        if (i == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: Razmik.s),
            child: Text(
              'Tapni ulov, da ga deliš. Za brisanje ga povleci v levo.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          );
        }
        final u = ulovi[i - 1];
        return Dismissible(
          key: ValueKey(u.id),
          direction: DismissDirection.endToStart,
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: Razmik.xl),
            margin: const EdgeInsets.symmetric(vertical: Razmik.xs),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.error,
              borderRadius: BorderRadius.circular(Zaobljenost.kartica),
            ),
            child: Icon(
              Icons.delete,
              color: Theme.of(context).colorScheme.onError,
            ),
          ),
          confirmDismiss: (_) => showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('Izbriši ulov?'),
              content: Text(
                '${u.vrstaIme}, ${u.dolzinaCm.toStringAsFixed(0)} cm, '
                '${formatDatum(u.datum)}'
                '${u.spuscena ? '\nOdšteli bomo tudi ${Tocke.zaSpuscenoRibo} točk.' : ''}',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Prekliči'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Izbriši'),
                ),
              ],
            ),
          ),
          onDismissed: (_) async {
            final sporocila = ScaffoldMessenger.of(context);
            try {
              await UlovService().izbrisi(u);
              sporocila.showSnackBar(
                const SnackBar(content: Text('Ulov je izbrisan.')),
              );
            } catch (_) {
              // Ulov ostane v Firestore, zato se ob naslednji spremembi
              // toka spet prikaže v seznamu.
              sporocila.showSnackBar(
                const SnackBar(
                  content: Text(
                    'Ulova ni bilo mogoče izbrisati. Poskusi znova.',
                  ),
                ),
              );
            }
          },
          child: _UlovKartica(u),
        );
      },
    );
  }
}

class _UlovKartica extends StatelessWidget {
  final Ulov u;
  const _UlovKartica(this.u);

  @override
  Widget build(BuildContext context) {
    // Brez sinhronega preverjanja datoteke ob vsakem izrisu: če fotografije
    // ni več, errorBuilder pokaže ikono.
    final pot = u.fotoPot;
    const ikona = IkonaVKrogu(Icons.phishing, velikost: 56);
    final teza = u.tezaKg == null ? '' : ' · ${formatKg(u.tezaKg!)}';
    final kraj = u.revirIme == null ? '' : ' · ${u.revirIme}';

    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: Razmik.l,
          vertical: Razmik.xs,
        ),
        leading: pot == null
            ? ikona
            : ClipRRect(
                borderRadius: BorderRadius.circular(Zaobljenost.gumb),
                child: Image.file(
                  File(pot),
                  width: 56,
                  height: 56,
                  fit: BoxFit.cover,
                  // Sličico dekodiramo v velikosti prikaza, ne v polni
                  // ločljivosti fotografije (do 1600 px) – manj pomnilnika
                  // in gladko drsenje po dolgem seznamu.
                  cacheWidth: (56 * MediaQuery.devicePixelRatioOf(context))
                      .round(),
                  errorBuilder: (_, _, _) => ikona,
                ),
              ),
        title: Text(
          '${u.vrstaIme} · ${u.dolzinaCm.toStringAsFixed(0)} cm$teza',
        ),
        subtitle: Text('${formatDatum(u.datum)}$kraj'),
        // US-17: predogled kartice ulova in deljenje.
        onTap: () => pokaziDeljenjeUlova(context, u),
        trailing: u.spuscena
            ? Tooltip(
                message: 'Vrnjena v reko',
                child: Icon(Icons.eco, color: context.ribartes.narava),
              )
            : null,
      ),
    );
  }
}

/// Svetleč odblesk, ki počasi drsi čez redko kartico (kot hologram).
class _Lesk extends StatefulWidget {
  const _Lesk();

  @override
  State<_Lesk> createState() => _LeskState();
}

class _LeskState extends State<_Lesk> with SingleTickerProviderStateMixin {
  late final AnimationController _cas = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  )..repeat();

  @override
  void dispose() {
    _cas.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Lastna plast: odblesk se riše vsako sličico, kartica pod njim ne.
    return RepaintBoundary(child: _odblesk());
  }

  Widget _odblesk() {
    return AnimatedBuilder(
      animation: _cas,
      builder: (context, _) {
        // Pas svetlobe potuje od -1 do 2 (izven kartice na obeh straneh).
        final p = -1 + 3 * _cas.value;
        return DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment(-1 + p, -1),
              end: Alignment(p, 1),
              colors: [
                Paleta.naBarvi.withValues(alpha: 0),
                Paleta.naBarvi.withValues(alpha: 0.65),
                Paleta.naBarvi.withValues(alpha: 0),
              ],
              stops: const [0.35, 0.5, 0.65],
            ),
          ),
        );
      },
    );
  }
}
