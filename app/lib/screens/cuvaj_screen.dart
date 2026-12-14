import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import '../services/auth_service.dart';
import '../tema/tema.dart';
import '../widgets/glava_domov.dart';
import 'home_screen.dart';
import 'preveri_dovolilnico_screen.dart';

/// Aplikacija za ribiškega čuvaja (US-11). Čuvaj vidi samo preverjanje
/// dovolilnic: brez spodnje vrstice, nakupa, ulovov in točk. Ostanejo le
/// osnove – fotografija s pozdravom, predal »Dan ob vodi« in odjava.
class CuvajScreen extends StatefulWidget {
  const CuvajScreen({super.key});

  @override
  State<CuvajScreen> createState() => _CuvajScreenState();
}

class _CuvajScreenState extends State<CuvajScreen> {
  final _auth = AuthService();
  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _profilTok = _auth
      .mojProfil();

  final _drsnik = ScrollController();
  final _oder = GlobalKey<ScaffoldState>();

  @override
  void dispose() {
    _drsnik.dispose();
    super.dispose();
  }

  void _preveri() => Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => const PreveriDovolilnicoScreen()));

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

  @override
  Widget build(BuildContext context) {
    final besedilo = Theme.of(context).textTheme;
    final visinaFotografije =
        MediaQuery.paddingOf(context).top +
        kToolbarHeight +
        GlavaFotografija.visinaVsebine;

    return Scaffold(
      key: _oder,
      drawer: const PredalSonca(),
      body: Stack(
        children: [
          StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: _profilTok,
            builder: (context, snapshot) {
              final ime = (snapshot.data?.data()?['ime'] as String?) ?? '';
              final email = _auth.trenutniUporabnik?.email ?? '';

              return CustomScrollView(
                controller: _drsnik,
                slivers: [
                  SliverToBoxAdapter(
                    child: Stack(
                      children: [
                        SizedBox(
                          height: visinaFotografije,
                          width: double.infinity,
                          child: GlavaFotografija(
                            ime: ime.split(' ').first,
                            onSonce: () => _oder.currentState?.openDrawer(),
                          ),
                        ),
                        // Glavno opravilo sega čez spodnji rob fotografije,
                        // tako kot kartica z napredkom pri ribiču.
                        Padding(
                          padding: EdgeInsets.fromLTRB(
                            Razmik.l,
                            visinaFotografije - GlavaFotografija.prekrivanje,
                            Razmik.l,
                            0,
                          ),
                          child: _KarticaPreverjanja(onPreveri: _preveri),
                        ),
                      ],
                    ),
                  ),
                  SliverPadding(
                    padding: Odmik.zaslonDoRoba(context)
                        .copyWith(top: Razmik.xl),
                    sliver: SliverList.list(
                      children: [
                        Card(
                          margin: EdgeInsets.zero,
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: Razmik.l,
                              vertical: Razmik.xs,
                            ),
                            leading: const Icon(Icons.badge_outlined),
                            title: Text(ime.isEmpty ? 'Ribiški čuvaj' : ime),
                            subtitle: Text(
                              email.isEmpty
                                  ? 'Ribiški čuvaj'
                                  : 'Ribiški čuvaj · $email',
                            ),
                          ),
                        ),
                        const SizedBox(height: Razmik.l),
                        OutlinedButton.icon(
                          icon: const Icon(Icons.logout),
                          label: const Text('Odjava'),
                          onPressed: _odjava,
                        ),
                        const SizedBox(height: Razmik.xl),
                        Text(
                          'Ob izbiri revirja se njegove dovolilnice shranijo '
                          'na telefon, zato jih lahko preveriš tudi brez '
                          'signala.',
                          style: besedilo.bodySmall,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
          ZgornjaVrsticaDomov(drsnik: _drsnik),
        ],
      ),
    );
  }
}

/// Velika kartica z edinim opravilom čuvaja.
class _KarticaPreverjanja extends StatelessWidget {
  final VoidCallback onPreveri;
  const _KarticaPreverjanja({required this.onPreveri});

  @override
  Widget build(BuildContext context) {
    final besedilo = Theme.of(context).textTheme;
    final barve = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(Razmik.l),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.qr_code_scanner, size: 32, color: barve.primary),
                const SizedBox(width: Razmik.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Preveri dovolilnico', style: besedilo.titleLarge),
                      Text(
                        'Skeniraj QR kodo na ribičevem telefonu.',
                        style: besedilo.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: Razmik.l),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
              icon: const Icon(Icons.qr_code_scanner),
              label: const Text('Skeniraj'),
              onPressed: onPreveri,
            ),
          ],
        ),
      ),
    );
  }
}
