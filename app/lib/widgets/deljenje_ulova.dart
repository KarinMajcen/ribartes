import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../models/ulov.dart';
import '../services/deljenje_service.dart';
import '../tema/tema.dart';
import '../utils/format.dart';

/// Predogled kartice ulova z gumbom »Deli« (US-17). Ribič vidi natanko
/// sliko, ki jo bo delil.
Future<void> pokaziDeljenjeUlova(BuildContext context, Ulov ulov) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _PredogledDeljenja(ulov),
  );
}

class _PredogledDeljenja extends StatefulWidget {
  final Ulov ulov;
  const _PredogledDeljenja(this.ulov);

  @override
  State<_PredogledDeljenja> createState() => _PredogledDeljenjaState();
}

class _PredogledDeljenjaState extends State<_PredogledDeljenja> {
  final _kartica = GlobalKey();
  bool _deli = false;

  Future<void> _deliKartico() async {
    setState(() => _deli = true);
    final sporocila = ScaffoldMessenger.of(context);
    try {
      final obroba =
          _kartica.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      // Trikratna ločljivost: ostra slika tudi na velikih zaslonih.
      final slika = await obroba.toImage(pixelRatio: 3);
      final png = await slika.toByteData(format: ui.ImageByteFormat.png);
      final u = widget.ulov;
      await DeljenjeService.deliSliko(
        png!.buffer.asUint8List(),
        besedilo:
            'Moj ulov: ${u.vrstaIme}, ${u.dolzinaCm.toStringAsFixed(0)} cm'
            '${u.spuscena ? ' – vrnjena v reko' : ''} 🎣 #RIBARTes',
      );
    } catch (_) {
      sporocila.showSnackBar(
        const SnackBar(content: Text('Deljenje ni uspelo. Poskusi znova.')),
      );
    } finally {
      if (mounted) setState(() => _deli = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Drsno: tudi ležeče in na majhnih zaslonih se vse vidi.
    return SafeArea(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Razmik.xl, 0, Razmik.xl, Razmik.l),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Kartica ima vedno enako širino – slika je enaka na
              // telefonu in tablici.
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 360),
                  child: RepaintBoundary(
                    key: _kartica,
                    child: KarticaUlova(widget.ulov),
                  ),
                ),
              ),
              const SizedBox(height: Razmik.l),
              FilledButton.icon(
                icon: _deli
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.share),
                label: const Text('Deli ulov'),
                onPressed: _deli ? null : _deliKartico,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kartica ulova za deljenje: fotografija (ali preliv z ribo), vrsta,
/// dolžina, revir in datum, spodaj znak RIBARTes. Vedno v svetlih barvah
/// znamke, ne glede na temni način telefona – slika je za druge.
class KarticaUlova extends StatelessWidget {
  final Ulov ulov;
  const KarticaUlova(this.ulov, {super.key});

  @override
  Widget build(BuildContext context) {
    final besedilo = Theme.of(context).textTheme;
    final u = ulov;
    final pot = u.fotoPot;
    final podrobnosti = [
      if (u.tezaKg != null) '${u.tezaKg!.toStringAsFixed(1)} kg',
      if (u.revirIme != null) u.revirIme!,
      formatDatum(u.datum),
    ].join(' · ');

    final nadomestek = DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Paleta.socaSvetla, Paleta.soca],
        ),
      ),
      child: Center(
        child: Icon(
          Icons.phishing,
          size: 96,
          color: Paleta.naBarvi.withValues(alpha: 0.5),
        ),
      ),
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(Zaobljenost.kartica),
      child: ColoredBox(
        color: Paleta.tolmun,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 4 / 3,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (pot == null)
                    nadomestek
                  else
                    Image.file(
                      File(pot),
                      fit: BoxFit.cover,
                      cacheWidth: 1080,
                      errorBuilder: (_, _, _) => nadomestek,
                    ),
                  if (u.spuscena)
                    Positioned(
                      top: Razmik.m,
                      left: Razmik.m,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Razmik.s,
                          vertical: Razmik.xs,
                        ),
                        decoration: BoxDecoration(
                          color: Paleta.tolmun.withValues(alpha: 0.75),
                          borderRadius: BorderRadius.circular(
                            Zaobljenost.majhna,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.eco,
                              size: 16,
                              color: Paleta.naBarvi,
                            ),
                            const SizedBox(width: Razmik.xs),
                            Text(
                              'Vrnjena v reko',
                              style: besedilo.labelMedium?.copyWith(
                                color: Paleta.naBarvi,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Razmik.l,
                Razmik.m,
                Razmik.l,
                Razmik.m,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Flexible(
                        child: Text(
                          u.vrstaIme,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: besedilo.headlineSmall?.copyWith(
                            color: Paleta.naBarvi,
                          ),
                        ),
                      ),
                      const SizedBox(width: Razmik.s),
                      Text(
                        '${u.dolzinaCm.toStringAsFixed(0)} cm',
                        style: besedilo.headlineSmall?.copyWith(
                          color: Paleta.socaSvetla,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    podrobnosti,
                    style: besedilo.bodySmall?.copyWith(
                      color: Paleta.naBarviBled,
                    ),
                  ),
                  const SizedBox(height: Razmik.m),
                  Row(
                    children: [
                      const Icon(
                        Icons.phishing,
                        size: 18,
                        color: Paleta.naBarvi,
                      ),
                      const SizedBox(width: Razmik.xs),
                      Text(
                        'RIBARTes',
                        style: besedilo.titleSmall?.copyWith(
                          color: Paleta.naBarvi,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(width: Razmik.m),
                      Expanded(
                        child: Text(
                          'Lovim, torej sem',
                          textAlign: TextAlign.end,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: besedilo.bodySmall?.copyWith(
                            color: Paleta.naBarviBled,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ),
                    ],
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
