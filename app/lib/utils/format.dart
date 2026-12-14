import 'package:intl/intl.dart';

final _evri = NumberFormat.currency(locale: 'sl', symbol: '€');

/// 25 → "25,00 €"
String formatCena(num znesek) => _evri.format(znesek);

/// DateTime(2026, 11, 28) → "28. 11. 2026"
String formatDatum(DateTime d) => '${d.day}. ${d.month}. ${d.year}';

final _kg = NumberFormat('0.##', 'sl');

/// 0.5 → "0,5 kg", 2.0 → "2 kg" (slovenska decimalna vejica)
String formatKg(num teza) => '${_kg.format(teza)} kg';

/// Slovenska množina: 1 ulov, 2 ulova, 3–4 ulovi, 5+ ulovov (enako za 101 …).
String sklanjaj(
  int n,
  String ednina,
  String dvojina,
  String mnozina,
  String rodilnik,
) {
  final s = n.abs() % 100;
  if (s == 1) return ednina;
  if (s == 2) return dvojina;
  if (s == 3 || s == 4) return mnozina;
  return rodilnik;
}

/// DateTime(…, 13, 0) → "13:00"
String formatUra(DateTime d) =>
    '${d.hour}:${d.minute.toString().padLeft(2, '0')}';
