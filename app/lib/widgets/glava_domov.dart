import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/dovolilnica.dart';
import '../models/sonce.dart';
import '../tema/tema.dart';
import '../utils/format.dart';
import 'dan_ob_vodi.dart';
import 'skupno.dart';

/// Fotografija ribiča na reki na vrhu domačega zaslona: sega čez ves vrh,
/// tudi pod statusno vrstico in vrstico z naslovom; spodnji rob prekrije
/// kartica s točkami. Na njej so pozdrav, nasvet dneva in jeziček s potjo
/// sonca; ponoči je potemnjena v nočno nebo, desno je luna.
class GlavaFotografija extends StatefulWidget {
  final String ime;

  /// Samo za teste in predogled: prikaz ob izbranem času namesto zdajšnjega.
  final DateTime? cas;

  /// Dotik ali poteg jezička s potjo sonca na levem robu (odpre predal).
  final VoidCallback? onSonce;

  /// Ali je na fotografiji jeziček zlate ure (čuvaj ga nima).
  final bool jezicek;

  const GlavaFotografija({
    super.key,
    required this.ime,
    this.onSonce,
    this.jezicek = true,
    this.cas,
  });

  /// Višina pod statusno vrstico in vrstico z naslovom (vključno s pasom,
  /// ki ga prekrije kartica).
  static const visinaVsebine = 176.0 + prekrivanje;

  /// Koliko spodnjega dela fotografije prekrije kartica pod njo.
  static const prekrivanje = 28.0;

  /// Fotografijo dekodira vnaprej (med uvodnim zaslonom), da se domači
  /// zaslon prikaže takoj cel, brez praznega vrha in poznejšega "preblisk".
  static Future<void> predpomni(BuildContext context) =>
      precacheImage(const AssetImage(_fotografija), context);

  @override
  State<GlavaFotografija> createState() => _GlavaFotografijaState();
}

class _GlavaFotografijaState extends State<GlavaFotografija>
    with _MinutniCas<GlavaFotografija> {
  @override
  DateTime? get izbranCas => widget.cas;

  String get _nasvet {
    final danVLetu = zdaj.difference(DateTime(zdaj.year)).inDays;
    return _nasveti[danVLetu % _nasveti.length];
  }

  @override
  Widget build(BuildContext context) {
    final stanje = _StanjeDneva.zdaj(zdaj);
    return _Fotografija(
      noc: stanje.noc,
      pozdrav:
          '${stanje.pozdrav}, ${widget.ime.isEmpty ? 'ribič' : widget.ime}',
      nasvet: _nasvet,
      jezicek: widget.jezicek
          ? _JezicekSonca(
              doZlateUre: stanje.doZlateUre,
              zlataUra: stanje.zlataUra,
              noc: stanje.noc,
              onOdpri: widget.onSonce,
            )
          : null,
    );
  }
}

/// Kartica pod fotografijo domačega zaslona.
///
/// Zgradba (od zgoraj navzdol), pod naslovom "Moj napredek":
///   1. točke z ribo na vrvici, ki plava proti trnku (napredek do popusta),
///   2. število ulovov in zbranih kartic.
///
/// Pot sonca je v stranskem predalu ([PredalSonca]); odpre ga jeziček na
/// levem robu fotografije ali poteg od levega roba zaslona.
class GlavaDomov extends StatelessWidget {
  final int tocke;
  final int ulovov;
  final int kartic;
  final int vsehKartic;
  final VoidCallback? onAlbum;

  const GlavaDomov({
    super.key,
    required this.tocke,
    required this.ulovov,
    required this.kartic,
    required this.vsehKartic,
    this.onAlbum,
  });

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return ClipRRect(
      // Zaobljena sta le zgornja kota (nad fotografijo), spodnji rob je raven.
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(Zaobljenost.glava),
      ),
      // Podlaga enaka kot ozadje zaslona pod njo (zelenkast "prod"); na njej
      // je povzetek v beli kartici s tankim robom, kot ploščice v seznamu.
      child: ColoredBox(
        color: tema.scaffoldBackgroundColor,
        child: Padding(
          // Vodoravni odmik enak kot pri seznamu pod njo.
          padding: const EdgeInsets.fromLTRB(Razmik.l, Razmik.xl, Razmik.l, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Naslov odseka v enakem slogu kot "Danes ob vodi" spodaj.
              const NaslovOdseka('Moj napredek'),
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    Razmik.l,
                    Razmik.l,
                    Razmik.l,
                    Razmik.s,
                  ),
                  child: _Povzetek(
                    tocke: tocke,
                    ulovov: ulovov,
                    kartic: kartic,
                    vsehKartic: vsehKartic,
                    onAlbum: onAlbum,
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

/// Stranski predal z dnevom ob vodi: pot sonca (lok z zlatima urama),
/// vreme, časovnica dneva, dolžina dneva in luna.
///
/// Na domačem zaslonu je `drawer`: odpre se z jezičkom na fotografiji ali
/// s potegom od levega roba, zapre s potegom v levo ali dotikom ob strani.
class PredalSonca extends StatelessWidget {
  /// Samo za teste in predogled: prikaz ob izbranem času namesto zdajšnjega.
  final DateTime? cas;

  /// Samo za teste: brez klica vremenskega API-ja.
  final bool vreme;

  const PredalSonca({super.key, this.cas, this.vreme = true});

  /// Pas ob desnem robu, kjer je ročaj (vsebina se mu umakne).
  static const _pasRocaja = Razmik.xl;
  @override
  Widget build(BuildContext context) {
    final sirina = MediaQuery.sizeOf(context).width;
    return Drawer(
      width: math.min(sirina * 0.94, 420),
      // Zelenkasta podlaga z belimi karticami, kot na domačem zaslonu.
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      clipBehavior: Clip.antiAlias,
      // Desna kota zaobljena enako kot kartica na domačem zaslonu.
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(
          right: Radius.circular(Zaobljenost.glava),
        ),
      ),
      // Mehka senca ob robu (sledi obliki), da predal lebdi nad zaslonom.
      elevation: 16,
      shadowColor: Paleta.tolmun,
      // Zgornji odmik za statusno vrstico doda vsebina sama (seznam).
      child: SafeArea(
        top: false,
        child: Stack(
          children: [
            // Vsebina pusti pas za ročaj, da ta ni stisnjen ob kartice.
            Padding(
              padding: const EdgeInsets.only(right: _pasRocaja),
              child: DanObVodi(
                cas: cas,
                vreme: vreme,
                lok: (zdaj) {
                  final stanje = _StanjeDneva.zdaj(zdaj);
                  final s = stanje.prikazani;
                  return s == null
                      ? const SizedBox.shrink()
                      : _PotSonca(stanje: stanje, sonce: s);
                },
              ),
            ),
            // Ročaj ob desnem robu: nakazuje, da se predal odrine nazaj
            // (poteg v levo); dotik ga zapre.
            Positioned(
              top: 0,
              bottom: 0,
              right: Razmik.s,
              child: Center(child: _Rocaj()),
            ),
          ],
        ),
      ),
    );
  }
}

/// Navpičen ročaj ob robu predala.
class _Rocaj extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Zapri dan ob vodi',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => Scaffold.maybeOf(context)?.closeDrawer(),
        // Večja površina za dotik kot sam ročaj.
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Razmik.xs,
            vertical: Razmik.l,
          ),
          child: Container(
            width: 5,
            height: 64,
            decoration: BoxDecoration(
              color: context.ribartes.nevtralno.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(100),
            ),
          ),
        ),
      ),
    );
  }
}

/// Fotografija v glavi (ribič na Soči).
const _fotografija = 'assets/domov/ribic.jpg';

const _nasveti = [
  'Ob oblačnem vremenu ribe prijemajo bolje.',
  'Najboljši ribolov je ob zori in mraku.',
  'Spuščena riba je jutri večja riba.',
  'Senca ribiča na vodi prestraši postrv.',
  'Po nevihti je voda kalna, poskusi z večjo vabo.',
  'Tiho ob vodi: ribe čutijo tresljaje korakov.',
];

/// Trenutni čas, ki se osveži vsako minuto (pozdrav, dan/noč, lega sonca,
/// odštevanje do zlate ure).
mixin _MinutniCas<T extends StatefulWidget> on State<T> {
  Timer? _minuta;
  late DateTime zdaj = izbranCas ?? DateTime.now();

  /// Za teste: stalen čas namesto zdajšnjega.
  DateTime? get izbranCas;

  @override
  void initState() {
    super.initState();
    _minuta = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() => zdaj = izbranCas ?? DateTime.now());
    });
  }

  @override
  void dispose() {
    _minuta?.cancel();
    super.dispose();
  }
}

// ───────────────────────────────────────────────────────── stanje dneva

/// Kje v dnevu smo glede na sonce – iz tega izhajajo pozdrav, zatemnitev
/// fotografije in odštevanje do zlate ure.
class _StanjeDneva {
  final DateTime zdaj;
  final SoncniCas? danes;
  final SoncniCas? jutri;

  _StanjeDneva(this.zdaj, this.danes, this.jutri);

  /// Stanje za trenutek [t] (sonce za Ljubljano danes in jutri).
  factory _StanjeDneva.zdaj(DateTime t) => _StanjeDneva(
    t,
    SoncniCas.zaDan(t),
    SoncniCas.zaDan(DateTime(t.year, t.month, t.day + 1)),
  );

  bool get noc {
    final d = danes;
    return d == null || zdaj.isBefore(d.vzhod) || !zdaj.isBefore(d.zahod);
  }

  bool get poZahodu => danes != null && !zdaj.isBefore(danes!.zahod);

  bool get jutranjaZlata => !noc && zdaj.isBefore(danes!.konecJutranjeZlateUre);

  bool get vecernaZlata =>
      !noc && !zdaj.isBefore(danes!.zacetekVecerneZlateUre);

  bool get zlataUra => jutranjaZlata || vecernaZlata;

  /// Koliko dneva je že minilo (0 = vzhod, 1 = zahod); null ponoči.
  double? get delezDneva {
    final d = danes;
    if (d == null || noc) return null;
    return (zdaj.difference(d.vzhod).inSeconds /
            d.zahod.difference(d.vzhod).inSeconds)
        .clamp(0.0, 1.0);
  }

  /// Ena zlata ura kot delež dneva (pozimi ~1/9, poleti ~1/16).
  double get delezZlateUre {
    final d = prikazani ?? danes;
    if (d == null) return 1 / 9;
    return (3600 / d.zahod.difference(d.vzhod).inSeconds).clamp(0.02, 0.45);
  }

  /// Sončni časi, ki jih kažemo (po zahodu jutrišnji).
  SoncniCas? get prikazani => poZahodu ? jutri : danes;

  String get pozdrav {
    if (zlataUra) return 'Zlata ura';
    final ura = zdaj.hour;
    if (ura >= 5 && ura < 11) return 'Dobro jutro';
    if (ura >= 11 && ura < 18) return 'Dober dan';
    if (ura >= 18 && ura < 22) return 'Dober večer';
    return 'Lahko noč';
  }

  /// Srednje polje pod fotografijo: (oznaka, vrednost).
  (String, String) get doZlateUre {
    final d = danes;
    if (d == null) return ('zlata ura', '–');
    // Pred vzhodom in po zahodu: odštevanje do jutranje zlate ure (ob vzhodu).
    if (zdaj.isBefore(d.vzhod)) return ('do zlate ure', _trajanje(d.vzhod));
    if (jutranjaZlata) {
      return ('zlata ura še', _trajanje(d.konecJutranjeZlateUre));
    }
    if (zdaj.isBefore(d.zacetekVecerneZlateUre)) {
      return ('do zlate ure', _trajanje(d.zacetekVecerneZlateUre));
    }
    if (vecernaZlata) return ('zlata ura še', _trajanje(d.zahod));
    final j = jutri;
    return ('do zlate ure', j == null ? '–' : _trajanje(j.vzhod));
  }

  /// Čas do [konec]: "1 h 56 min" ali "36 min".
  String _trajanje(DateTime konec) {
    final min = konec.difference(zdaj).inMinutes;
    final h = min ~/ 60;
    return h > 0 ? '$h h ${min % 60} min' : '$min min';
  }
}

/// Senca pod belim besedilom na fotografiji, da je berljivo na svetlem produ.
const _senca = [
  Shadow(color: Color(0x99000000), blurRadius: 6, offset: Offset(0, 1)),
];

// ───────────────────────────────────────────────────────── fotografija

class _Fotografija extends StatelessWidget {
  final bool noc;
  final String pozdrav;
  final String nasvet;
  final Widget? jezicek;

  const _Fotografija({
    required this.noc,
    required this.pozdrav,
    required this.nasvet,
    this.jezicek,
  });

  @override
  Widget build(BuildContext context) {
    final besedilo = Theme.of(context).textTheme;
    // Vsebina se začne pod statusno vrstico in vrstico z naslovom.
    final podVrstico = MediaQuery.paddingOf(context).top + kToolbarHeight;

    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Ribič je desno od sredine; spodnji del slike (voda) ostane viden.
          ExcludeSemantics(
            child: Image.asset(
              _fotografija,
              fit: BoxFit.cover,
              alignment: const Alignment(0, 0.4),
            ),
          ),
          // Zatemnitev: podnevi zgoraj za berljiv naslov in pozdrav,
          // ponoči nočno nebo.
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: noc
                    ? [
                        Paleta.nocNeboZgoraj.withValues(alpha: 0.88),
                        Paleta.nocNeboSpodaj.withValues(alpha: 0.62),
                      ]
                    : [
                        Paleta.tolmun.withValues(alpha: 0.75),
                        Paleta.tolmun.withValues(alpha: 0.4),
                        Paleta.tolmun.withValues(alpha: 0),
                        Paleta.tolmun.withValues(alpha: 0.3),
                      ],
                stops: noc ? null : const [0, 0.35, 0.65, 1],
              ),
            ),
          ),

          // Pozdrav in nasvet zgoraj; pod njima, na sredini med nasvetom in
          // robom kartice, jeziček s potjo sonca, prislonjen ob levi rob (levi
          // rob obrobe je odrezan, da je videti, kot da gleda izza roba).
          // Ponoči je desno luna.
          Positioned(
            left: 0,
            right: 0,
            top: podVrstico + Razmik.xs,
            bottom: GlavaFotografija.prekrivanje,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.only(
                    left: Razmik.xl,
                    right: noc ? 76 : Razmik.xl,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          pozdrav,
                          maxLines: 1,
                          style: besedilo.headlineMedium?.copyWith(
                            color: Paleta.naBarvi,
                            fontWeight: FontWeight.w800,
                            shadows: _senca,
                          ),
                        ),
                      ),
                      const SizedBox(height: Razmik.xs),
                      Text(
                        nasvet,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: besedilo.bodyMedium?.copyWith(
                          color: Paleta.naBarvi,
                          shadows: _senca,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Transform.translate(
                      offset: const Offset(-2, 0),
                      child: jezicek,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (noc)
            Positioned(
              right: Razmik.l,
              top: podVrstico,
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Paleta.naBarvi.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.nightlight_round,
                  color: Paleta.luna,
                  size: 26,
                  semanticLabel: 'Noč',
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Jeziček ob levem robu fotografije: skrita pot sonca. "Steklen" slog
/// (prosojni tolmun, bela obroba); kaže sonce in čas do
/// zlate ure, puščica v desno nakazuje, da se predal izvleče.
/// Odpre se z dotikom ali s potegom v desno.
class _JezicekSonca extends StatelessWidget {
  final (String, String) doZlateUre;
  final bool zlataUra;
  final bool noc;
  final VoidCallback? onOdpri;

  const _JezicekSonca({
    required this.doZlateUre,
    required this.zlataUra,
    required this.noc,
    required this.onOdpri,
  });

  @override
  Widget build(BuildContext context) {
    final besedilo = Theme.of(context).textTheme;
    // Med zlato uro: "še 36 min" nad "zlata ura" (namesto "zlata ura še").
    final (oznaka, vrednost) = zlataUra
        ? ('zlata ura', 'še ${doZlateUre.$2}')
        : doZlateUre;
    const oblika = BorderRadius.horizontal(right: Radius.circular(100));

    return Semantics(
      button: true,
      label: 'Pot sonca: $oznaka $vrednost. Odpri podrobnosti dneva.',
      excludeSemantics: true,
      child: GestureDetector(
        // Poteg v desno (iz roba proti sredini) izvleče predal.
        onHorizontalDragEnd: (d) {
          if ((d.primaryVelocity ?? 0) > 150) onOdpri?.call();
        },
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onOdpri,
            borderRadius: oblika,
            child: Ink(
              padding: const EdgeInsets.fromLTRB(
                Razmik.xl,
                Razmik.xs + 2,
                Razmik.xs,
                Razmik.xs + 2,
              ),
              decoration: BoxDecoration(
                // Med zlato uro jantarno obarvan, sicer prosojno temnozelen.
                color: zlataUra
                    ? Paleta.muhaTemna.withValues(alpha: 0.6)
                    : Paleta.tolmun.withValues(alpha: 0.45),
                borderRadius: oblika,
                border: Border.all(
                  color: zlataUra
                      ? Paleta.muha.withValues(alpha: 0.8)
                      : Paleta.naBarvi.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Sonce (ponoči zarja) v jantarnem krogu
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: Paleta.muha.withValues(alpha: 0.25),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      noc ? Icons.wb_twilight : Icons.wb_sunny_rounded,
                      size: 18,
                      color: Paleta.muha,
                    ),
                  ),
                  const SizedBox(width: Razmik.s),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        vrednost,
                        style: besedilo.labelLarge?.copyWith(
                          color: Paleta.naBarvi,
                          fontWeight: FontWeight.w800,
                          height: 1.2,
                        ),
                      ),
                      Text(
                        oznaka,
                        style: besedilo.labelSmall?.copyWith(
                          color: Paleta.naBarviBled,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: Razmik.xs),
                  const Icon(
                    Icons.chevron_right,
                    size: 20,
                    color: Paleta.naBarviBled,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ───────────────────────────────────────────────────────── sonce

/// Pot sonca: polkrog nad obzorjem od vzhoda (levo) do zahoda (desno).
///
/// Jantarna konca loka sta zlati uri (prva ura po vzhodu in zadnja pred
/// zahodom), njuna dolžina je izračunana iz dejanske dolžine dneva. Podnevi je
/// na loku sonce na trenutni legi, ponoči je lok pikčast. Ob obročkih na loku
/// sta uri konca jutranje in začetka večerne zlate ure, v loku odštevanje,
/// pod obzorjem pa vzhod in zahod – vsak pod svojim koncem loka.
class _PotSonca extends StatelessWidget {
  final _StanjeDneva stanje;
  final SoncniCas sonce; // prikazani časi (po zahodu jutrišnji)

  const _PotSonca({required this.stanje, required this.sonce});

  static const _vrh = Razmik.l; // prostor nad lokom za sij sonca
  static const _podObzorjem = 52.0; // časi pod obzorjem

  @override
  Widget build(BuildContext context) {
    final besedilo = Theme.of(context).textTheme;
    final glavna = Theme.of(context).colorScheme.primary;
    final rb = context.ribartes;
    final (oznaka, vrednost) = stanje.doZlateUre;

    // Brez lastnega ozadja – lok je neposredno na beli kartici.
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Razmik.s),
      child: LayoutBuilder(
        builder: (context, omejitve) {
          final sirina = omejitve.maxWidth;
          // Ob koncih loka mora biti prostor za napis časa pod njima.
          final polmer = math.min((sirina - 80) / 2, 96.0);
          final obzorje = _vrh + polmer;
          final sredisce = Offset(sirina / 2, obzorje);
          Offset naLoku(double delez) {
            final kot = math.pi + math.pi * delez;
            return sredisce +
                Offset(polmer * math.cos(kot), polmer * math.sin(kot));
          }

          final zlatoBesedilo = besedilo.labelMedium?.copyWith(
            color: rb.nagradaBesedilo,
            fontWeight: FontWeight.w700,
          );

          // Čas pod koncem loka na obzorju (vzhod, zahod).
          Widget cas(double x, String ura, String opis) {
            return Positioned(
              left: x - 40,
              width: 80,
              top: obzorje + Razmik.s,
              child: Column(
                children: [
                  Text(
                    ura,
                    style: besedilo.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    opis,
                    style: besedilo.bodySmall?.copyWith(color: rb.nevtralno),
                  ),
                ],
              ),
            );
          }

          return Semantics(
            label:
                'Vzhod ${formatUra(sonce.vzhod)}, zahod ${formatUra(sonce.zahod)}, '
                'Zlata ura do '
                '${formatUra(sonce.konecJutranjeZlateUre)} in od '
                '${formatUra(sonce.zacetekVecerneZlateUre)}. $oznaka: $vrednost',
            excludeSemantics: true,
            child: SizedBox(
              height: obzorje + _podObzorjem + Razmik.s,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _LokSonca(
                        sredisce: sredisce,
                        polmer: polmer,
                        zlataUra: stanje.delezZlateUre,
                        delezDneva: stanje.delezDneva,
                        glavna: glavna,
                        zlato: rb.nagrada,
                      ),
                    ),
                  ),

                  // Stanje zlate ure v loku: odštevanje, pod njim legenda.
                  Positioned(
                    left: sredisce.dx - polmer * 0.75,
                    width: polmer * 1.5,
                    top: obzorje - polmer * 0.58,
                    child: Column(
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            vrednost,
                            maxLines: 1,
                            style: besedilo.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: glavna,
                            ),
                          ),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: rb.nagrada,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: Razmik.xs + 2),
                            Flexible(
                              child: Text(
                                oznaka,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: besedilo.bodySmall?.copyWith(
                                  color: rb.nevtralno,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Meji zlatih ur kot uri ob obročkih na loku (zunaj loka):
                  // konec jutranje levo, začetek večerne desno.
                  _uraNaLoku(
                    sirina: sirina,
                    tocka: naLoku(stanje.delezZlateUre),
                    levo: true,
                    besedilo: formatUra(sonce.konecJutranjeZlateUre),
                    slog: zlatoBesedilo,
                  ),
                  _uraNaLoku(
                    sirina: sirina,
                    tocka: naLoku(1 - stanje.delezZlateUre),
                    levo: false,
                    besedilo: formatUra(sonce.zacetekVecerneZlateUre),
                    slog: zlatoBesedilo,
                  ),

                  cas(sredisce.dx - polmer, formatUra(sonce.vzhod), 'vzhod'),
                  cas(sredisce.dx + polmer, formatUra(sonce.zahod), 'zahod'),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Ura tik zunaj loka, levo ali desno od [tocka] (obroček na loku).
Widget _uraNaLoku({
  required double sirina,
  required Offset tocka,
  required bool levo,
  required String besedilo,
  required TextStyle? slog,
}) {
  const odmik = Razmik.s;
  return Positioned(
    left: levo ? null : tocka.dx + odmik,
    right: levo ? sirina - tocka.dx + odmik : null,
    top: tocka.dy - 9,
    child: Text(besedilo, style: slog),
  );
}

/// Lok sonca nad obzorjem z jantarnima zlatima urama in soncem.
class _LokSonca extends CustomPainter {
  final Offset sredisce;
  final double polmer;
  final double zlataUra; // delež dneva, ki ga zavzame ena zlata ura
  final double? delezDneva; // null = noč (sonca ni)
  final Color glavna;
  final Color zlato;

  _LokSonca({
    required this.sredisce,
    required this.polmer,
    required this.zlataUra,
    required this.delezDneva,
    required this.glavna,
    required this.zlato,
  });

  /// Točka na loku: 0 = vzhod (levo), 0,5 = poldne, 1 = zahod (desno).
  Offset _tocka(double delez) {
    final kot = math.pi + math.pi * delez;
    return sredisce + Offset(polmer * math.cos(kot), polmer * math.sin(kot));
  }

  @override
  void paint(Canvas c, Size s) {
    final z = zlataUra;
    final krog = Rect.fromCircle(center: sredisce, radius: polmer);
    final noc = delezDneva == null;

    // Obzorje
    c.drawLine(
      Offset(Razmik.s, sredisce.dy),
      Offset(s.width - Razmik.s, sredisce.dy),
      Paint()
        ..color = glavna.withValues(alpha: 0.2)
        ..strokeWidth = 1,
    );

    // Dan med zlatima urama: podnevi polna črta, ponoči pikčasta.
    if (noc) {
      final pika = Paint()..color = glavna.withValues(alpha: 0.45);
      final tock = (40 * (1 - 2 * z)).round();
      for (var i = 1; i < tock; i++) {
        c.drawCircle(_tocka(z + (1 - 2 * z) * i / tock), 1.5, pika);
      }
    } else {
      c.drawArc(
        krog,
        math.pi + math.pi * z,
        math.pi * (1 - 2 * z),
        false,
        Paint()
          ..color = glavna.withValues(alpha: 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }

    // Zlati uri – jantarna konca istega loka
    final zlatoCrta = Paint()
      ..color = zlato
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    c.drawArc(krog, math.pi, math.pi * z, false, zlatoCrta);
    c.drawArc(krog, 2 * math.pi - math.pi * z, math.pi * z, false, zlatoCrta);

    // Krajišči (vzhod, zahod) na obzorju in meji zlatih ur
    for (final d in [0.0, 1.0]) {
      c.drawCircle(_tocka(d), 4, Paint()..color = zlato);
    }
    for (final d in [z, 1 - z]) {
      final t = _tocka(d);
      c.drawCircle(t, 5.5, Paint()..color = Paleta.naBarvi);
      c.drawCircle(
        t,
        5.5,
        Paint()
          ..color = zlato
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }

    // Sonce na trenutni legi (samo podnevi)
    final d = delezDneva;
    if (d != null) {
      final lega = _tocka(d);
      c.drawCircle(
        lega,
        14,
        Paint()
          ..color = zlato.withValues(alpha: 0.35)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
      c.drawCircle(lega, 8, Paint()..color = zlato);
      c.drawCircle(
        lega,
        8,
        Paint()
          ..color = Paleta.naBarvi
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(_LokSonca o) =>
      o.sredisce != sredisce ||
      o.polmer != polmer ||
      o.zlataUra != zlataUra ||
      o.delezDneva != delezDneva ||
      o.glavna != glavna ||
      o.zlato != zlato;
}

// ───────────────────────────────────────────────────────── povzetek

class _Povzetek extends StatelessWidget {
  final int tocke;
  final int ulovov;
  final int kartic;
  final int vsehKartic;
  final VoidCallback? onAlbum;

  const _Povzetek({
    required this.tocke,
    required this.ulovov,
    required this.kartic,
    required this.vsehKartic,
    required this.onAlbum,
  });

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final besedilo = tema.textTheme;
    final barve = tema.colorScheme;
    final rb = context.ribartes;
    final doPopusta = Popust.tockNaEvro - tocke;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // --- Točke ---
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              '$tocke',
              style: besedilo.displaySmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(width: Razmik.s),
            Text(
              _sklanjaj(tocke, 'točka', 'točki', 'točke', 'točk'),
              style: besedilo.titleMedium?.copyWith(color: barve.primary),
            ),
            const SizedBox(width: Razmik.s),
            Expanded(
              child: Text(
                doPopusta > 0
                    ? 'še $doPopusta do popusta 1 €'
                    : 'popust na voljo',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
                style: besedilo.labelLarge?.copyWith(color: barve.primary),
              ),
            ),
          ],
        ),
        const SizedBox(height: Razmik.s),
        Semantics(
          label: doPopusta > 0
              ? 'Do popusta manjka še $doPopusta točk'
              : 'Popust s točkami je na voljo',
          excludeSemantics: true,
          child: SizedBox(
            height: 24,
            child: CustomPaint(
              painter: _RibaNaVrvici(
                doPopusta > 0 ? tocke / Popust.tockNaEvro : 1,
                barva: barve.primary,
                oko: tema.cardTheme.color ?? barve.surface,
              ),
            ),
          ),
        ),

        const SizedBox(height: Razmik.xl),
        Divider(height: 1, color: rb.rob),
        const SizedBox(height: Razmik.m),

        // --- Ulovi in kartice ---
        IntrinsicHeight(
          child: Row(
            children: [
              Expanded(
                child: _Stevilka(
                  '$ulovov',
                  _sklanjaj(ulovov, 'ulov', 'ulova', 'ulovi', 'ulovov'),
                ),
              ),
              VerticalDivider(width: Razmik.xl, color: rb.rob),
              Expanded(
                child: InkWell(
                  onTap: onAlbum,
                  borderRadius: BorderRadius.circular(Zaobljenost.majhna),
                  child: Padding(
                    padding: const EdgeInsets.only(left: Razmik.s),
                    child: _Stevilka('$kartic/$vsehKartic', 'kartic'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Slovenska množina: 1 ulov, 2 ulova, 3–4 ulovi, 5+ ulovov (enako za 101 …).
  static String _sklanjaj(
    int n,
    String ednina,
    String dvojina,
    String mnozina,
    String rodilnik,
  ) {
    final s = n.abs() % 100;
    if (s == 1) return ednina;
    if (s == 2) return dvojina;
    if (s == 3 || s == 4) return mnozina;
    return rodilnik;
  }
}

/// Število z oznako desno od njega ("1 ulov").
class _Stevilka extends StatelessWidget {
  final String vrednost;
  final String oznaka;
  const _Stevilka(this.vrednost, this.oznaka);

  @override
  Widget build(BuildContext context) {
    final besedilo = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Razmik.s),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(
            vrednost,
            style: besedilo.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(width: Razmik.s),
          Flexible(
            child: Text(
              oznaka,
              overflow: TextOverflow.ellipsis,
              style: besedilo.bodyMedium?.copyWith(
                color: context.ribartes.nevtralno,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────────────────────────────────────── slikanje

/// Napredek do popusta: vrvica s pikami, riba, ki plava proti trnku na
/// desnem koncu.
class _RibaNaVrvici extends CustomPainter {
  final double delez; // 0..1
  final Color barva;
  final Color oko;
  _RibaNaVrvici(this.delez, {required this.barva, required this.oko});

  @override
  void paint(Canvas c, Size s) {
    final y = s.height / 2;
    const prostorZaTrnek = 16.0;
    final konec = s.width - prostorZaTrnek; // do tu plava riba
    final crta = Paint()
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    c.drawLine(
      Offset(3, y),
      Offset(konec, y),
      crta..color = barva.withValues(alpha: 0.12),
    );
    // Pike na četrtinah poti
    for (var i = 1; i < 4; i++) {
      c.drawCircle(
        Offset(konec * i / 4, y),
        1.8,
        Paint()..color = barva.withValues(alpha: 0.35),
      );
    }

    // Trnek na koncu: navzdol, zavoj v levo in konica navzgor
    final x = s.width - 4;
    c.drawPath(
      Path()
        ..moveTo(x, 0)
        ..lineTo(x, y + 4)
        ..cubicTo(x, y + 11, x - 9, y + 11, x - 9, y + 4)
        ..lineTo(x - 9, y + 1),
      Paint()
        ..color = barva
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );

    const dolzinaRibe = 30.0;
    final glava = (konec * delez.clamp(0.0, 1.0)).clamp(dolzinaRibe, konec);
    final rep = glava - dolzinaRibe;
    if (rep > 0) {
      c.drawLine(
        Offset(3, y),
        Offset(rep + 4, y),
        crta
          ..color = barva
          ..strokeWidth = 6,
      );
    }

    // Riba (obrnjena v desno, proti trnku)
    final telo = Paint()..color = barva;
    c.drawOval(
      Rect.fromCenter(center: Offset(glava - 11, y), width: 22, height: 13),
      telo,
    );
    c.drawPath(
      Path()
        ..moveTo(glava - 18, y)
        ..lineTo(rep, y - 7)
        ..lineTo(rep, y + 7)
        ..close(),
      telo,
    );
    c.drawCircle(Offset(glava - 5, y - 1.5), 1.6, Paint()..color = oko);
  }

  @override
  bool shouldRepaint(_RibaNaVrvici o) =>
      o.delez != delez || o.barva != barva || o.oko != oko;
}
