import 'package:material_ui/material_ui.dart';

import '../models/vreme.dart';
import '../services/vreme_service.dart';
import '../tema/tema.dart';
import '../utils/format.dart';
import 'skupno.dart';

/// Kartica s trenutnim vremenom ob revirju in ribolovno napovedjo.
///
/// Zgradba (od zgoraj navzdol):
///   1. vreme zdaj – ikona, temperatura, opis in veter
///   2. ribolovna napoved – lestvica s 5 deli v pomenski barvi
///   3. sonce – vzhod in zahod, pod vsakim njegova zlata ura (jantarna)
class VremeKartica extends StatefulWidget {
  final double lat;
  final double lng;
  final bool kompaktna;

  const VremeKartica({
    super.key,
    required this.lat,
    required this.lng,
    this.kompaktna = false,
  });

  @override
  State<VremeKartica> createState() => _VremeKarticaState();
}

class _VremeKarticaState extends State<VremeKartica> {
  late Future<Vreme?> _vreme = VremeService().trenutno(widget.lat, widget.lng);

  @override
  void didUpdateWidget(VremeKartica star) {
    super.didUpdateWidget(star);
    if (star.lat != widget.lat || star.lng != widget.lng) {
      _vreme = VremeService().trenutno(widget.lat, widget.lng);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Vreme?>(
      future: _vreme,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return widget.kompaktna
              ? const _KompaktnaVrstica.nalaganje()
              : const _OkvirKartice(
                  child: Row(
                    children: [
                      Vrtavka(),
                      SizedBox(width: Razmik.m),
                      Text('Nalagam vreme …'),
                    ],
                  ),
                );
        }
        final v = snap.data;
        if (v == null) {
          return widget.kompaktna
              ? const _KompaktnaVrstica.napaka()
              : _OkvirKartice(
                  child: Row(
                    children: [
                      IkonaVKrogu(
                        Icons.cloud_off,
                        barva: context.ribartes.nevtralno,
                      ),
                      const SizedBox(width: Razmik.m),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Vreme trenutno ni na voljo',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            Text(
                              'Preveri internetno povezavo.',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
        }

        if (widget.kompaktna) return _KompaktnaVrstica(v);
        return _PolnaKartica(v);
      },
    );
  }
}

// ───────────────────────────────────────────────────────── sestavni deli

/// WMO koda vremena → Material ikona (enoten slog namesto emojijev).
/// Uporablja jo tudi glava domačega zaslona.
IconData ikonaVremena(int koda) {
  if (koda == 0) return Icons.wb_sunny_outlined;
  if (koda <= 2) return Icons.filter_drama_outlined;
  if (koda == 3) return Icons.cloud_outlined;
  if (koda == 45 || koda == 48) return Icons.foggy;
  if (koda >= 51 && koda <= 57) return Icons.grain;
  if (koda >= 61 && koda <= 67) return Icons.water_drop_outlined;
  if (koda >= 71 && koda <= 77) return Icons.ac_unit;
  if (koda >= 80 && koda <= 82) return Icons.water_drop_outlined;
  if (koda == 85 || koda == 86) return Icons.ac_unit;
  if (koda >= 95) return Icons.thunderstorm_outlined;
  return Icons.thermostat;
}

/// Barva ribolovne napovedi: slabo = rdeča, bolj tako = jantarna (opozorilo),
/// solidno = glavna barva, dobro in odlično = zelena.
Color _barvaNapovedi(BuildContext context, int indeks) {
  final rb = context.ribartes;
  return switch (indeks) {
    1 => rb.napaka,
    2 => rb.opozorilo,
    3 => Theme.of(context).colorScheme.primary,
    _ => rb.uspeh,
  };
}

/// Bela kartica s tankim robom in enotnim notranjim odmikom.
class _OkvirKartice extends StatelessWidget {
  final Widget child;
  const _OkvirKartice({required this.child});

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(padding: const EdgeInsets.all(Razmik.l), child: child),
  );
}

class _PolnaKartica extends StatelessWidget {
  final Vreme v;
  const _PolnaKartica(this.v);

  @override
  Widget build(BuildContext context) {
    final besedilo = Theme.of(context).textTheme;
    final rb = context.ribartes;
    final (_, opis) = v.opis;
    final imaSonce = v.vzhod != null && v.zahod != null;

    return _OkvirKartice(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // --- Vreme zdaj: veter je del opisa, brez ločenega stolpca ---
          Row(
            children: [
              IkonaVKrogu(ikonaVremena(v.koda), velikost: 48),
              const SizedBox(width: Razmik.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${v.temperatura.round()} °C',
                      style: besedilo.headlineMedium,
                    ),
                    Text(
                      '$opis · veter ${v.veter.round()} km/h',
                      style: besedilo.bodyMedium?.copyWith(color: rb.nevtralno),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: Razmik.xl),

          // --- Ribolovna napoved ---
          _RibolovnaNapoved(indeks: v.ribolovniIndeks, opis: v.opisIndeksa),

          // --- Sonce: vzhod in zahod, pod vsakim njegova zlata ura ---
          if (imaSonce) ...[
            const SizedBox(height: Razmik.l),
            Divider(height: 1, color: rb.rob),
            const SizedBox(height: Razmik.l),
            IntrinsicHeight(
              child: Row(
                children: [
                  Expanded(
                    child: _Sonce(
                      oznaka: 'Vzhod',
                      cas: v.vzhod!,
                      zlataUra:
                          'zlata ura do ${formatUra(v.jutranjaZlataUra!.$2)}',
                    ),
                  ),
                  VerticalDivider(width: Razmik.xl, color: rb.rob),
                  Expanded(
                    child: _Sonce(
                      oznaka: 'Zahod',
                      cas: v.zahod!,
                      zlataUra:
                          'zlata ura od ${formatUra(v.vecernaZlataUra!.$1)}',
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: Razmik.l),
          Text(
            'Vir: Open-Meteo.com',
            textAlign: TextAlign.end,
            style: besedilo.labelSmall?.copyWith(color: rb.nevtralno),
          ),
        ],
      ),
    );
  }
}

/// "Ribolovna napoved" z oceno desno in lestvico s petimi deli pod njo.
class _RibolovnaNapoved extends StatelessWidget {
  final int indeks; // 1..5
  final String opis;
  const _RibolovnaNapoved({required this.indeks, required this.opis});

  @override
  Widget build(BuildContext context) {
    final besedilo = Theme.of(context).textTheme;
    final barva = _barvaNapovedi(context, indeks);

    return Semantics(
      label: 'Ribolovna napoved $indeks od 5: $opis',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text('Ribolovna napoved', style: besedilo.labelMedium),
              const SizedBox(width: Razmik.s),
              Expanded(
                child: Text(
                  opis,
                  textAlign: TextAlign.end,
                  style: besedilo.titleSmall?.copyWith(color: barva),
                ),
              ),
            ],
          ),
          const SizedBox(height: Razmik.s),
          _Lestvica(indeks: indeks, barva: barva, visina: 6),
        ],
      ),
    );
  }
}

/// Pet zaobljenih delov; prvih [indeks] je obarvanih.
class _Lestvica extends StatelessWidget {
  final int indeks;
  final Color barva;
  final double visina;
  const _Lestvica({
    required this.indeks,
    required this.barva,
    required this.visina,
  });

  @override
  Widget build(BuildContext context) {
    final prazno = context.ribartes.rob;
    return Row(
      children: [
        for (var i = 0; i < 5; i++) ...[
          if (i > 0) SizedBox(width: visina < 6 ? 2 : Razmik.xs),
          Expanded(
            child: Container(
              height: visina,
              decoration: BoxDecoration(
                color: i < indeks ? barva : prazno,
                borderRadius: BorderRadius.circular(visina),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Vzhod ali zahod: oznaka, ura in pod njo pripadajoča zlata ura.
/// Zlata ura je edini jantarni element kartice (jantarna = nagrada, zlata ura).
class _Sonce extends StatelessWidget {
  final String oznaka;
  final DateTime cas;
  final String zlataUra;
  const _Sonce({
    required this.oznaka,
    required this.cas,
    required this.zlataUra,
  });

  @override
  Widget build(BuildContext context) {
    final besedilo = Theme.of(context).textTheme;
    final rb = context.ribartes;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          oznaka,
          style: besedilo.labelMedium?.copyWith(color: rb.nevtralno),
        ),
        Text(formatUra(cas), style: besedilo.titleLarge),
        const SizedBox(height: Razmik.xs),
        Row(
          children: [
            Icon(Icons.auto_awesome, size: 14, color: rb.nagrada),
            const SizedBox(width: Razmik.xs),
            Flexible(
              child: Text(
                zlataUra,
                style: besedilo.bodySmall?.copyWith(color: rb.nagradaBesedilo),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Ena vrstica za kartico na zemljevidu: ikona, temperatura, opis in
/// ribolovna napoved (napis "Ribolov: Dobro" nad majhno lestvico).
class _KompaktnaVrstica extends StatelessWidget {
  final Vreme? v;
  final bool _napaka;

  const _KompaktnaVrstica(Vreme this.v) : _napaka = false;
  const _KompaktnaVrstica.nalaganje() : v = null, _napaka = false;
  const _KompaktnaVrstica.napaka() : v = null, _napaka = true;

  @override
  Widget build(BuildContext context) {
    final besedilo = Theme.of(context).textTheme;
    final vreme = v;
    if (vreme == null) {
      return Row(
        children: [
          _napaka
              ? Icon(
                  Icons.cloud_off,
                  size: 18,
                  color: context.ribartes.nevtralno,
                )
              : const SizedBox(width: 18, height: 18, child: Vrtavka()),
          const SizedBox(width: Razmik.s),
          Text(
            _napaka ? 'Vreme ni na voljo' : 'Nalagam vreme …',
            style: besedilo.bodySmall,
          ),
        ],
      );
    }

    final (_, opis) = vreme.opis;
    final indeks = vreme.ribolovniIndeks;
    final barva = _barvaNapovedi(context, indeks);
    return Row(
      children: [
        Icon(
          ikonaVremena(vreme.koda),
          size: 20,
          color: Theme.of(context).colorScheme.primary,
        ),
        const SizedBox(width: Razmik.s),
        Expanded(
          child: Text(
            '${vreme.temperatura.round()} °C · $opis',
            style: besedilo.bodyMedium,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: Razmik.s),
        // Lestvica z napisom, da je jasno, kaj pomeni.
        Semantics(
          label: 'Ribolovna napoved $indeks od 5: ${vreme.opisIndeksa}',
          excludeSemantics: true,
          child: SizedBox(
            width: 92,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      const TextSpan(text: 'Ribolov: '),
                      TextSpan(
                        // Samo ocena brez dodatka ("Odlično – hitro k vodi!").
                        text: vreme.opisIndeksa.split(' – ').first,
                        style: TextStyle(color: barva),
                      ),
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: besedilo.labelSmall,
                ),
                const SizedBox(height: Razmik.xs),
                _Lestvica(indeks: indeks, barva: barva, visina: 4),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
