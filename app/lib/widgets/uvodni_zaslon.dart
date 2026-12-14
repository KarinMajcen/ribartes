import 'package:material_ui/material_ui.dart';

import '../tema/tema.dart';

/// Uvodni zaslon ob zagonu: brez animacije, na enobarvni zeleni podlagi
/// (enaki kot sistemski zagonski zaslon in ozadje ikone) le ime aplikacije
/// in slogan. Ko je stanje prijave znano, ga [AuthGate] zamenja s prijavo
/// ali aplikacijo.
class UvodniZaslon extends StatelessWidget {
  const UvodniZaslon({super.key});

  @override
  Widget build(BuildContext context) {
    final besedilo = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: Paleta.soca,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'RIBARTes',
              style: besedilo.displayMedium?.copyWith(
                color: Paleta.naBarvi,
                fontWeight: FontWeight.w900,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: Razmik.xs),
            Text(
              'Lovim, torej sem',
              style: besedilo.titleMedium?.copyWith(
                color: Paleta.naBarviBled,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
