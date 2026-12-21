# RIBARTes – Lovim, torej sem

Mobilna aplikacija za ribiče (EMP, FRI 2026/27).
Avtorica: Karin Majcen

Nakup ribolovne dovolilnice s QR kodo, dnevnik ulova z ribjim albumom,
točke »ujemi in spusti«, preverjanje dovolilnic za čuvaje, tedenska lestvica
in rezervacija priprave ulova v gostilni.

- [Funkcionalna specifikacija](docs/SPECIFIKACIJA.md)
- Koda aplikacije: [app/](app/)
- Varnostna pravila Firestore: [docs/firestore.rules](docs/firestore.rules)
- Testi varnostnih pravil: [test_pravil/](test_pravil/)

## Zgradba

| Mapa | Vsebina |
|---|---|
| `app/lib/screens/` | zasloni |
| `app/lib/services/` | repozitoriji (edini kličejo Firebase in zunanje API-je) |
| `app/lib/models/` | podatkovni razredi in poslovna pravila |
| `app/lib/widgets/` | skupni gradniki |
| `app/lib/tema/` | sistem oblikovanja (barve, pisave, razmiki) |
| `app/lib/data/` | testni podatki, koordinate in seznam fotografij revirjev |
| `app/lib/utils/` | oblikovanje cen in datumov, slovenska besedila koledarja |
| `app/test/` | testi enot in gradnikov |
| `docs/` | specifikacija, pravila Firestore, posnetki zaslonov |
| `test_pravil/` | samodejni testi pravil na emulatorju Firestore |

## Zagon

1. `cd app`
2. `flutter pub get`
3. `flutter run`

## Testi

- Aplikacija: `cd app && flutter test`
- Varnostna pravila (potrebujeta Firebase CLI in Javo):
  `cd test_pravil && npm install && npm test`

## Gradnja

```
cd app
flutter build apk --release --split-per-abi
```
