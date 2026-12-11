import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/dovolilnica.dart';
import '../models/sonce.dart';
import '../tema/tema.dart';
import '../utils/format.dart';

/// Glava domačega zaslona: nebo nad vodo.
///
/// Zgradba (od zgoraj navzdol):
///   1. nebo – pozdrav, nasvet dneva, luna ali sonce; pot sonca je polkrog od
///      vzhoda (levi plovec) do zahoda (desni plovec). Jantarna dela loka sta
///      zlati uri (prva ura po vzhodu in zadnja pred zahodom). Podnevi sonce
///      potuje po loku enakomerno s časom.
///   2. voda – čas vzhoda in zahoda, točke z vrvico, na kateri riba plava
///      proti trnku (napredek do popusta), število ulovov in kartic.
///
/// Barve: nebo in voda iz Paleta (noč/dan); jantarna "muha" samo za zlato uro
/// in točke (nagrade), vse ostalo belo na temnem.
class GlavaDomov extends StatefulWidget {
  final String ime;
  final int tocke;
  final int ulovov;
  final int kartic;
  final int vsehKartic;
  final VoidCallback? onAlbum;

  /// Samo za teste in predogled: prikaz ob izbranem času namesto zdajšnjega.
  final DateTime? cas;

  const GlavaDomov({
    super.key,
    required this.ime,
    required this.tocke,
    required this.ulovov,
    required this.kartic,
    required this.vsehKartic,
    this.onAlbum,
    this.cas,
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

/// Višina neba (do gladine); voda pod njim je visoka toliko, kolikor je vsebine.
const _visinaNeba = 300.0;

class _GlavaDomovState extends State<GlavaDomov>
    with SingleTickerProviderStateMixin {
  late final AnimationController _cas = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 10),
  );
  late final Timer _minuta;
  late DateTime _zdaj = widget.cas ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    // Lega sonca in dan/noč se osvežita vsako minuto.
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

  String get _pozdrav {
    final ura = _zdaj.hour;
    if (ura >= 5 && ura < 11) return 'Dobro jutro';
    if (ura >= 11 && ura < 18) return 'Dober dan';
    if (ura >= 18 && ura < 22) return 'Dober večer';
    return 'Lahko noč';
  }

  String get _nasvet {
    final danVLetu = _zdaj.difference(DateTime(_zdaj.year)).inDays;
    return _nasveti[danVLetu % _nasveti.length];
  }

  @override
  Widget build(BuildContext context) {
    // Po zahodu kažemo jutrišnje čase (zlata ura "Jutri").
    final danes = SoncniCas.zaDan(_zdaj);
    final poZahodu = danes != null && _zdaj.isAfter(danes.zahod);
    final sonce = poZahodu
        ? SoncniCas.zaDan(DateTime(_zdaj.year, _zdaj.month, _zdaj.day + 1))
        : danes;
    final noc =
        danes == null ||
        _zdaj.isBefore(danes.vzhod) ||
        _zdaj.isAfter(danes.zahod);

    return ClipRRect(
      borderRadius: BorderRadius.circular(Zaobljenost.glava),
      child: LayoutBuilder(
        builder: (context, omejitve) {
          final g = _Geometrija(
            omejitve.maxWidth,
            zlataUra: _delezZlateUre(sonce),
          );
          return Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _Scena(
                    g: g,
                    cas: _cas,
                    noc: noc,
                    delezDneva: danes == null || noc
                        ? null
                        : _delezDneva(danes),
                  ),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Nebo(
                    g: g,
                    pozdrav:
                        '$_pozdrav, ${widget.ime.isEmpty ? 'ribič' : widget.ime}',
                    nasvet: _nasvet,
                    noc: noc,
                    sonce: sonce,
                    jutri: poZahodu,
                  ),
                  _Voda(
                    g: g,
                    sonce: sonce,
                    tocke: widget.tocke,
                    ulovov: widget.ulovov,
                    kartic: widget.kartic,
                    vsehKartic: widget.vsehKartic,
                    onAlbum: widget.onAlbum,
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  /// Koliko dneva je že minilo (0 = vzhod, 1 = zahod) – sonce na loku
  /// potuje enakomerno s časom.
  double _delezDneva(SoncniCas s) =>
      (_zdaj.difference(s.vzhod).inSeconds /
              s.zahod.difference(s.vzhod).inSeconds)
          .clamp(0.0, 1.0);

  /// Ena zlata ura kot delež dolžine dneva (pozimi ~1/9, poleti ~1/16).
  static double _delezZlateUre(SoncniCas? s) {
    if (s == null) return 1 / 9;
    return (3600 / s.zahod.difference(s.vzhod).inSeconds).clamp(0.02, 0.45);
  }
}

// ───────────────────────────────────────────────────────── geometrija

/// Vse mere scene na enem mestu, da se slika (CustomPaint) in besedila
/// (gradniki) vedno ujemajo.
class _Geometrija {
  final double sirina;

  /// Delež dneva, ki ga zavzame ena zlata ura (1 h / dolžina dneva).
  final double zlataUra;

  _Geometrija(this.sirina, {required this.zlataUra});

  double get gladina => _visinaNeba; // y gladine vode

  // Pot sonca je pravi polkrog s središčem na gladini: levo krajišče je vzhod,
  // desno zahod. Polmer je omejen, da lok na širokih zaslonih ne zraste v pozdrav.
  double get polmer => math.min(sirina * 0.37, 150);
  Offset get sredisceLoka => Offset(sirina / 2, gladina);
  double get vrhLoka => gladina - polmer;

  /// Točka na loku glede na delež dneva: 0 = vzhod, 0,5 = poldne, 1 = zahod.
  Offset tockaNaLoku(double delez) {
    final kot = math.pi + math.pi * delez;
    return sredisceLoka +
        Offset(polmer * math.cos(kot), polmer * math.sin(kot));
  }

  /// Kot v radianih (za drawArc) za delež dneva.
  double kot(double delez) => math.pi + math.pi * delez;

  Rect get krog => Rect.fromCircle(center: sredisceLoka, radius: polmer);

  // Plovca na gladini v krajiščih loka (vzhod, zahod).
  double get levaPalica => sirina / 2 - polmer;
  double get desnaPalica => sirina / 2 + polmer;

  // Konca zlatih ur na loku (obročka): konec jutranje in začetek večerne.
  Offset get konicaLevo => tockaNaLoku(zlataUra);
  Offset get konicaDesno => tockaNaLoku(1 - zlataUra);

  // Vrvica s trnkom desno od desne palice; napredek točk se konča pred njo.
  double get vrvica => desnaPalica + 18;
  double get desniRobVsebine => sirina - vrvica + 14;
}

// ───────────────────────────────────────────────────────── nebo

class _Nebo extends StatelessWidget {
  final _Geometrija g;
  final String pozdrav;
  final String nasvet;
  final bool noc;
  final SoncniCas? sonce;
  final bool jutri;

  const _Nebo({
    required this.g,
    required this.pozdrav,
    required this.nasvet,
    required this.noc,
    required this.sonce,
    required this.jutri,
  });

  @override
  Widget build(BuildContext context) {
    final besedilo = Theme.of(context).textTheme;
    final zlato = besedilo.labelMedium?.copyWith(color: Paleta.muha);
    final s = sonce;

    return SizedBox(
      height: _visinaNeba,
      child: Stack(
        children: [
          // Pozdrav in nasvet, desno luna ali sonce.
          Positioned(
            left: Razmik.xl,
            right: Razmik.xl,
            top: Razmik.xl,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        pozdrav,
                        style: besedilo.headlineMedium?.copyWith(
                          color: Paleta.naBarvi,
                        ),
                      ),
                      const SizedBox(height: Razmik.xs),
                      Text(
                        nasvet,
                        style: besedilo.bodyMedium?.copyWith(
                          color: Paleta.naBarviBled,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: Razmik.m),
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: Paleta.naBarvi.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    noc ? Icons.nightlight_round : Icons.wb_sunny_rounded,
                    color: noc ? Paleta.luna : Paleta.sonce,
                    size: 28,
                    semanticLabel: noc ? 'Noč' : 'Dan',
                  ),
                ),
              ],
            ),
          ),

          if (s != null) ...[
            // Konec jutranje in začetek večerne zlate ure ob obročkih na loku.
            Positioned(
              left: g.konicaLevo.dx + Razmik.m,
              top: g.konicaLevo.dy - 22,
              child: ExcludeSemantics(
                child: Text(formatUra(s.konecJutranjeZlateUre), style: zlato),
              ),
            ),
            Positioned(
              right: g.sirina - g.konicaDesno.dx + Razmik.m,
              top: g.konicaDesno.dy - 22,
              child: ExcludeSemantics(
                child: Text(formatUra(s.zacetekVecerneZlateUre), style: zlato),
              ),
            ),
            // Naslov pod lokom.
            Positioned(
              left: 0,
              right: 0,
              top: g.gladina - g.polmer * 0.62,
              child: Semantics(
                label:
                    'Zlata ura ${jutri ? 'jutri' : 'danes'}: '
                    '${formatUra(s.vzhod)} do ${formatUra(s.konecJutranjeZlateUre)} '
                    'in ${formatUra(s.zacetekVecerneZlateUre)} do ${formatUra(s.zahod)}',
                excludeSemantics: true,
                child: Column(
                  children: [
                    Text(
                      jutri ? 'Jutri' : 'Danes',
                      style: besedilo.labelMedium?.copyWith(
                        color: Paleta.naBarviBled,
                      ),
                    ),
                    Text(
                      'Zlata ura',
                      style: besedilo.titleMedium?.copyWith(color: Paleta.muha),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ───────────────────────────────────────────────────────── voda

class _Voda extends StatelessWidget {
  final _Geometrija g;
  final SoncniCas? sonce;
  final int tocke;
  final int ulovov;
  final int kartic;
  final int vsehKartic;
  final VoidCallback? onAlbum;

  const _Voda({
    required this.g,
    required this.sonce,
    required this.tocke,
    required this.ulovov,
    required this.kartic,
    required this.vsehKartic,
    required this.onAlbum,
  });

  // Navpične mere vode (od gladine navzdol) – vrvica mora vedeti, kje je trnek.
  static const _vrhOznak = Razmik.m;
  static const _visinaOznak = 20.0;
  static const _razmakDoTock = 60.0;
  static const _visinaTock = 48.0;
  static const _visinaNapredka = 20.0;
  static double get _sredinaNapredka =>
      _vrhOznak +
      _visinaOznak +
      _razmakDoTock +
      _visinaTock +
      Razmik.s +
      _visinaNapredka / 2;

  @override
  Widget build(BuildContext context) {
    final besedilo = Theme.of(context).textTheme;
    final bel = besedilo.titleSmall?.copyWith(color: Paleta.naBarvi);
    final bled = besedilo.bodySmall?.copyWith(color: Paleta.naBarviBled);
    final zlato = Paleta.muha;
    final doPopusta = Popust.tockNaEvro - tocke;
    final s = sonce;

    return Stack(
      children: [
        // Vrvica od gladine do trnka na koncu napredka.
        Positioned(
          left: g.vrvica - 12,
          top: 0,
          width: 24,
          height: _sredinaNapredka + 12,
          child: CustomPaint(painter: _VrvicaSTrnkom(_sredinaNapredka)),
        ),

        // Vzhod in zahod pod podnožjema palic.
        if (s != null) ...[
          Positioned(
            left: g.levaPalica - 6,
            top: _vrhOznak,
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: formatUra(s.vzhod), style: bel),
                  TextSpan(text: ' vzhod', style: bled),
                ],
              ),
            ),
          ),
          Positioned(
            right: g.sirina - g.desnaPalica - 6,
            top: _vrhOznak,
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: 'zahod ', style: bled),
                  TextSpan(text: formatUra(s.zahod), style: bel),
                ],
              ),
            ),
          ),
        ],

        Padding(
          padding: const EdgeInsets.fromLTRB(
            Razmik.xl,
            _vrhOznak + _visinaOznak + _razmakDoTock,
            0,
            Razmik.l,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // --- Točke (nagrada = jantarna) ---
              Padding(
                padding: EdgeInsets.only(right: g.desniRobVsebine),
                child: SizedBox(
                  height: _visinaTock,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '$tocke',
                        style: besedilo.displaySmall?.copyWith(color: zlato),
                      ),
                      const SizedBox(width: Razmik.s),
                      Text(
                        _sklanjaj(tocke, 'točka', 'točki', 'točke', 'točk'),
                        style: besedilo.titleMedium?.copyWith(color: zlato),
                      ),
                      const Spacer(),
                      Text(
                        doPopusta > 0
                            ? 'še $doPopusta do popusta'
                            : 'popust na voljo',
                        style: besedilo.bodyMedium?.copyWith(
                          color: Paleta.naBarviBled,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: Razmik.s),
              Semantics(
                label: doPopusta > 0
                    ? 'Do popusta manjka še $doPopusta točk'
                    : 'Popust s točkami je na voljo',
                excludeSemantics: true,
                child: Padding(
                  padding: EdgeInsets.only(right: g.sirina - g.vrvica + 10),
                  child: SizedBox(
                    height: _visinaNapredka,
                    child: CustomPaint(
                      painter: _RibaNaVrvici(
                        doPopusta > 0 ? tocke / Popust.tockNaEvro : 1,
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: Razmik.l),
              Padding(
                padding: const EdgeInsets.only(right: Razmik.xl),
                child: Container(
                  height: 1,
                  color: Paleta.naBarvi.withValues(alpha: 0.18),
                ),
              ),
              const SizedBox(height: Razmik.m),

              // --- Ulovi in kartice ---
              Padding(
                padding: const EdgeInsets.only(right: Razmik.xl),
                child: IntrinsicHeight(
                  child: Row(
                    children: [
                      Expanded(
                        child: _Stevilka(
                          '$ulovov',
                          _sklanjaj(ulovov, 'ulov', 'ulova', 'ulovi', 'ulovov'),
                        ),
                      ),
                      VerticalDivider(
                        width: Razmik.xl,
                        color: Paleta.naBarvi.withValues(alpha: 0.18),
                      ),
                      Expanded(
                        child: InkWell(
                          onTap: onAlbum,
                          borderRadius: BorderRadius.circular(
                            Zaobljenost.majhna,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.only(left: Razmik.s),
                            child: _Stevilka('$kartic/$vsehKartic', 'kartic'),
                          ),
                        ),
                      ),
                    ],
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
            style: besedilo.headlineMedium?.copyWith(color: Paleta.naBarvi),
          ),
          const SizedBox(width: Razmik.s),
          Flexible(
            child: Text(
              oznaka,
              overflow: TextOverflow.ellipsis,
              style: besedilo.bodyMedium?.copyWith(color: Paleta.naBarviBled),
            ),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────────────────────────────────────── slikanje

/// Ozadje cele kartice: nebo, zvezde, lok sonca, palice, plovca, voda in gladina.
class _Scena extends CustomPainter {
  final _Geometrija g;
  final Animation<double> cas;
  final bool noc;
  final double? delezDneva; // null = noč (sonca ni)

  _Scena({
    required this.g,
    required this.cas,
    required this.noc,
    required this.delezDneva,
  }) : super(repaint: cas);

  @override
  void paint(Canvas c, Size s) {
    final t = cas.value;
    final nebo = noc
        ? const [Paleta.nocNeboZgoraj, Paleta.nocNeboSpodaj]
        : const [Paleta.danNeboZgoraj, Paleta.danNeboSpodaj];
    final voda = noc
        ? const [Paleta.nocVodaZgoraj, Paleta.nocVodaSpodaj]
        : const [Paleta.danVodaZgoraj, Paleta.danVodaSpodaj];

    // Nebo
    final nebeso = Rect.fromLTWH(0, 0, s.width, g.gladina + 8);
    c.drawRect(
      nebeso,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: nebo,
        ).createShader(nebeso),
    );

    if (noc) _zvezde(c, s, t);

    // Pot sonca – en sam polkrog od vzhoda do zahoda. Dan med zlatima urama
    // je pikčast, pike so enakomerno razporejene po loku.
    final pika = Paint()..color = Paleta.naBarvi.withValues(alpha: 0.55);
    final z = g.zlataUra;
    final tock = (44 * (1 - 2 * z)).round();
    for (var i = 1; i < tock; i++) {
      c.drawCircle(g.tockaNaLoku(z + (1 - 2 * z) * i / tock), 1.3, pika);
    }

    // Zlati uri – jantarna dela istega loka (prva in zadnja ura dneva),
    // v krajiščih plovca na gladini.
    final zlato = Paint()
      ..color = Paleta.muha
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;
    c.drawArc(g.krog, g.kot(0), math.pi * z, false, zlato);
    c.drawArc(g.krog, g.kot(1 - z), math.pi * z, false, zlato);
    for (final leva in [true, false]) {
      final x = leva ? g.levaPalica : g.desnaPalica;
      c.drawOval(
        Rect.fromCenter(
          center: Offset(x, g.gladina - 2),
          width: 18,
          height: 14,
        ),
        Paint()..color = Paleta.muha,
      );
    }

    // Obročka na koncih zlatih ur
    for (final k in [g.konicaLevo, g.konicaDesno]) {
      c.drawCircle(k, 4.5, Paint()..color = nebo.last);
      c.drawCircle(
        k,
        4.5,
        Paint()
          ..color = Paleta.naBarvi
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }

    // Sonce na poti (samo podnevi)
    final d = delezDneva;
    if (d != null) {
      final lega = g.tockaNaLoku(d);
      c.drawCircle(
        lega,
        14,
        Paint()
          ..color = Paleta.sonce.withValues(alpha: 0.35)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
      c.drawCircle(lega, 7, Paint()..color = Paleta.sonce);
    }

    // Voda z valovito gladino (prekrije spodnjo polovico plovcev)
    final faza = t * 2 * math.pi;
    double valY(double x) =>
        g.gladina + math.sin(x / s.width * 2 * math.pi * 3 + faza) * 2.5;
    final gladina = Path()..moveTo(0, valY(0));
    for (double x = 4; x <= s.width; x += 4) {
      gladina.lineTo(x, valY(x));
    }
    final vodaPot = Path.from(gladina)
      ..lineTo(s.width, s.height)
      ..lineTo(0, s.height)
      ..close();
    final vodaRect = Rect.fromLTRB(0, g.gladina, s.width, s.height);
    c.drawPath(
      vodaPot,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: voda,
        ).createShader(vodaRect),
    );
    c.drawPath(
      gladina,
      Paint()
        ..color = Paleta.naBarvi.withValues(alpha: 0.75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  /// Zvezde na stalnih mestih (seme 7) okrog loka, vsaka utripa v svojem ritmu.
  void _zvezde(Canvas c, Size s, double t) {
    final r = math.Random(7);
    for (var i = 0; i < 24; i++) {
      final x = r.nextDouble() * s.width;
      final y = 90 + r.nextDouble() * (g.gladina - 120);
      final polmer = 0.7 + r.nextDouble() * 1.0;
      // Samo zunaj polkroga, da notranjost (napis "Zlata ura") ostane mirna.
      if ((Offset(x, y) - g.sredisceLoka).distance < g.polmer + 12) continue;
      final utrip =
          0.3 + 0.5 * (0.5 + 0.5 * math.sin(t * 2 * math.pi * 2 + i * 1.7));
      c.drawCircle(
        Offset(x, y),
        polmer,
        Paint()..color = Paleta.naBarvi.withValues(alpha: utrip),
      );
    }
  }

  @override
  bool shouldRepaint(_Scena o) =>
      o.noc != noc ||
      o.delezDneva != delezDneva ||
      o.g.sirina != g.sirina ||
      o.g.zlataUra != g.zlataUra;
}

/// Vrvica od gladine navzdol in trnek na koncu.
class _VrvicaSTrnkom extends CustomPainter {
  final double trnekY;
  _VrvicaSTrnkom(this.trnekY);

  @override
  void paint(Canvas c, Size s) {
    final x = s.width / 2;
    final vrvica = Paint()
      ..color = Paleta.naBarvi.withValues(alpha: 0.7)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    c.drawLine(Offset(x, 4), Offset(x, trnekY - 2), vrvica);

    // Trnek: navzdol, zavoj v levo in konica navzgor
    final trnek = Paint()
      ..color = Paleta.naBarvi.withValues(alpha: 0.85)
      ..strokeWidth = 1.8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    c.drawPath(
      Path()
        ..moveTo(x, trnekY - 2)
        ..lineTo(x, trnekY + 4)
        ..cubicTo(x, trnekY + 10, x - 8, trnekY + 10, x - 8, trnekY + 3)
        ..lineTo(x - 8, trnekY),
      trnek,
    );
  }

  @override
  bool shouldRepaint(_VrvicaSTrnkom o) => o.trnekY != trnekY;
}

/// Napredek do popusta: jantarna vrvica, na koncu riba, ki plava proti trnku.
class _RibaNaVrvici extends CustomPainter {
  final double delez; // 0..1
  _RibaNaVrvici(this.delez);

  @override
  void paint(Canvas c, Size s) {
    final y = s.height / 2;
    final crta = Paint()
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    c.drawLine(
      Offset(0, y),
      Offset(s.width, y),
      crta..color = Paleta.naBarvi.withValues(alpha: 0.25),
    );

    const dolzinaRibe = 26.0;
    final glava = (s.width * delez.clamp(0.0, 1.0)).clamp(dolzinaRibe, s.width);
    final rep = glava - dolzinaRibe;
    if (rep > 0) {
      c.drawLine(
        Offset(0, y),
        Offset(rep + 4, y),
        crta
          ..color = Paleta.muha
          ..strokeWidth = 4,
      );
    }

    // Riba (obrnjena v desno, proti trnku)
    final telo = Paint()..color = Paleta.muha;
    c.drawOval(
      Rect.fromCenter(center: Offset(glava - 9, y), width: 19, height: 12),
      telo,
    );
    c.drawPath(
      Path()
        ..moveTo(glava - 16, y)
        ..lineTo(rep, y - 6)
        ..lineTo(rep, y + 6)
        ..close(),
      telo,
    );
    c.drawCircle(
      Offset(glava - 4, y - 1.5),
      1.4,
      Paint()..color = Paleta.nocNeboZgoraj,
    );
  }

  @override
  bool shouldRepaint(_RibaNaVrvici o) => o.delez != delez;
}
