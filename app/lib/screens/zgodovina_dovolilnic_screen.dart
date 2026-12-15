import 'package:material_ui/material_ui.dart';

import '../models/dovolilnica.dart';
import '../models/statistika.dart';
import '../services/dovolilnica_service.dart';
import '../tema/tema.dart';
import '../utils/format.dart';
import '../widgets/prazno_stanje.dart';
import '../widgets/skupno.dart';
import 'dovolilnica_qr_screen.dart';

/// Zaslon "Zgodovina dovolilnic" – pokriva US-15: vse kupljene dovolilnice,
/// skupna poraba, prihranek s točkami ter poraba po letih in revirjih.
class ZgodovinaDovolilnicScreen extends StatefulWidget {
  const ZgodovinaDovolilnicScreen({super.key, this.tok});

  /// Vir dovolilnic za teste (privzeto dovolilnice prijavljenega ribiča).
  @visibleForTesting
  final Stream<List<Dovolilnica>>? tok;

  @override
  State<ZgodovinaDovolilnicScreen> createState() =>
      _ZgodovinaDovolilnicScreenState();
}

class _ZgodovinaDovolilnicScreenState extends State<ZgodovinaDovolilnicScreen> {
  late final Stream<List<Dovolilnica>> _tok =
      widget.tok ?? DovolilnicaService().mojeDovolilnice();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Zgodovina dovolilnic')),
      body: StreamBuilder<List<Dovolilnica>>(
        stream: _tok,
        builder: (context, snap) {
          if (snap.hasError) return const NapakaNalaganja('Dovolilnic');
          if (!snap.hasData) return const Nalaganje();
          final vse = [...snap.data!]
            ..sort((a, b) => b.veljaOd.compareTo(a.veljaOd));
          if (vse.isEmpty) {
            return const PraznoStanje(
              ikona: Icons.receipt_long_outlined,
              naslov: 'Še nimaš kupljenih dovolilnic',
              razlaga:
                  'Po prvem nakupu bodo tukaj vsi nakupi in skupna poraba.',
            );
          }
          return _Vsebina(vse);
        },
      ),
    );
  }
}

class _Vsebina extends StatelessWidget {
  final List<Dovolilnica> vse;
  const _Vsebina(this.vse);

  @override
  Widget build(BuildContext context) {
    final besedilo = Theme.of(context).textTheme;
    final barve = Theme.of(context).colorScheme;
    final rb = context.ribartes;
    final poraba = PorabaDovolilnic.izracunaj(vse);

    return ListView(
      padding: Odmik.zaslonDoRoba(context),
      children: [
        // --- Povzetek: skupna poraba je glavna številka ---
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(Razmik.l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Skupaj porabljeno', style: besedilo.labelMedium),
                Text(
                  formatCena(poraba.skupaj),
                  style: besedilo.headlineMedium?.copyWith(
                    color: barve.primary,
                  ),
                ),
                const SizedBox(height: Razmik.s),
                _Podatek(
                  ikona: Icons.receipt_long_outlined,
                  vrednost: '${vse.length}',
                  oznaka: sklanjaj(
                    vse.length,
                    'dovolilnica',
                    'dovolilnici',
                    'dovolilnice',
                    'dovolilnic',
                  ),
                ),
                const SizedBox(height: Razmik.xs),
                _Podatek(
                  ikona: Icons.stars,
                  // Prihranek s točkami je nagrada – jantarna barva.
                  barva: poraba.prihranek > 0 ? rb.nagradaBesedilo : null,
                  vrednost: formatCena(poraba.prihranek),
                  oznaka: 'prihranjeno s točkami',
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: Razmik.xl),

        if (poraba.poLetih.length > 1) ...[
          const NaslovOdseka('Po letih'),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Razmik.l,
                vertical: Razmik.m,
              ),
              child: Column(
                children: [
                  for (final e in poraba.poLetih.entries)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: Razmik.xs),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text('${e.key}', style: besedilo.bodyLarge),
                          ),
                          Text(formatCena(e.value), style: besedilo.titleSmall),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: Razmik.xl),
        ],

        const NaslovOdseka('Po revirjih'),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(Razmik.l),
            child: Column(
              children: [
                for (final (revir, stevilo, znesek) in poraba.poRevirjih) ...[
                  _VrsticaRevirja(
                    revir: revir,
                    stevilo: stevilo,
                    znesek: znesek,
                    delez: poraba.skupaj == 0 ? 0 : znesek / poraba.skupaj,
                  ),
                  if (revir != poraba.poRevirjih.last.$1)
                    const SizedBox(height: Razmik.m),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: Razmik.xl),

        const NaslovOdseka('Vsi nakupi'),
        for (final d in vse) _Nakup(d),
      ],
    );
  }
}

class _Podatek extends StatelessWidget {
  final IconData ikona;
  final String vrednost;
  final String oznaka;
  final Color? barva;
  const _Podatek({
    required this.ikona,
    required this.vrednost,
    required this.oznaka,
    this.barva,
  });

  @override
  Widget build(BuildContext context) {
    final besedilo = Theme.of(context).textTheme;
    final b = barva ?? context.ribartes.nevtralno;
    return Row(
      children: [
        Icon(ikona, size: 18, color: b),
        const SizedBox(width: Razmik.xs),
        Flexible(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '$vrednost ',
                  style: besedilo.titleSmall?.copyWith(color: barva),
                ),
                TextSpan(text: oznaka, style: besedilo.bodySmall),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Revir z vodoravnim pasom, ki pokaže delež porabe.
class _VrsticaRevirja extends StatelessWidget {
  final String revir;
  final int stevilo;
  final double znesek;
  final double delez;
  const _VrsticaRevirja({
    required this.revir,
    required this.stevilo,
    required this.znesek,
    required this.delez,
  });

  @override
  Widget build(BuildContext context) {
    final besedilo = Theme.of(context).textTheme;
    final barve = Theme.of(context).colorScheme;
    return Semantics(
      label:
          '$revir: $stevilo '
          '${sklanjaj(stevilo, 'dovolilnica', 'dovolilnici', 'dovolilnice', 'dovolilnic')}, '
          '${formatCena(znesek)}',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  revir,
                  style: besedilo.titleSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text('$stevilo× · ', style: besedilo.bodySmall),
              Text(formatCena(znesek), style: besedilo.titleSmall),
            ],
          ),
          const SizedBox(height: Razmik.xs),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: delez,
              minHeight: 6,
              backgroundColor: context.ribartes.rob,
              color: barve.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _Nakup extends StatelessWidget {
  final Dovolilnica d;
  const _Nakup(this.d);

  @override
  Widget build(BuildContext context) {
    final besedilo = Theme.of(context).textTheme;
    final obdobje = d.vrsta == VrstaDovolilnice.dnevna
        ? formatDatum(d.veljaOd)
        : '${formatDatum(d.veljaOd)} – ${formatDatum(d.veljaDo)}';
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: Razmik.l,
          vertical: Razmik.xs,
        ),
        title: Text(d.revirIme),
        subtitle: Text(
          '${d.vrsta.naziv} · $obdobje'
          '${d.popust > 0 ? '\nPopust s točkami −${formatCena(d.popust)}' : ''}',
        ),
        isThreeLine: d.popust > 0,
        trailing: Text(formatCena(d.cena), style: besedilo.titleSmall),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => DovolilnicaQrScreen(id: d.id)),
        ),
      ),
    );
  }
}
