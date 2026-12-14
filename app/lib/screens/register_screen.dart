import 'package:material_ui/material_ui.dart';

import '../services/auth_service.dart';
import '../tema/tema.dart';
import '../widgets/skupno.dart';

/// Zaslon "Registracija" – pokriva US-01.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _imeCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _gesloCtrl = TextEditingController();
  final _auth = AuthService();

  bool _nalaganje = false;
  bool _skrijGeslo = true;
  String? _napaka;

  @override
  void dispose() {
    _imeCtrl.dispose();
    _emailCtrl.dispose();
    _gesloCtrl.dispose();
    super.dispose();
  }

  Future<void> _registracija() async {
    if (_nalaganje) return; // dvojni Enter na tipkovnici
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _nalaganje = true;
      _napaka = null;
    });

    try {
      await _auth.registracija(
        ime: _imeCtrl.text,
        email: _emailCtrl.text,
        geslo: _gesloCtrl.text,
      );
      if (!mounted) return;
      // Nazaj na prijavo z vpisano e-pošto; ribič se prijavi sam.
      Navigator.of(context).pop(_emailCtrl.text.trim());
    } on AuthNapaka catch (e) {
      if (mounted) setState(() => _napaka = e.sporocilo);
    } finally {
      if (mounted) setState(() => _nalaganje = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Registracija')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(Razmik.xl),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _imeCtrl,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.name],
                  // Pravila baze dovolijo ime do 100 znakov.
                  maxLength: 100,
                  decoration: const InputDecoration(
                    counterText: '',
                    labelText: 'Ime in priimek',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Vpiši ime.' : null,
                ),
                const SizedBox(height: Razmik.l),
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
                  autofillHints: const [AutofillHints.newPassword],
                  decoration: InputDecoration(
                    labelText: 'Geslo',
                    helperText: 'Vsaj 6 znakov',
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
                  // Scenarij "prekratko geslo" iz US-01.
                  validator: (v) => (v == null || v.length < 6)
                      ? 'Geslo mora imeti vsaj 6 znakov.'
                      : null,
                  onFieldSubmitted: (_) => _registracija(),
                ),
                if (_napaka != null) ...[
                  const SizedBox(height: Razmik.l),
                  SporociloNapake(_napaka!),
                ],
                const SizedBox(height: Razmik.xl),
                FilledButton(
                  onPressed: _nalaganje ? null : _registracija,
                  child: _nalaganje
                      ? const Vrtavka()
                      : const Text('Ustvari račun'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
