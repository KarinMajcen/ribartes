# RIBARTes – navodila za Claude

Mobilna aplikacija za ribiče (seminarska naloga pri predmetu EMP, FRI 2026/27).
Avtorica: Karin Majcen. Nakup ribolovnih dovolilnic s QR kodo, dnevnik ulova z
ribjim albumom, točke "ujemi in spusti", preverjanje dovolilnic (čuvaj),
tedenska lestvica, rezervacija priprave ulova v gostilni.

## Zgradba repozitorija

- `app/` – Flutter projekt (Dart), Android in iOS
- `docs/SPECIFIKACIJA.md` – funkcionalna specifikacija po predlogi predmeta (Markdown + Mermaid)
- `docs/firestore.rules` – varnostna pravila Firestore (objavijo se ročno v konzoli)
- `docs/img/` – posnetki zaslonov za specifikacijo
- `test_pravil/` – samodejni testi varnostnih pravil na emulatorju Firestore (Node)

Koda v `app/lib/`:
- `screens/` – zasloni (UI)
- `services/` – repozitoriji; edini kličejo Firebase / zunanje API-je
- `models/` – podatkovni razredi in poslovna pravila (veljavnost, popust, stanja)
- `widgets/` – skupni gradniki (`skupno.dart`, glava domačega zaslona, stric ribič, prazno stanje, vreme …)
- `tema/tema.dart` – sistem oblikovanja "Bistra voda" (barve, pisave, razmiki);
  pisavi Bricolage Grotesque in Figtree sta v `app/assets/pisave/` (brez google_fonts)
- `data/` – testni podatki, koordinate in seznam fotografij revirjev (slike v `app/assets/revirji/`, z Wikimedia Commons; avtor in licenca se prikažeta v podrobnostih revirja)

## Zagon

```
cd app
flutter pub get
flutter run
```
Emulator: `flutter emulators --launch Pixel_8`.
Pred zaključkom vsake spremembe zaženi `flutter analyze` v mapi `app` in popravi napake.

Testi:
- `cd app && flutter test` – modeli, opomniki, poraba dovolilnic, gradniki
- `cd test_pravil && npm install && npm test` – pravila Firestore na emulatorju
  (potrebuje Firebase CLI in Javo; bere `docs/firestore.rules`)

Gradnja za objavo (manjši paketi, en APK na arhitekturo):
```
flutter build apk --release --split-per-abi   # arm64 ≈ 30 MB
flutter build appbundle --release             # za Google Play
```

## Pravila (obvezno upoštevaj)

- **Uvoz Materiala:** vedno `import 'package:material_ui/material_ui.dart';`,
  nikoli `package:flutter/material.dart`. Mešanje povzroči napako
  "No MaterialLocalizations found".
- **Ne uporabljaj `flutter_localizations` / `GlobalMaterialLocalizations`** (nezdružljivo z material_ui).
- **Barve in razmiki samo iz `tema/tema.dart`:** `Paleta`, `Razmik`, `Zaobljenost`,
  pomenske barve prek `context.ribartes` (uspeh, opozorilo, napaka, nevtralno,
  nagrada, narava). Brez trdo zapisanih `Color(0x…)` ali `Colors.green` v zaslonih.
- **Slog:** barva je poudarek, ne polnilo. Bele kartice s tankim robom, brez senc.
  Jantarna "muha" (nagrada) je samo za točke, redke kartice, zlato uro, oder.
- **Besedila v slovenščini, tikanje** ("Izberi vrsto ribe."), brez vikanja.
- Zasloni ne kličejo Firebase neposredno, ampak prek `services/`.
- Nakup in rezervacija gresta skozi **transakcijo** (brez povezave ne uspeta);
  ulov se sme shraniti brez povezave (batch).
- Komentarji v kodi so v slovenščini.
- `android/gradle.properties` mora vsebovati `kotlin.incremental=false`
  (projekt je na disku D:, paketi na C:).

## Firebase (projekt "ribartes")

Zbirke: `uporabniki` (ime, email, tocke, vloga ribic|cuvaj), `revirji`, `vrste_rib`,
`dovolilnice`, `kode_dovolilnic` (zasedba kratkih kod »ID« + 4 števke za ročni vnos pri čuvaju),
`ulovi`, `gostilne`, `rezervacije`.
Revirji, vrste rib in gostilne so v pravilih samo za branje.
Fotografije ulovov so samo na napravi (ni Firebase Storage).

Zunanji API-ji: Open-Meteo (vreme, brez ključa), OpenStreetMap (zemljevid, flutter_map).
Firebase Crashlytics zbira sesutja samo v izdajni različici (`services/porocila_napak.dart`).

Storitve naprave (vse v `services/`): `ObvestilaService` (lokalni opomniki,
pas `Europe/Belgrade`, ker skrčena baza `timezone` nima povezave Europe/Ljubljana),
`LokacijaService` (približna lokacija, se ne shrani), `DeljenjeService` (share_plus).
Čuvaj ob izbiri revirja prenese njegove dovolilnice v shrambo Firestore,
da lahko preverja tudi brez signala (`DovolilnicaService.prenesiZaRevir`).

## Testni računi

- ribič: janez@primer.si / ribolov123
- ribič (na emulatorju): test2@gmail.com / tester3 (ime "tester3")
- čuvaj: cuvaj2@gmail.com / cuvaj2 (vloga "cuvaj" nastavljena v Firestore);
  po prijavi vidi samo `CuvajScreen` (izbira v `auth_gate.dart` po vlogi)

## Roki

- Zagovori: 14. 12. 2026 – 15. 1. 2027
- Specifikacija (PDF + povezava na repozitorij): dan pred zagovorom do 23:59
- Ocenjujejo se zgodbe Must; specifikacija mora ustrezati dejanski aplikaciji.
