import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/dovolilnica.dart';
import '../models/revir.dart';
import '../services/dovolilnica_service.dart';
import '../services/obvestila_service.dart';
import '../tema/tema.dart';
import '../utils/format.dart';
import '../widgets/skupno.dart';
import 'app_shell.dart';
import 'dovolilnica_qr_screen.dart';

/// Zaslon "Nakup dovolilnice" – pokriva US-05 in US-10 (popust s točkami).
class NakupScreen extends StatefulWidget {
  final Revir revir;
  const NakupScreen({super.key, required this.revir});

  @override
  State<NakupScreen> createState() => _NakupScreenState();
}

class _NakupScreenState extends State<NakupScreen> {
  final _service = DovolilnicaService();
  late final Stream<int> _tockeTok = _service.mojeTocke();
  late final Stream<List<Dovolilnica>> _dovolilniceTok = _service
      .mojeDovolilnice();

  VrstaDovolilnice _vrsta = VrstaDovolilnice.dnevna;
  late DateTime _datum = _danes;
  bool _unovciTocke = false;
  bool _nalaganje = false;
  String? _napaka;

  DateTime get _danes {
    final z = DateTime.now();
    return DateTime(z.year, z.month, z.day);
  }

  bool get _datumVPreteklosti => _datum.isBefore(_danes);

  Future<void> _izberiDatum() async {
    final izbran = await showDatePicker(
      context: context,
      initialDate: _datumVPreteklosti ? _danes : _datum,
      firstDate: _danes, // preteklih dni ni mogoče izbrati
      lastDate: _danes.add(const Duration(days: 365)),
      helpText: 'Datum začetka veljavnosti',
    );
    if (izbran != null) setState(() => _datum = izbran);
  }

  Future<void> _placaj({required double polnaCena, required int popust}) async {
    final zaPlacilo = polnaCena - popust;

    // Simulirano plačilo: potrditev namesto pravega plačilnega prehoda.
    final potrdi = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.credit_card),
        title: const Text('Potrditev plačila'),
        content: Text(
          '${_vrsta.naziv} dovolilnica – ${widget.revir.ime}\n'
          '${popust > 0 ? 'Popust s točkami: −${formatCena(popust)} '
                    '(${popust * Popust.tockNaEvro} točk)\n' : ''}'
          'Znesek: ${formatCena(zaPlacilo)}\n\n'
          'To je simulirano plačilo. Kartica ne bo bremenjena.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Prekliči'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Potrdi plačilo'),
          ),
        ],
      ),
    );
    if (potrdi != true || !mounted) return;

    setState(() {
      _nalaganje = true;
      _napaka = null;
    });

    try {
      final id = await _service.kupi(
        revir: widget.revir,
        vrsta: _vrsta,
        datum: _datum,
        popust: popust,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            popust > 0
                ? 'Nakup uspešen. Porabljenih ${popust * Popust.tockNaEvro} točk.'
                : 'Nakup uspešen. Dobra ribolovna sreča!',
          ),
        ),
      );
      // Po nakupu na zavihek "Dovolilnice" in čezenj nova dovolilnica s QR
      // kodo. Zaslona nakupa in revirja se zapreta, zato gumb Nazaj vrne na
      // seznam dovolilnic (ne na nakup).
      final navigator = Navigator.of(context);
      AppShell.pojdiNa(Zavihek.dovolilnice);
      navigator.popUntil((pot) => pot.isFirst);
      navigator.push(
        MaterialPageRoute(builder: (_) => DovolilnicaQrScreen(id: id)),
      );
      // US-14: po prvem nakupu (pravi trenutek) vprašamo za obvestila, da
      // opomnik pred potekom sploh lahko deluje.
      unawaited(ObvestilaService.instance.poNakupu());
    } on NakupNapaka catch (e) {
      if (mounted) setState(() => _napaka = e.sporocilo);
    } finally {
      if (mounted) setState(() => _nalaganje = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<int>(
      stream: _tockeTok,
      builder: (context, snapshot) {
        final tocke = snapshot.data ?? 0;
        final polnaCena = _vrsta.cena(widget.revir);
        final moznPopust = Popust.izracunaj(tocke: tocke, cena: polnaCena);
        // Če se točke ali vrsta spremenijo in popust ni več mogoč, ga izklopimo.
        final popust = (_unovciTocke && moznPopust > 0) ? moznPopust : 0;
        return _zgradi(context, tocke, polnaCena, moznPopust, popust);
      },
    );
  }

  Widget _zgradi(
    BuildContext context,
    int tocke,
    double polnaCena,
    int moznPopust,
    int popust,
  ) {
    final besedilo = Theme.of(context).textTheme;
    final barve = Theme.of(context).colorScheme;
    final (veljaOd, veljaDo) = _vrsta.veljavnost(_datum);
    final zaPlacilo = polnaCena - popust;

    final String opisTock;
    if (tocke < Popust.tockNaEvro) {
      opisTock =
          'Imaš $tocke točk. '
          'Za popust potrebuješ vsaj ${Popust.tockNaEvro} točk.';
    } else if (moznPopust == 0) {
      opisTock = 'Imaš $tocke točk. Za to ceno popust ni mogoč.';
    } else {
      opisTock =
          'Imaš $tocke točk → popust ${formatCena(moznPopust)} '
          '(porabiš ${moznPopust * Popust.tockNaEvro} točk)';
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Nakup dovolilnice')),
      body: ListView(
        padding: Odmik.zaslon,
        children: [
          Text(widget.revir.ime, style: besedilo.headlineSmall),
          Text(widget.revir.ribiskaDruzina, style: besedilo.bodySmall),
          const SizedBox(height: Razmik.xl),

          const NaslovOdseka('Vrsta dovolilnice', majhen: true),
          SegmentedButton<VrstaDovolilnice>(
            segments: [
              for (final v in VrstaDovolilnice.values)
                ButtonSegment(value: v, label: Text(v.naziv)),
            ],
            selected: {_vrsta},
            onSelectionChanged: _nalaganje
                ? null
                : (izbrane) => setState(() => _vrsta = izbrane.first),
          ),
          const SizedBox(height: Razmik.xl),

          const NaslovOdseka('Datum začetka', majhen: true),
          Card(
            margin: EdgeInsets.zero,
            child: ListTile(
              leading: const Icon(Icons.calendar_month),
              title: Text(formatDatum(_datum)),
              trailing: const Icon(Icons.edit),
              onTap: _nalaganje ? null : _izberiDatum,
            ),
          ),
          if (_datumVPreteklosti) ...[
            const SizedBox(height: Razmik.s),
            const SporociloNapake('Datum ne sme biti v preteklosti.'),
          ],
          // Opozorilo (ne prepoved): za ta revir in čas dovolilnica že obstaja.
          StreamBuilder<List<Dovolilnica>>(
            stream: _dovolilniceTok,
            builder: (context, snap) {
              final ze = (snap.data ?? const <Dovolilnica>[]).any(
                (d) =>
                    d.revirId == widget.revir.id &&
                    !d.veljaOd.isAfter(veljaDo) &&
                    !d.veljaDo.isBefore(veljaOd),
              );
              if (!ze) return const SizedBox.shrink();
              final opozorilo = context.ribartes.opozorilo;
              return Padding(
                padding: const EdgeInsets.only(top: Razmik.s),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, size: 20, color: opozorilo),
                    const SizedBox(width: Razmik.s),
                    Expanded(
                      child: Text(
                        'Za ta revir že imaš dovolilnico, ki velja '
                        'v tem obdobju.',
                        style: besedilo.bodySmall?.copyWith(
                          color: opozorilo,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: Razmik.l),

          // --- US-10: popust s točkami ---
          Card(
            margin: EdgeInsets.zero,
            child: SwitchListTile(
              secondary: const Icon(Icons.stars),
              title: const Text('Unovči točke'),
              subtitle: Text(opisTock),
              value: popust > 0,
              // null = stikalo onemogočeno (scenarij "premalo točk")
              onChanged: (moznPopust == 0 || _nalaganje)
                  ? null
                  : (v) => setState(() => _unovciTocke = v),
            ),
          ),
          const SizedBox(height: Razmik.xl),

          // Povzetek: bela kartica, poudarjen je le znesek.
          const NaslovOdseka('Povzetek', majhen: true),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(Razmik.l),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Velja od: ${formatDatum(veljaOd)}, 00:00'),
                  Text('Velja do: ${formatDatum(veljaDo)}, 23:59'),
                  const Divider(height: 24),
                  if (popust > 0) ...[
                    _Vrstica('Cena', formatCena(polnaCena)),
                    _Vrstica('Popust s točkami', '−${formatCena(popust)}'),
                    const SizedBox(height: Razmik.s),
                  ],
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Za plačilo', style: besedilo.titleMedium),
                      Text(
                        formatCena(zaPlacilo),
                        style: besedilo.titleLarge?.copyWith(
                          color: barve.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          if (_napaka != null) ...[
            const SizedBox(height: Razmik.l),
            SporociloNapake(_napaka!),
          ],
        ],
      ),
      bottomNavigationBar: SpodnjiGumb(
        ikona: Icons.payment,
        besedilo: 'Plačaj ${formatCena(zaPlacilo)}',
        nalaganje: _nalaganje,
        onPressed: _datumVPreteklosti
            ? null
            : () => _placaj(polnaCena: polnaCena, popust: popust),
      ),
    );
  }
}

class _Vrstica extends StatelessWidget {
  final String levo;
  final String desno;
  const _Vrstica(this.levo, this.desno);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [Text(levo), Text(desno)],
    );
  }
}
