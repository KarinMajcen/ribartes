// Testi gradnikov, ki ne potrebujejo Firebase: uvodni zaslon, glava
// domačega zaslona z jezičkom zlate ure in stranski predal "Dan ob vodi".
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'package:ribartes/tema/tema.dart';
import 'package:ribartes/utils/slovenske_lokalizacije.dart';
import 'package:ribartes/widgets/glava_domov.dart';
import 'package:ribartes/widgets/skupno.dart';
import 'package:ribartes/widgets/uvodni_zaslon.dart';

/// Pisave teme (Google Fonts) v testih niso dosegljive s spleta, zato pod
/// njihova imena naložimo Roboto iz Flutterjevega predpomnilnika.
Future<void> _naloziPisave() async {
  GoogleFonts.config.allowRuntimeFetching = false;
  final flutterRoot = Platform.environment['FLUTTER_ROOT'];
  if (flutterRoot == null) return;
  final mapa = Directory('$flutterRoot/bin/cache/artifacts/material_fonts');
  if (!mapa.existsSync()) return;
  final roboto = File('${mapa.path}/Roboto-Regular.ttf');
  if (!roboto.existsSync()) return;
  final bajti = roboto.readAsBytesSync();
  for (final druzina in [
    'Roboto',
    'BricolageGrotesque_regular',
    'Figtree_regular',
  ]) {
    final loader = FontLoader(druzina)
      ..addFont(Future.value(ByteData.view(bajti.buffer)));
    await loader.load();
  }
}

Widget _aplikacija(Widget domov) => MaterialApp(
  theme: ribartesTema(Brightness.light),
  localizationsDelegates: const [SlovenskeLokalizacije.delegat],
  home: domov,
);

void main() {
  setUpAll(_naloziPisave);

  testWidgets('Uvodni zaslon pokaže ime in slogan', (tester) async {
    await tester.pumpWidget(_aplikacija(const UvodniZaslon()));
    expect(find.text('RIBARTes'), findsOneWidget);
    expect(find.text('Lovim, torej sem'), findsOneWidget);
  });

  testWidgets('NaslovOdseka: akcija se odzove na dotik', (tester) async {
    var klikov = 0;
    await tester.pumpWidget(
      _aplikacija(
        Scaffold(
          body: NaslovOdseka(
            'Hitri dostop',
            akcija: 'Vse',
            onAkcija: () => klikov++,
          ),
        ),
      ),
    );
    expect(find.text('Hitri dostop'), findsOneWidget);
    await tester.tap(find.text('Vse'));
    expect(klikov, 1);
  });

  testWidgets('Jeziček na fotografiji odpre predal z dotikom in potegom', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    var odprtij = 0;
    await tester.pumpWidget(
      _aplikacija(
        Scaffold(
          // V aplikaciji je glava v SliverAppBar z omejeno višino.
          body: SizedBox(
            height: kToolbarHeight + GlavaFotografija.visinaVsebine,
            child: GlavaFotografija(
              ime: 'Janez',
              cas: DateTime(2026, 6, 21, 12),
              onSonce: () => odprtij++,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.textContaining('Janez'), findsWidgets);

    final jezicek = find.byIcon(Icons.chevron_right);
    expect(jezicek, findsOneWidget);
    await tester.tap(jezicek);
    expect(odprtij, 1);

    await tester.fling(jezicek, const Offset(200, 0), 1000);
    expect(odprtij, 2);

    // Ustavimo minutni časovnik, preden se test konča.
    await tester.pumpWidget(const SizedBox());
  });

  for (final (opis, cas) in [
    ('dopoldne', DateTime(2026, 6, 21, 10)),
    ('med zlato uro', DateTime(2026, 6, 21, 20, 30)),
    ('ponoči', DateTime(2026, 12, 14, 22)),
  ]) {
    testWidgets('Predal »Dan ob vodi« se izriše brez napak – $opis', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      final oder = GlobalKey<ScaffoldState>();
      await tester.pumpWidget(
        _aplikacija(
          Scaffold(
            key: oder,
            drawer: PredalSonca(cas: cas, vreme: false),
            body: const SizedBox.expand(),
          ),
        ),
      );
      oder.currentState!.openDrawer();
      await tester.pumpAndSettle();

      expect(find.text('Dan ob vodi'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Ročaj ob desnem robu zapre predal.
      await tester.tap(find.bySemanticsLabel('Zapri dan ob vodi'));
      await tester.pumpAndSettle();
      expect(oder.currentState!.isDrawerOpen, isFalse);

      await tester.pumpWidget(const SizedBox());
    });
  }
}
