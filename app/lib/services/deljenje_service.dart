import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Deljenje kartice ulova kot slike (US-17) prek sistemskega menija
/// (Instagram, WhatsApp, e-pošta …). Slika se zapiše v začasno mapo
/// aplikacije, ki jo sistem sam počisti.
abstract final class DeljenjeService {
  static Future<void> deliSliko(
    Uint8List png, {
    required String besedilo,
  }) async {
    final mapa = await getTemporaryDirectory();
    final datoteka = File(
      '${mapa.path}/ribartes_ulov_${DateTime.now().millisecondsSinceEpoch}.png',
    );
    await datoteka.writeAsBytes(png, flush: true);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(datoteka.path, mimeType: 'image/png')],
        text: besedilo,
      ),
    );
  }
}
