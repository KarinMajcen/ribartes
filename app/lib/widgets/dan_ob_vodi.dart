import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/luna.dart';
import '../models/sonce.dart';
import '../tema/tema.dart';
import '../utils/format.dart';
import 'skupno.dart';
import 'vreme_kartica.dart';

/// Hitri pogled dneva – vsebina stranskega predala na domačem zaslonu
/// (od zgoraj navzdol):
///   1. naslov, datum in ura,
///   2. najboljši čas za ribolov – naslednja (ali trenutna) zlata ura,
///   3. pot sonca ([lok], lok z zlatima urama in odštevanjem),
///   4. vreme in ribolovna napoved (Ljubljana),
///   5. časovnica dneva – vzhod, zlati uri, poldne, zahod; pri vsakem,
///      ali je že minil, traja ali čez koliko bo,
///   6. dolžina dneva in lunina mena,
///   7. sonce jutri.
/// Po zahodu kaže jutrišnji dan (enako kot pot sonca na kartici).
class DanObVodi extends StatefulWidget {
  /// Pot sonca za trenutni čas (osveži se vsako minuto).
  final Widget Function(DateTime zdaj)? lok;

  /// Samo za teste in predogled: prikaz ob izbranem času namesto zdajšnjega.
  final DateTime? cas;

  /// Samo za teste: brez klica vremenskega API-ja.
  final bool vreme;

  const DanObVodi({super.key, this.lok, this.cas, this.vreme = true});

  @override
  State<DanObVodi> createState() => _DanObVodiState();
}

/// Vreme kaže za Ljubljano – isto mesto kot čase sonca.
const _sirinaLj = 46.05, _dolzinaLj = 14.51;

class _DanObVodiState extends State<DanObVodi> {
  Timer? _minuta;
  late DateTime _zdaj = widget.cas ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    _minuta = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() => _zdaj = widget.cas ?? DateTime.now());
    });
  }

  @override
  void dispose() {
    _minuta?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final besedilo = Theme.of(context).textTheme;
    final rb = context.ribartes;
    final zdaj = _zdaj;

    final danes = DateTime(zdaj.year, zdaj.month, zdaj.day);
    final sonceDanes = SoncniCas.zaDan(danes);
    // Po zahodu kažemo jutrišnji dan.
    final poZahodu = sonceDanes != null && !zdaj.isBefore(sonceDanes.zahod);
    final dan = poZahodu ? danes.add(const Duration(days: 1)) : danes;
    final sonce = poZahodu ? SoncniCas.zaDan(dan) : sonceDanes;
    final vceraj = SoncniCas.zaDan(dan.subtract(const Duration(days: 1)));
    final naslednji = SoncniCas.zaDan(dan.add(const Duration(days: 1)));
    final luna = LuninaMena.za(zdaj);

    final datum = MaterialLocalizations.of(context).formatFullDate(zdaj);
    final glavna = Theme.of(context).colorScheme.primary;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        Razmik.l,
        MediaQuery.paddingOf(context).top + Razmik.l,
        Razmik.l,
        Razmik.xxl,
      ),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // --- Naslov, datum in ura ---
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Razmik.xs),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Dan ob vodi',
                          style: besedilo.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          datum,
                          style: besedilo.bodyMedium?.copyWith(
                            color: rb.nevtralno,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Semantics(
                    label: 'Ura ${formatUra(zdaj)}',
                    excludeSemantics: true,
                    child: Text(
                      formatUra(zdaj),
                      style: besedilo.headlineMedium?.copyWith(
                        color: glavna,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // --- Najboljši čas za ribolov (najprej odgovor na "kdaj") ---
            if (sonce != null) ...[
              const SizedBox(height: Razmik.l),
              _NajboljsiCas(sonce: sonce, zdaj: zdaj),
            ],

            // --- Pot sonca ---
            if (widget.lok != null) ...[
              const SizedBox(height: Razmik.m),
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    Razmik.s,
                    Razmik.xs,
                    Razmik.s,
                    Razmik.s,
                  ),
                  child: widget.lok!(zdaj),
                ),
              ),
            ],

            // --- Vreme in ribolovna napoved ---
            if (widget.vreme) ...[
              const SizedBox(height: Razmik.m),
              const Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: EdgeInsets.all(Razmik.l),
                  child: VremeKartica(
                    lat: _sirinaLj,
                    lng: _dolzinaLj,
                    kompaktna: true,
                  ),
                ),
              ),
            ],
          ],
        ),

        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // --- Časovnica ---
            const SizedBox(height: Razmik.xl),
            NaslovOdseka(poZahodu ? 'Jutri ob vodi' : 'Danes ob vodi'),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  Razmik.m,
                  Razmik.s,
                  Razmik.l,
                  Razmik.s,
                ),
                child: sonce == null
                    ? const Text('Za ta dan časov sonca ni mogoče izračunati.')
                    : Column(
                        children: [
                          for (final (i, d) in _dogodki(sonce).indexed)
                            _VrsticaCasovnice(
                              dogodek: d,
                              zdaj: zdaj,
                              prva: i == 0,
                              zadnja: i == 4,
                            ),
                        ],
                      ),
              ),
            ),

            // --- Dolžina dneva in luna ---
            const SizedBox(height: Razmik.m),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _Ploscica(
                      ikona: Icons.wb_twilight,
                      naslov: 'Dolžina dneva',
                      vrednost: sonce == null
                          ? '–'
                          : _trajanje(_dolzina(sonce)),
                      opis: _primerjava(sonce, vceraj),
                    ),
                  ),
                  const SizedBox(width: Razmik.m),
                  Expanded(
                    child: _Ploscica(
                      ikona: Icons.nightlight_round,
                      naslov: 'Luna',
                      vrednost: _veliko(luna.ime),
                      opis: '${(luna.osvetljenost * 100).round()} % osvetljena',
                    ),
                  ),
                ],
              ),
            ),

            // --- Naslednji dan ---
            if (naslednji != null) ...[
              const SizedBox(height: Razmik.l),
              Row(
                children: [
                  Icon(Icons.event_outlined, size: 18, color: rb.nevtralno),
                  const SizedBox(width: Razmik.s),
                  Expanded(
                    child: Text(
                      '${poZahodu ? 'Pojutrišnjem' : 'Jutri'}: '
                      'vzhod ${formatUra(naslednji.vzhod)}, '
                      'zahod ${formatUra(naslednji.zahod)}',
                      style: besedilo.bodyMedium?.copyWith(color: rb.nevtralno),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ],
    );
  }

  /// Dogodki dneva po vrsti.
  List<_Dogodek> _dogodki(SoncniCas s) {
    final poldne = s.vzhod.add(
      Duration(seconds: s.zahod.difference(s.vzhod).inSeconds ~/ 2),
    );
    return [
      _Dogodek('Vzhod', Icons.wb_twilight, s.vzhod),
      _Dogodek(
        'Jutranja zlata ura',
        Icons.phishing,
        s.vzhod,
        konec: s.konecJutranjeZlateUre,
      ),
      _Dogodek('Sončno poldne', Icons.wb_sunny_outlined, poldne),
      _Dogodek(
        'Večerna zlata ura',
        Icons.phishing,
        s.zacetekVecerneZlateUre,
        konec: s.zahod,
      ),
      _Dogodek('Zahod', Icons.nights_stay_outlined, s.zahod),
    ];
  }

  static Duration _dolzina(SoncniCas s) => s.zahod.difference(s.vzhod);

  /// "+1 min od včeraj", "−2 min od včeraj" ali "enako kot včeraj".
  static String? _primerjava(SoncniCas? danes, SoncniCas? vceraj) {
    if (danes == null || vceraj == null) return null;
    final razlika = ((_dolzina(danes) - _dolzina(vceraj)).inSeconds / 60)
        .round();
    if (razlika == 0) return 'enako kot včeraj';
    return '${razlika > 0 ? '+' : '−'}${razlika.abs()} min od včeraj';
  }

  static String _veliko(String s) => s[0].toUpperCase() + s.substring(1);
}

/// "8 h 40 min" ali "36 min".
String _trajanje(Duration d) {
  final min = d.inMinutes;
  final h = min ~/ 60;
  return h > 0 ? '$h h ${min % 60} min' : '$min min';
}

/// Krajša oblika za časovnico, kjer je natančna ura že izpisana:
/// do ene ure na minuto natančno, sicer zaokroženo na cele ure.
String _trajanjeKratko(Duration d) {
  final min = d.inMinutes;
  return min < 60 ? '$min min' : '${(min + 30) ~/ 60} h';
}

/// Dogodek na časovnici; zlati uri imata začetek in konec.
class _Dogodek {
  final String naslov;
  final IconData ikona;
  final DateTime zacetek;
  final DateTime? konec;

  const _Dogodek(this.naslov, this.ikona, this.zacetek, {this.konec});

  bool get zlata => konec != null;
}

/// Vrstica časovnice: pika na navpični črti, ura, naslov in stanje
/// ("minilo", "še 24 min", "čez 2 h 5 min").
class _VrsticaCasovnice extends StatelessWidget {
  final _Dogodek dogodek;
  final DateTime zdaj;
  final bool prva;
  final bool zadnja;

  const _VrsticaCasovnice({
    required this.dogodek,
    required this.zdaj,
    required this.prva,
    required this.zadnja,
  });

  @override
  Widget build(BuildContext context) {
    final besedilo = Theme.of(context).textTheme;
    final glavna = Theme.of(context).colorScheme.primary;
    final rb = context.ribartes;
    final d = dogodek;

    final konec = d.konec ?? d.zacetek;
    final minilo = !zdaj.isBefore(konec);
    final traja = d.konec != null && !zdaj.isBefore(d.zacetek) && !minilo;
    final stanje = minilo
        ? 'minilo'
        : traja
        ? 'še ${_trajanjeKratko(konec.difference(zdaj))}'
        : 'čez ${_trajanjeKratko(d.zacetek.difference(zdaj))}';

    final barva = d.zlata ? rb.nagrada : glavna;
    final ura = d.konec == null
        ? formatUra(d.zacetek)
        : '${formatUra(d.zacetek)}–${formatUra(d.konec!)}';
    final crta = rb.rob;

    return Semantics(
      label: '${d.naslov} $ura, $stanje',
      excludeSemantics: true,
      child: Opacity(
        opacity: minilo ? 0.5 : 1,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Pika na navpični črti
              SizedBox(
                width: 24,
                child: Column(
                  children: [
                    Expanded(
                      child: VerticalDivider(
                        width: 2,
                        thickness: 2,
                        color: prva ? Colors.transparent : crta,
                      ),
                    ),
                    Container(
                      width: traja ? 14 : 10,
                      height: traja ? 14 : 10,
                      decoration: BoxDecoration(
                        color: minilo ? crta : barva,
                        shape: BoxShape.circle,
                        border: traja
                            ? Border.all(
                                color: rb.nagradaOzadje,
                                width: 3,
                                strokeAlign: BorderSide.strokeAlignOutside,
                              )
                            : null,
                      ),
                    ),
                    Expanded(
                      child: VerticalDivider(
                        width: 2,
                        thickness: 2,
                        color: zadnja ? Colors.transparent : crta,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Razmik.m),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: Razmik.s),
                  child: Row(
                    children: [
                      Icon(d.ikona, size: 20, color: barva),
                      const SizedBox(width: Razmik.s),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              d.naslov,
                              style: besedilo.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              ura,
                              style: besedilo.bodyMedium?.copyWith(
                                color: d.zlata
                                    ? rb.nagradaBesedilo
                                    : rb.nevtralno,
                                fontWeight: d.zlata ? FontWeight.w700 : null,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: Razmik.s),
                      // Pri povečanem besedilu (nastavitve telefona) se
                      // stanje prelomi, namesto da bi se vrstica prelila.
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.sizeOf(context).width * 0.3,
                        ),
                        child: Text(
                          stanje,
                          textAlign: TextAlign.end,
                          style: besedilo.labelLarge?.copyWith(
                            color: traja
                                ? rb.nagradaBesedilo
                                : minilo
                                ? rb.nevtralno
                                : glavna,
                            fontWeight: FontWeight.w700,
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
      ),
    );
  }
}

/// Bela ploščica s tankim robom: ikona, naslov, velika vrednost, opis.
class _Ploscica extends StatelessWidget {
  final IconData ikona;
  final String naslov;
  final String vrednost;
  final String? opis;

  const _Ploscica({
    required this.ikona,
    required this.naslov,
    required this.vrednost,
    this.opis,
  });

  @override
  Widget build(BuildContext context) {
    final besedilo = Theme.of(context).textTheme;
    final rb = context.ribartes;
    return Container(
      padding: const EdgeInsets.all(Razmik.l),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color ?? Paleta.kamen,
        borderRadius: BorderRadius.circular(Zaobljenost.kartica),
        border: Border.all(color: rb.rob),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                ikona,
                size: 16,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: Razmik.xs + 2),
              Flexible(
                child: Text(
                  naslov,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: besedilo.labelMedium?.copyWith(color: rb.nevtralno),
                ),
              ),
            ],
          ),
          const SizedBox(height: Razmik.xs),
          Text(
            vrednost,
            style: besedilo.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          if (opis != null)
            Text(
              opis!,
              style: besedilo.bodySmall?.copyWith(color: rb.nevtralno),
            ),
        ],
      ),
    );
  }
}

/// Poudarjena kartica "Najboljši čas za ribolov": naslednja zlata ura
/// prikazanega dne (ali trenutna, če že traja). Jantarna, ker je zlata ura.
class _NajboljsiCas extends StatelessWidget {
  final SoncniCas sonce;
  final DateTime zdaj;

  const _NajboljsiCas({required this.sonce, required this.zdaj});

  @override
  Widget build(BuildContext context) {
    final besedilo = Theme.of(context).textTheme;
    final rb = context.ribartes;

    // Prva zlata ura, ki še ni minila.
    final ure = [
      ('jutranja zlata ura', sonce.vzhod, sonce.konecJutranjeZlateUre),
      ('večerna zlata ura', sonce.zacetekVecerneZlateUre, sonce.zahod),
    ];
    final izbrana = ure.where((u) => zdaj.isBefore(u.$3)).firstOrNull;
    if (izbrana == null) return const SizedBox.shrink();
    final (ime, od, ob) = izbrana;
    final traja = !zdaj.isBefore(od);
    final jutri = od.day != zdaj.day;

    final naslov = traja ? 'Zlata ura je zdaj!' : 'Najboljši čas za ribolov';
    final opis = traja
        ? 'še ${_trajanje(ob.difference(zdaj))} – hitro k vodi'
        : '${jutri ? 'jutri, ' : ''}$ime · čez ${_trajanje(od.difference(zdaj))}';

    return Semantics(
      label: '$naslov: ${formatUra(od)} do ${formatUra(ob)}, $opis',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.all(Razmik.l),
        decoration: BoxDecoration(
          color: rb.nagradaOzadje,
          borderRadius: BorderRadius.circular(Zaobljenost.kartica),
          border: Border.all(color: rb.nagrada.withValues(alpha: 0.5)),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: rb.nagrada,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.phishing,
                color: Paleta.naBarvi,
                size: 24,
              ),
            ),
            const SizedBox(width: Razmik.m),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    naslov,
                    style: besedilo.labelMedium?.copyWith(
                      color: rb.nagradaBesedilo,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '${formatUra(od)} – ${formatUra(ob)}',
                    style: besedilo.titleLarge?.copyWith(
                      color: rb.nagradaBesedilo,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    opis,
                    style: besedilo.bodySmall?.copyWith(
                      color: rb.nagradaBesedilo,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
