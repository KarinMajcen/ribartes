import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import '../models/dovolilnica.dart';
import '../models/ulov.dart';
import '../models/vrsta_ribe.dart';
import '../models/znacka.dart';
import '../services/auth_service.dart';
import '../services/dovolilnica_service.dart';
import '../services/obvestila_service.dart';
import '../services/ulov_service.dart';
import '../tema/tema.dart';
import '../widgets/skupno.dart';
import 'gostilne_screen.dart';
import 'lestvica_screen.dart';
import 'statistika_ulovov_screen.dart';
import 'zgodovina_dovolilnic_screen.dart';

/// Zaslon "Profil": podatki ribiča, statistika, značke, lestvica in odjava.
class ProfilScreen extends StatefulWidget {
  const ProfilScreen({super.key});

  @override
  State<ProfilScreen> createState() => _ProfilScreenState();
}

class _ProfilScreenState extends State<ProfilScreen> {
  final _auth = AuthService();
  final _ulovService = UlovService();

  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _profilTok = _auth
      .mojProfil();
  late final Stream<List<Ulov>> _uloviTok = _ulovService.mojiUlovi();
  late final Stream<List<VrstaRibe>> _vrsteTok = _ulovService.vrsteRib();
  late final Stream<List<Dovolilnica>> _dovolilniceTok = DovolilnicaService()
      .mojeDovolilnice();

  Future<void> _odjava() async {
    final potrdi = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Odjava'),
        content: const Text('Se res želiš odjaviti?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Prekliči'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Odjava'),
          ),
        ],
      ),
    );
    if (potrdi == true) await _auth.odjava();
  }

  void _odpri(Widget zaslon) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => zaslon));

  @override
  Widget build(BuildContext context) {
    final besedilo = Theme.of(context).textTheme;
    final barve = Theme.of(context).colorScheme;
    final email = _auth.trenutniUporabnik?.email ?? '';

    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: _profilTok,
        builder: (context, profilSnap) {
          final p = profilSnap.data?.data();
          final ime = (p?['ime'] as String?) ?? '';
          final tocke = (p?['tocke'] as num?)?.toInt() ?? 0;
          final jeCuvaj = p?['vloga'] == 'cuvaj';
          final zacetnice = ime
              .split(' ')
              .where((s) => s.isNotEmpty)
              .take(2)
              .map((s) => s[0].toUpperCase())
              .join();

          return ListView(
            padding: Odmik.zaslon,
            children: [
              // --- Glava ---
              Row(
                children: [
                  CircleAvatar(
                    radius: 36,
                    backgroundColor: barve.primary,
                    child: Text(
                      zacetnice.isEmpty ? '?' : zacetnice,
                      style: besedilo.headlineSmall?.copyWith(
                        color: barve.onPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: Razmik.l),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ime.isEmpty ? 'Ribič' : ime,
                          style: besedilo.titleLarge,
                        ),
                        Text(email, style: besedilo.bodySmall),
                        const SizedBox(height: Razmik.xs),
                        Chip(
                          visualDensity: VisualDensity.compact,
                          avatar: Icon(
                            jeCuvaj ? Icons.badge : Icons.phishing,
                            size: 16,
                          ),
                          label: Text(jeCuvaj ? 'Ribiški čuvaj' : 'Ribič'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Razmik.xl),

              // --- Statistika in značke (iz ulovov) ---
              StreamBuilder<List<VrstaRibe>>(
                stream: _vrsteTok,
                builder: (context, vrsteSnap) {
                  return StreamBuilder<List<Ulov>>(
                    stream: _uloviTok,
                    builder: (context, uloviSnap) {
                      return StreamBuilder<List<Dovolilnica>>(
                        stream: _dovolilniceTok,
                        builder: (context, dovSnap) {
                          final ulovi = uloviSnap.data ?? [];
                          final vsehVrst = vrsteSnap.data?.length ?? 0;
                          return _StatistikaInZnacke(
                            ulovi: ulovi,
                            vsehVrst: vsehVrst,
                            tocke: tocke,
                            steviloDovolilnic: dovSnap.data?.length ?? 0,
                          );
                        },
                      );
                    },
                  );
                },
              ),
              const SizedBox(height: Razmik.xl),

              // --- US-14: opomniki ---
              const NaslovOdseka('Opomniki'),
              const _Opomniki(),
              const SizedBox(height: Razmik.xl),

              const NaslovOdseka('Več'),
              Card(
                margin: EdgeInsets.zero,
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: Razmik.l,
                        vertical: Razmik.xs,
                      ),
                      leading: const IkonaVKrogu(Icons.insights_outlined),
                      title: const Text('Statistika ulovov'),
                      subtitle: const Text('Po mesecih in urah, najboljši čas'),
                      trailing: Icon(Icons.chevron_right, color: barve.primary),
                      onTap: () => _odpri(const StatistikaUlovovScreen()),
                    ),
                    const Divider(height: 1, indent: 72),
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: Razmik.l,
                        vertical: Razmik.xs,
                      ),
                      leading: const IkonaVKrogu(Icons.receipt_long_outlined),
                      title: const Text('Zgodovina dovolilnic'),
                      subtitle: const Text('Vsi nakupi in skupna poraba'),
                      trailing: Icon(Icons.chevron_right, color: barve.primary),
                      onTap: () => _odpri(const ZgodovinaDovolilnicScreen()),
                    ),
                    const Divider(height: 1, indent: 72),
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: Razmik.l,
                        vertical: Razmik.xs,
                      ),
                      leading: const IkonaVKrogu(Icons.leaderboard_outlined),
                      title: const Text('Tedenska lestvica'),
                      subtitle: const Text('Največji ulovi tedna'),
                      trailing: Icon(Icons.chevron_right, color: barve.primary),
                      onTap: () => _odpri(const LestvicaScreen()),
                    ),
                    const Divider(height: 1, indent: 72),
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: Razmik.l,
                        vertical: Razmik.xs,
                      ),
                      leading: const IkonaVKrogu(Icons.restaurant_outlined),
                      title: const Text('Ti ujameš, mi spečemo'),
                      subtitle: const Text('Rezervacije v gostilnah'),
                      trailing: Icon(Icons.chevron_right, color: barve.primary),
                      onTap: () => _odpri(const GostilneScreen()),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: Razmik.xl),
              OutlinedButton.icon(
                icon: const Icon(Icons.logout),
                label: const Text('Odjava'),
                onPressed: _odjava,
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Stikali za opomnike na napravi (US-14).
class _Opomniki extends StatelessWidget {
  const _Opomniki();

  @override
  Widget build(BuildContext context) {
    final o = ObvestilaService.instance;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          ValueListenableBuilder<bool>(
            valueListenable: o.potek,
            builder: (context, v, _) => SwitchListTile(
              secondary: const Icon(Icons.timer_outlined),
              title: const Text('Pred potekom dovolilnice'),
              subtitle: const Text('Uro prej, da te čuvaj ne preseneti'),
              value: v,
              onChanged: o.nastaviPotek,
            ),
          ),
          const Divider(height: 1, indent: 72),
          ValueListenableBuilder<bool>(
            valueListenable: o.zlataUra,
            builder: (context, v, _) => SwitchListTile(
              secondary: const Icon(Icons.wb_twilight),
              title: const Text('Zlata ura'),
              subtitle: const Text('15 minut pred jutranjo in večerno'),
              value: v,
              onChanged: o.nastaviZlatoUro,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatistikaInZnacke extends StatelessWidget {
  final List<Ulov> ulovi;
  final int vsehVrst;
  final int tocke;
  final int steviloDovolilnic;

  const _StatistikaInZnacke({
    required this.ulovi,
    required this.vsehVrst,
    required this.tocke,
    required this.steviloDovolilnic,
  });

  @override
  Widget build(BuildContext context) {
    final vrst = ulovi.map((u) => u.vrstaId).toSet().length;
    final spuscenih = ulovi.where((u) => u.spuscena).length;
    Ulov? najvecji;
    for (final u in ulovi) {
      if (najvecji == null || u.dolzinaCm > najvecji.dolzinaCm) najvecji = u;
    }
    final znacke = Znacka.izracunaj(ulovi, vsehVrst: vsehVrst);
    final odklenjenih = znacke.where((z) => z.odklenjena).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const NaslovOdseka('Statistika'),
        GridView.count(
          padding: EdgeInsets.zero, // odmik ima že zunanji seznam
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: Razmik.s,
          crossAxisSpacing: Razmik.s,
          childAspectRatio: 1.1,
          children: [
            _Stevilka('${ulovi.length}', 'ulovov'),
            _Stevilka('$spuscenih', 'vrnjenih v reko'),
            _Stevilka('$tocke', 'točk'),
            _Stevilka('$vrst / $vsehVrst', 'kartic'),
            _Stevilka('$steviloDovolilnic', 'dovolilnic'),
            _Stevilka(
              najvecji == null
                  ? '–'
                  : '${najvecji.dolzinaCm.toStringAsFixed(0)} cm',
              najvecji == null ? 'največji ulov' : najvecji.vrstaIme,
            ),
          ],
        ),
        const SizedBox(height: Razmik.xl),
        NaslovOdseka('Značke ($odklenjenih / ${znacke.length})'),
        GridView.count(
          padding: EdgeInsets.zero, // odmik ima že zunanji seznam
          crossAxisCount: 4,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: Razmik.s,
          crossAxisSpacing: Razmik.s,
          childAspectRatio: 0.75,
          children: [for (final z in znacke) _ZnackaPloscica(z)],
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
        padding: const EdgeInsets.all(Razmik.s),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FittedBox(child: Text(vrednost, style: besedilo.headlineSmall)),
            const SizedBox(height: Razmik.xs),
            Text(
              oznaka,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: besedilo.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _ZnackaPloscica extends StatelessWidget {
  final Znacka z;
  const _ZnackaPloscica(this.z);

  @override
  Widget build(BuildContext context) {
    final barve = Theme.of(context).colorScheme;
    final rb = context.ribartes;
    return Tooltip(
      message: z.opis,
      triggerMode: TooltipTriggerMode.tap,
      child: Semantics(
        label:
            '${z.ime}, ${z.odklenjena ? 'odklenjena' : 'zaklenjena'}. ${z.opis}',
        child: Column(
          children: [
            CircleAvatar(
              radius: 28,
              // Odklenjena značka je nagrada – zato jantarna "muha".
              backgroundColor: z.odklenjena
                  ? rb.nagradaOzadje
                  : barve.surfaceContainerHighest,
              child: Icon(
                z.odklenjena ? z.ikona : Icons.lock,
                color: z.odklenjena ? rb.nagradaBesedilo : barve.outline,
              ),
            ),
            const SizedBox(height: Razmik.xs),
            Text(
              z.ime,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: z.odklenjena ? barve.onSurface : barve.outline,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
