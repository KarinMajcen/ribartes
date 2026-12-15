import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../models/dovolilnica.dart';
import '../models/revir.dart';
import '../services/dovolilnica_service.dart';
import '../services/lokacija_service.dart';
import '../services/revir_service.dart';
import '../tema/tema.dart';
import '../utils/format.dart';
import '../widgets/stric_ribic.dart';

/// Izid preverjanja – vsak ima svojo barvo in besedilo.
enum _Izid {
  veljavna,
  seNeVelja,
  potekla,
  drugRevir,
  neObstaja,
  neznana,
  niPovezave,
  napaka,
}

class _Rezultat {
  final _Izid izid;
  final Dovolilnica? dovolilnica;

  /// Preverjeno brez povezave, iz lokalne shrambe.
  final bool izShrambe;
  const _Rezultat(this.izid, [this.dovolilnica, this.izShrambe = false]);
}

/// Zaslon "Preveri dovolilnico" za ribiškega čuvaja – pokriva US-11.
class PreveriDovolilnicoScreen extends StatefulWidget {
  const PreveriDovolilnicoScreen({super.key});

  @override
  State<PreveriDovolilnicoScreen> createState() =>
      _PreveriDovolilnicoScreenState();
}

class _PreveriDovolilnicoScreenState extends State<PreveriDovolilnicoScreen> {
  final _kamera = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
    // "normal" namesto "noDuplicates": isto dovolilnico mora biti mogoče
    // preveriti znova (po »Skeniraj naslednjo« ali po napaki povezave).
    // Ponavljanje prepreči pogoj v _preveri (en rezultat naenkrat).
    detectionSpeed: DetectionSpeed.normal,
  );
  final _service = DovolilnicaService();
  late final Stream<List<Revir>> _revirjiTok = RevirService().vsiRevirji();

  /// Revir, na katerem je čuvaj (null = ne preverjamo revirja).
  String? _mojRevirId;
  Map<String, Revir> _revirji = {};

  bool _obdeluje = false;
  _Rezultat? _rezultat;

  /// Stanje prenosa dovolilnic izbranega revirja (za delo brez signala).
  String? _prenos;
  bool _prenosUspel = false;

  Future<void> _izberiRevir(String? id) async {
    setState(() {
      _mojRevirId = id;
      _prenos = id == null ? null : 'Shranjujem dovolilnice revirja …';
      _prenosUspel = false;
    });
    if (id == null) return;
    String sporocilo;
    var uspel = false;
    try {
      final n = await _service.prenesiZaRevir(id);
      sporocilo =
          'Shranjenih dovolilnic: $n. Preveriš jih lahko tudi brez signala.';
      uspel = true;
    } catch (_) {
      sporocilo = 'Brez povezave – preveriš lahko le že shranjene dovolilnice.';
    }
    // Medtem je čuvaj morda izbral drug revir.
    if (!mounted || _mojRevirId != id) return;
    setState(() {
      _prenos = sporocilo;
      _prenosUspel = uspel;
    });
  }

  @override
  void dispose() {
    _kamera.dispose();
    super.dispose();
  }

  /// Skupna pot za skeniranje in ročni vnos. Kratko kodo (»ID4821«)
  /// sprejmemo samo pri ročnem vnosu, da tuja QR koda s štirimi števkami
  /// ne sproži iskanja.
  Future<void> _preveri(String vsebina, {bool rocno = false}) async {
    if (_obdeluje || _rezultat != null) return; // en rezultat naenkrat
    setState(() => _obdeluje = true);

    final koda = rocno ? Dovolilnica.kodaIzVnosa(vsebina) : null;
    final id = koda == null ? Dovolilnica.idIzQr(vsebina) : null;
    _Rezultat rezultat;

    if (koda == null && id == null) {
      rezultat = const _Rezultat(_Izid.neznana);
    } else {
      try {
        final (:dovolilnica, :izShrambe) = koda != null
            ? await _service.preberiPoKodi(koda)
            : await _service.preberiZaPreverjanje(id!);
        final d = dovolilnica;
        if (d == null) {
          rezultat = const _Rezultat(_Izid.neObstaja);
        } else if (d.stanje != StanjeDovolilnice.potekla &&
            _mojRevirId != null &&
            d.revirId != _mojRevirId) {
          // Potekla dovolilnica ne velja nikjer, zato ima »potekla« (rdeča)
          // prednost pred opozorilom o drugem revirju (jantarna).
          rezultat = _Rezultat(_Izid.drugRevir, d, izShrambe);
        } else {
          rezultat = _Rezultat(
            switch (d.stanje) {
              StanjeDovolilnice.veljavna => _Izid.veljavna,
              StanjeDovolilnice.seNeVelja => _Izid.seNeVelja,
              StanjeDovolilnice.potekla => _Izid.potekla,
            },
            d,
            izShrambe,
          );
        }
      } on TimeoutException {
        rezultat = const _Rezultat(_Izid.niPovezave);
      } on FirebaseException catch (e) {
        // Neobstoj sporoči strežnik z doc.exists == false, ne z napako.
        // Druge napake (npr. zavrnjen dostop) niso dokaz ponaredka.
        rezultat = _Rezultat(
          e.code == 'unavailable' || e.code == 'deadline-exceeded'
              ? _Izid.niPovezave
              : _Izid.napaka,
        );
      } catch (_) {
        // Nepričakovana napaka ne sme pustiti zaslona v stanju "obdeluje".
        rezultat = const _Rezultat(_Izid.niPovezave);
      }
    }

    if (!mounted) return;
    setState(() {
      _rezultat = rezultat;
      _obdeluje = false;
    });
  }

  void _naslednja() => setState(() => _rezultat = null);

  Future<void> _rocniVnos() async {
    // Dialog ima svoj StatefulWidget, ki sam upravlja TextEditingController.
    // (Če kontroler zavržemo takoj po zaprtju dialoga, ga še uporablja
    // animacija zapiranja – to povzroči napako '_dependents.isEmpty'.)
    final vnos = await showDialog<String>(
      context: context,
      builder: (_) => const _RocniVnosDialog(),
    );
    if (!mounted) return;
    if (vnos != null && vnos.trim().isNotEmpty) {
      setState(() => _rezultat = null);
      await _preveri(vnos, rocno: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Preveri dovolilnico'),
        actions: [
          // Svetilka: ikona pokaže, ali sveti; brez delujoče kamere
          // (ali na napravi brez bliskavice) je gumb onemogočen.
          ValueListenableBuilder<MobileScannerState>(
            valueListenable: _kamera,
            builder: (context, stanje, _) {
              final sveti = stanje.torchState == TorchState.on;
              final naVoljo =
                  stanje.isRunning &&
                  stanje.error == null &&
                  stanje.torchState != TorchState.unavailable;
              return IconButton(
                tooltip: sveti ? 'Ugasni svetilko' : 'Prižgi svetilko',
                isSelected: sveti,
                icon: const Icon(Icons.flashlight_off_outlined),
                selectedIcon: const Icon(Icons.flashlight_on),
                onPressed: naVoljo ? _kamera.toggleTorch : null,
              );
            },
          ),
          IconButton(
            tooltip: 'Vpiši kodo ročno',
            icon: const Icon(Icons.keyboard),
            onPressed: _rocniVnos,
          ),
        ],
      ),
      body: Column(
        children: [
          // --- Izbira revirja, na katerem je čuvaj ---
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Razmik.l,
              Razmik.s,
              Razmik.l,
              Razmik.s,
            ),
            child: StreamBuilder<List<Revir>>(
              stream: _revirjiTok,
              builder: (context, snapshot) {
                final seznam = snapshot.data ?? [];
                _revirji = {for (final r in seznam) r.id: r};
                return DropdownButtonFormField<String?>(
                  initialValue: _mojRevirId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Moj revir',
                    prefixIcon: Icon(Icons.water),
                    isDense: true,
                  ),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('Ne preverjaj revirja'),
                    ),
                    for (final r in seznam)
                      DropdownMenuItem<String?>(
                        value: r.id,
                        child: Text(r.ime),
                      ),
                  ],
                  onChanged: _izberiRevir,
                );
              },
            ),
          ),
          if (_prenos != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Razmik.l,
                0,
                Razmik.l,
                Razmik.s,
              ),
              child: Row(
                children: [
                  Icon(
                    _prenosUspel ? Icons.offline_pin : Icons.cloud_off,
                    size: 18,
                    color: _prenosUspel
                        ? context.ribartes.uspeh
                        : context.ribartes.nevtralno,
                  ),
                  const SizedBox(width: Razmik.s),
                  Expanded(
                    child: Text(
                      _prenos!,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),

          // --- Kamera ---
          Expanded(
            child: Stack(
              alignment: Alignment.center,
              children: [
                MobileScanner(
                  controller: _kamera,
                  onDetect: (capture) {
                    final vsebina = capture.barcodes.isEmpty
                        ? null
                        : capture.barcodes.first.rawValue;
                    if (vsebina != null) _preveri(vsebina);
                  },
                  // Kamera zavrnjena ali nedosegljiva: čuvaj lahko kodo
                  // vpiše ročno.
                  errorBuilder: (context, napaka) => _NapakaKamere(
                    zavrnjena:
                        napaka.errorCode ==
                        MobileScannerErrorCode.permissionDenied,
                    onRocniVnos: _rocniVnos,
                  ),
                ),
                // Okvir, kamor naj čuvaj usmeri kodo (le, ko kamera dela).
                ValueListenableBuilder<MobileScannerState>(
                  valueListenable: _kamera,
                  builder: (context, stanje, _) => stanje.error != null
                      ? const SizedBox.shrink()
                      : IgnorePointer(
                          child: Container(
                            width: 240,
                            height: 240,
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: Paleta.naBarvi,
                                width: 3,
                              ),
                              borderRadius: BorderRadius.circular(
                                Zaobljenost.kartica,
                              ),
                            ),
                          ),
                        ),
                ),
                if (_obdeluje) const CircularProgressIndicator(),
              ],
            ),
          ),

          // --- Rezultat ali navodilo ---
          SafeArea(
            top: false,
            child: _rezultat == null
                ? Padding(
                    padding: const EdgeInsets.all(Razmik.xl),
                    child: ValueListenableBuilder<MobileScannerState>(
                      valueListenable: _kamera,
                      builder: (context, stanje, _) => Text(
                        stanje.error == null
                            ? 'Usmeri kamero v QR kodo na ribičevem telefonu.'
                            : 'Številko najdeš pod QR kodo na ribičevem '
                                  'telefonu.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                : _PanelRezultata(
                    rezultat: _rezultat!,
                    revirji: _revirji,
                    onNaslednja: _naslednja,
                  ),
          ),
        ],
      ),
    );
  }
}

class _PanelRezultata extends StatelessWidget {
  final _Rezultat rezultat;
  final Map<String, Revir> revirji;
  final VoidCallback onNaslednja;

  const _PanelRezultata({
    required this.rezultat,
    required this.revirji,
    required this.onNaslednja,
  });

  @override
  Widget build(BuildContext context) {
    final d = rezultat.dovolilnica;
    final besedilo = Theme.of(context).textTheme;
    final rb = context.ribartes;
    final (barva, ikona, naslov) = switch (rezultat.izid) {
      _Izid.veljavna => (rb.uspeh, Icons.check_circle, 'Veljavna'),
      _Izid.seNeVelja => (
        rb.opozorilo,
        Icons.schedule,
        'Še ne velja – velja od ${formatDatum(d!.veljaOd)}',
      ),
      _Izid.potekla => (
        rb.napaka,
        Icons.cancel,
        'Ni veljavna – potekla ${formatDatum(d!.veljaDo)}',
      ),
      _Izid.drugRevir => (
        rb.opozorilo,
        Icons.wrong_location,
        'Velja za drug revir: ${d!.revirIme}',
      ),
      _Izid.neObstaja => (rb.napaka, Icons.help, 'Dovolilnica ne obstaja'),
      _Izid.neznana => (rb.nevtralno, Icons.qr_code, 'Neznana koda'),
      _Izid.niPovezave => (
        rb.nevtralno,
        Icons.wifi_off,
        'Ni povezave – dovolilnice ni mogoče preveriti',
      ),
      _Izid.napaka => (
        rb.nevtralno,
        Icons.error_outline,
        'Preverjanje ni uspelo – poskusi znova',
      ),
    };

    final obdobje = d == null
        ? ''
        : d.vrsta == VrstaDovolilnice.dnevna
        ? formatDatum(d.veljaOd)
        : '${formatDatum(d.veljaOd)} – ${formatDatum(d.veljaDo)}';

    // Stričkov komentar na rezultat.
    final (komentar, razpolozenje) = switch (rezultat.izid) {
      _Izid.veljavna => (
        'Hmpf. Vse v redu. Lahko ribari.',
        RazpolozenjeStrica.radoveden,
      ),
      _Izid.potekla => (
        'Sem vedel! Pot pod noge, kolega! 😤',
        RazpolozenjeStrica.vesel,
      ),
      _Izid.seNeVelja => (
        'Prezgodaj, kolega. Pridi, ko bo veljala.',
        RazpolozenjeStrica.radoveden,
      ),
      _Izid.drugRevir => (
        'Napačen revir! To je moja voda!',
        RazpolozenjeStrica.jezen,
      ),
      _Izid.neObstaja => (
        'Ta dovolilnica ne obstaja. Sumljivo ...',
        RazpolozenjeStrica.jezen,
      ),
      _Izid.neznana => (
        'Kaj mi pa to kažeš? Recept za golaž?',
        RazpolozenjeStrica.radoveden,
      ),
      _Izid.niPovezave => (
        'Brez signala. Kot leta 1974.',
        RazpolozenjeStrica.radoveden,
      ),
      _Izid.napaka => (
        'Nekaj se je zataknilo. Še enkrat, prosim.',
        RazpolozenjeStrica.radoveden,
      ),
    };

    // Bled odtenek barve izida namesto polne barve: izid je takoj
    // prepoznaven, plošča pa ostane mirna in berljiva.
    final temna = Theme.of(context).brightness == Brightness.dark;
    final povrsina = Theme.of(context).colorScheme.surface;
    final podlaga = Color.alphaBlend(
      barva.withValues(alpha: temna ? 0.16 : 0.10),
      povrsina,
    );

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: podlaga,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(Zaobljenost.glava),
        ),
        border: Border(top: BorderSide(color: barva.withValues(alpha: 0.35))),
      ),
      padding: const EdgeInsets.all(Razmik.l),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          StricKomentar(besedilo: komentar, razpolozenje: razpolozenje),
          const SizedBox(height: Razmik.s),
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: barva.withValues(alpha: temna ? 0.24 : 0.16),
                  shape: BoxShape.circle,
                ),
                child: Icon(ikona, color: barva, size: 30),
              ),
              const SizedBox(width: Razmik.m),
              Expanded(
                child: Text(
                  naslov,
                  style: besedilo.titleLarge?.copyWith(color: barva),
                ),
              ),
            ],
          ),
          if (rezultat.izShrambe) ...[
            const SizedBox(height: Razmik.s),
            Row(
              children: [
                Icon(Icons.cloud_off, color: rb.nevtralno, size: 18),
                const SizedBox(width: Razmik.s),
                Expanded(
                  child: Text(
                    'Brez povezave – preverjeno iz shrambe naprave. '
                    'Stanje se je od prenosa morda spremenilo.',
                    style: besedilo.bodySmall,
                  ),
                ),
              ],
            ),
          ],
          if (d != null) ...[
            const SizedBox(height: Razmik.m),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(
                Razmik.l,
                Razmik.s,
                Razmik.l,
                Razmik.m,
              ),
              // Bela kartica s tankim robom, kot drugod v aplikaciji.
              decoration: BoxDecoration(
                color: Theme.of(context).cardTheme.color ?? povrsina,
                borderRadius: BorderRadius.circular(Zaobljenost.gumb),
                border: Border.all(color: rb.rob),
              ),
              child: Column(
                children: [
                  _Podatek('Ribič', d.imeRibica),
                  _Podatek('Revir', d.revirIme),
                  _Podatek('Dovolilnica', '${d.vrsta.naziv} · $obdobje'),
                  if (d.koda != null) _Podatek('Koda', d.koda!),
                ],
              ),
            ),
          ],
          const SizedBox(height: Razmik.l),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
              icon: const Icon(Icons.qr_code_scanner),
              label: const Text('Skeniraj naslednjo'),
              onPressed: onNaslednja,
            ),
          ),
        ],
      ),
    );
  }
}

class _Podatek extends StatelessWidget {
  final String oznaka;
  final String vrednost;
  const _Podatek(this.oznaka, this.vrednost);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: Razmik.xs),
      child: Row(
        children: [
          SizedBox(
            width: 100,
            child: Text(
              oznaka,
              style: TextStyle(color: context.ribartes.nevtralno),
            ),
          ),
          Expanded(child: Text(vrednost)),
        ],
      ),
    );
  }
}

/// Namesto slike kamere, ko ta ni na voljo (npr. zavrnjeno dovoljenje).
class _NapakaKamere extends StatelessWidget {
  final bool zavrnjena;
  final VoidCallback onRocniVnos;
  const _NapakaKamere({required this.zavrnjena, required this.onRocniVnos});

  @override
  Widget build(BuildContext context) {
    final besedilo = Theme.of(context).textTheme;
    return ColoredBox(
      color: Paleta.tolmun,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(Razmik.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.no_photography_outlined,
                color: Paleta.naBarvi,
                size: 48,
              ),
              const SizedBox(height: Razmik.m),
              Text(
                zavrnjena
                    ? 'Ni dostopa do kamere'
                    : 'Kamera trenutno ni na voljo',
                style: besedilo.titleMedium?.copyWith(color: Paleta.naBarvi),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: Razmik.xs),
              Text(
                zavrnjena
                    ? 'Dovoli kamero v nastavitvah ali vpiši kodo '
                          'dovolilnice ročno.'
                    : 'Kodo dovolilnice lahko vpišeš ročno.',
                style: besedilo.bodyMedium?.copyWith(color: Paleta.naBarviBled),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: Razmik.l),
              FilledButton.icon(
                icon: const Icon(Icons.keyboard),
                label: const Text('Vpiši kodo'),
                onPressed: onRocniVnos,
              ),
              if (zavrnjena)
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: Paleta.naBarvi),
                  onPressed: LokacijaService().odpriNastavitve,
                  child: const Text('Odpri nastavitve'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Dialog za ročni vnos kode dovolilnice (»ID4821« ali dolga številka
/// starejše dovolilnice).
class _RocniVnosDialog extends StatefulWidget {
  const _RocniVnosDialog();

  @override
  State<_RocniVnosDialog> createState() => _RocniVnosDialogState();
}

class _RocniVnosDialogState extends State<_RocniVnosDialog> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose(); // varno: klicano šele, ko je dialog res odstranjen
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Koda dovolilnice'),
      content: TextField(
        controller: _ctrl,
        autofocus: true,
        textCapitalization: TextCapitalization.characters,
        decoration: const InputDecoration(
          hintText: 'npr. ID4821',
          helperText: 'Koda je pod QR kodo na ribičevem telefonu.',
          helperMaxLines: 2,
        ),
        onSubmitted: (v) => Navigator.pop(context, v),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Prekliči'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _ctrl.text),
          child: const Text('Preveri'),
        ),
      ],
    );
  }
}
