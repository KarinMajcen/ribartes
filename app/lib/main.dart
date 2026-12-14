import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

import 'data/testni_podatki.dart';
import 'firebase_options.dart';
import 'screens/auth_gate.dart';
import 'services/obvestila_service.dart';
import 'services/porocila_napak.dart';
import 'tema/tema.dart';
import 'utils/slovenske_lokalizacije.dart';

void main() async {
  // Pripravi Flutter, preden zaženemo karkoli asinhronega.
  WidgetsFlutterBinding.ensureInitialized();

  // Licenci pisav (SIL OFL) – prikažeta se na strani licenc aplikacije.
  LicenseRegistry.addLicense(() async* {
    for (final (pisava, datoteka) in const [
      ('Figtree', 'OFL-figtree.txt'),
      ('Bricolage Grotesque', 'OFL-bricolagegrotesque.txt'),
    ]) {
      final besedilo = await rootBundle.loadString('assets/pisave/$datoteka');
      yield LicenseEntryWithLineBreaks([pisava], besedilo);
    }
  });

  // Poveže aplikacijo s Firebase projektom (nastavitve iz flutterfire configure).
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Poročila o sesutjih (samo izdajna različica) in opomniki na napravi.
  await PorocilaNapak.pripravi();
  await ObvestilaService.instance.pripravi();

  // Samo med razvojem: če baza nima revirjev, vnese testne podatke.
  if (kDebugMode) {
    try {
      await TestniPodatki.vnesiCeJePrazno();
    } catch (e) {
      debugPrint('Testnih podatkov ni bilo mogoče vnesti: $e');
    }
  }

  runApp(const RibartesApp());
}

class RibartesApp extends StatelessWidget {
  const RibartesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RIBARTes',
      debugShowCheckedModeBanner: false,
      // Sistem oblikovanja "Bistra voda" – glej lib/tema/tema.dart
      theme: ribartesTema(Brightness.light),
      darkTheme: ribartesTema(Brightness.dark),
      themeMode: ThemeMode.system, // sledi nastavitvi telefona
      // Slovenska besedila v koledarju in pogovornih oknih, teden od ponedeljka.
      localizationsDelegates: const [SlovenskeLokalizacije.delegat],
      home: const AuthGate(),
    );
  }
}
