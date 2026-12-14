import 'dart:async';

/// Deljen tok podatkov za poizvedbe, ki jih posluša več zaslonov hkrati
/// (npr. moji ulovi na domačem zaslonu, v albumu in v profilu).
///
/// - Na vir (Firestore) je naročen samo enkrat, ne glede na število zaslonov.
/// - Nov poslušalec takoj dobi zadnjo znano vrednost, zato zaslon, ki ga
///   odpreš (npr. »Nov ulov«), ne čaka na bazo in ne pokaže vrtavke.
/// - Ko zadnji poslušalec odide, naročnina ostane še [zadrzek] – kratek
///   skok na drug zaslon in nazaj ne sproži novega branja.
///
/// Ključ mora vsebovati vse, od česar je poizvedba odvisna (npr. uid),
/// da se podatki različnih uporabnikov nikoli ne pomešajo.
class DeljeniTok<T> {
  DeljeniTok._(this._vir);

  static final _toki = <String, DeljeniTok<Object?>>{};
  static const zadrzek = Duration(seconds: 20);

  /// Vrne deljen tok za [kljuc]; [vir] se pokliče le, ko je treba na novo
  /// odpreti naročnino.
  static Stream<T> za<T>(String kljuc, Stream<T> Function() vir) {
    final obstojec = _toki[kljuc];
    if (obstojec is DeljeniTok<T>) return obstojec._tok;
    final nov = DeljeniTok<T>._(vir);
    _toki[kljuc] = nov;
    return nov._tok;
  }

  /// Zapre vse naročnine (ob odjavi, da ne ostanejo odprte poizvedbe
  /// prejšnjega uporabnika).
  static void pocistiVse() {
    for (final t in _toki.values) {
      t._poslusalci.clear(); // zasloni se ob odjavi tako ali tako zaprejo
      t._ustavi();
    }
    _toki.clear();
  }

  final Stream<T> Function() _vir;
  final _poslusalci = <MultiStreamController<T>>{};
  StreamSubscription<T>? _narocnina;
  Timer? _odlog;
  T? _zadnji;
  bool _imaZadnji = false;

  late final Stream<T> _tok = Stream<T>.multi((c) {
    _odlog?.cancel();
    _poslusalci.add(c);
    if (_imaZadnji) c.add(_zadnji as T);
    _narocnina ??= _vir().listen(
      (v) {
        _zadnji = v;
        _imaZadnji = true;
        for (final p in [..._poslusalci]) {
          p.add(v);
        }
      },
      onError: (Object napaka, StackTrace sled) {
        // Po napaki (npr. ni dovoljenja) zadnja vrednost ni več zanesljiva.
        _imaZadnji = false;
        _zadnji = null;
        for (final p in [..._poslusalci]) {
          p.addError(napaka, sled);
        }
      },
      onDone: () {
        _narocnina = null;
        _imaZadnji = false;
        _zadnji = null;
        for (final p in [..._poslusalci]) {
          p.close();
        }
        _poslusalci.clear();
      },
    );
    c.onCancel = () {
      _poslusalci.remove(c);
      if (_poslusalci.isEmpty) {
        _odlog?.cancel();
        _odlog = Timer(zadrzek, _ustavi);
      }
    };
  });

  void _ustavi() {
    if (_poslusalci.isNotEmpty) return;
    _odlog?.cancel();
    _narocnina?.cancel();
    _narocnina = null;
    _imaZadnji = false;
    _zadnji = null;
  }
}
