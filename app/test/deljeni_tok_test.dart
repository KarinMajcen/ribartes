// Testi deljenega toka (ena naročnina na Firestore za več zaslonov).
import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ribartes/services/deljeni_tok.dart';

void main() {
  tearDown(DeljeniTok.pocistiVse);

  test('več poslušalcev, ena naročnina na vir', () async {
    var narocnin = 0;
    final vir = StreamController<int>.broadcast(onListen: () => narocnin++);
    final tok = DeljeniTok.za('a', () => vir.stream);

    final prvi = <int>[];
    final drugi = <int>[];
    final s1 = tok.listen(prvi.add);
    final s2 = DeljeniTok.za('a', () => vir.stream).listen(drugi.add);

    vir.add(1);
    vir.add(2);
    await Future<void>.delayed(Duration.zero);

    expect(narocnin, 1);
    expect(prvi, [1, 2]);
    expect(drugi, [1, 2]);
    await s1.cancel();
    await s2.cancel();
  });

  test('nov poslušalec takoj dobi zadnjo vrednost', () async {
    final vir = StreamController<String>.broadcast();
    final tok = DeljeniTok.za('b', () => vir.stream);
    final s1 = tok.listen((_) {});
    vir.add('ulovi');
    await Future<void>.delayed(Duration.zero);

    final kasnejsi = <String>[];
    final s2 = tok.listen(kasnejsi.add);
    await Future<void>.delayed(Duration.zero);
    expect(kasnejsi, ['ulovi']);

    await s1.cancel();
    await s2.cancel();
  });

  test('različna ključa (npr. dva uporabnika) se ne pomešata', () async {
    final a = StreamController<int>.broadcast();
    final b = StreamController<int>.broadcast();
    final izA = <int>[];
    final izB = <int>[];
    final s1 = DeljeniTok.za('ulovi:A', () => a.stream).listen(izA.add);
    final s2 = DeljeniTok.za('ulovi:B', () => b.stream).listen(izB.add);
    a.add(1);
    b.add(2);
    await Future<void>.delayed(Duration.zero);
    expect(izA, [1]);
    expect(izB, [2]);
    await s1.cancel();
    await s2.cancel();
  });

  test('naročnina ostane kratek čas po odhodu zadnjega poslušalca', () {
    fakeAsync((cas) {
      var narocnin = 0;
      var preklicev = 0;
      final vir = StreamController<int>.broadcast(
        onListen: () => narocnin++,
        onCancel: () => preklicev++,
      );
      final tok = DeljeniTok.za('c', () => vir.stream);

      tok.listen((_) {}).cancel();
      cas.elapse(const Duration(seconds: 5));
      expect(preklicev, 0);

      // Vrnitev na zaslon v času zadržka: brez nove naročnine.
      final s = tok.listen((_) {});
      cas.flushMicrotasks();
      expect(narocnin, 1);
      s.cancel();

      cas.elapse(DeljeniTok.zadrzek + const Duration(seconds: 1));
      expect(preklicev, 1);
    });
  });

  test(
    'napaka vira se posreduje, nato se vir ob novem poslušalcu odpre znova',
    () async {
      var narocnin = 0;
      late StreamController<int> vir;
      Stream<int> nov() {
        narocnin++;
        vir = StreamController<int>();
        return vir.stream;
      }

      final tok = DeljeniTok.za('d', nov);
      final napake = <Object>[];
      final konec = Completer<void>();
      tok.listen((_) {}, onError: napake.add, onDone: konec.complete);
      vir.addError('permission-denied');
      await vir.close();
      await konec.future;
      expect(napake, ['permission-denied']);

      final vrednosti = <int>[];
      final s = tok.listen(vrednosti.add);
      vir.add(7);
      await Future<void>.delayed(Duration.zero);
      expect(narocnin, 2);
      expect(vrednosti, [7]); // stara vrednost po napaki ni ponovljena
      await s.cancel();
    },
  );
}
