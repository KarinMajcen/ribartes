import 'package:material_ui/material_ui.dart';

import '../tema/tema.dart';
import 'prazno_stanje.dart';

/// Skupni gradniki, ki jih uporabljajo vsi zasloni. Tako so naslovi odsekov,
/// ikone, napake in spodnji gumbi povsod enaki (sistem "Bistra voda").

/// Naslov odseka na zaslonu, po želji s podnaslovom in dejanjem desno.
/// [majhen] je za oznake korakov v obrazcih (npr. "Vrsta dovolilnice").
class NaslovOdseka extends StatelessWidget {
  final String besedilo;
  final String? podnaslov;
  final String? akcija;
  final VoidCallback? onAkcija;
  final bool majhen;

  const NaslovOdseka(
    this.besedilo, {
    super.key,
    this.podnaslov,
    this.akcija,
    this.onAkcija,
    this.majhen = false,
  });

  @override
  Widget build(BuildContext context) {
    final slog = Theme.of(context).textTheme;
    // Enak razmik pod naslovom z akcijo ali brez nje: gumb akcije je
    // zgoščen, da vrstice ne poviša (sicer je pod naslovom z gumbom
    // opazno več prostora kot pod naslovom brez njega).
    return Padding(
      padding: const EdgeInsets.only(bottom: Razmik.m),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  besedilo,
                  style: majhen ? slog.titleMedium : slog.titleLarge,
                ),
                if (podnaslov != null) ...[
                  const SizedBox(height: Razmik.xs),
                  Text(podnaslov!, style: slog.bodySmall),
                ],
              ],
            ),
          ),
          if (akcija != null)
            TextButton(
              onPressed: onAkcija,
              style: TextButton.styleFrom(
                // Dotikalna površina vsaj 48 × 48 dp (NFR-12), čeprav je
                // gumb na videz nižji.
                tapTargetSize: MaterialTapTargetSize.padded,
                visualDensity: VisualDensity.compact,
                minimumSize: const Size(48, 32),
                padding: const EdgeInsets.symmetric(horizontal: Razmik.s),
              ),
              child: Text(akcija!),
            ),
        ],
      ),
    );
  }
}

/// Ikona v zaobljenem kvadratu z rahlo obarvanim ozadjem – začetek vrstic
/// v seznamih in ploščic (dovolilnice, gostilne, rezervacije …).
class IkonaVKrogu extends StatelessWidget {
  final IconData ikona;
  final Color? barva;
  final double velikost;

  const IkonaVKrogu(this.ikona, {super.key, this.barva, this.velikost = 44});

  @override
  Widget build(BuildContext context) {
    final b = barva ?? Theme.of(context).colorScheme.primary;
    return Container(
      width: velikost,
      height: velikost,
      decoration: BoxDecoration(
        color: b.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(Zaobljenost.gumb),
      ),
      child: Icon(ikona, color: b, size: velikost * 0.55),
    );
  }
}

/// Sporočilo o napaki v obrazcu (npr. "Napačna e-pošta ali geslo.").
class SporociloNapake extends StatelessWidget {
  final String besedilo;
  const SporociloNapake(this.besedilo, {super.key});

  @override
  Widget build(BuildContext context) {
    final napaka = context.ribartes.napaka;
    return Container(
      padding: const EdgeInsets.all(Razmik.m),
      decoration: BoxDecoration(
        color: napaka.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(Zaobljenost.gumb),
        border: Border.all(color: napaka.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: napaka, size: 20),
          const SizedBox(width: Razmik.s),
          Expanded(
            child: Text(
              besedilo,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: napaka, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

/// Glavni gumb na dnu zaslona (Plačaj, Rezerviraj, Shrani …).
/// Med nalaganjem namesto ikone kaže vrtavko in je onemogočen.
class SpodnjiGumb extends StatelessWidget {
  final IconData ikona;
  final String besedilo;
  final VoidCallback? onPressed;
  final bool nalaganje;

  const SpodnjiGumb({
    super.key,
    required this.ikona,
    required this.besedilo,
    required this.onPressed,
    this.nalaganje = false,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          Razmik.l,
          Razmik.s,
          Razmik.l,
          Razmik.l,
        ),
        child: FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          icon: nalaganje ? const Vrtavka() : Icon(ikona),
          label: Text(besedilo),
          onPressed: nalaganje ? null : onPressed,
        ),
      ),
    );
  }
}

/// Majhna vrtavka za gumbe med nalaganjem.
class Vrtavka extends StatelessWidget {
  const Vrtavka({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox(
    width: 20,
    height: 20,
    child: CircularProgressIndicator(strokeWidth: 2),
  );
}

/// Nalaganje celotnega zaslona ali odseka.
class Nalaganje extends StatelessWidget {
  const Nalaganje({super.key});

  @override
  Widget build(BuildContext context) => const Center(
    child: Padding(
      padding: EdgeInsets.all(Razmik.xl),
      child: CircularProgressIndicator(),
    ),
  );
}

/// Napaka pri nalaganju podatkov – enaka na vseh zaslonih.
class NapakaNalaganja extends StatelessWidget {
  /// Kaj se ni naložilo, npr. "Revirjev".
  final String kaj;
  const NapakaNalaganja(this.kaj, {super.key});

  @override
  Widget build(BuildContext context) => PraznoStanje(
    ikona: Icons.cloud_off,
    naslov: '$kaj ni bilo mogoče naložiti',
    razlaga: 'Preveri povezavo in poskusi znova.',
  );
}
