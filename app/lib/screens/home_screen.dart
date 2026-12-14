import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:material_ui/material_ui.dart';

import '../models/dovolilnica.dart';
import '../models/ulov.dart';
import '../models/vrsta_ribe.dart';
import '../services/auth_service.dart';
import '../services/dovolilnica_service.dart';
import '../services/ulov_service.dart';
import '../tema/tema.dart';
import '../utils/format.dart';
import '../widgets/glava_domov.dart';
import '../widgets/skupno.dart';
import 'app_shell.dart';
import 'dovolilnica_qr_screen.dart';
import 'gostilne_screen.dart';
import 'lestvica_screen.dart';
import 'nov_ulov_screen.dart';
import 'preveri_dovolilnico_screen.dart';

/// Domači zaslon.
///
/// Zgradba (od zgoraj navzdol, po pomembnosti):
///   1. fotografija čez ves vrh zaslona (tudi pod naslovom) – pozdrav,
///      nasvet dneva in jeziček zlate ure, ki odpre stranski predal
///      »Dan ob vodi« (pot sonca, vreme, časovnica dneva, luna)
///   2. »Moj napredek« – točke, ulovi in kartice
///   3. "Danes ob vodi" – veljavne dovolilnice v eni kartici; opozorilo o
///      poteku je kar v vrstici, ne v ločenem bloku
///   4. hitri dostop
class HomeScreen extends StatefulWidget {
  /// Preklop na drug zavihek spodnje vrstice (npr. Revirji).
  final void Function(int zavihek)? onPojdiNa;

  const HomeScreen({super.key, this.onPojdiNa});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _auth = AuthService();
  final _ulovService = UlovService();

  // Toke ustvarimo enkrat (ne ob vsakem izrisu), da zaslon ne utripa.
  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _profilTok = _auth
      .mojProfil();
  late final Stream<List<Dovolilnica>> _dovolilniceTok = DovolilnicaService()
      .mojeDovolilnice();
  late final Stream<List<Ulov>> _uloviTok = _ulovService.mojiUlovi();
  late final Stream<List<VrstaRibe>> _vrsteTok = _ulovService.vrsteRib();

  void _odpri(Widget zaslon) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => zaslon));

  void _zavihek(int z) => widget.onPojdiNa?.call(z);

  final _drsnik = ScrollController();

  /// Za odpiranje stranskega predala s potjo sonca z jezička na fotografiji.
  final _oder = GlobalKey<ScaffoldState>();

  @override
  void dispose() {
    _drsnik.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _oder,
      // Pot sonca in dan ob vodi: izvleče se z levega roba.
      drawer: const PredalSonca(),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: const Text('Nov ulov'),
        onPressed: () => _odpri(const NovUlovScreen()),
      ),
      body: Stack(
        children: [
          StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: _profilTok,
            builder: (context, snapshot) {
              final podatki = snapshot.data?.data();
              final ime = (podatki?['ime'] as String?) ?? '';
              final prvoIme = ime.split(' ').first;
              final tocke = (podatki?['tocke'] as num?)?.toInt() ?? 0;
              // Vlogo "cuvaj" nastavi upravljavec v bazi; ribič si je ne more sam.
              final jeCuvaj = podatki?['vloga'] == 'cuvaj';

              // Fotografija čez ves vrh zaslona (tudi pod naslovom); kartica s
              // točkami sega čez njen spodnji rob.
              final visinaFotografije =
                  MediaQuery.paddingOf(context).top +
                  kToolbarHeight +
                  GlavaFotografija.visinaVsebine;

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
                            ime: prvoIme,
                            onSonce: () => _oder.currentState?.openDrawer(),
                          ),
                        ),
                        // --- Točke, ulovi, kartice ---
                        // Kartica čez vso širino zaslona.
                        Padding(
                          padding: EdgeInsets.only(
                            top:
                                visinaFotografije -
                                GlavaFotografija.prekrivanje,
                          ),
                          child: StreamBuilder<List<Ulov>>(
                            stream: _uloviTok,
                            builder: (context, uloviSnap) =>
                                StreamBuilder<List<VrstaRibe>>(
                                  stream: _vrsteTok,
                                  builder: (context, vrsteSnap) {
                                    final ulovi =
                                        uloviSnap.data ?? const <Ulov>[];
                                    return GlavaDomov(
                                      tocke: tocke,
                                      ulovov: ulovi.length,
                                      kartic: ulovi
                                          .map((u) => u.vrstaId)
                                          .toSet()
                                          .length,
                                      vsehKartic: vrsteSnap.data?.length ?? 0,
                                      onAlbum: () => _zavihek(Zavihek.album),
                                    );
                                  },
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      Razmik.l,
                      Razmik.l,
                      Razmik.l,
                      100,
                    ),
                    sliver: SliverList.list(
                      children: [
                        if (jeCuvaj) ...[
                          _CuvajVrstica(
                            onTap: () =>
                                _odpri(const PreveriDovolilnicoScreen()),
                          ),
                          const SizedBox(height: Razmik.l),
                        ],
                        const SizedBox(height: Razmik.s),

                        // --- Danes ob vodi ---
                        NaslovOdseka(
                          'Dovolilnice',
                          akcija: 'Vse dovolilnice',
                          onAkcija: () => _zavihek(Zavihek.dovolilnice),
                        ),
                        StreamBuilder<List<Dovolilnica>>(
                          stream: _dovolilniceTok,
                          builder: (context, snap) {
                            if (!snap.hasData) {
                              return const SizedBox(height: 72);
                            }
                            final veljavne =
                                snap.data!
                                    .where(
                                      (d) =>
                                          d.stanje ==
                                          StanjeDovolilnice.veljavna,
                                    )
                                    .toList()
                                  ..sort(
                                    (a, b) => a.veljaDo.compareTo(b.veljaDo),
                                  );
                            return _DovolilniceDanes(
                              veljavne: veljavne,
                              onOdpri: (d) =>
                                  _odpri(DovolilnicaQrScreen(id: d.id)),
                              onKupi: () => _zavihek(Zavihek.revirji),
                            );
                          },
                        ),
                        const SizedBox(height: Razmik.xl),

                        // --- Hitri dostop ---
                        const NaslovOdseka('Hitri dostop'),
                        GridView.count(
                          // Brez samodejnega zgornjega odmika statusne
                          // vrstice (sicer pod naslovom nastane luknja).
                          padding: EdgeInsets.zero,
                          crossAxisCount: 2,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          mainAxisSpacing: Razmik.m,
                          crossAxisSpacing: Razmik.m,
                          childAspectRatio: 1.55,
                          children: [
                            _Ploscica(
                              Icons.water_outlined,
                              'Revirji',
                              'Kupi dovolilnico',
                              () => _zavihek(Zavihek.revirji),
                            ),
                            _Ploscica(
                              Icons.photo_album_outlined,
                              'Ribji album',
                              'Kartice in ulovi',
                              () => _zavihek(Zavihek.album),
                            ),
                            _Ploscica(
                              Icons.leaderboard_outlined,
                              'Lestvica',
                              'Največji ulovi tedna',
                              () => _odpri(const LestvicaScreen()),
                            ),
                            _Ploscica(
                              Icons.restaurant_outlined,
                              'Gostilne',
                              'Ti ujameš, mi spečemo',
                              () => _odpri(const GostilneScreen()),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
          // Vrstica z naslovom in profilom plava nad fotografijo.
          _ZgornjaVrstica(
            drsnik: _drsnik,
            onProfil: () => _zavihek(Zavihek.profil),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────────────────────────────────────── sestavni deli

/// Vrstica "RIBARTes" s profilom nad fotografijo. Na vrhu je prosojna (vidi se
/// fotografija), ko pozdrav zdrsne podnjo, pa se obarva temnozeleno.
class _ZgornjaVrstica extends StatefulWidget {
  final ScrollController drsnik;
  final VoidCallback onProfil;
  const _ZgornjaVrstica({required this.drsnik, required this.onProfil});

  @override
  State<_ZgornjaVrstica> createState() => _ZgornjaVrsticaState();
}

class _ZgornjaVrsticaState extends State<_ZgornjaVrstica> {
  /// Prekrivnost ozadja 0–1. Vrstico zgradimo znova samo, ko se spremeni,
  /// ne ob vsakem premiku drsnika (večino časa je 0 ali 1).
  double _t = 0;

  @override
  void initState() {
    super.initState();
    widget.drsnik.addListener(_obDrsenju);
  }

  @override
  void dispose() {
    widget.drsnik.removeListener(_obDrsenju);
    super.dispose();
  }

  void _obDrsenju() {
    final odmik = widget.drsnik.hasClients ? widget.drsnik.offset : 0.0;
    // Barva se pojavi v zadnjih 40 px, preden fotografija izgine.
    const prehod = 40.0;
    const zacetek = GlavaFotografija.visinaVsebine - prehod;
    final t = ((odmik - zacetek) / prehod).clamp(0.0, 1.0);
    if (t != _t) setState(() => _t = t);
  }

  @override
  Widget build(BuildContext context) {
    final naslov = Theme.of(context).appBarTheme.titleTextStyle;
    final visina = MediaQuery.paddingOf(context).top + kToolbarHeight;
    final t = _t;

    return Positioned(
      left: 0,
      right: 0,
      top: 0,
      height: visina,
      child: AppBar(
        primary: true,
        // Brez samodejnega gumba za predal (odpre ga jeziček).
        automaticallyImplyLeading: false,
        backgroundColor: Paleta.tolmun.withValues(alpha: t),
        foregroundColor: Paleta.naBarvi,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            bottom: Radius.circular(Zaobljenost.glava),
          ),
        ),
        title: const Text('RIBARTes'),
        titleTextStyle: naslov?.copyWith(color: Paleta.naBarvi),
        actions: [
          IconButton(
            tooltip: 'Profil',
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: widget.onProfil,
          ),
        ],
      ),
    );
  }
}

/// Veljavne dovolilnice kot vrstice v eni kartici. Zelena je le majhna
/// ikona, opozorilo o poteku je jantarno besedilo v sami vrstici.
class _DovolilniceDanes extends StatelessWidget {
  final List<Dovolilnica> veljavne;
  final ValueChanged<Dovolilnica> onOdpri;
  final VoidCallback onKupi;

  const _DovolilniceDanes({
    required this.veljavne,
    required this.onOdpri,
    required this.onKupi,
  });

  @override
  Widget build(BuildContext context) {
    final rb = context.ribartes;
    final besedilo = Theme.of(context).textTheme;

    if (veljavne.isEmpty) {
      return Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(Razmik.l),
          child: Row(
            children: [
              IkonaVKrogu(Icons.qr_code_2, barva: rb.nevtralno),
              const SizedBox(width: Razmik.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Danes nimaš veljavne dovolilnice',
                      style: besedilo.titleMedium,
                    ),
                    Text(
                      'Izberi revir in jo kupi v nekaj korakih.',
                      style: besedilo.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Razmik.s),
              FilledButton.tonal(onPressed: onKupi, child: const Text('Kupi')),
            ],
          ),
        ),
      );
    }

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < veljavne.length; i++) ...[
            if (i > 0) Divider(height: 1, indent: 72, color: rb.rob),
            _VrsticaDovolilnice(veljavne[i], onTap: () => onOdpri(veljavne[i])),
          ],
        ],
      ),
    );
  }
}

class _VrsticaDovolilnice extends StatelessWidget {
  final Dovolilnica d;
  final VoidCallback onTap;
  const _VrsticaDovolilnice(this.d, {required this.onTap});

  @override
  Widget build(BuildContext context) {
    final rb = context.ribartes;
    final besedilo = Theme.of(context).textTheme;
    final ostane = d.veljaDo.difference(DateTime.now());
    final kmalu = ostane.inHours < 24;
    final cez = ostane.inHours >= 1
        ? 'poteče čez ${ostane.inHours} h'
        : 'poteče čez ${ostane.inMinutes.clamp(1, 59)} min';

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Razmik.l,
          vertical: Razmik.m,
        ),
        child: Row(
          children: [
            IkonaVKrogu(Icons.qr_code_2, barva: rb.uspeh),
            const SizedBox(width: Razmik.m),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(d.revirIme, style: besedilo.titleMedium),
                  Text.rich(
                    TextSpan(
                      style: besedilo.bodySmall,
                      children: [
                        TextSpan(text: '${d.vrsta.naziv} · '),
                        TextSpan(
                          text: kmalu ? cez : 'do ${formatDatum(d.veljaDo)}',
                          style: kmalu
                              ? TextStyle(
                                  color: rb.opozorilo,
                                  fontWeight: FontWeight.w700,
                                )
                              : null,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Text(
              'QR',
              style: besedilo.labelMedium?.copyWith(
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            Icon(
              Icons.chevron_right,
              color: Theme.of(context).colorScheme.primary,
            ),
          ],
        ),
      ),
    );
  }
}

class _CuvajVrstica extends StatelessWidget {
  final VoidCallback onTap;
  const _CuvajVrstica({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final barve = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: Razmik.l,
          vertical: Razmik.xs,
        ),
        leading: IkonaVKrogu(Icons.qr_code_scanner, barva: barve.primary),
        title: const Text('Preveri dovolilnico'),
        subtitle: const Text('Vloga: ribiški čuvaj'),
        trailing: Icon(Icons.chevron_right, color: barve.primary),
        onTap: onTap,
      ),
    );
  }
}

class _Ploscica extends StatelessWidget {
  final IconData ikona;
  final String naslov;
  final String podnaslov;
  final VoidCallback onTap;
  const _Ploscica(this.ikona, this.naslov, this.podnaslov, this.onTap);

  @override
  Widget build(BuildContext context) {
    final barve = Theme.of(context).colorScheme;
    final besedilo = Theme.of(context).textTheme;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(Razmik.l),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IkonaVKrogu(ikona, barva: barve.primary),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(naslov, style: besedilo.titleMedium),
                  Text(
                    podnaslov,
                    style: besedilo.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
