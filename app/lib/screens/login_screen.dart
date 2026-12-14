import 'package:material_ui/material_ui.dart';

import '../services/auth_service.dart';
import '../tema/tema.dart';
import '../widgets/skupno.dart';
import 'register_screen.dart';

/// Zaslon "Prijava" – pokriva US-02.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _gesloCtrl = TextEditingController();
  final _auth = AuthService();

  bool _nalaganje = false;
  bool _skrijGeslo = true;
  String? _napaka;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _gesloCtrl.dispose();
    super.dispose();
  }

  Future<void> _prijava() async {
    if (_nalaganje) return; // dvojni Enter na tipkovnici
    // Najprej preveri polja v obrazcu (validatorji spodaj).
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _nalaganje = true;
      _napaka = null;
    });

    try {
      await _auth.prijava(email: _emailCtrl.text, geslo: _gesloCtrl.text);
      // Ob uspehu ni treba ničesar: AuthGate sam preklopi na Domači zaslon.
    } on AuthNapaka catch (e) {
      if (mounted) setState(() => _napaka = e.sporocilo);
    } finally {
      if (mounted) setState(() => _nalaganje = false);
    }
  }

  /// Po uspešni registraciji se vrnemo sem z e-pošto novega računa.
  Future<void> _odpriRegistracijo() async {
    final email = await Navigator.of(
      context,
    ).push<String>(MaterialPageRoute(builder: (_) => const RegisterScreen()));
    if (email == null || !mounted) return;
    setState(() {
      _emailCtrl.text = email;
      _gesloCtrl.clear();
      _napaka = null;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Račun je ustvarjen. Prijavi se.')),
    );
  }

  Future<void> _pozabljenoGeslo() async {
    final email = _emailCtrl.text.trim();
    if (!email.contains('@')) {
      setState(
        () => _napaka = 'Vpiši e-pošto zgoraj, nato tapni »Pozabljeno geslo?«.',
      );
      return;
    }
    setState(() {
      _nalaganje = true;
      _napaka = null;
    });
    try {
      await _auth.ponastaviGeslo(email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Povezavo za novo geslo smo poslali na $email.'),
        ),
      );
    } on AuthNapaka catch (e) {
      if (mounted) setState(() => _napaka = e.sporocilo);
    } finally {
      if (mounted) setState(() => _nalaganje = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final barve = Theme.of(context).colorScheme;
    final besedilo = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Razmik.xl),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: CircleAvatar(
                      radius: 48,
                      backgroundColor: barve.primary,
                      child: Icon(
                        Icons.phishing,
                        size: 56,
                        color: barve.onPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: Razmik.l),
                  Text(
                    'RIBARTes',
                    textAlign: TextAlign.center,
                    style: besedilo.headlineMedium,
                  ),
                  Text(
                    'Lovim, torej sem',
                    textAlign: TextAlign.center,
                    style: besedilo.bodyMedium?.copyWith(
                      color: context.ribartes.nevtralno,
                    ),
                  ),
                  const SizedBox(height: Razmik.xxl),
                  TextFormField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autocorrect: false,
                    autofillHints: const [AutofillHints.email],
                    decoration: const InputDecoration(
                      labelText: 'E-pošta',
                      prefixIcon: Icon(Icons.email_outlined),
                    ),
                    validator: (v) => (v == null || !v.contains('@'))
                        ? 'Vpiši veljaven e-poštni naslov.'
                        : null,
                  ),
                  const SizedBox(height: Razmik.l),
                  TextFormField(
                    controller: _gesloCtrl,
                    obscureText: _skrijGeslo,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.password],
                    decoration: InputDecoration(
                      labelText: 'Geslo',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        tooltip: _skrijGeslo ? 'Pokaži geslo' : 'Skrij geslo',
                        icon: Icon(
                          _skrijGeslo ? Icons.visibility : Icons.visibility_off,
                        ),
                        onPressed: () =>
                            setState(() => _skrijGeslo = !_skrijGeslo),
                      ),
                    ),
                    validator: (v) =>
                        (v == null || v.isEmpty) ? 'Vpiši geslo.' : null,
                    onFieldSubmitted: (_) => _prijava(),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _nalaganje ? null : _pozabljenoGeslo,
                      child: const Text('Pozabljeno geslo?'),
                    ),
                  ),
                  if (_napaka != null) ...[
                    const SizedBox(height: Razmik.s),
                    SporociloNapake(_napaka!),
                  ],
                  const SizedBox(height: Razmik.xl),
                  FilledButton(
                    onPressed: _nalaganje ? null : _prijava,
                    child: _nalaganje ? const Vrtavka() : const Text('Prijava'),
                  ),
                  const SizedBox(height: Razmik.s),
                  TextButton(
                    onPressed: _nalaganje ? null : _odpriRegistracijo,
                    child: const Text('Nimaš računa? Registriraj se'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
