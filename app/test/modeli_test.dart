// Testi poslovnih pravil v mapi models/ (brez Firebase).
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:ribartes/models/dovolilnica.dart';
import 'package:ribartes/models/gostilna.dart';
import 'package:ribartes/models/revir.dart';
import 'package:ribartes/models/ulov.dart';
import 'package:ribartes/models/vreme.dart';
import 'package:ribartes/models/znacka.dart';
import 'package:ribartes/services/ulov_service.dart';
import 'package:ribartes/widgets/stric_ribic.dart';

const _revir = Revir(
  id: 'soca1',
  ime: 'Soča – Bovec',
  reka: 'Soča',
  ribiskaDruzina: 'RD Bovec',
  opis: '',
  vrste: ['soška postrv', 'lipan'],
  pravila: [],
  cenaDnevna: 45,
  cenaTedenska: 180,
  cenaLetna: 420,
);

Dovolilnica _dovolilnica(DateTime od, DateTime doo) => Dovolilnica(
  id: 'abcdefghij1234567890',
  uid: 'u',
  imeRibica: 'Janez',
  revirId: 'soca1',
  revirIme: 'Soča',
  reka: 'Soča',
  vrsta: VrstaDovolilnice.dnevna,
  veljaOd: od,
  veljaDo: doo,
  cena: 10,
);

Ulov _ulov({
  String vrsta = 'lipan',
  String? revir,
  double cm = 30,
  bool spuscena = false,
  DateTime? datum,
  String ime = '',
}) => Ulov(
  id: 'x',
  uid: 'u',
  imeRibica: ime,
  vrstaId: vrsta,
  vrstaIme: vrsta,
  revirId: revir,
  dolzinaCm: cm,
  spuscena: spuscena,
  datum: datum ?? DateTime(2026, 6, 1, 12),
);

void main() {
  group('VrstaDovolilnice', () {
    test('cena glede na vrsto', () {
      expect(VrstaDovolilnice.dnevna.cena(_revir), 45);
      expect(VrstaDovolilnice.tedenska.cena(_revir), 180);
      expect(VrstaDovolilnice.letna.cena(_revir), 420);
    });

    test('dnevna velja od 00:00:00 do 23:59:59 izbranega dne', () {
      final (od, doo) = VrstaDovolilnice.dnevna.veljavnost(
        DateTime(2026, 12, 14, 15, 30),
      );
      expect(od, DateTime(2026, 12, 14));
      expect(doo, DateTime(2026, 12, 14, 23, 59, 59));
    });

    test('tedenska čez konec meseca in leta', () {
      final (od, doo) = VrstaDovolilnice.tedenska.veljavnost(
        DateTime(2026, 12, 28),
      );
      expect(od, DateTime(2026, 12, 28));
      expect(doo, DateTime(2027, 1, 3, 23, 59, 59));

      final (_, doFeb) = VrstaDovolilnice.tedenska.veljavnost(
        DateTime(2027, 2, 25),
      );
      expect(doFeb, DateTime(2027, 3, 3, 23, 59, 59));
    });

    test('tedenska čez premik ure (zadnja nedelja v oktobru)', () {
      final (_, doo) = VrstaDovolilnice.tedenska.veljavnost(
        DateTime(2026, 10, 22),
      );
      expect(doo, DateTime(2026, 10, 28, 23, 59, 59));
    });

    test('letna velja do 31. 12. istega leta', () {
      final (od, doo) = VrstaDovolilnice.letna.veljavnost(DateTime(2026, 3, 5));
      expect(od, DateTime(2026, 3, 5));
      expect(doo, DateTime(2026, 12, 31, 23, 59, 59));

      final (od2, do2) = VrstaDovolilnice.letna.veljavnost(
        DateTime(2026, 12, 31),
      );
      expect(od2, DateTime(2026, 12, 31));
      expect(do2, DateTime(2026, 12, 31, 23, 59, 59));
    });

    test('izNiza: neznana vrednost → dnevna', () {
      expect(VrstaDovolilnice.izNiza('letna'), VrstaDovolilnice.letna);
      expect(VrstaDovolilnice.izNiza('tedenska'), VrstaDovolilnice.tedenska);
      expect(VrstaDovolilnice.izNiza(null), VrstaDovolilnice.dnevna);
      expect(VrstaDovolilnice.izNiza('mesecna'), VrstaDovolilnice.dnevna);
    });
  });

  group('Popust (US-10)', () {
    test('premalo točk → brez popusta', () {
      expect(Popust.izracunaj(tocke: 0, cena: 45), 0);
      expect(Popust.izracunaj(tocke: 99, cena: 45), 0);
    });

    test('1 € za vsakih 100 točk, zaokroženo navzdol', () {
      expect(Popust.izracunaj(tocke: 100, cena: 45), 1);
      expect(Popust.izracunaj(tocke: 1050, cena: 45), 10);
    });

    test('največ polovica cene', () {
      expect(Popust.izracunaj(tocke: 100000, cena: 45), 22);
      expect(Popust.izracunaj(tocke: 100000, cena: 180), 90);
    });

    test('poceni dovolilnica (cena < 2 €) nima popusta', () {
      expect(Popust.izracunaj(tocke: 5000, cena: 1.5), 0);
    });

    test('negativne točke ne dajo negativnega popusta', () {
      expect(Popust.izracunaj(tocke: -10, cena: 45), 0);
      expect(Popust.izracunaj(tocke: -150, cena: 45), 0);
    });
  });

  group('Dovolilnica', () {
    final od = DateTime(2026, 12, 14);
    final doo = DateTime(2026, 12, 14, 23, 59, 59);
    final d = _dovolilnica(od, doo);

    test('stanje pred, med in po veljavnosti', () {
      expect(
        d.stanjeOb(DateTime(2026, 12, 13, 23, 59)),
        StanjeDovolilnice.seNeVelja,
      );
      expect(d.stanjeOb(od), StanjeDovolilnice.veljavna);
      expect(
        d.stanjeOb(DateTime(2026, 12, 14, 12)),
        StanjeDovolilnice.veljavna,
      );
      expect(d.stanjeOb(doo), StanjeDovolilnice.veljavna);
      expect(d.stanjeOb(DateTime(2026, 12, 15)), StanjeDovolilnice.potekla);
    });

    test('QR vsebina se prebere nazaj v isti ID', () {
      expect(d.qrVsebina, 'RIBARTES:abcdefghij1234567890');
      expect(Dovolilnica.idIzQr(d.qrVsebina), d.id);
    });

    test('idIzQr sprejme ročno vpisan ID, male črke predpone in presledke', () {
      expect(Dovolilnica.idIzQr('  abcdefghij1234567890 '), d.id);
      expect(Dovolilnica.idIzQr('ribartes:abcdefghij1234567890'), d.id);
    });

    test('idIzQr zavrne tuje kode', () {
      expect(Dovolilnica.idIzQr('https://primer.si/abc'), isNull);
      expect(Dovolilnica.idIzQr('RIBARTES:'), isNull);
      expect(Dovolilnica.idIzQr('kratko'), isNull);
      expect(Dovolilnica.idIzQr('dovolilnice/abcdefghij1234'), isNull);
      expect(Dovolilnica.idIzQr(''), isNull);
    });

    test('kratka koda: ID in 4 števke (8.12)', () {
      final r = Random(1);
      for (var i = 0; i < 200; i++) {
        expect(Dovolilnica.novaKoda(r), matches(RegExp(r'^ID[0-9]{4}$')));
      }
    });

    test('kodaIzVnosa sprejme male črke, presledke, vezaj in same števke', () {
      expect(Dovolilnica.kodaIzVnosa('ID4821'), 'ID4821');
      expect(Dovolilnica.kodaIzVnosa(' id 4821 '), 'ID4821');
      expect(Dovolilnica.kodaIzVnosa('ID-0042'), 'ID0042');
      expect(Dovolilnica.kodaIzVnosa('4821'), 'ID4821');
    });

    test('kodaIzVnosa zavrne vse, kar ni kratka koda', () {
      expect(Dovolilnica.kodaIzVnosa('ID482'), isNull);
      expect(Dovolilnica.kodaIzVnosa('ID48211'), isNull);
      expect(Dovolilnica.kodaIzVnosa('IDABCD'), isNull);
      expect(Dovolilnica.kodaIzVnosa('abcdefghij1234567890'), isNull);
      expect(Dovolilnica.kodaIzVnosa(''), isNull);
    });
  });

  group('Revir.ustreza (US-03)', () {
    test('prazno iskanje ustreza vsem', () {
      expect(_revir.ustreza(''), isTrue);
      expect(_revir.ustreza('   '), isTrue);
    });

    test('po imenu, reki in vrsti ribe, brez razlike med velikimi črkami', () {
      expect(_revir.ustreza('bovec'), isTrue);
      expect(_revir.ustreza('SOČA'), isTrue);
      expect(_revir.ustreza('soca'), isTrue); // brez šumnikov
      expect(_revir.ustreza('soska'), isTrue);
      expect(_revir.ustreza('Lipan '), isTrue);
      expect(_revir.ustreza('postrv'), isTrue);
    });

    test('ni zadetka', () {
      expect(_revir.ustreza('krap'), isFalse);
      expect(_revir.ustreza('Krka'), isFalse);
    });
  });

  group('Gostilna.prostiTermini (US-13)', () {
    const g = Gostilna(
      id: 'g',
      ime: 'Pri ribiču',
      kraj: 'Bovec',
      reka: 'Soča',
      opis: '',
      ponudba: '',
      cenaPriprave: 12,
      odpreOb: 11,
      zapreOb: 21,
    );
    final dan = DateTime(2026, 12, 20);

    test('na pol ure od odprtja do ure pred zaprtjem', () {
      final t = g.prostiTermini(dan, zdaj: DateTime(2026, 12, 19));
      expect(t.first, DateTime(2026, 12, 20, 11));
      expect(t.last, DateTime(2026, 12, 20, 20));
      expect(t.length, 19); // 11:00 … 20:00
      expect(t[1], DateTime(2026, 12, 20, 11, 30));
    });

    test('danes izpusti termine, ki so manj kot 30 min od zdaj', () {
      final t = g.prostiTermini(dan, zdaj: DateTime(2026, 12, 20, 14, 10));
      expect(t.first, DateTime(2026, 12, 20, 15));
    });

    test('po zadnjem terminu ni več prostih', () {
      final t = g.prostiTermini(dan, zdaj: DateTime(2026, 12, 20, 19, 45));
      expect(t, isEmpty);
    });
  });

  group('Ulov.javnoIme (zasebnost na lestvici)', () {
    test('ime in začetnica priimka', () {
      expect(_ulov(ime: 'Janez Novak').javnoIme, 'Janez N.');
      expect(_ulov(ime: '  Ana  Marija   Kos ').javnoIme, 'Ana K.');
    });

    test('samo ime ali prazno', () {
      expect(_ulov(ime: 'Janez').javnoIme, 'Janez');
      expect(_ulov(ime: '').javnoIme, 'Ribič');
      expect(_ulov(ime: '   ').javnoIme, 'Ribič');
    });
  });

  group('Znacka.izracunaj', () {
    Map<String, bool> stanja(List<Ulov> u, {int vsehVrst = 6}) => {
      for (final z in Znacka.izracunaj(u, vsehVrst: vsehVrst))
        z.ime: z.odklenjena,
    };

    test('brez ulovov je vse zaklenjeno', () {
      expect(stanja([]).values, everyElement(isFalse));
      expect(stanja([], vsehVrst: 0)['Mojster albuma'], isFalse);
    });

    test('prvi ulov, velikan, zgodnja ptica', () {
      final s = stanja([_ulov(cm: 60, datum: DateTime(2026, 6, 1, 6, 59))]);
      expect(s['Prvi ulov'], isTrue);
      expect(s['Velikan'], isTrue);
      expect(s['Zgodnja ptica'], isTrue);
      expect(s['Varuh reke'], isFalse);

      final s2 = stanja([_ulov(cm: 59.9, datum: DateTime(2026, 6, 1, 7))]);
      expect(s2['Velikan'], isFalse);
      expect(s2['Zgodnja ptica'], isFalse);
    });

    test('varuh reke pri 5 vrnjenih ribah', () {
      expect(
        stanja(List.generate(4, (_) => _ulov(spuscena: true)))['Varuh reke'],
        isFalse,
      );
      expect(
        stanja(List.generate(5, (_) => _ulov(spuscena: true)))['Varuh reke'],
        isTrue,
      );
    });

    test('popotnik šteje različne revirje, ulovi brez revirja ne štejejo', () {
      final s = stanja([
        _ulov(revir: 'a'),
        _ulov(revir: 'a'),
        _ulov(revir: 'b'),
        _ulov(),
      ]);
      expect(s['Popotnik'], isFalse);
      expect(
        stanja([
          _ulov(revir: 'a'),
          _ulov(revir: 'b'),
          _ulov(revir: 'c'),
        ])['Popotnik'],
        isTrue,
      );
    });

    test('zbiratelj in mojster albuma', () {
      final vrste = ['a', 'b', 'c', 'd', 'e'];
      final s = stanja([for (final v in vrste) _ulov(vrsta: v)], vsehVrst: 6);
      expect(s['Zbiratelj'], isTrue);
      expect(s['Mojster albuma'], isFalse);
      final s2 = stanja([
        for (final v in [...vrste, 'f']) _ulov(vrsta: v),
      ], vsehVrst: 6);
      expect(s2['Mojster albuma'], isTrue);
    });
  });

  group('Vreme', () {
    Vreme v({int koda = 0, double t = 15, double veter = 5}) => Vreme(
      temperatura: t,
      koda: koda,
      veter: veter,
      cas: DateTime(2026, 6, 1, 12),
      vzhod: DateTime(2026, 6, 1, 5, 12),
      zahod: DateTime(2026, 6, 1, 20, 50),
    );

    test('ribolovni indeks', () {
      expect(v().ribolovniIndeks, 3); // jasno, prijetno
      expect(v(koda: 3).ribolovniIndeks, 4); // oblačno
      expect(v(koda: 61).ribolovniIndeks, 4); // rahel dež
      expect(v(koda: 65).ribolovniIndeks, 2); // močan dež
      expect(v(koda: 95).ribolovniIndeks, 1); // nevihta
      expect(v(koda: 0, t: 30).ribolovniIndeks, 2); // vroče sonce
      expect(v(koda: 95, t: 0, veter: 50).ribolovniIndeks, 1); // spodnja meja
    });

    test('opis indeksa ustreza vsem vrednostim 1–5', () {
      for (final koda in [0, 3, 61, 65, 95]) {
        expect(v(koda: koda).opisIndeksa, isNotEmpty);
      }
      expect(v(koda: 95).opisIndeksa, 'Slabo – ostani doma');
    });

    test('opis po WMO kodi', () {
      expect(v(koda: 0).opis.$2, 'Jasno');
      expect(v(koda: 45).opis.$2, 'Megla');
      expect(v(koda: 81).opis.$2, 'Plohe');
      expect(v(koda: 99).opis.$2, 'Nevihta');
      expect(v(koda: 4).opis.$2, 'Neznano');
    });

    test('zlati uri sta prva ura po vzhodu in zadnja pred zahodom', () {
      final w = v();
      expect(w.jutranjaZlataUra, (
        DateTime(2026, 6, 1, 5, 12),
        DateTime(2026, 6, 1, 6, 12),
      ));
      expect(w.vecernaZlataUra, (
        DateTime(2026, 6, 1, 19, 50),
        DateTime(2026, 6, 1, 20, 50),
      ));
    });

    test('izJson iz odgovora Open-Meteo', () {
      final w = Vreme.izJson({
        'current': {
          'time': '2026-12-14T10:00',
          'temperature_2m': 3.4,
          'weather_code': 3,
          'wind_speed_10m': 12,
        },
        'daily': {
          'sunrise': ['2026-12-14T07:35'],
          'sunset': ['2026-12-14T16:19'],
        },
      });
      expect(w.temperatura, 3.4);
      expect(w.koda, 3);
      expect(w.veter, 12);
      expect(w.vzhod, DateTime(2026, 12, 14, 7, 35));
      expect(w.zahod, DateTime(2026, 12, 14, 16, 19));
    });

    test('izJson brez dnevnih podatkov', () {
      final w = Vreme.izJson({
        'current': {
          'temperature_2m': 1,
          'weather_code': 0,
          'wind_speed_10m': 0,
        },
      });
      expect(w.vzhod, isNull);
      expect(w.jutranjaZlataUra, isNull);
    });
  });

  group('UlovService.zacetekTedna (lestvica US-12)', () {
    test('ponedeljek ob polnoči', () {
      expect(
        UlovService.zacetekTedna(DateTime(2026, 12, 14, 9)), // ponedeljek
        DateTime(2026, 12, 14),
      );
      expect(
        UlovService.zacetekTedna(DateTime(2026, 12, 20, 23, 59)), // nedelja
        DateTime(2026, 12, 14),
      );
      expect(
        UlovService.zacetekTedna(DateTime(2027, 1, 2)), // sobota čez novo leto
        DateTime(2026, 12, 28),
      );
    });
  });

  group('Stric ribič – izpis črko za črko', () {
    test('emoji se ne prereže na pol', () {
      const s = 'Riba 🎣!';
      final deli = <String>[];
      var i = 0;
      while (i < s.length) {
        i = naslednjaMeja(s, i);
        deli.add(s.substring(0, i));
      }
      expect(deli.last, s);
      // Noben vmesni del se ne konča z osamljenim visokim nadomestkom.
      for (final d in deli) {
        final zadnja = d.codeUnitAt(d.length - 1);
        expect(zadnja >= 0xD800 && zadnja <= 0xDBFF, isFalse, reason: d);
      }
    });

    test('navaden niz napreduje po en znak', () {
      expect(naslednjaMeja('abc', 0), 1);
      expect(naslednjaMeja('abc', 2), 3);
      expect(naslednjaMeja('abc', 3), 3);
    });
  });
}
