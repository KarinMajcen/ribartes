import 'package:material_ui/material_ui.dart';

import '../data/slike_revirjev.dart';
import '../models/revir.dart';
import '../tema/tema.dart';
import '../utils/format.dart';
import '../widgets/reka_glava.dart';
import '../widgets/skupno.dart';
import '../widgets/vreme_kartica.dart';
import 'nakup_screen.dart';

/// Zaslon "Podrobnosti revirja" – pokriva US-04.
class RevirDetailScreen extends StatelessWidget {
  final Revir revir;
  const RevirDetailScreen({super.key, required this.revir});

  @override
  Widget build(BuildContext context) {
    final besedilo = Theme.of(context).textTheme;
    final slika = slikeRevirjev[revir.id];

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // Velika glava s fotografijo, ki se ob drsenju skrči v običajno vrstico.
          SliverAppBar(
            pinned: true,
            expandedHeight: 190,
            foregroundColor: Paleta.naBarvi,
            backgroundColor: barveReke(revir.reka).last,
            flexibleSpace: FlexibleSpaceBar(
              titlePadding: const EdgeInsetsDirectional.only(
                start: 56,
                bottom: 14,
                end: 16,
              ),
              title: Text(
                revir.ime,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Paleta.naBarvi,
                  fontWeight: FontWeight.bold,
                ),
              ),
              background: Hero(
                tag: 'revir-${revir.id}',
                child: RekaGlava(
                  reka: revir.reka,
                  visina: 260,
                  slika: slika?.pot,
                  zatemnitev: true,
                  otrok: slika != null
                      ? null
                      : Align(
                          alignment: const Alignment(0.85, -0.1),
                          child: Icon(
                            Icons.phishing,
                            size: 72,
                            color: Paleta.naBarvi.withValues(alpha: 0.35),
                          ),
                        ),
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: Odmik.zaslon.copyWith(top: Razmik.l),
            sliver: SliverList.list(
              children: [
                Text(
                  '${revir.reka} · ${revir.ribiskaDruzina}',
                  style: besedilo.titleMedium,
                ),
                const SizedBox(height: Razmik.s),
                Text(revir.opis),
                const SizedBox(height: Razmik.xl),

                if (revir.lat != null && revir.lng != null) ...[
                  const NaslovOdseka('Vreme ob revirju'),
                  VremeKartica(lat: revir.lat!, lng: revir.lng!),
                  const SizedBox(height: Razmik.xl),
                ],

                const NaslovOdseka('Vrste rib'),
                Wrap(
                  spacing: Razmik.s,
                  runSpacing: Razmik.s,
                  children: [
                    for (final v in revir.vrste)
                      Chip(
                        avatar: const Icon(Icons.phishing, size: 18),
                        label: Text(v),
                      ),
                  ],
                ),
                const SizedBox(height: Razmik.xl),

                const NaslovOdseka('Pravila revirja'),
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(Razmik.l),
                    child: Column(
                      children: [
                        for (final p in revir.pravila)
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: Razmik.xs,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.rule,
                                  size: 18,
                                  color: barveReke(revir.reka).last,
                                ),
                                const SizedBox(width: Razmik.s),
                                Expanded(child: Text(p)),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: Razmik.xl),

                const NaslovOdseka('Cene dovolilnic'),
                Row(
                  children: [
                    Expanded(child: _Cena('Dnevna', revir.cenaDnevna)),
                    const SizedBox(width: Razmik.s),
                    Expanded(child: _Cena('Tedenska', revir.cenaTedenska)),
                    const SizedBox(width: Razmik.s),
                    Expanded(child: _Cena('Letna', revir.cenaLetna)),
                  ],
                ),

                // Navedba avtorja fotografije – zahteva licence CC BY / BY-SA.
                if (slika != null) ...[
                  const SizedBox(height: Razmik.xl),
                  Text(
                    slika.navedba,
                    style: besedilo.labelSmall?.copyWith(
                      color: context.ribartes.nevtralno,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SpodnjiGumb(
        ikona: Icons.shopping_cart,
        besedilo: 'Kupi dovolilnico',
        onPressed: () => Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => NakupScreen(revir: revir))),
      ),
    );
  }
}

class _Cena extends StatelessWidget {
  final String vrsta;
  final double cena;
  const _Cena(this.vrsta, this.cena);

  @override
  Widget build(BuildContext context) {
    final besedilo = Theme.of(context).textTheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          vertical: Razmik.m,
          horizontal: Razmik.s,
        ),
        child: Column(
          children: [
            Text(vrsta, style: besedilo.bodySmall),
            const SizedBox(height: Razmik.xs),
            FittedBox(
              child: Text(
                formatCena(cena),
                style: besedilo.titleLarge?.copyWith(
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
