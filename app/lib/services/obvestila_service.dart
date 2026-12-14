import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz_podatki;
import 'package:timezone/timezone.dart' as tz;

import '../models/dovolilnica.dart';
import '../models/opomniki.dart';

/// Opomniki na napravi (US-14): pred potekom dovolilnice in pred zlato uro.
///
/// Obvestila načrtuje telefon sam (brez strežnika in brez povezave). Ob
/// vsaki spremembi dovolilnic ali nastavitev se načrt izračuna na novo
/// ([NacrtOpomnikov]) in zamenja prejšnjega.
class ObvestilaService {
  ObvestilaService._();
  static final instance = ObvestilaService._();

  static const _kljucPotek = 'obvestila.potek';
  static const _kljucZlataUra = 'obvestila.zlataUra';
  static const _kljucVprasano = 'obvestila.vprasano';

  final _vticnik = FlutterLocalNotificationsPlugin();
  bool _pripravljen = false;
  List<Dovolilnica> _zadnjeDovolilnice = const [];

  /// Dotik obvestila: `dovolilnica:<id>` ali `zlata`. AppShell posluša in
  /// odpre ustrezen zaslon.
  final odpri = ValueNotifier<String?>(null);

  /// Nastavitve (privzeto: opomnik pred potekom vklopljen, zlata ura ne).
  final potek = ValueNotifier<bool>(true);
  final zlataUra = ValueNotifier<bool>(false);

  static const _kanalDovolilnice = AndroidNotificationDetails(
    'dovolilnice',
    'Potek dovolilnice',
    channelDescription: 'Opomnik eno uro pred potekom dovolilnice.',
    importance: Importance.high,
    priority: Priority.high,
  );
  static const _kanalZlataUra = AndroidNotificationDetails(
    'zlata_ura',
    'Zlata ura',
    channelDescription: 'Opomnik 15 minut pred jutranjo in večerno zlato uro.',
  );

  /// Časovni pas za načrtovanje (mora obstajati v `timezone/data/latest`).
  static const casovniPas = 'Europe/Belgrade';

  Future<void> pripravi() async {
    if (_pripravljen) return;
    try {
      tz_podatki.initializeTimeZones();
      // Skrčena baza nima povezav (Europe/Ljubljana je povezava na
      // Europe/Belgrade, ista pravila za poletni čas). Čas opomnika je tako
      // ali tako absoluten trenutek, pas vpliva le na pretvorbo.
      tz.setLocalLocation(tz.getLocation(casovniPas));

      final nastavitve = await SharedPreferences.getInstance();
      potek.value = nastavitve.getBool(_kljucPotek) ?? true;
      zlataUra.value = nastavitve.getBool(_kljucZlataUra) ?? false;

      await _vticnik.initialize(
        settings: const InitializationSettings(
          // Bela silhueta ribe (enobarvna ikona aplikacije) za vrstico stanja.
          android: AndroidInitializationSettings('ic_launcher_monochrome'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
        onDidReceiveNotificationResponse: (o) => odpri.value = o.payload,
      );
      // Aplikacijo je odprl dotik obvestila (bila je zaprta).
      final zagon = await _vticnik.getNotificationAppLaunchDetails();
      if (zagon?.didNotificationLaunchApp ?? false) {
        odpri.value = zagon!.notificationResponse?.payload;
      }
      _pripravljen = true;
    } catch (e) {
      // Npr. v testih ali na platformi brez podpore – aplikacija deluje naprej.
      debugPrint('Obvestila niso na voljo: $e');
    }
  }

  /// Vpraša za dovoljenje (Android 13+, iOS). Vrne, ali so obvestila dovoljena.
  Future<bool> zaprosiDovoljenje() async {
    if (!_pripravljen) return false;
    final nastavitve = await SharedPreferences.getInstance();
    await nastavitve.setBool(_kljucVprasano, true);
    final android = _vticnik
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }
    final ios = _vticnik
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    return await ios?.requestPermissions(alert: true, sound: true) ?? false;
  }

  /// Po prvem nakupu dovolilnice: ob pravem trenutku (ne ob zagonu) vprašamo
  /// za dovoljenje, če je opomnik vklopljen in še nismo vprašali.
  Future<void> poNakupu() async {
    final nastavitve = await SharedPreferences.getInstance();
    if (!potek.value || (nastavitve.getBool(_kljucVprasano) ?? false)) return;
    await zaprosiDovoljenje();
    await _nacrtuj();
  }

  Future<void> nastaviPotek(bool v) => _nastavi(_kljucPotek, potek, v);
  Future<void> nastaviZlatoUro(bool v) => _nastavi(_kljucZlataUra, zlataUra, v);

  Future<void> _nastavi(String kljuc, ValueNotifier<bool> n, bool v) async {
    n.value = v;
    final nastavitve = await SharedPreferences.getInstance();
    await nastavitve.setBool(kljuc, v);
    if (v) await zaprosiDovoljenje();
    await _nacrtuj();
  }

  /// Nove ali spremenjene dovolilnice: načrt se obnovi.
  Future<void> uskladi(List<Dovolilnica> dovolilnice) async {
    _zadnjeDovolilnice = dovolilnice;
    await _nacrtuj();
  }

  /// Ob odjavi: opomniki prejšnjega ribiča ne smejo ostati.
  Future<void> preklociVse() async {
    _zadnjeDovolilnice = const [];
    if (_pripravljen) await _vticnik.cancelAllPendingNotifications();
  }

  Future<void> _nacrtuj() async {
    if (!_pripravljen) return;
    final nacrt = NacrtOpomnikov.izracunaj(
      dovolilnice: _zadnjeDovolilnice,
      potek: potek.value,
      zlataUra: zlataUra.value,
      zdaj: DateTime.now(),
    );
    try {
      await _vticnik.cancelAllPendingNotifications();
      for (final o in nacrt) {
        await _vticnik.zonedSchedule(
          id: o.id,
          scheduledDate: tz.TZDateTime.from(o.cas, tz.local),
          notificationDetails: NotificationDetails(
            android: o.vsebina == 'zlata' ? _kanalZlataUra : _kanalDovolilnice,
          ),
          // Nenatančen čas (± nekaj minut) ne potrebuje posebnega dovoljenja
          // za natančne alarme in varčuje z baterijo.
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          title: o.naslov,
          body: o.besedilo,
          payload: o.vsebina,
        );
      }
    } catch (e) {
      debugPrint('Opomnikov ni bilo mogoče načrtovati: $e');
    }
  }
}
