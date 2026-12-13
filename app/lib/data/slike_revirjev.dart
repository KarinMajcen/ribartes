/// Fotografije revirjev (v `assets/revirji/`, delujejo tudi brez povezave).
///
/// Vse so z Wikimedia Commons pod prostimi licencami; CC BY in CC BY-SA
/// zahtevata navedbo avtorja in licence, zato ju prikažemo v podrobnostih
/// revirja.
class SlikaRevirja {
  final String pot;
  final String avtor;
  final String licenca;

  const SlikaRevirja(this.pot, {required this.avtor, required this.licenca});

  /// Navedba vira, npr. "Foto: Simon Wa, CC BY 2.0, Wikimedia Commons".
  String get navedba => 'Foto: $avtor, $licenca, Wikimedia Commons';
}

/// Ključ je id dokumenta v zbirki "revirji".
const slikeRevirjev = <String, SlikaRevirja>{
  // commons.wikimedia.org/wiki/File:Soča_in_Tolmin_(8888689406).jpg
  'soca-tolmin': SlikaRevirja(
    'assets/revirji/soca-tolmin.jpg',
    avtor: 'Darren Glanville',
    licenca: 'CC BY-SA 2.0',
  ),
  // commons.wikimedia.org/wiki/File:Sava_Bohinjka_River_(42613772802).jpg
  'sava-bohinjka': SlikaRevirja(
    'assets/revirji/sava-bohinjka.jpg',
    avtor: 'aiva.',
    licenca: 'CC BY 2.0',
  ),
  // commons.wikimedia.org/wiki/File:Žužemberk_Castle_(9528139467).jpg
  'krka-zuzemberk': SlikaRevirja(
    'assets/revirji/krka-zuzemberk.jpg',
    avtor: 'Simon Wa',
    licenca: 'CC BY 2.0',
  ),
  // commons.wikimedia.org/wiki/File:Kolpa_river,_Slovenia_(14455573550).jpg
  'kolpa-vinica': SlikaRevirja(
    'assets/revirji/kolpa-vinica.jpg',
    avtor: 'Rok Hodej',
    licenca: 'CC BY 2.0',
  ),
  // commons.wikimedia.org/wiki/File:Mala_Ljubljanica_in_Veliki_Mocilnik_02.jpg
  'ljubljanica-vrhnika': SlikaRevirja(
    'assets/revirji/ljubljanica-vrhnika.jpg',
    avtor: 'Ajznponar',
    licenca: 'CC0',
  ),
};
