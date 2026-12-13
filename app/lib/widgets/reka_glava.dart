import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../tema/tema.dart';

/// Barvni preliv za vsako reko (barva vode, kot jo poznamo).
List<Color> barveReke(String reka) {
  switch (reka.toLowerCase()) {
    case 'soča':
      return const [Color(0xFF3FA796), Color(0xFF0E7C6B)]; // smaragdna
    case 'sava bohinjka':
      return const [Color(0xFF6FA3C2), Color(0xFF2E6A8E)]; // alpsko modra
    case 'krka':
      return const [Color(0xFF86A36B), Color(0xFF4C6B3A)]; // zelena
    case 'kolpa':
      return const [Color(0xFF5BAFA8), Color(0xFF2A7F7A)]; // topla turkizna
    case 'ljubljanica':
      return const [Color(0xFF99A383), Color(0xFF5C664C)]; // močvirsko olivna
    default:
      return const [Color(0xFF2BB5A0), Color(0xFF0D3B36)];
  }
}

/// Glava revirja – fotografija kraja ali, če je ni, barvni preliv z valovi.
/// Uporabljena na seznamu, na zemljevidu in v podrobnostih; zaradi skupnega
/// Hero taga se sličica ob tapu gladko razširi v glavo zaslona.
class RekaGlava extends StatelessWidget {
  final String reka;
  final double visina;
  final Widget? otrok;
  final BorderRadius zaobljenost;

  /// Pot do fotografije v assets (glej `slikeRevirjev`); null = samo preliv.
  final String? slika;

  /// Ali naj bo fotografija spodaj (in rahlo zgoraj) zatemnjena v barvo reke,
  /// da je bel naslov čez njo berljiv.
  final bool zatemnitev;

  const RekaGlava({
    super.key,
    required this.reka,
    this.visina = 72,
    this.otrok,
    this.zaobljenost = BorderRadius.zero,
    this.slika,
    this.zatemnitev = false,
  });

  @override
  Widget build(BuildContext context) {
    final barve = barveReke(reka);
    final preliv = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: barve,
        ),
      ),
      child: CustomPaint(painter: _MirniValovi()),
    );
    final pot = slika;

    return ClipRRect(
      borderRadius: zaobljenost,
      child: SizedBox(
        height: visina,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (pot == null)
              preliv
            else ...[
              Image.asset(
                pot,
                fit: BoxFit.cover,
                // Manjša različica v pomnilniku za majhne sličice.
                cacheWidth: visina < 120 ? 360 : null,
                errorBuilder: (_, _, _) => preliv,
              ),
              if (zatemnitev)
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0, 0.3, 0.55, 1],
                      colors: [
                        barve.last.withValues(alpha: 0.45),
                        barve.last.withValues(alpha: 0),
                        barve.last.withValues(alpha: 0),
                        barve.last.withValues(alpha: 0.85),
                      ],
                    ),
                  ),
                ),
            ],
            ?otrok,
          ],
        ),
      ),
    );
  }
}

class _MirniValovi extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    void val(double odDna, double amp, double faza, double prosojnost) {
      final pot = Path()..moveTo(0, s.height);
      for (double x = 0; x <= s.width; x += 4) {
        pot.lineTo(
          x,
          s.height -
              odDna +
              math.sin(x / s.width * 2 * math.pi * 2 + faza) * amp,
        );
      }
      pot
        ..lineTo(s.width, s.height)
        ..close();
      c.drawPath(
        pot,
        Paint()..color = Paleta.naBarvi.withValues(alpha: prosojnost),
      );
    }

    val(s.height * 0.35, 5, 0, 0.12);
    val(s.height * 0.2, 4, 2, 0.18);
  }

  @override
  bool shouldRepaint(_MirniValovi o) => false;
}
