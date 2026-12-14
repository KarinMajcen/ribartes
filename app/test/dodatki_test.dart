// Testi za dodatke: opomniki (US-14), poraba (US-15), statistika (US-16),
// razdalja do revirja (US-17) in zapis razdalje.
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest.dart' as tz_podatki;
import 'package:timezone/timezone.dart' as tz;

import 'package:ribartes/models/dovolilnica.dart';
import 'package:ribartes/models/opomniki.dart';
import 'package:ribartes/models/revir.dart';
import 'package:ribartes/models/sonce.dart';
import 'package:ribartes/models/statistika.dart';
import 'package:ribartes/models/ulov.dart';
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

Ulov _ulov(
  DateTime datum, {
  String vrsta = 'Potočna postrv',
  double dolzina = 30,
  bool spuscena = false,
}) => Ulov(
  id: '${datum.millisecondsSinceEpoch}$vrsta',
  uid: 'u1',
  vrstaId: vrsta,
  vrstaIme: vrsta,
  dolzinaCm: dolzina,
  spuscena: spuscena,
  datum: datum,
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
        zlataUra: false,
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
        zlataUra: false,
        zdaj: zdaj,
      );
      expect(opomniki, hasLength(NacrtOpomnikov.najvecDovolilnic));
    });

    test('izklopljeni opomniki ne načrtujejo ničesar', () {
      expect(
        NacrtOpomnikov.izracunaj(
          dovolilnice: [_dov('a', od: zdaj, doo: zdaj.add(Duration(days: 1)))],
          potek: false,
          zlataUra: false,
          zdaj: zdaj,
        ),
        isEmpty,
      );
    });

    test('zlata ura: 15 minut pred jutranjo in večerno, le v prihodnosti', () {
      final opomniki = NacrtOpomnikov.izracunaj(
        dovolilnice: const [],
        potek: false,
        zlataUra: true,
        zdaj: zdaj,
      );
      // Danes ob 12.00 je jutranja že mimo: večerna + 2 dni po dve.
      expect(opomniki, hasLength(5));
      expect(opomniki.every((o) => o.cas.isAfter(zdaj)), isTrue);
      expect(opomniki.every((o) => o.vsebina == 'zlata'), isTrue);
      final sonce = SoncniCas.zaDan(DateTime(2026, 6, 10))!;
      expect(
        opomniki.first.cas,
        sonce.zacetekVecerneZlateUre.subtract(const Duration(minutes: 15)),
      );
      expect(opomniki.first.naslov, startsWith('Večerna'));
      expect(opomniki.map((o) => o.id).toSet(), hasLength(5));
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

  group('StatistikaUlovov (US-16)', () {
    final zdaj = DateTime(2026, 12, 14, 10);

    test('najboljše dvourno okno, povprečje in delež spuščenih', () {
      final s = StatistikaUlovov.izracunaj([
        _ulov(DateTime(2026, 12, 1, 6), dolzina: 20, spuscena: true),
        _ulov(DateTime(2026, 12, 2, 7), dolzina: 40),
        _ulov(DateTime(2026, 11, 3, 7), dolzina: 30, vrsta: 'Lipan'),
        _ulov(DateTime(2026, 10, 3, 18), dolzina: 30, spuscena: true),
      ], zdaj: zdaj);
      expect(s.najboljsaUra, 6); // 6.00–8.00: trije ulovi
      expect(s.poUrah[7], 2);
      expect(s.povprecnaDolzina, 30);
      expect(s.delezSpuscenih, 0.5);
      expect(s.najpogostejseVrste.first, ('Potočna postrv', 3));
    });

    test('okno čez polnoč (23.00–1.00)', () {
      final s = StatistikaUlovov.izracunaj([
        _ulov(DateTime(2026, 12, 1, 23)),
        _ulov(DateTime(2026, 12, 2, 0)),
        _ulov(DateTime(2026, 12, 3, 12)),
      ], zdaj: zdaj);
      expect(s.najboljsaUra, 23);
    });

    test('zadnjih 12 mesecev, starejši ulovi ne štejejo v mesece', () {
      final s = StatistikaUlovov.izracunaj([
        _ulov(DateTime(2026, 12, 1, 8)),
        _ulov(DateTime(2026, 1, 5, 8)),
        _ulov(DateTime(2025, 12, 5, 8)), // pred 12 meseci: izpade
      ], zdaj: zdaj);
      expect(s.poMesecih, hasLength(12));
      expect(s.poMesecih.first.$1, DateTime(2026, 1));
      expect(s.poMesecih.last, (DateTime(2026, 12), 1));
      expect(s.poMesecih.fold(0, (v, m) => v + m.$2), 2);
    });

    test('brez ulovov ni najboljše ure', () {
      final s = StatistikaUlovov.izracunaj(const [], zdaj: zdaj);
      expect(s.najboljsaUra, isNull);
      expect(s.povprecnaDolzina, 0);
      expect(s.najpogostejseVrste, isEmpty);
    });

    test('enako pogoste vrste po abecedi, največ tri', () {
      final d = DateTime(2026, 12, 1, 8);
      final s = StatistikaUlovov.izracunaj([
        for (final v in ['Ščuka', 'Lipan', 'Krap', 'Amur']) _ulov(d, vrsta: v),
      ], zdaj: zdaj);
      expect(s.najpogostejseVrste.map((e) => e.$1), ['Amur', 'Krap', 'Lipan']);
    });
  });

  group('Razdalja (US-17)', () {
    test('Ljubljana–Maribor je približno 102 km', () {
      final km = razdaljaMedTockamiKm(46.0569, 14.5058, 46.5547, 15.6459);
      expect(km, closeTo(102, 2));
    });

    test('ista točka je 0 km; revir brez koordinat nima razdalje', () {
      expect(razdaljaMedTockamiKm(46, 14, 46, 14), 0);
      const brez = Revir(
        id: 'x',
        ime: 'X',
        reka: 'X',
        ribiskaDruzina: 'RD',
        opis: '',
        vrste: [],
        pravila: [],
        cenaDnevna: 1,
        cenaTedenska: 1,
        cenaLetna: 1,
      );
      expect(brez.razdaljaKm(46, 14), isNull);
    });

    test('zapis razdalje', () {
      expect(formatRazdalja(0.43), '450 m');
      expect(formatRazdalja(3.26), '3,3 km');
      expect(formatRazdalja(12.6), '13 km');
    });
  });
}
