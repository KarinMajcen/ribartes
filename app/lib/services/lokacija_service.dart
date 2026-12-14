import 'package:geolocator/geolocator.dart';

/// Zakaj lokacije ni bilo mogoče dobiti – zaslon pokaže ustrezno sporočilo.
enum NapakaLokacije {
  izklopljena('Lokacija je izklopljena. Vklopi jo v nastavitvah telefona.'),
  zavrnjena('Brez dovoljenja za lokacijo ni mogoče najti bližnjih revirjev.'),
  trajnoZavrnjena(
    'Dovoljenje za lokacijo je zavrnjeno. Omogoči ga v nastavitvah aplikacije.',
  ),
  ni('Lokacije ni bilo mogoče določiti. Poskusi znova na prostem.');

  const NapakaLokacije(this.sporocilo);
  final String sporocilo;
}

class LokacijaNapaka implements Exception {
  final NapakaLokacije vzrok;
  LokacijaNapaka(this.vzrok);

  @override
  String toString() => vzrok.sporocilo;
}

/// Približna lokacija naprave za »Moja lokacija« na zemljevidu (US-16).
///
/// Dovoljenje se zahteva šele, ko ribič sam tapne »Blizu mene«, ne ob zagonu.
/// Lokacija se ne shranjuje in ne pošilja nikamor – uporabi se samo za
/// izračun razdalj na napravi.
class LokacijaService {
  /// Vrne (zemljepisna širina, dolžina) ali vrže [LokacijaNapaka].
  Future<(double, double)> trenutna() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw LokacijaNapaka(NapakaLokacije.izklopljena);
    }
    var dovoljenje = await Geolocator.checkPermission();
    if (dovoljenje == LocationPermission.denied) {
      dovoljenje = await Geolocator.requestPermission();
    }
    if (dovoljenje == LocationPermission.deniedForever) {
      throw LokacijaNapaka(NapakaLokacije.trajnoZavrnjena);
    }
    if (dovoljenje == LocationPermission.denied ||
        dovoljenje == LocationPermission.unableToDetermine) {
      throw LokacijaNapaka(NapakaLokacije.zavrnjena);
    }

    try {
      // Za razdalje do revirjev je dovolj nizka natančnost (hitro, varčno).
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 10),
        ),
      );
      return (p.latitude, p.longitude);
    } catch (_) {
      final zadnja = await Geolocator.getLastKnownPosition();
      if (zadnja != null) return (zadnja.latitude, zadnja.longitude);
      throw LokacijaNapaka(NapakaLokacije.ni);
    }
  }

  /// Odpre sistemske nastavitve aplikacije (po trajni zavrnitvi).
  /// Odpre nastavitve aplikacije (vsa dovoljenja – lokacija in kamera).
  Future<void> odpriNastavitve() => Geolocator.openAppSettings();
}
