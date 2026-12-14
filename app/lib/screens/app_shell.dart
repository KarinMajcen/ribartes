import 'package:material_ui/material_ui.dart';

import 'home_screen.dart';
import 'moje_dovolilnice_screen.dart';
import 'profil_screen.dart';
import 'revirji_screen.dart';
import 'ribji_album_screen.dart';

/// Ogrodje aplikacije po prijavi: spodnja navigacijska vrstica s petimi zavihki.
/// IndexedStack ohrani stanje vsakega zavihka (npr. iskanje v revirjih),
/// ko preklopiš drugam in nazaj.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  /// Zahteva za preklop zavihka od drugod (npr. z zaslona, ki je odprt nad
  /// ogrodjem – po nakupu dovolilnice preklopimo na "Dovolilnice").
  static final _zahteva = ValueNotifier<int?>(null);

  /// Preklopi na zavihek [zavihek] (glej [Zavihek]).
  static void pojdiNa(int zavihek) => _zahteva.value = zavihek;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _zavihek = 0;

  /// Zavihki, ki so bili že odprti. Ostali se zgradijo šele ob prvem
  /// obisku – hitrejši zagon in manj hkratnih poizvedb ob prijavi.
  final _obiskani = <int>{0};

  void _pojdiNa(int zavihek) => setState(() {
    _zavihek = zavihek;
    _obiskani.add(zavihek);
  });

  /// Zavihek, ki še ni bil odprt, je le prazen prostor.
  Widget _leni(int zavihek, Widget zaslon) =>
      _obiskani.contains(zavihek) ? zaslon : const SizedBox.shrink();

  @override
  void initState() {
    super.initState();
    AppShell._zahteva.addListener(_obZahtevi);
  }

  @override
  void dispose() {
    AppShell._zahteva.removeListener(_obZahtevi);
    super.dispose();
  }

  void _obZahtevi() {
    final z = AppShell._zahteva.value;
    if (z == null) return;
    _pojdiNa(z);
    // Ponastavimo, da isto zahtevo lahko pošljemo znova.
    AppShell._zahteva.value = null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _zavihek,
        children: [
          HomeScreen(onPojdiNa: _pojdiNa),
          _leni(Zavihek.revirji, const RevirjiScreen()),
          _leni(
            Zavihek.dovolilnice,
            MojeDovolilniceScreen(
              aktiven: _zavihek == Zavihek.dovolilnice,
              onKupi: () => _pojdiNa(Zavihek.revirji),
            ),
          ),
          _leni(Zavihek.album, const RibjiAlbumScreen()),
          _leni(Zavihek.profil, const ProfilScreen()),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _zavihek,
        onDestinationSelected: _pojdiNa,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Domov',
          ),
          NavigationDestination(
            icon: Icon(Icons.water_outlined),
            selectedIcon: Icon(Icons.water),
            label: 'Revirji',
          ),
          NavigationDestination(
            icon: Icon(Icons.qr_code_2_outlined),
            selectedIcon: Icon(Icons.qr_code_2),
            label: 'Dovolilnice',
          ),
          NavigationDestination(
            icon: Icon(Icons.photo_album_outlined),
            selectedIcon: Icon(Icons.photo_album),
            label: 'Album',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}

/// Indeksi zavihkov, da v kodi ne pišemo golih številk.
class Zavihek {
  static const domov = 0;
  static const revirji = 1;
  static const dovolilnice = 2;
  static const album = 3;
  static const profil = 4;
}
