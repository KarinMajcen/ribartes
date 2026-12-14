import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

/// Poročila o sesutjih (Firebase Crashlytics, NFR-14).
///
/// Zbirajo se samo v izdajni različici – med razvojem napake vidiš v konzoli.
/// Poročilo vsebuje sled sklada, model naprave in različico sistema, ne pa
/// e-pošte, imena ali vsebine ulovov (glej specifikacijo, 3.1).
abstract final class PorocilaNapak {
  static Future<void> pripravi() async {
    final crashlytics = FirebaseCrashlytics.instance;
    await crashlytics.setCrashlyticsCollectionEnabled(!kDebugMode);
    if (kDebugMode) return;

    // Napake v gradnikih (npr. izris) in nepričakovane asinhrone napake.
    FlutterError.onError = crashlytics.recordFlutterFatalError;
    PlatformDispatcher.instance.onError = (napaka, sled) {
      crashlytics.recordError(napaka, sled, fatal: true);
      return true;
    };
  }
}
