import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

import '../models/vreme.dart';

/// Zunanji API Open-Meteo (https://open-meteo.com): trenutno vreme za
/// koordinate. Brezplačen za nekomercialno uporabo, brez API ključa.
class VremeService {
  static final _predpomnilnik = <String, (DateTime, Vreme)>{};
  static const _veljavnost = Duration(minutes: 15);

  /// Open-Meteo ima certifikat Let's Encrypt s korenom ISRG Root X1, ki ga
  /// Android pozna šele od 7.1.1. Da vreme deluje tudi na Androidu 7.0
  /// (NFR-13), mu poleg sistemskih korenskih certifikatov zaupamo izrecno.
  static Future<http.Client>? _odjemalec;

  static Future<http.Client> _ustvariOdjemalca() async {
    final kontekst = SecurityContext(withTrustedRoots: true);
    try {
      final pem = await rootBundle.load('assets/certifikati/isrg-root-x1.pem');
      kontekst.setTrustedCertificatesBytes(pem.buffer.asUint8List());
    } catch (_) {
      // Novejši sistemi ga že imajo – ostanejo sistemski certifikati.
    }
    return IOClient(HttpClient(context: kontekst));
  }

  /// Vrne vreme ali null, če ga ni mogoče pridobiti (ni povezave, napaka API-ja).
  /// Rezultat hrani 15 minut, da ob vsakem odprtju revirja ne kliče API-ja znova.
  Future<Vreme?> trenutno(double lat, double lng) async {
    final kljuc = '${lat.toStringAsFixed(3)},${lng.toStringAsFixed(3)}';
    final shranjeno = _predpomnilnik[kljuc];
    if (shranjeno != null &&
        DateTime.now().difference(shranjeno.$1) < _veljavnost) {
      return shranjeno.$2;
    }

    final naslov = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': '$lat',
      'longitude': '$lng',
      'current': 'temperature_2m,weather_code,wind_speed_10m',
      'daily': 'sunrise,sunset',
      'forecast_days': '1',
      'timezone': 'Europe/Ljubljana',
    });

    try {
      final odjemalec = await (_odjemalec ??= _ustvariOdjemalca());
      final odgovor = await odjemalec
          .get(naslov)
          .timeout(const Duration(seconds: 8));
      if (odgovor.statusCode != 200) return null;
      final vreme = Vreme.izJson(
        jsonDecode(odgovor.body) as Map<String, dynamic>,
      );
      _predpomnilnik[kljuc] = (DateTime.now(), vreme);
      return vreme;
    } on TimeoutException {
      return null;
    } catch (_) {
      return null; // ni povezave ali nepričakovan odgovor
    }
  }
}
