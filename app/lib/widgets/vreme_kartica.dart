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
///   3. sonce – vzhod, zahod in zlata ura (jantarna = "nagrada")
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
IconData _ikonaVremena(int koda) {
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
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // --- Vreme zdaj ---
          Row(
            children: [
              IkonaVKrogu(_ikonaVremena(v.koda), velikost: 56),
              const SizedBox(width: Razmik.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${v.temperatura.round()} °C',
                      style: besedilo.headlineMedium,
                    ),
                    Text(opis, style: besedilo.bodyMedium),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.air, size: 18, color: rb.nevtralno),
                      const SizedBox(width: Razmik.xs),
                      Text(
                        '${v.veter.round()} km/h',
                        style: besedilo.titleSmall,
                      ),
                    ],
                  ),
                  Text('veter', style: besedilo.labelSmall),
                ],
              ),
            ],
          ),
          const SizedBox(height: Razmik.l),

          // --- Ribolovna napoved ---
          _RibolovnaNapoved(indeks: v.ribolovniIndeks, opis: v.opisIndeksa),

          // --- Sonce in zlata ura ---
          if (imaSonce) ...[
            const SizedBox(height: Razmik.l),
            Divider(height: 1, color: rb.rob),
            const SizedBox(height: Razmik.l),
            Row(
              children: [
                Expanded(child: _Sonce(Icons.wb_twilight, 'Vzhod', v.vzhod!)),
                Expanded(
                  child: _Sonce(Icons.nights_stay_outlined, 'Zahod', v.zahod!),
                ),
              ],
            ),
            const SizedBox(height: Razmik.m),
            _ZlataUra(
              jutranja: v.jutranjaZlataUra!,
              vecerna: v.vecernaZlataUra!,
            ),
          ],

          const SizedBox(height: Razmik.m),
          Text('Vir: Open-Meteo.com', style: besedilo.labelSmall),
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

class _Sonce extends StatelessWidget {
  final IconData ikona;
  final String oznaka;
  final DateTime cas;
  const _Sonce(this.ikona, this.oznaka, this.cas);

  @override
  Widget build(BuildContext context) {
    final besedilo = Theme.of(context).textTheme;
    return Row(
      children: [
        IkonaVKrogu(ikona, velikost: 36),
        const SizedBox(width: Razmik.s),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(formatUra(cas), style: besedilo.titleMedium),
            Text(oznaka, style: besedilo.labelSmall),
          ],
        ),
      ],
    );
  }
}

/// Zlata ura – edini jantarni element kartice (po pravilih teme je jantarna
/// rezervirana za nagrade in zlato uro).
class _ZlataUra extends StatelessWidget {
  final (DateTime, DateTime) jutranja;
  final (DateTime, DateTime) vecerna;
  const _ZlataUra({required this.jutranja, required this.vecerna});

  String _obdobje((DateTime, DateTime) o) =>
      '${formatUra(o.$1)}–${formatUra(o.$2)}';

  @override
  Widget build(BuildContext context) {
    final rb = context.ribartes;
    final besedilo = Theme.of(context).textTheme;
    final slog = besedilo.bodySmall?.copyWith(color: rb.nagradaBesedilo);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Razmik.m,
        vertical: Razmik.s,
      ),
      decoration: BoxDecoration(
        color: rb.nagradaOzadje,
        borderRadius: BorderRadius.circular(Zaobljenost.gumb),
      ),
      child: Row(
        children: [
          Icon(Icons.auto_awesome, size: 18, color: rb.nagrada),
          const SizedBox(width: Razmik.s),
          Text(
            'Zlata ura',
            style: besedilo.titleSmall?.copyWith(color: rb.nagradaBesedilo),
          ),
          const Spacer(),
          Text('${_obdobje(jutranja)}  ·  ${_obdobje(vecerna)}', style: slog),
        ],
      ),
    );
  }
}

/// Ena vrstica za kartico na zemljevidu: ikona, temperatura, opis in
/// majhna lestvica ribolovne napovedi.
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
    return Row(
      children: [
        Icon(
          _ikonaVremena(vreme.koda),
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
        Semantics(
          label: 'Ribolovna napoved $indeks od 5',
          excludeSemantics: true,
          child: SizedBox(
            width: 64,
            child: _Lestvica(
              indeks: indeks,
              barva: _barvaNapovedi(context, indeks),
              visina: 4,
            ),
          ),
        ),
      ],
    );
  }
}
