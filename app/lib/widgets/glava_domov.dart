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
///   1. fotografija – pozdrav, nasvet dneva in vreme (ponoči potemnjena),
///   2. pot sonca – lok od vzhoda do zahoda z zlatima urama, soncem na
///      trenutni legi in časom do zlate ure; pod njim vzhod, zdaj in zahod,
///   3. točke z ribo na vrvici, ki plava proti trnku (napredek do popusta),
///   4. število ulovov in zbranih kartic.
///
/// Barve: jantarna "muha" samo za zlato uro (pika); vse drugo v glavni barvi.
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

class _GlavaDomovState extends State<GlavaDomov> {
  late final Timer _minuta;
  late DateTime _zdaj = widget.cas ?? DateTime.now();
  late final Future<Vreme?> _vreme = widget.vreme != null
      ? Future.value(widget.vreme)
      : VremeService().trenutno(_sirinaLj, _dolzinaLj);

  @override
  void initState() {
    super.initState();
    // Pozdrav, dan/noč in odštevanje do zlate ure se osvežijo vsako minuto.
    _minuta = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() => _zdaj = widget.cas ?? DateTime.now());
    });
  }

  @override
  void dispose() {
    _minuta.cancel();
    super.dispose();
  }

  String get _nasvet {
    final danVLetu = _zdaj.difference(DateTime(_zdaj.year)).inDays;
    return _nasveti[danVLetu % _nasveti.length];
  }

  @override
  Widget build(BuildContext context) {
    final stanje = _StanjeDneva(
      _zdaj,
      SoncniCas.zaDan(_zdaj),
      SoncniCas.zaDan(DateTime(_zdaj.year, _zdaj.month, _zdaj.day + 1)),
    );
    final tema = Theme.of(context);
    final s = stanje.prikazani;

    return ClipRRect(
      borderRadius: BorderRadius.circular(Zaobljenost.glava),
      child: ColoredBox(
        color: tema.cardTheme.color ?? tema.colorScheme.surface,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Fotografija(
              noc: stanje.noc,
              pozdrav:
                  '${stanje.pozdrav}, '
                  '${widget.ime.isEmpty ? 'ribič' : widget.ime}',
              nasvet: _nasvet,
              vreme: _vreme,
            ),
            if (s != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Razmik.l,
                  Razmik.l,
                  Razmik.l,
                  0,
                ),
                child: _PotSonca(stanje: stanje, sonce: s),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Razmik.xl,
                Razmik.xl,
                Razmik.xl,
                Razmik.l,
              ),
              child: _Povzetek(
                tocke: widget.tocke,
                ulovov: widget.ulovov,
                kartic: widget.kartic,
                vsehKartic: widget.vsehKartic,
                onAlbum: widget.onAlbum,
              ),
            ),
          ],
        ),
      ),
    );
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
  final Future<Vreme?> vreme;

  const _Fotografija({
    required this.noc,
    required this.pozdrav,
    required this.nasvet,
    required this.vreme,
  });

  @override
  Widget build(BuildContext context) {
    final besedilo = Theme.of(context).textTheme;

    return LayoutBuilder(
      builder: (context, omejitve) => SizedBox(
        height: (omejitve.maxWidth * 0.52).clamp(190.0, 260.0),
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
            // Zatemnitev: podnevi zgoraj za berljiv pozdrav, ponoči nočno nebo.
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
                          Paleta.tolmun.withValues(alpha: 0.6),
                          Paleta.tolmun.withValues(alpha: 0),
                          Paleta.tolmun.withValues(alpha: 0.25),
                        ],
                  stops: noc ? null : const [0, 0.55, 1],
                ),
              ),
            ),

            // Pozdrav in nasvet zgoraj; ponoči desno luna.
            Positioned(
              left: Razmik.xl,
              right: noc ? 76 : Razmik.xl,
              top: Razmik.xl,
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
            if (noc)
              Positioned(
                right: Razmik.l,
                top: Razmik.l,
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

            // Vreme spodaj levo.
            Positioned(
              left: Razmik.xl,
              bottom: Razmik.l,
              child: FutureBuilder<Vreme?>(
                future: vreme,
                builder: (context, snap) => snap.data == null
                    ? const SizedBox.shrink()
                    : _VremePilula(snap.data!, noc: noc),
              ),
            ),
          ],
        ),
      ),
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
          color: Paleta.tolmun.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(100),
          border: Border.all(color: Paleta.naBarvi.withValues(alpha: 0.35)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(ikona, size: 18, color: noc ? Paleta.luna : Paleta.muha),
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
              style: besedilo.labelLarge?.copyWith(color: Paleta.naBarviBled),
            ),
          ],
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
/// pod obzorjem pa vzhod, trenutni čas in zahod – vsak pod svojo točko.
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

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Razmik.s),
      decoration: BoxDecoration(
        color: glavna.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(Zaobljenost.kartica),
      ),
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

          // Čas pod točko na obzorju (vzhod, zdaj, zahod).
          Widget cas(double x, String ura, String opis, {bool krepko = true}) {
            return Positioned(
              left: x - 40,
              width: 80,
              top: obzorje + Razmik.s,
              child: Column(
                children: [
                  Text(
                    ura,
                    style: besedilo.titleMedium?.copyWith(
                      fontWeight: krepko ? FontWeight.w800 : FontWeight.w600,
                      color: krepko ? null : glavna,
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
                'zdaj ${formatUra(stanje.zdaj)}. Zlata ura do '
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
                            style: besedilo.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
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
                  cas(
                    sredisce.dx,
                    formatUra(stanje.zdaj),
                    'zdaj',
                    krepko: false,
                  ),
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
      c.drawCircle(t, 3.5, Paint()..color = Paleta.naBarvi);
      c.drawCircle(
        t,
        3.5,
        Paint()
          ..color = zlato
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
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
