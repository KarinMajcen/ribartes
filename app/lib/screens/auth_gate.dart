import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../services/auth_service.dart';
import '../widgets/glava_domov.dart';
import '../widgets/uvodni_zaslon.dart';
import 'app_shell.dart';
import 'login_screen.dart';

/// "Vratar": ob zagonu za kratek čas pokaže uvodni zaslon (ime in slogan),
/// nato posluša stanje prijave in prikaže pravi zaslon – neprijavljenega
/// uporabnika prijavo, prijavljenega aplikacijo. Ker Firebase prijavo zapomni, je ribič ob
/// ponovnem zagonu takoj v aplikaciji (US-02, scenarij "ostane prijavljen").
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _uvodKoncan = false;

  /// Tok ustvarimo enkrat. Nov tok ob vsakem izrisu bi StreamBuilder vrnil
  /// v stanje "čakam" in za trenutek spet pokazal uvodni zaslon.
  late final Stream<User?> _prijava = AuthService().spremembePrijave;

  /// Uvod brez animacije: le toliko časa, da se ime in slogan prebereta.
  static const _trajanjeUvoda = Duration(milliseconds: 1200);

  bool _predpomnjeno = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(_trajanjeUvoda, () {
      if (mounted) setState(() => _uvodKoncan = true);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Med uvodom pripravimo fotografijo domačega zaslona.
    if (!_predpomnjeno) {
      _predpomnjeno = true;
      GlavaFotografija.predpomni(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: AuthService.registracijaVTeku,
      builder: (context, registracija, _) => StreamBuilder<User?>(
        stream: _prijava,
        builder: (context, snapshot) {
          final Widget zaslon;
          if (!_uvodKoncan ||
              snapshot.connectionState == ConnectionState.waiting) {
            zaslon = const UvodniZaslon(key: ValueKey('uvod'));
          } else if (snapshot.hasData && !registracija) {
            // Med registracijo ostane prijava (glej AuthService.registracija).
            zaslon = const AppShell(key: ValueKey('aplikacija'));
          } else {
            zaslon = const LoginScreen(key: ValueKey('prijava'));
          }
          // Mehak prehod med uvodom, prijavo in aplikacijo.
          return AnimatedSwitcher(
            duration: const Duration(milliseconds: 500),
            child: zaslon,
          );
        },
      ),
    );
  }
}
