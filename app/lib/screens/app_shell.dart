import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/dovolilnica.dart';
import '../services/dovolilnica_service.dart';
import '../services/obvestila_service.dart';
import 'dovolilnica_qr_screen.dart';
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
  /// Skriti zavihki ostanejo v drevesu (IndexedStack), zato jim izklopimo
  /// animacije Hero: sicer imata gumba »Nov ulov« na Domov in v Albumu isto
  /// oznako in prehod na nov zaslon javi napako.
  Widget _leni(int zavihek, Widget zaslon) => HeroMode(
    enabled: zavihek == _zavihek,
    child: _obiskani.contains(zavihek) ? zaslon : const SizedBox.shrink(),
  );

  final _obvestila = ObvestilaService.instance;

  /// Opomniki (US-14) sledijo dovolilnicam: nova, potekla ali kupljena na
  /// drugem telefonu – načrt se obnovi sam (deljen tok, brez dodatnega branja).
  /// Starejše veljavne dovolilnice ob tem dobijo kratko kodo za čuvaja.
  StreamSubscription<List<Dovolilnica>>? _dovolilnice;
  final _dovolilniceService = DovolilnicaService();

  @override
  void initState() {
    super.initState();
    AppShell._zahteva.addListener(_obZahtevi);
    _obvestila.odpri.addListener(_obDotikuObvestila);
    _dovolilnice = _dovolilniceService.mojeDovolilnice().listen(
      (seznam) {
        _obvestila.uskladi(seznam);
        _dovolilniceService.dodeliManjkajoceKode(seznam);
      },
      onError: (_) {}, // brez povezave ostane prejšnji načrt
    );
    // Aplikacijo je morda odprl dotik obvestila, preden je bila prijava znana.
    WidgetsBinding.instance.addPostFrameCallback((_) => _obDotikuObvestila());
  }

  @override
  void dispose() {
    AppShell._zahteva.removeListener(_obZahtevi);
    _obvestila.odpri.removeListener(_obDotikuObvestila);
    _dovolilnice?.cancel();
    super.dispose();
  }

  /// Dotik opomnika odpre dovolilnico s QR kodo.
  void _obDotikuObvestila() {
    final vsebina = _obvestila.odpri.value;
    if (vsebina == null || !mounted) return;
    _obvestila.odpri.value = null;
    if (!vsebina.startsWith('dovolilnica:')) return;
    _pojdiNa(Zavihek.dovolilnice);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            DovolilnicaQrScreen(id: vsebina.substring('dovolilnica:'.length)),
      ),
    );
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
    // Gumb Nazaj na drugem zavihku najprej vrne na Domov, šele tam zapre
    // aplikacijo.
    return PopScope(
      canPop: _zavihek == Zavihek.domov,
      onPopInvokedWithResult: (zaprto, _) {
        if (!zaprto) _pojdiNa(Zavihek.domov);
      },
      child: Scaffold(
        body: IndexedStack(
          index: _zavihek,
          children: [
            _leni(Zavihek.domov, HomeScreen(onPojdiNa: _pojdiNa)),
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
