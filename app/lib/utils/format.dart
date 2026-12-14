import 'package:intl/intl.dart';

final _evri = NumberFormat.currency(locale: 'sl', symbol: '€');

/// 25 → "25,00 €"
String formatCena(num znesek) => _evri.format(znesek);

/// DateTime(2026, 11, 28) → "28. 11. 2026"
String formatDatum(DateTime d) => '${d.day}. ${d.month}. ${d.year}';

/// DateTime(…, 13, 0) → "13:00"
String formatUra(DateTime d) =>
    '${d.hour}:${d.minute.toString().padLeft(2, '0')}';

/// 0.4 → "400 m", 12.34 → "12 km", 3.26 → "3,3 km"
String formatRazdalja(double km) {
  if (km < 1) return '${(km * 1000 / 50).round() * 50} m';
  if (km < 10) return '${km.toStringAsFixed(1).replaceAll('.', ',')} km';
  return '${km.round()} km';
}
