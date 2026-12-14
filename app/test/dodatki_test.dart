// Testi za dodatke: opomniki (US-14), poraba dovolilnic (US-15) in
// časovni pas obvestil.
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest.dart' as tz_podatki;
import 'package:timezone/timezone.dart' as tz;

import 'package:ribartes/models/dovolilnica.dart';
import 'package:ribartes/models/opomniki.dart';
import 'package:ribartes/models/statistika.dart';
import 'package:ribartes/services/obvestila_service.dart';
import 'package:ribartes/utils/format.dart';

Dovolilnica _dov(
  String id, {
  required DateTime od,
  required DateTime doo,
  double cena = 10,
  int popust = 0,
  String revir = 'Sava Bohinjka',
}) => Dovolilnica(
  id: id,
  uid: 'u1',
  imeRibica: 'Testni ribič',
  revirId: 'r-$revir',
  revirIme: revir,
  reka: 'Sava',
  vrsta: VrstaDovolilnice.dnevna,
  veljaOd: od,
  veljaDo: doo,
  cena: cena,
  popust: popust,
);

void main() {
  test('časovni pas za obvestila obstaja v bazi', () {
    tz_podatki.initializeTimeZones();
    expect(() => tz.getLocation(ObvestilaService.casovniPas), returnsNormally);
  });

  group('NacrtOpomnikov (US-14)', () {
    final zdaj = DateTime(2026, 6, 10, 12);

    test('opomnik uro pred potekom, le za prihodnje in po vrsti', () {
      final opomniki = NacrtOpomnikov.izracunaj(
        dovolilnice: [
          _dov('kasneje', od: zdaj, doo: DateTime(2026, 6, 12, 20)),
          _dov('prej', od: zdaj, doo: DateTime(2026, 6, 10, 20)),
          // Poteče čez 30 min: opomnik bi bil v preteklosti.
          _dov('skoraj', od: zdaj, doo: DateTime(2026, 6, 10, 12, 30)),
          _dov('stara', od: zdaj, doo: DateTime(2026, 6, 1)),
        ],
        potek: true,
        zdaj: zdaj,
      );
      expect(opomniki.map((o) => o.vsebina), [
        'dovolilnica:prej',
        'dovolilnica:kasneje',
      ]);
      expect(opomniki.first.cas, DateTime(2026, 6, 10, 19));
      expect(opomniki.map((o) => o.id), [1000, 1001]);
    });

    test('največ 20 opomnikov za dovolilnice', () {
      final opomniki = NacrtOpomnikov.izracunaj(
        dovolilnice: [
          for (var i = 0; i < 30; i++)
            _dov(
              'd$i',
              od: zdaj,
              doo: zdaj.add(Duration(days: i + 1)),
            ),
        ],
        potek: true,
        zdaj: zdaj,
      );
      expect(opomniki, hasLength(NacrtOpomnikov.najvecDovolilnic));
    });

    test('izklopljeni opomniki ne načrtujejo ničesar', () {
      expect(
        NacrtOpomnikov.izracunaj(
          dovolilnice: [_dov('a', od: zdaj, doo: zdaj.add(Duration(days: 1)))],
          potek: false,
          zdaj: zdaj,
        ),
        isEmpty,
      );
    });
  });

  group('PorabaDovolilnic (US-15)', () {
    test('seštevek, prihranek, po letih in revirjih', () {
      final p = PorabaDovolilnic.izracunaj([
        _dov('a', od: DateTime(2025, 5), doo: DateTime(2025, 5), cena: 8),
        _dov(
          'b',
          od: DateTime(2026, 5),
          doo: DateTime(2026, 5),
          cena: 12,
          popust: 3,
          revir: 'Krka',
        ),
        _dov('c', od: DateTime(2026, 7), doo: DateTime(2026, 7), cena: 10),
      ]);
      expect(p.skupaj, 30);
      expect(p.prihranek, 3);
      expect(p.poLetih.keys, [2026, 2025]); // najnovejše prvo
      expect(p.poLetih[2026], 22);
      expect(p.poRevirjih.first, ('Sava Bohinjka', 2, 18.0));
      expect(p.poRevirjih.last, ('Krka', 1, 12.0));
    });

    test('brez nakupov je vse nič', () {
      final p = PorabaDovolilnic.izracunaj(const []);
      expect(p.skupaj, 0);
      expect(p.poLetih, isEmpty);
      expect(p.poRevirjih, isEmpty);
    });
  });

  group('Oblikovanje besedil', () {
    test('slovenska množina: 1, 2, 3–4, 5+ in stotice', () {
      String ulov(int n) => sklanjaj(n, 'ulov', 'ulova', 'ulovi', 'ulovov');
      expect([0, 1, 2, 3, 4, 5, 11, 101, 102, 104, 111].map(ulov).toList(), [
        'ulovov', 'ulov', 'ulova', 'ulovi', 'ulovi', 'ulovov', //
        'ulovov', 'ulov', 'ulova', 'ulovi', 'ulovov',
      ]);
    });

    test('teža z decimalno vejico', () {
      expect(formatKg(0.5), '0,5 kg');
      expect(formatKg(2), '2 kg');
      expect(formatKg(1.25), '1,25 kg');
    });
  });
}
