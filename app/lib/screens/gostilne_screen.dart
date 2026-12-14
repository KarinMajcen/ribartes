import 'package:material_ui/material_ui.dart';

import '../models/gostilna.dart';
import '../services/gostilna_service.dart';
import '../tema/tema.dart';
import '../utils/format.dart';
import '../widgets/skupno.dart';
import 'rezervacija_screen.dart';

/// Zaslon "Ti ujameš, mi spečemo" – moje rezervacije in partnerske gostilne (US-13).
class GostilneScreen extends StatefulWidget {
  const GostilneScreen({super.key});

  @override
  State<GostilneScreen> createState() => _GostilneScreenState();
}

class _GostilneScreenState extends State<GostilneScreen> {
  final _service = GostilnaService();
  late final Stream<List<Gostilna>> _gostilneTok = _service.gostilne();
  late final Stream<List<Rezervacija>> _rezervacijeTok = _service
      .mojeRezervacije();

  Future<void> _preklici(Rezervacija r) async {
    final potrdi = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Prekliči rezervacijo?'),
        content: Text(
          '${r.gostilnaIme}, ${formatDatum(r.termin)} ob '
          '${formatUra(r.termin)}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Ne'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Prekliči rezervacijo'),
          ),
        ],
      ),
    );
    if (potrdi != true || !mounted) return;
    try {
      await _service.preklici(r.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Rezervacija je preklicana.')),
      );
    } on RezervacijaNapaka catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.sporocilo)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ti ujameš, mi spečemo')),
      body: ListView(
        padding: Odmik.zaslonDoRoba(context),
        children: [
          // --- Moje rezervacije (samo prihodnje) ---
          StreamBuilder<List<Rezervacija>>(
            stream: _rezervacijeTok,
            builder: (context, snap) {
              final prihodnje = (snap.data ?? [])
                  .where((r) => r.termin.isAfter(DateTime.now()))
                  .toList();
              if (prihodnje.isEmpty) return const SizedBox.shrink();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const NaslovOdseka('Moje rezervacije'),
                  for (final r in prihodnje)
                    _RezervacijaKartica(
                      r,
                      onPreklici: r.aktivna ? () => _preklici(r) : null,
                    ),
                  const SizedBox(height: Razmik.xl),
                ],
              );
            },
          ),

          // --- Gostilne ---
          const NaslovOdseka(
            'Partnerske gostilne',
            podnaslov: 'Prinesi svoj ulov – pripravijo ga s prilogo. Plačilo ob prihodu.',
          ),
          StreamBuilder<List<Gostilna>>(
            stream: _gostilneTok,
            builder: (context, snap) {
              if (snap.hasError) return const NapakaNalaganja('Gostiln');
              if (!snap.hasData) return const Nalaganje();
              return Column(
                children: [for (final g in snap.data!) _GostilnaKartica(g)],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _GostilnaKartica extends StatelessWidget {
  final Gostilna g;
  const _GostilnaKartica(this.g);

  @override
  Widget build(BuildContext context) {
    final besedilo = Theme.of(context).textTheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => RezervacijaScreen(gostilna: g)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(Razmik.l),
          child: Row(
            children: [
              const IkonaVKrogu(Icons.restaurant),
              const SizedBox(width: Razmik.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(g.ime, style: besedilo.titleMedium),
                    Text(
                      '${g.kraj} · ${g.reka} · '
                      '${g.odpreOb}:00–${g.zapreOb}:00',
                      style: besedilo.bodySmall,
                    ),
                    const SizedBox(height: Razmik.xs),
                    Text(g.ponudba, style: besedilo.bodyMedium),
                  ],
                ),
              ),
              const SizedBox(width: Razmik.s),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatCena(g.cenaPriprave),
                    style: besedilo.titleMedium?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  Text('na osebo', style: besedilo.bodySmall),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RezervacijaKartica extends StatelessWidget {
  final Rezervacija r;
  final VoidCallback? onPreklici;
  const _RezervacijaKartica(this.r, {this.onPreklici});

  @override
  Widget build(BuildContext context) {
    final rb = context.ribartes;
    final preklicana = r.stanje == StanjeRezervacije.preklicana;

    // Bela kartica kot povsod; stanje pove le barva ikone.
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: Razmik.l,
          vertical: Razmik.xs,
        ),
        leading: IkonaVKrogu(
          preklicana ? Icons.event_busy : Icons.event_available,
          barva: preklicana ? rb.nevtralno : rb.uspeh,
        ),
        title: Text(
          '${r.gostilnaIme} · ${formatDatum(r.termin)} ob ${formatUra(r.termin)}',
          style: preklicana
              ? const TextStyle(decoration: TextDecoration.lineThrough)
              : null,
        ),
        subtitle: Text(
          '${r.steviloOseb} ${r.steviloOseb == 1 ? 'oseba' : 'osebe'} · '
          '${formatCena(r.cena)}'
          '${r.ulovOpis == null ? '' : '\nUlov: ${r.ulovOpis}'}'
          '${preklicana ? '\nPreklicana' : ''}',
        ),
        isThreeLine: r.ulovOpis != null || preklicana,
        trailing: onPreklici == null
            ? null
            : IconButton(
                tooltip: 'Prekliči rezervacijo',
                icon: const Icon(Icons.close),
                onPressed: onPreklici,
              ),
      ),
    );
  }
}
