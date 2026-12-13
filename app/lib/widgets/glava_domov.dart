import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/dovolilnica.dart';
import '../models/sonce.dart';
import '../models/vreme.dart';
import '../services/vreme_service.dart';
import '../tema/tema.dart';
import '../utils/format.dart';
import 'vreme_kartica.dart' show ikonaVremena;

/// Glava domačega zaslona: fotografija ribiča na reki in pod njo povzetek.
///
/// Zgradba (od zgoraj navzdol):
///   1. fotografija – pozdrav, nasvet dneva, vreme; pot sonca je polkrog od
///      vzhoda (levi plovec) do zahoda (desni plovec). Jantarna dela loka sta
///      zlati uri (prva ura po vzhodu in zadnja pred zahodom). Podnevi je na
///      loku sonce z uro, ponoči je lok pikčast in fotografija potemnjena.
///   2. bela kartica – vzhod in zahod pod plovcema, točke z ribo na vrvici
///      (napredek do popusta) in trnkom na vrvici desnega plovca, nato ulovi,
///      kartice in čas do zlate ure.
///
/// Barve: jantarna "muha" samo za zlato uro; točke in napredek v glavni barvi.
class GlavaDomov extends StatefulWidget {
  final String ime;
  final int tocke;
  final int ulovov;
  final int kartic;
  final int vsehKartic;
  final VoidCallback? onAlbum;

  /// Samo za teste in predogled: prikaz ob izbranem času namesto zdajšnjega.
  final DateTime? cas;

  /// Samo za teste: vreme namesto klica API-ja.
  final Vreme? vreme;

  const GlavaDomov({
    super.key,
    required this.ime,
    required this.tocke,
    required this.ulovov,
    required this.kartic,
    required this.vsehKartic,
    this.onAlbum,
    this.cas,
    this.vreme,
  });

  @override
  State<GlavaDomov> createState() => _GlavaDomovState();
}

const _nasveti = [
  'Ob oblačnem vremenu ribe prijemajo bolje.',
  'Najboljši ribolov je ob zori in mraku.',
  'Spuščena riba je jutri večja riba.',
  'Senca ribiča na vodi prestraši postrv.',
  'Mokre roke, preden primeš ribo – tako ji ne poškoduješ sluzi.',
  'Po nevihti je voda kalna, poskusi z večjo vabo.',
  'Tiho ob vodi: ribe čutijo tresljaje korakov.',
];

/// Fotografija v glavi (ribič na Soči).
const _fotografija = 'assets/domov/ribic.jpg';

/// Vreme v glavi je za Ljubljano – isto mesto kot čas vzhoda in zahoda.
const _sirinaLj = 46.05, _dolzinaLj = 14.51;

class _GlavaDomovState extends State<GlavaDomov>
    with SingleTickerProviderStateMixin {
  late final AnimationController _cas = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 10),
  );
  late final Timer _minuta;
  late DateTime _zdaj = widget.cas ?? DateTime.now();
  late final Future<Vreme?> _vreme = widget.vreme != null
      ? Future.value(widget.vreme)
      : VremeService().trenutno(_sirinaLj, _dolzinaLj);

  @override
  void initState() {
    super.initState();
    // Lega sonca, dan/noč in odštevanje do zlate ure se osvežijo vsako minuto.
    _minuta = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() => _zdaj = widget.cas ?? DateTime.now());
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Če ima uporabnik v sistemu izklopljene animacije, valovi mirujejo.
    if (MediaQuery.of(context).disableAnimations) {
      _cas.stop();
    } else if (!_cas.isAnimating) {
      _cas.repeat();
    }
  }

  @override
  void dispose() {
    _minuta.cancel();
    _cas.dispose();
    super.dispose();
  }

  String get _nasvet {
    final danVLetu = _zdaj.difference(DateTime(_zdaj.year)).inDays;
    return _nasveti[danVLetu % _nasveti.length];
  }

  @override
  Widget build(BuildContext context) {
    final danes = SoncniCas.zaDan(_zdaj);
    final jutri = SoncniCas.zaDan(
      DateTime(_zdaj.year, _zdaj.month, _zdaj.day + 1),
    );
    final stanje = _StanjeDneva(_zdaj, danes, jutri);
    final povrsina =
        Theme.of(context).cardTheme.color ??
        Theme.of(context).colorScheme.surface;

    return ClipRRect(
      borderRadius: BorderRadius.circular(Zaobljenost.glava),
      child: ColoredBox(
        color: povrsina,
        child: LayoutBuilder(
          builder: (context, omejitve) {
            final g = _Geometrija(
              omejitve.maxWidth,
              zlataUra: stanje.delezZlateUre,
            );
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Fotografija(
                  g: g,
                  stanje: stanje,
                  cas: _cas,
                  povrsina: povrsina,
                  pozdrav:
                      '${stanje.pozdrav}, '
                      '${widget.ime.isEmpty ? 'ribič' : widget.ime}',
                  nasvet: _nasvet,
                  vreme: _vreme,
                ),
                _Povzetek(
                  g: g,
                  stanje: stanje,
                  tocke: widget.tocke,
                  ulovov: widget.ulovov,
                  kartic: widget.kartic,
                  vsehKartic: widget.vsehKartic,
                  onAlbum: widget.onAlbum,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

// ───────────────────────────────────────────────────────── stanje dneva

/// Kje v dnevu smo glede na sonce – iz tega izhajajo pozdrav, lega sonca,
/// oznake na loku in odštevanje do zlate ure.
class _StanjeDneva {
  final DateTime zdaj;
  final SoncniCas? danes;
  final SoncniCas? jutri;

  _StanjeDneva(this.zdaj, this.danes, this.jutri);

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
    final d = danes;
    if (d == null) return 1 / 9;
    return (3600 / d.zahod.difference(d.vzhod).inSeconds).clamp(0.02, 0.45);
  }

  /// Sončni časi, ki jih kažemo spodaj (po zahodu jutrišnji).
  SoncniCas? get prikazani => poZahodu ? jutri : danes;

  String get pozdrav {
    if (zlataUra) return 'Zlata ura';
    final ura = zdaj.hour;
    if (ura >= 5 && ura < 11) return 'Dobro jutro';
    if (ura >= 11 && ura < 18) return 'Dober dan';
    if (ura >= 18 && ura < 22) return 'Dober večer';
    return 'Lahko noč';
  }

  /// Tretje število spodaj: (vrednost, oznaka).
  (String, String) get doZlateUre {
    final d = danes;
    if (d == null) return ('–', 'zlata ura');
    if (zdaj.isBefore(d.vzhod)) return (jutranja(d), 'zlata ura danes');
    if (jutranjaZlata) {
      return ('še ${_trajanje(d.konecJutranjeZlateUre)}', 'zlate ure');
    }
    if (zdaj.isBefore(d.zacetekVecerneZlateUre)) {
      return (_trajanje(d.zacetekVecerneZlateUre), 'do zlate ure');
    }
    if (vecernaZlata) return ('še ${_trajanje(d.zahod)}', 'zlate ure');
    final j = jutri;
    return (j == null ? '–' : jutranja(j), 'zlata ura jutri');
  }

  /// Obdobje zlate ure, npr. "7:37–8:37" – ne samo začetek, ker bi bil
  /// jutranji enak času vzhoda.
  static String jutranja(SoncniCas s) =>
      '${formatUra(s.vzhod)}–${formatUra(s.konecJutranjeZlateUre)}';
  static String vecerna(SoncniCas s) =>
      '${formatUra(s.zacetekVecerneZlateUre)}–${formatUra(s.zahod)}';

  /// Čas do [konec]: "1 h 56 min" ali "36 min".
  String _trajanje(DateTime konec) {
    final min = konec.difference(zdaj).inMinutes;
    final h = min ~/ 60;
    return h > 0 ? '$h h ${min % 60} min' : '$min min';
  }
}

// ───────────────────────────────────────────────────────── geometrija

/// Vse mere na enem mestu, da se slika (CustomPaint) in besedila
/// (gradniki) vedno ujemajo.
class _Geometrija {
  final double sirina;

  /// Delež dneva, ki ga zavzame ena zlata ura.
  final double zlataUra;

  _Geometrija(this.sirina, {required this.zlataUra});

  double get visinaSlike => (sirina * 0.94).clamp(330.0, 400.0);

  /// y gladine: tu sta plovca in tu se fotografija valovito prelije v belo.
  double get gladina => visinaSlike - 10;

  // Pot sonca je pravi polkrog s središčem na gladini. Polmer je omejen, da
  // lok ne seže v pozdrav, nasvet (do dve vrstici) in vreme.
  double get polmer => math.min(sirina / 2 - 18, gladina - 175);
  Offset get sredisce => Offset(sirina / 2, gladina);
  Rect get krog => Rect.fromCircle(center: sredisce, radius: polmer);

  /// Točka na loku glede na delež dneva: 0 = vzhod, 0,5 = poldne, 1 = zahod.
  Offset tockaNaLoku(double delez) {
    final k = kot(delez);
    return sredisce + Offset(polmer * math.cos(k), polmer * math.sin(k));
  }

  /// Kot v radianih (za drawArc) za delež dneva.
  double kot(double delez) => math.pi + math.pi * delez;

  // Plovca v krajiščih loka (vzhod, zahod).
  double get levaPalica => sirina / 2 - polmer;
  double get desnaPalica => sirina / 2 + polmer;

  // Obročka: konec jutranje in začetek večerne zlate ure.
  Offset get konicaLevo => tockaNaLoku(zlataUra);
  Offset get konicaDesno => tockaNaLoku(1 - zlataUra);
}

/// Senca pod belim besedilom na fotografiji, da je berljivo na svetlem produ.
const _senca = [
  Shadow(color: Color(0x99000000), blurRadius: 6, offset: Offset(0, 1)),
];

// ───────────────────────────────────────────────────────── fotografija

class _Fotografija extends StatelessWidget {
  final _Geometrija g;
  final _StanjeDneva stanje;
  final Animation<double> cas;
  final Color povrsina;
  final String pozdrav;
  final String nasvet;
  final Future<Vreme?> vreme;

  const _Fotografija({
    required this.g,
    required this.stanje,
    required this.cas,
    required this.povrsina,
    required this.pozdrav,
    required this.nasvet,
    required this.vreme,
  });

  @override
  Widget build(BuildContext context) {
    final besedilo = Theme.of(context).textTheme;
    final noc = stanje.noc;
    final d = stanje.delezDneva;
    final sonce = d == null ? null : g.tockaNaLoku(d);
    final oznaka = besedilo.labelLarge?.copyWith(
      color: Paleta.naBarvi,
      fontWeight: FontWeight.w700,
      shadows: _senca,
    );
    final zlato = oznaka?.copyWith(color: Paleta.muha);
    final danes = stanje.danes;

    return SizedBox(
      height: g.visinaSlike,
      child: Stack(
        children: [
          // Fotografija; ribič je desno od sredine, zato poravnava desno.
          Positioned.fill(
            child: ExcludeSemantics(
              child: Image.asset(
                _fotografija,
                fit: BoxFit.cover,
                alignment: const Alignment(0.9, 0),
              ),
            ),
          ),
          // Zatemnitev: podnevi zgoraj za berljiv pozdrav, ponoči nočno nebo.
          Positioned.fill(
            child: DecoratedBox(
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
                          Paleta.tolmun.withValues(alpha: 0.6),
                          Paleta.tolmun.withValues(alpha: 0),
                        ],
                  stops: noc ? null : const [0, 0.5],
                ),
              ),
            ),
          ),
          // Lok, sonce, plovca in valovit prehod v belo.
          Positioned.fill(
            child: CustomPaint(
              painter: _Scena(
                g: g,
                cas: cas,
                noc: noc,
                delezDneva: d,
                povrsina: povrsina,
                vrvica: Theme.of(context).colorScheme.primary
                    .withValues(alpha: 0.6),
              ),
            ),
          ),

          // Pozdrav, nasvet in vreme; ponoči desno luna.
          Positioned(
            left: Razmik.xl,
            right: noc ? 84 : Razmik.xl,
            top: Razmik.xl,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Vedno ena vrstica (po potrebi manjša), da vreme ne zdrsne v lok.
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
                const SizedBox(height: Razmik.m),
                FutureBuilder<Vreme?>(
                  future: vreme,
                  builder: (context, snap) => snap.data == null
                      ? const SizedBox.shrink()
                      : _VremePilula(snap.data!, noc: noc),
                ),
              ],
            ),
          ),
          if (noc)
            Positioned(
              right: Razmik.l,
              top: Razmik.l,
              child: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: Paleta.naBarvi.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.nightlight_round,
                  color: Paleta.luna,
                  size: 28,
                  semanticLabel: 'Noč',
                ),
              ),
            ),

          // Ura ob soncu: podnevi zunaj loka (navzven od središča, da ne
          // seka črte), med zlato uro "zlata ura · 15:40" proti sredini.
          if (sonce != null)
            if (stanje.zlataUra)
              _OznakaObTocki(
                g: g,
                tocka: sonce,
                levo: sonce.dx > g.sirina / 2,
                child: Text(
                  'zlata ura · ${formatUra(stanje.zdaj)}',
                  style: oznaka,
                ),
              )
            else
              _OznakaNavzven(
                g: g,
                tocka: sonce,
                child: Text(formatUra(stanje.zdaj), style: oznaka),
              ),

          // Naslednja zlata ura (od–do) ob obročku na loku.
          if (danes != null && !stanje.zlataUra) ...[
            if (stanje.noc)
              _OznakaObTocki(
                g: g,
                tocka: g.konicaLevo,
                levo: false,
                child: Text(
                  stanje.poZahodu && stanje.jutri != null
                      ? 'jutri ${_StanjeDneva.jutranja(stanje.jutri!)}'
                      : _StanjeDneva.jutranja(danes),
                  style: zlato,
                ),
              )
            else if (!stanje.zdaj.isBefore(danes.konecJutranjeZlateUre))
              _OznakaObTocki(
                g: g,
                tocka: g.konicaDesno,
                levo: true,
                child: Text(_StanjeDneva.vecerna(danes), style: zlato),
              ),
          ],
        ],
      ),
    );
  }
}

/// Napis levo ali desno od točke na loku (sonce, obroček).
class _OznakaObTocki extends StatelessWidget {
  final _Geometrija g;
  final Offset tocka;
  final bool levo;
  final Widget child;

  const _OznakaObTocki({
    required this.g,
    required this.tocka,
    required this.levo,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    const odmik = 14.0;
    return Positioned(
      left: levo ? null : tocka.dx + odmik,
      right: levo ? g.sirina - tocka.dx + odmik : null,
      top: tocka.dy - 10,
      child: ExcludeSemantics(child: child),
    );
  }
}

/// Napis tik zunaj loka, v smeri od središča proti [tocka].
class _OznakaNavzven extends StatelessWidget {
  final _Geometrija g;
  final Offset tocka;
  final Widget child;

  const _OznakaNavzven({
    required this.g,
    required this.tocka,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final smer = tocka - g.sredisce;
    final p = tocka + smer / smer.distance * 20;
    // Visoko na loku napis sedi nad točko, nižje pa ob njej.
    final top = p.dy - (smer.dy < -g.polmer * 0.8 ? 18 : 10);
    return Positioned(
      left: smer.dx >= 0 ? p.dx - 4 : null,
      right: smer.dx < 0 ? g.sirina - p.dx - 4 : null,
      top: top,
      child: ExcludeSemantics(child: child),
    );
  }
}

/// Prosojna "pilula" z vremenom: ikona, temperatura in veter.
class _VremePilula extends StatelessWidget {
  final Vreme v;
  final bool noc;
  const _VremePilula(this.v, {required this.noc});

  @override
  Widget build(BuildContext context) {
    final besedilo = Theme.of(context).textTheme;
    final ikona = noc && v.koda <= 2
        ? Icons.nightlight_round
        : ikonaVremena(v.koda);
    return Semantics(
      label:
          'Vreme: ${v.temperatura.round()} stopinj, '
          'veter ${v.veter.round()} kilometrov na uro',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: Razmik.m,
          vertical: Razmik.xs + 2,
        ),
        decoration: BoxDecoration(
          color: Paleta.tolmun.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(100),
          border: Border.all(color: Paleta.naBarvi.withValues(alpha: 0.4)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(ikona, size: 18, color: noc ? Paleta.luna : Paleta.sonce),
            const SizedBox(width: Razmik.s),
            Text(
              '${v.temperatura.round()} °C',
              style: besedilo.labelLarge?.copyWith(
                color: Paleta.naBarvi,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              '  ·  veter ${v.veter.round()} km/h',
              style: besedilo.labelLarge?.copyWith(color: Paleta.naBarvi),
            ),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────────────────────────────────────── povzetek

class _Povzetek extends StatelessWidget {
  final _Geometrija g;
  final _StanjeDneva stanje;
  final int tocke;
  final int ulovov;
  final int kartic;
  final int vsehKartic;
  final VoidCallback? onAlbum;

  const _Povzetek({
    required this.g,
    required this.stanje,
    required this.tocke,
    required this.ulovov,
    required this.kartic,
    required this.vsehKartic,
    required this.onAlbum,
  });

  // Navpične mere (od vrha bele kartice) – vrvica mora vedeti, kje je trnek.
  static const _vrhOznak = Razmik.s;
  static const _visinaOznak = 20.0;
  static const _razmakDoTock = 24.0;
  static const _visinaTock = 44.0;
  static const _visinaNapredka = 20.0;
  static double get _sredinaNapredka =>
      _vrhOznak +
      _visinaOznak +
      _razmakDoTock +
      _visinaTock +
      Razmik.xs +
      _visinaNapredka / 2;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final besedilo = tema.textTheme;
    final barve = tema.colorScheme;
    final rb = context.ribartes;
    final s = stanje.prikazani;
    final doPopusta = Popust.tockNaEvro - tocke;
    final krepko = besedilo.labelLarge?.copyWith(fontWeight: FontWeight.w700);
    final bledo = besedilo.labelMedium?.copyWith(color: rb.nevtralno);
    final (zlataVrednost, zlataOznaka) = stanje.doZlateUre;
    // Desni rob vsebine: tik pred vrvico desnega plovca.
    final doVrvice = g.sirina - g.desnaPalica + Razmik.m;

    return Stack(
      children: [
        // Vrvica od plovca do trnka na koncu napredka.
        Positioned(
          left: g.desnaPalica - 12,
          top: 0,
          width: 24,
          height: _sredinaNapredka + 12,
          child: CustomPaint(
            painter: _VrvicaSTrnkom(
              _sredinaNapredka,
              barva: barve.primary.withValues(alpha: 0.6),
            ),
          ),
        ),

        // Vzhod in zahod pod plovcema.
        if (s != null) ...[
          Positioned(
            left: g.levaPalica,
            top: _vrhOznak,
            child: Row(
              children: [
                Icon(Icons.wb_twilight, size: 16, color: rb.nagrada),
                const SizedBox(width: Razmik.xs),
                Text(formatUra(s.vzhod), style: krepko),
                Text(' vzhod', style: bledo),
              ],
            ),
          ),
          Positioned(
            right: doVrvice,
            top: _vrhOznak,
            child: Row(
              children: [
                Text('zahod ', style: bledo),
                Text(formatUra(s.zahod), style: krepko),
                const SizedBox(width: Razmik.xs),
                Icon(Icons.wb_twilight, size: 16, color: rb.nagrada),
              ],
            ),
          ),
        ],

        Padding(
          padding: const EdgeInsets.fromLTRB(
            Razmik.xl,
            _vrhOznak + _visinaOznak + _razmakDoTock,
            Razmik.xl,
            Razmik.l,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // --- Točke ---
              Padding(
                padding: EdgeInsets.only(right: doVrvice - Razmik.xl),
                child: SizedBox(
                  height: _visinaTock,
                  child: Row(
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
                        style: besedilo.titleMedium?.copyWith(
                          color: barve.primary,
                        ),
                      ),
                      const Spacer(),
                      Flexible(
                        flex: 4,
                        child: Text(
                          doPopusta > 0
                              ? 'še $doPopusta do popusta 1 €'
                              : 'popust na voljo',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.end,
                          style: besedilo.labelLarge?.copyWith(
                            color: barve.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: Razmik.xs),
              Semantics(
                label: doPopusta > 0
                    ? 'Do popusta manjka še $doPopusta točk'
                    : 'Popust s točkami je na voljo',
                excludeSemantics: true,
                child: Padding(
                  padding: EdgeInsets.only(right: doVrvice - Razmik.xl + 2),
                  child: SizedBox(
                    height: _visinaNapredka,
                    child: CustomPaint(
                      painter: _RibaNaVrvici(
                        doPopusta > 0 ? tocke / Popust.tockNaEvro : 1,
                        barva: barve.primary,
                        oko: tema.cardTheme.color ?? barve.surface,
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: Razmik.l),
              Divider(height: 1, color: rb.rob),
              const SizedBox(height: Razmik.m),

              // --- Ulovi, kartice in zlata ura ---
              IntrinsicHeight(
                child: Row(
                  children: [
                    Expanded(
                      child: _Stevilka(
                        '$ulovov',
                        _sklanjaj(ulovov, 'ulov', 'ulova', 'ulovi', 'ulovov'),
                      ),
                    ),
                    VerticalDivider(width: Razmik.l, color: rb.rob),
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
                    VerticalDivider(width: Razmik.l, color: rb.rob),
                    Expanded(
                      flex: 2,
                      child: Padding(
                        padding: const EdgeInsets.only(left: Razmik.s),
                        child: _Stevilka(
                          zlataVrednost,
                          zlataOznaka,
                          zlata: true,
                        ),
                      ),
                    ),
                  ],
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

/// Število z oznako pod njim; pri zlati uri je pred oznako jantarna pika.
class _Stevilka extends StatelessWidget {
  final String vrednost;
  final String oznaka;
  final bool zlata;
  const _Stevilka(this.vrednost, this.oznaka, {this.zlata = false});

  @override
  Widget build(BuildContext context) {
    final besedilo = Theme.of(context).textTheme;
    final rb = context.ribartes;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Razmik.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              vrednost,
              style: besedilo.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Row(
            children: [
              if (zlata) ...[
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: rb.nagrada,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: Razmik.xs + 2),
              ],
              Flexible(
                child: Text(
                  oznaka,
                  overflow: TextOverflow.ellipsis,
                  style: besedilo.bodySmall?.copyWith(color: rb.nevtralno),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ───────────────────────────────────────────────────────── slikanje

/// Čez fotografijo: lok sonca z zlatima urama, sonce, plovca in valovit
/// prehod v belo kartico.
class _Scena extends CustomPainter {
  final _Geometrija g;
  final Animation<double> cas;
  final bool noc;
  final double? delezDneva; // null = noč (sonca ni)
  final Color povrsina;
  final Color vrvica;

  _Scena({
    required this.g,
    required this.cas,
    required this.noc,
    required this.delezDneva,
    required this.povrsina,
    required this.vrvica,
  }) : super(repaint: cas);

  @override
  void paint(Canvas c, Size s) {
    final z = g.zlataUra;

    // Dan med zlatima urama: podnevi polna bela črta, ponoči pikčasta.
    if (noc) {
      final pika = Paint()..color = Paleta.naBarvi.withValues(alpha: 0.8);
      final tock = (44 * (1 - 2 * z)).round();
      for (var i = 1; i < tock; i++) {
        c.drawCircle(g.tockaNaLoku(z + (1 - 2 * z) * i / tock), 1.4, pika);
      }
    } else {
      c.drawArc(
        g.krog,
        g.kot(z),
        math.pi * (1 - 2 * z),
        false,
        Paint()
          ..color = Paleta.naBarvi.withValues(alpha: 0.9)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }

    // Zlati uri – jantarna dela istega loka.
    final zlato = Paint()
      ..color = Paleta.muha
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    c.drawArc(g.krog, g.kot(0), math.pi * z, false, zlato);
    c.drawArc(g.krog, g.kot(1 - z), math.pi * z, false, zlato);

    // Obročka na koncih zlatih ur
    for (final k in [g.konicaLevo, g.konicaDesno]) {
      c.drawCircle(k, 5, Paint()..color = Paleta.naBarvi);
      c.drawCircle(
        k,
        5,
        Paint()
          ..color = Paleta.muha
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }

    // Sonce na loku (samo podnevi)
    final d = delezDneva;
    if (d != null) {
      final lega = g.tockaNaLoku(d);
      c.drawCircle(
        lega,
        18,
        Paint()
          ..color = Paleta.sonce.withValues(alpha: 0.5)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
      );
      c.drawCircle(lega, 10, Paint()..color = Paleta.muha);
      c.drawCircle(lega, 7.5, Paint()..color = Paleta.sonce);
    }

    // Valovit prehod v belo kartico
    final faza = cas.value * 2 * math.pi;
    double valY(double x) =>
        g.gladina + 3 + math.sin(x / s.width * 2 * math.pi * 1.5 + faza) * 3;
    final val = Path()..moveTo(0, valY(0));
    for (double x = 4; x <= s.width; x += 4) {
      val.lineTo(x, valY(x));
    }
    val
      ..lineTo(s.width, s.height)
      ..lineTo(0, s.height)
      ..close();
    c.drawPath(val, Paint()..color = povrsina);

    // Vrvica desnega plovca – nadaljuje se v beli kartici do trnka.
    c.drawLine(
      Offset(g.desnaPalica, g.gladina),
      Offset(g.desnaPalica, s.height),
      Paint()
        ..color = vrvica
        ..strokeWidth = 1.2,
    );

    // Plovca: jantarni kupoli na gladini
    for (final x in [g.levaPalica, g.desnaPalica]) {
      c.drawArc(
        Rect.fromCenter(center: Offset(x, valY(x)), width: 20, height: 24),
        math.pi,
        math.pi,
        true,
        Paint()..color = Paleta.muha,
      );
    }
  }

  @override
  bool shouldRepaint(_Scena o) =>
      o.noc != noc ||
      o.delezDneva != delezDneva ||
      o.g.sirina != g.sirina ||
      o.g.zlataUra != g.zlataUra ||
      o.povrsina != povrsina ||
      o.vrvica != vrvica;
}

/// Vrvica od vrha kartice navzdol in trnek na koncu.
class _VrvicaSTrnkom extends CustomPainter {
  final double trnekY;
  final Color barva;
  _VrvicaSTrnkom(this.trnekY, {required this.barva});

  @override
  void paint(Canvas c, Size s) {
    final x = s.width / 2;
    c.drawLine(
      Offset(x, 0),
      Offset(x, trnekY - 2),
      Paint()
        ..color = barva
        ..strokeWidth = 1.2,
    );

    // Trnek: navzdol, zavoj v levo in konica navzgor
    c.drawPath(
      Path()
        ..moveTo(x, trnekY - 2)
        ..lineTo(x, trnekY + 4)
        ..cubicTo(x, trnekY + 10, x - 8, trnekY + 10, x - 8, trnekY + 3)
        ..lineTo(x - 8, trnekY),
      Paint()
        ..color = barva
        ..strokeWidth = 1.8
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_VrvicaSTrnkom o) =>
      o.trnekY != trnekY || o.barva != barva;
}

/// Napredek do popusta: vrvica s pikami, na koncu riba, ki plava proti trnku.
class _RibaNaVrvici extends CustomPainter {
  final double delez; // 0..1
  final Color barva;
  final Color oko;
  _RibaNaVrvici(this.delez, {required this.barva, required this.oko});

  @override
  void paint(Canvas c, Size s) {
    final y = s.height / 2;
    final crta = Paint()
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    c.drawLine(
      Offset(3, y),
      Offset(s.width - 3, y),
      crta..color = barva.withValues(alpha: 0.12),
    );
    // Pike na petinah poti
    for (var i = 1; i < 5; i++) {
      c.drawCircle(
        Offset(s.width * i / 5, y),
        1.6,
        Paint()..color = barva.withValues(alpha: 0.35),
      );
    }

    const dolzinaRibe = 28.0;
    final glava = (s.width * delez.clamp(0.0, 1.0)).clamp(dolzinaRibe, s.width);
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
      Rect.fromCenter(center: Offset(glava - 10, y), width: 21, height: 13),
      telo,
    );
    c.drawPath(
      Path()
        ..moveTo(glava - 17, y)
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
