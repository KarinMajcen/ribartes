# RIBARTes – Lovim, torej sem: funkcionalna specifikacija

| | |
|---|---|
| **Člani** | Karin Majcen (63240198) |
| **Repozitorij** | https://github.com/KarinMajcen/ribartes |
| **Platforma in orodja** | Android in iOS, Flutter (Dart), Firebase Authentication, Cloud Firestore, Firebase Crashlytics |
| **Različica dokumenta** | 0.8, 21. 12. 2026 |

---

## 1. Uvod

### 1.1 Namen

Rekreativni ribič mora danes ribolovno dovolilnico kupiti pri ribiški družini ali na prodajnem mestu, jo nositi s seboj na papirju in ulov ročno vpisovati v dnevnik. RIBARTes združi nakup dovolilnice, elektronsko dovolilnico s QR kodo in dnevnik ulova v eno mobilno aplikacijo. Ribič tako dovolilnico kupi kadarkoli, tudi ob 5. uri zjutraj ob reki, čuvaj pa njeno veljavnost preveri s skeniranjem QR kode.

### 1.2 Uporabniki

| Vloga | Opis |
|---|---|
| Ribič | Rekreativni ribič, ki želi dovolilnico za izbrani revir kupiti kadarkoli, tudi ob reki zunaj delovnega časa prodajnih mest, in beležiti svoj ulov. |
| Ribiški čuvaj | Nadzornik na revirju, ki želi na kraju preveriti, ali ima ribič veljavno dovolilnico. |
| Gostilna (partner) | Gostilna ob reki, ki ribičem pripravi njihov ulov; v tej različici nima svoje aplikacije, ribič pri njej le rezervira pripravo (US-13). |

### 1.3 Obseg

**Aplikacija omogoča:**

- registracijo in prijavo ribiča z e-pošto in geslom,
- pregled revirjev z vrstami rib, pravili in cenami ter iskanje po reki in vrsti ribe,
- nakup dnevne, tedenske ali letne dovolilnice s simuliranim plačilom,
- prikaz kupljenih dovolilnic s QR kodo in stanjem veljavnosti, tudi brez povezave,
- vpis ulova (vrsta, revir, dolžina, teža, fotografija), tudi brez povezave, in ribji album, v katerem se kartica vrste odklene ob prvem ulovu,
- zbiranje točk za ribe, vrnjene v reko, in njihovo unovčenje kot popust pri dovolilnici,
- preverjanje veljavnosti dovolilnice s skeniranjem QR kode ali ročnim vnosom kratke kode (vloga čuvaj), tudi brez signala za dovolilnice revirja, ki jih je čuvaj prej shranil,
- tedensko lestvico največjih ulovov po rekah,
- rezervacijo priprave ulova v partnerski gostilni,
- opomnik na napravi pred potekom dovolilnice,
- zgodovino nakupov dovolilnic s skupno porabo,
- zemljevid revirjev in gostiln s prikazom lastne lege,
- trenutno vreme ob revirju z ribolovno napovedjo ter čas sončnega vzhoda, zahoda in zlate ure,
- značke v profilu ribiča (dosežki iz ulovov),
- deljenje kartice ulova kot slike v drugih aplikacijah.

**Izven obsega** (v tej različici aplikacija tega ne dela):

- pravega plačila s kartico ali drugim plačilnim sredstvom; plačilo je simulirano,
- urejanja revirjev, cen in pravil s strani ribiških družin; podatki so vneseni neposredno v bazo,
- prenosa fotografij ulova v oblak; fotografije ostanejo na napravi, kjer so bile posnete,
- ločene aplikacije za gostilne in upravljanja rezervacij s strani gostiln,
- izplačila nagrad sponzorjev.

### 1.4 Slovar pojmov

| Pojem | Pomen v tej aplikaciji |
|---|---|
| Revir | Odsek reke ali jezera, ki ga upravlja ribiška družina in za katerega se kupi dovolilnica. |
| Dovolilnica | Dovoljenje za ribolov na enem revirju za določeno obdobje (dnevna, tedenska, letna). |
| Veljavnost | Obdobje od `veljaOd` do `veljaDo`, v katerem dovolilnica velja (pravilo v 8.5). |
| Ulov | Zapis o ujeti ribi: vrsta, dolžina, teža, fotografija, revir, datum, ali je bila vrnjena v reko. |
| Ribji album | Zbirka kartic vseh vrst rib. Kartica je zaklenjena, dokler ribič te vrste ne ujame prvič. |
| Ujemi in spusti | Riba, ki jo ribič po ulovu vrne v reko. Zanjo prejme točke. |
| Točke | Nagrada za ujemi in spusti, ki jo ribič unovči kot popust pri nakupu dovolilnice. |
| Značka | Dosežek v profilu ribiča (npr. »Prvi ulov«, »Varuh reke«), izračunan iz ulovov; ne shranjuje se (8.8). |
| Zlata ura | Prva ura po sončnem vzhodu in zadnja ura pred sončnim zahodom, ko ribe po izkušnjah ribičev najbolje prijemajo (8.9). Prikazana je na domačem zaslonu in ob revirju. |
| Ribolovna napoved | Ocena od 1 do 5, kako dobro bodo ribe prijemale glede na trenutno vreme (8.10). |
| Koda dovolilnice | Kratka oznaka »ID« in 4 števke (npr. »ID4821«) pod QR kodo; čuvaj jo vpiše ročno, če QR kode ne more skenirati (8.12). |
| Čuvaj | Ribiški nadzornik, ki preverja dovolilnice na revirju. V bazi ima uporabnik polje `vloga = "cuvaj"`. Po prijavi vidi samo preverjanje dovolilnic. |

---

## 2. Funkcionalne zahteve

**Prioritete (MoSCoW):** **Must**: brez tega aplikacija nima smisla, mora delovati na zagovoru. **Should**: pomembno, naredim, če je le mogoče. **Could**: dobrodošlo, če ostane čas. **Won't**: zavestno izpuščeno.

### US-01: Registracija

**Kot** ribič **želim** ustvariti račun z e-pošto in geslom, **da** so moje dovolilnice in ulovi shranjeni pod mojim imenom in dostopni z vsake naprave.

**Prioriteta:** Must

```gherkin
Scenario: uspešna registracija
  Given ribič je na zaslonu »Registracija«
  And vnese ime »Janez Novak«, e-pošto »janez@primer.si« in geslo »ribolov123«
  When tapne »Ustvari račun«
  Then račun se ustvari
  And odpre se zaslon »Prijava« z vpisano e-pošto in sporočilom »Račun je ustvarjen. Prijavi se.«
  When vnese geslo »ribolov123« in tapne »Prijava«
  Then odpre se »Domači zaslon« s pozdravom in imenom »Janez«

Scenario: e-pošta je že v uporabi
  Given račun z e-pošto »janez@primer.si« že obstaja
  And ribič je na zaslonu »Registracija«
  When vnese ime, e-pošto »janez@primer.si« in geslo »ribolov123« ter tapne »Ustvari račun«
  Then račun se ne ustvari
  And izpiše se »Račun s to e-pošto že obstaja.«

Scenario: prekratko geslo
  Given ribič je na zaslonu »Registracija«
  When vnese ime, e-pošto in geslo »abc« ter tapne »Ustvari račun«
  Then račun se ne ustvari
  And pod poljem za geslo se izpiše »Geslo mora imeti vsaj 6 znakov.«
```

### US-02: Prijava in odjava

**Kot** ribič **želim** se prijaviti v svoj račun in se iz njega odjaviti, **da** do mojih dovolilnic ne more dostopati nihče drug.

**Prioriteta:** Must

```gherkin
Scenario: uspešna prijava
  Given ribič ima račun z e-pošto »janez@primer.si«
  And je na zaslonu »Prijava«
  When vnese pravilno e-pošto in geslo ter tapne »Prijava«
  Then odpre se »Domači zaslon«

Scenario: napačno geslo
  Given ribič je na zaslonu »Prijava«
  When vnese napačno geslo in tapne »Prijava«
  Then ostane na zaslonu »Prijava«
  And izpiše se »Napačna e-pošta ali geslo.«

Scenario: ni internetne povezave
  Given naprava nima internetne povezave
  When ribič tapne »Prijava«
  Then izpiše se »Ni povezave. Preveri internet in poskusi znova.«

Scenario: ostane prijavljen
  Given ribič se je prijavil in zaprl aplikacijo
  When aplikacijo ponovno odpre
  Then takoj se odpre »Domači zaslon« brez ponovne prijave

Scenario: pozabljeno geslo
  Given ribič je na zaslonu »Prijava« in je vpisal e-pošto »janez@primer.si«
  When tapne »Pozabljeno geslo?«
  Then Firebase pošlje e-pošto s povezavo za novo geslo
  And izpiše se »Povezavo za novo geslo smo poslali na janez@primer.si.«

Scenario: pozabljeno geslo brez e-pošte
  Given ribič je na zaslonu »Prijava« in polje za e-pošto je prazno
  When tapne »Pozabljeno geslo?«
  Then e-pošta se ne pošlje
  And izpiše se »Vpiši e-pošto zgoraj, nato tapni »Pozabljeno geslo?«.«

Scenario: odjava
  Given ribič je prijavljen
  When v profilu tapne »Odjava« in potrdi
  Then odpre se zaslon »Prijava«
  And opomniki na napravi se prekličejo (US-14)
```

### US-03: Pregled in iskanje revirjev

**Kot** ribič **želim** videti seznam revirjev in ga filtrirati po reki in vrsti ribe, **da** najdem revir, kjer lahko lovim ribo, ki me zanima.

**Prioriteta:** Must

```gherkin
Scenario: prikaz seznama
  Given v bazi je 5 revirjev
  When ribič odpre zaslon »Revirji«
  Then prikaže se 5 revirjev s fotografijo, imenom, ribiško družino, vrstami rib in ceno dnevne dovolilnice

Scenario: iskanje po vrsti ribe
  Given ribič je na zaslonu »Revirji«
  When v iskalno polje vpiše »lipan«
  Then prikažejo se samo revirji, v katerih živi lipan

Scenario: iskanje po reki
  Given ribič je na zaslonu »Revirji«
  When v iskalno polje vpiše »soča«
  Then prikažejo se samo revirji na reki Soči

Scenario: ni zadetkov
  Given ribič je na zaslonu »Revirji«
  When v iskalno polje vpiše »morski pes«
  Then izpiše se »Ni revirjev, ki ustrezajo iskanju«
```

Iskanje primerja vpisano besedilo z imenom revirja, reko in vrstami rib; velike in male črke ter šumniki niso pomembni (»soca« najde Sočo), zadošča del besede (npr. »postr« najde potočno in soško postrv).

### US-04: Podrobnosti revirja

**Kot** ribič **želim** videti podrobnosti revirja (vrste rib, pravila, cene), **da** se pred nakupom prepričam, da revir ustreza mojemu načinu ribolova.

**Prioriteta:** Must

```gherkin
Scenario: prikaz podrobnosti
  Given ribič je na zaslonu »Revirji«
  When tapne revir »Soča – Tolmin«
  Then prikažejo se vrste rib, pravila revirja in cene dnevne, tedenske in letne dovolilnice
  And prikaže se gumb »Kupi dovolilnico«

Scenario: sprememba cene v bazi
  Given ribič je na zaslonu »Revirji«
  When ribiška družina v bazi spremeni ceno dnevne dovolilnice za »Soča – Tolmin«
  Then na seznamu se prikaže nova cena brez ponovnega zagona aplikacije

Scenario: vreme ob revirju
  Given revir »Soča – Tolmin« ima znane koordinate
  When ribič odpre njegove podrobnosti
  Then prikaže se trenutna temperatura, vreme, hitrost vetra in ribolovna napoved (8.10)
  And prikažeta se ura sončnega vzhoda in zahoda ter jutranja in večerna zlata ura (8.9)
  And brez povezave piše »Vreme trenutno ni na voljo«, ostale podrobnosti pa so prikazane
```

### US-05: Nakup dovolilnice

**Kot** ribič **želim** za izbrani revir kupiti dnevno, tedensko ali letno dovolilnico za izbrani datum, **da** lahko ribarim zakonito, ne da bi moral na prodajno mesto.

**Prioriteta:** Must

```gherkin
Scenario: uspešen nakup dnevne dovolilnice
  Given ribič je na podrobnostih revirja »Soča – Tolmin«
  When tapne »Kupi dovolilnico«
  And izbere vrsto »dnevna« in datum »28. 11. 2026«
  And tapne »Plačaj 65,00 €« in v oknu »Potrditev plačila« tapne »Potrdi plačilo«
  Then dovolilnica se shrani z veljavnostjo od 28. 11. 2026 00:00 do 28. 11. 2026 23:59
  And izpiše se »Nakup uspešen. Dobra ribolovna sreča!«
  And odpre se zaslon z QR kodo nove dovolilnice
  And gumb »Nazaj« vrne na zavihek »Dovolilnice« s seznamom dovolilnic

Scenario: datum v preteklosti ali predaleč naprej
  Given ribič je na zaslonu »Nakup dovolilnice«
  When odpre izbiro datuma
  Then preteklih dni ni mogoče izbrati
  And izbrati je mogoče največ 365 dni naprej

Scenario: ni povezave ob plačilu
  Given naprava nima internetne povezave
  When ribič tapne »Plačaj« in potrdi plačilo
  Then dovolilnica se ne ustvari
  And izpiše se »Nakup ni uspel, ni povezave. Denar ni bil bremenjen.«

Scenario: dovolilnica iste vrste za ta revir že obstaja
  Given ribič ima veljavno dnevno dovolilnico za »Kolpa – Vinica« za danes
  When na zaslonu »Nakup dovolilnice« za isti revir izbere dnevno dovolilnico in današnji datum
  Then izpiše se »Za ta revir že imaš dovolilnico, ki velja v tem obdobju. Izberi drug datum.«
  And gumb »Plačaj« je onemogočen, zato iste dovolilnice ne plača dvakrat
  When izbere drug datum (npr. jutri), za katerega dnevne dovolilnice še nima
  Then sporočilo izgine in nakup je mogoč
  When za danes namesto dnevne izbere tedensko ali letno dovolilnico
  Then nakup je mogoč, ker je to druga vrsta dovolilnice
```

### US-06: Moje dovolilnice s QR kodo

**Kot** ribič **želim** videti svoje dovolilnice s QR kodo in stanjem veljavnosti, **da** jo lahko pokažem čuvaju na revirju.

**Prioriteta:** Must

```gherkin
Scenario: prikaz veljavne dovolilnice
  Given ribič ima dovolilnico z veljavnostjo, ki vključuje današnji dan
  When odpre »Moje dovolilnice«
  Then dovolilnica je pod »Aktivne« z oznako »Veljavna«
  And ob tapu se prikaže njena QR koda

Scenario: potekla dovolilnica
  Given ribič ima dovolilnico, ki je potekla včeraj
  When odpre »Moje dovolilnice«
  Then dovolilnica je prikazana pod »Zgodovina« z oznako »Potekla«

Scenario: brez povezave
  Given ribič je dovolilnice že enkrat odprl z internetno povezavo
  And naprava zdaj nima povezave
  When odpre »Moje dovolilnice«
  Then prikažejo se zadnje naložene dovolilnice z QR kodo
```

### US-07: Vpis ulova

**Kot** ribič **želim** vpisati ulov z vrsto, dolžino, težo in fotografijo, **da** imam pregled nad svojimi ulovi in dokaz o ujeti ribi.

**Prioriteta:** Must

```gherkin
Scenario: uspešen vpis ulova
  Given ribič je na zaslonu »Nov ulov«
  When izbere vrsto »soška postrv«, vpiše dolžino 42 cm in težo 0,9 kg
  And fotografira ribo in tapne »Shrani«
  Then ulov se shrani z današnjim datumom
  And izpiše se »Ulov je shranjen.«
  And zaslon »Nov ulov« se zapre, ulov pa je na zavihku »Moji ulovi«

Scenario: neveljavna dolžina
  Given ribič je na zaslonu »Nov ulov«
  When vpiše dolžino 400 cm in tapne »Shrani«
  Then ulov se ne shrani
  And pod poljem se izpiše »Med 1 in 300 cm.«

Scenario: manjka vrsta ribe
  Given ribič je na zaslonu »Nov ulov«
  And vrsta ribe ni izbrana
  When tapne »Shrani«
  Then ulov se ne shrani
  And izpiše se »Izberi vrsto ribe.«

Scenario: zavrnjeno dovoljenje za kamero
  Given ribič na zaslonu »Nov ulov« tapne »Fotografiraj«
  When dovoljenje za kamero zavrne
  Then izpiše se »Brez dovoljenja za kamero fotografije ni mogoče dodati.«
  And ulov lahko shrani brez fotografije

Scenario: ni povezave
  Given naprava nima internetne povezave
  When ribič vpiše ulov in tapne »Shrani«
  Then ulov se takoj prikaže na zavihku »Moji ulovi«
  And izpiše se »Ni povezave – ulov bo poslan, ko bo povezava.«

Scenario: brisanje ulova
  Given ribič ima na zavihku »Moji ulovi« ulov, vrnjen v reko
  When ga povleče v levo in potrdi »Izbriši«
  Then ulov se izbriše, prav tako njegova fotografija na napravi
  And ribiču se odšteje 10 točk, ki jih je za ulov prejel (US-09)
```

### US-08: Ribji album

**Kot** ribič **želim** zbirko kartic vseh slovenskih vrst rib, ki se odklenejo ob prvem ulovu, **da** imam cilj in motivacijo za ribolov na različnih revirjih.

**Prioriteta:** Must

```gherkin
Scenario: odklep nove kartice
  Given ribič še ni ujel nobene soške postrvi
  When shrani ulov vrste »soška postrv«
  Then prikaže se okno »Nova kartica!«
  And v »Ribjem albumu« je kartica soške postrvi odklenjena

Scenario: redka kartica
  Given ribič še ni ujel nobenega sulca
  When shrani ulov vrste »sulec«
  Then prikaže se okno »✨ Redka kartica! ✨«
  And kartica sulca ima v albumu zlat rob

Scenario: zaklenjena kartica
  Given ribič še ni ujel lipana
  When v »Ribjem albumu« tapne kartico lipana
  Then izpiše se »Lipan: kartica se odklene ob prvem ulovu te vrste.«

Scenario: prikaz napredka
  Given v bazi je 15 vrst rib
  And ribič je ujel 4 različne vrste
  When odpre »Ribji album«
  Then prikaže se »Zbranih 4 / 15«
  And 11 kartic je prikazanih kot zaklenjenih (siva kartica s ključavnico)
```

### US-09: Točke ujemi in spusti

**Kot** ribič **želim** za vsako ribo, ki jo vrnem v reko, prejeti točke, **da** sem nagrajen za trajnostni ribolov.

**Prioriteta:** Should

```gherkin
Scenario: točke za spuščeno ribo
  Given ribič ima 30 točk
  When vpiše ulov in vklopi »Vrnjena v reko«
  Then ribič ima 40 točk
  And izpiše se »+10 točk za ujemi in spusti!«

Scenario: riba ni vrnjena
  Given ribič ima 30 točk
  When vpiše ulov brez oznake »Vrnjena v reko«
  Then ribič ima še vedno 30 točk

Scenario: spuščena riba brez povezave
  Given ribič ima 30 točk in naprava nima internetne povezave
  When vpiše ulov z oznako »Vrnjena v reko« in tapne »Shrani«
  Then izpiše se »+10 točk za ujemi in spusti! Ni povezave – ulov bo poslan, ko bo povezava.«
  And v aplikaciji takoj piše 40 točk
  And ulov in točke se pošljejo skupaj, ko je povezava (pravila sprejmejo točke le z ulovom v istem paketu)
```

### US-10: Popust s točkami

**Kot** ribič **želim** pri nakupu dovolilnice unovčiti točke kot popust, **da** imam od zbranih točk konkreten prihranek.

**Prioriteta:** Should

```gherkin
Scenario: unovčenje točk
  Given ribič ima 250 točk
  And dnevna dovolilnica stane 25,00 €
  When na zaslonu »Nakup dovolilnice« vklopi »Unovči točke«
  Then cena se zniža na 23,00 €
  And po nakupu ima ribič 50 točk

Scenario: premalo točk
  Given ribič ima 60 točk
  When odpre zaslon »Nakup dovolilnice«
  Then stikalo »Unovči točke« je onemogočeno
  And izpiše se »Imaš 60 točk. Za popust potrebuješ vsaj 100 točk.«

Scenario: točke se med nakupom spremenijo
  Given ribič je potrdil plačilo s popustom 2,00 €
  And medtem je na drugem telefonu porabil del točk
  When se nakup izvede
  Then dovolilnica se ne ustvari in točke se ne odštejejo
  And izpiše se »Stanje točk se je medtem spremenilo. Preveri znesek in poskusi znova.«
```

### US-11: Preverjanje dovolilnice (čuvaj)

**Kot** ribiški čuvaj **želim** skenirati QR kodo na ribičevem telefonu, **da** na kraju vidim, ali ima veljavno dovolilnico za ta revir.

**Prioriteta:** Should

```gherkin
Scenario: čuvaj vidi samo preverjanje
  Given uporabnik ima v bazi vlogo »cuvaj«
  When se prijavi
  Then prikaže se zaslon čuvaja s fotografijo, gumbom »Skeniraj« in odjavo
  And spodnje vrstice z revirji, dovolilnicami, albumom in profilom ni

Scenario: veljavna dovolilnica
  Given čuvaj je na zaslonu »Preveri dovolilnico«
  When skenira QR kodo dovolilnice, ki velja danes
  Then prikaže se zeleno sporočilo »Veljavna« z imenom ribiča, revirjem in datumom veljavnosti

Scenario: potekla dovolilnica
  Given čuvaj je na zaslonu »Preveri dovolilnico«
  When skenira QR kodo dovolilnice, ki je potekla
  Then prikaže se rdeče sporočilo »Ni veljavna – potekla 27. 11. 2026«

Scenario: dovolilnica še ne velja
  Given čuvaj je na zaslonu »Preveri dovolilnico«
  When skenira QR kodo dovolilnice, ki začne veljati 1. 12. 2026
  Then prikaže se jantarno sporočilo »Še ne velja – velja od 1. 12. 2026«

Scenario: dovolilnica za drug revir
  Given čuvaj je na zaslonu »Preveri dovolilnico« izbral revir »Soča – Tolmin«
  When skenira veljavno dovolilnico za revir »Krka – Žužemberk«
  Then prikaže se jantarno sporočilo »Velja za drug revir: Krka – Žužemberk«

Scenario: neznana koda
  Given čuvaj je na zaslonu »Preveri dovolilnico«
  When skenira QR kodo, ki ni dovolilnica RIBARTes
  Then prikaže se »Neznana koda«

Scenario: dovolilnica ne obstaja
  Given čuvaj je na zaslonu »Preveri dovolilnico« in ima povezavo
  When vpiše kodo ali skenira QR kodo dovolilnice, ki je ni v bazi
  Then prikaže se »Dovolilnica ne obstaja«

Scenario: ročni vnos kode
  Given kamera ne deluje ali čuvaj zanjo nima dovoljenja
  And na ribičevem zaslonu dovolilnice pod QR kodo piše »Koda za čuvaja ID4821«
  When čuvaj tapne »Vpiši kodo«, vpiše »ID4821« in tapne »Preveri«
  Then prikaže se enak rezultat kot pri skeniranju, med podatki dovolilnice pa je »Koda ID4821«

Scenario: preverjanje brez signala
  Given čuvaj je ob povezavi izbral revir »Soča – Tolmin«
  And izpiše se »Shranjenih dovolilnic: 12. Preveriš jih lahko tudi brez signala.«
  And čuvaj nato nima povezave
  When skenira QR kodo dovolilnice za ta revir, ki velja danes
  Then prikaže se »Veljavna«
  And pod rezultatom piše »Brez povezave – preverjeno iz shrambe naprave. Stanje se je od prenosa morda spremenilo.«

Scenario: brez signala, dovolilnica ni shranjena
  Given čuvaj nima povezave
  When skenira QR kodo dovolilnice, ki je naprava še nima shranjene
  Then prikaže se »Ni povezave – dovolilnice ni mogoče preveriti«
```

Pri ročnem vnosu so velike in male črke, presledki in vezaj nepomembni, zadošča tudi samo 4 števke (»4821«). Dovolilnice, kupljene pred uvedbo kratke kode, jo dobijo, ko se ribiču ob povezavi naložijo (če še niso potekle); dokler je nimajo, je pod QR kodo dolga številka, ki jo čuvaj prav tako lahko vpiše. Kratko kodo aplikacija sprejme samo pri ročnem vnosu, ne iz skenirane QR kode.

Če čuvaj revirja ne izbere (»Ne preverjaj revirja«), aplikacija revirja dovolilnice ne primerja. Potekla dovolilnica za drug revir se prikaže kot »Ni veljavna – potekla …«, ker potekla dovolilnica ne velja nikjer. Pod vsakim rezultatom je kratek šaljiv komentar strica ribiča (npr. »Hmpf. Vse v redu. Lahko ribari.«).

Preverjanje brez signala uporablja lokalno shrambo Firestore: ob izbiri revirja aplikacija prenese vse dovolilnice tega revirja. Rezultat je tako star kot zadnji prenos, zato je vidno označen. Kriptografsko podpisanih QR kod, ki bi jih bilo mogoče preveriti brez kakršnih koli podatkov, ta različica nima, ker bi podpis zahteval strežnik (ključ v aplikaciji bi bilo mogoče prebrati).

### US-12: Tedenska lestvica

**Kot** ribič **želim** videti lestvico največjih ulovov tega tedna po rekah, **da** se lahko primerjam z drugimi ribiči.

**Prioriteta:** Could

```gherkin
Scenario: prikaz lestvice
  Given ta teden je bilo na Soči vpisanih 8 ulovov
  When ribič odpre »Tedenska lestvica« in izbere reko »Soča«
  Then prikaže se 8 ulovov, razvrščenih po dolžini od največje do najmanjše
  And prvi trije so na zmagovalnem odru, ime ribiča pa je skrajšano (npr. »Janez N.«)
  And ribičevi lastni ulovi so označeni z »Ti«

Scenario: ni ulovov
  Given ta teden na Krki ni bilo vpisanih ulovov
  When ribič izbere reko »Krka«
  Then izpiše se »Ta teden še ni ulovov« in »Vpiši ulov s te reke in bodi prvi na lestvici.«
```

Teden se začne v ponedeljek ob 00:00. Prikazanih je največ 10 mest; ulovi brez revirja (in s tem brez reke) na lestvici niso. Pod lestvico piše »Zmagovalec tedna prejme nagrado sponzorja.«, sama podelitev nagrad pa ni del aplikacije (Won't).

### US-13: Rezervacija priprave ulova v gostilni

**Kot** ribič **želim** v partnerski gostilni ob reki rezervirati pripravo svojega ulova, **da** ga lahko pojem sveže pripravljenega takoj po ribolovu.

**Prioriteta:** Could

```gherkin
Scenario: uspešna rezervacija
  Given ribič je na zaslonu »Ti ujameš, mi spečemo« (Gostilne)
  When izbere »Gostilna Pri Soči«, 1 osebo, uro 13:00 in tapne »Rezerviraj ob 13:00 · 12,00 €«
  Then rezervacija se shrani
  And izpiše se »Rezervacija potrjena za 13:00.«

Scenario: ura v preteklosti
  Given ura je 14:00 in gostilna je odprta od 11. do 21. ure
  When ribič za današnji dan pogleda proste ure
  Then ponujene so ure od 15:00 do 20:00 na pol ure (ura 13:00 ni na voljo, 14:30 pa je premalo vnaprej)
  And dokler ura ni izbrana, je gumb »Izberi uro« onemogočen

Scenario: brez povezave
  Given naprava nima internetne povezave
  When ribič tapne »Rezerviraj ob 13:00 · 12,00 €«
  Then rezervacija se ne shrani
  And izpiše se »Rezervacija ni uspela, ni povezave. Poskusi znova.«

Scenario: preklic rezervacije
  Given ribič ima potrjeno rezervacijo v prihodnosti
  When jo pod »Moje rezervacije« prekliče in potrdi »Prekliči rezervacijo«
  Then rezervacija dobi stanje »preklicana«
  And izpiše se »Rezervacija je preklicana.«
```

Termini so na pol ure, od odprtja gostilne do ene ure pred zaprtjem, in vsaj 30 minut vnaprej (8.11). Dan je mogoče izbrati do 30 dni naprej. Rezervacija se plača ob prihodu (cena priprave × število oseb).

### US-14: Opomniki

**Kot** ribič **želim** dobiti obvestilo, preden mi poteče dovolilnica, **da** me čuvaj ne preseneti z neveljavno dovolilnico.

**Prioriteta:** Could

```gherkin
Scenario: opomnik pred potekom
  Given ribič ima vklopljen opomnik »Pred potekom dovolilnice«
  And ima dnevno dovolilnico, ki velja do 23:59
  When je ura 22:59
  Then telefon prikaže obvestilo »Dovolilnica poteče čez 1 uro«
  And dotik obvestila odpre to dovolilnico s QR kodo

Scenario: zavrnjeno dovoljenje za obvestila
  Given ribič po prvem nakupu dovolilnice zavrne dovoljenje za obvestila
  When se dovolilnica bliža poteku
  Then obvestilo se ne prikaže, aplikacija pa deluje naprej
  And aplikacija za dovoljenje znova vpraša šele, ko ribič v profilu izklopi in vklopi stikalo »Pred potekom dovolilnice«

Scenario: odjava
  Given ribič ima načrtovane opomnike
  When se odjavi
  Then vsi opomniki na napravi se prekličejo
```

Opomnik je privzeto vklopljen. Dovoljenje za obvestila aplikacija zahteva šele po prvem nakupu dovolilnice ali ob vklopu stikala v profilu, ne ob zagonu. Opomniki so načrtovani na napravi (brez strežnika), zato se ob vsaki spremembi dovolilnic načrt obnovi. Načrtovanih je največ 20 opomnikov (najbližji poteki). Ker aplikacija ne zahteva dovoljenja za natančne alarme, lahko Android obvestilo zaradi varčevanja z baterijo zamakne, zato ura obvestila ni zagotovljena na minuto natančno.

### US-15: Zgodovina dovolilnic

**Kot** ribič **želim** videti vse svoje nakupe in koliko sem porabil za dovolilnice, **da** imam pregled nad stroški ribolova.

**Prioriteta:** Could

```gherkin
Scenario: povzetek porabe
  Given ribič je kupil 3 dovolilnice za skupno 45,00 € in pri eni unovčil 4,00 € popusta
  When v profilu odpre »Zgodovina dovolilnic«
  Then prikaže se »Skupaj porabljeno 45,00 €«, 3 dovolilnice in 4,00 € prihranjeno s točkami
  And porabo razčleni po revirjih, od največje do najmanjše

Scenario: brez nakupov
  Given ribič še ni kupil dovolilnice
  When odpre »Zgodovina dovolilnic«
  Then izpiše se »Še nimaš kupljenih dovolilnic«
```

### US-16: Moja lokacija na zemljevidu

**Kot** ribič **želim** na zemljevidu videti, kje sem, **da** vidim, kateri revirji in gostilne so mi najbližje.

**Prioriteta:** Could

```gherkin
Scenario: moja lega na zemljevidu
  Given ribič je na zaslonu »Zemljevid«
  When tapne »Moja lokacija« in dovoli dostop do lokacije
  Then zemljevid se premakne na ribičevo lego in jo označi z modro piko

Scenario: lokacija zavrnjena
  Given ribič je dostop do lokacije trajno zavrnil
  When tapne »Moja lokacija«
  Then izpiše se »Dovoljenje za lokacijo je zavrnjeno. Omogoči ga v nastavitvah aplikacije.« z gumbom »Nastavitve«
  And zemljevid ostane, kjer je bil
```

### US-17: Deljenje ulova

**Kot** ribič **želim** svoj ulov deliti kot sliko kartice z vrsto, dolžino in fotografijo, **da** se lahko pohvalim prijateljem.

**Prioriteta:** Could

```gherkin
Scenario: deljenje kartice
  Given ribič je v ribjem albumu na seznamu svojih ulovov
  When tapne ulov »Lipan, 26 cm«
  Then prikaže se predogled kartice z vrsto, dolžino, revirjem, datumom in znakom RIBARTes
  And ob tapu »Deli ulov« se odpre sistemski meni za deljenje s sliko kartice

Scenario: ulov brez fotografije
  Given ribič ima ulov »Podust, 36 cm« brez fotografije
  When ga tapne na zavihku »Moji ulovi«
  Then kartica namesto fotografije prikaže zeleni preliv s trnkom
  And deliti jo je mogoče enako kot kartico s fotografijo

Scenario: deljenje ne uspe
  Given ribič je v predogledu kartice ulova
  When tapne »Deli ulov« in izdelava slike ali odprtje menija ne uspe
  Then izpiše se »Deljenje ni uspelo. Poskusi znova.«
```

### Won't (zavestno izpuščeno)

- Pravo plačilo (kartica, Apple Pay, Google Pay): zahteva pogodbo s plačilnim ponudnikom in varnostni pregled, kar presega obseg seminarske naloge. Plačilo je simulirano.
- Upravljanje revirjev za ribiške družine: zahteva ločeno vlogo in skrbniški vmesnik. Revirji so vneseni neposredno v bazo.
- Prenos fotografij v oblak (Firebase Storage): za nove projekte zahteva plačljivi paket. Fotografije ostanejo na napravi.
- Nagrade sponzorjev za zmagovalca tedna: zahteva dogovore s sponzorji.
- Aplikacija za gostilne (sprejem in potrjevanje rezervacij): ločena aplikacija.

---

## 3. Nefunkcionalne zahteve

Meritve zmogljivosti so izvedene na emulatorju Pixel 8 (Android, razvojna različica aplikacije) z delujočo internetno povezavo, razen kjer je navedeno drugače.

| Oznaka | Kategorija | Zahteva | Kako preverimo |
|---|---|---|---|
| NFR-01 | Zmogljivost | Seznam revirjev se prikaže v manj kot 1 s po odprtju zaslona »Revirji« (po prvem nalaganju podatkov). | Merjenje s štoparico, 5 ponovitev. |
| NFR-02 | Zmogljivost | Iskanje po revirjih poteka na napravi brez klica na omrežje; seznam se posodobi ob vsakem vpisanem znaku, noben okvir pri tem ne traja več kot 16 ms (60 sličic na sekundo). | Vpis besede »lipan« v profilni različici, Flutter DevTools (Performance): brez okvirjev, daljših od 16 ms. |
| NFR-03 | Zanesljivost | Brez povezave zaslon »Moje dovolilnice« prikaže zadnje naložene dovolilnice s QR kodo. | Letalski način, odpri zaslon. |
| NFR-04 | Zanesljivost | Nakup brez povezave ne ustvari dovolilnice; ribič v največ 15 s dobi sporočilo o neuspehu. | Letalski način, poskus nakupa, preverjanje zbirke `dovolilnice`. |
| NFR-05 | Zanesljivost | Ulov, vpisan brez povezave, se v manj kot 1 s prikaže v aplikaciji in se pošlje v bazo v 1 minuti po vzpostavitvi povezave. | Letalski način, vpis ulova, izklop letalskega načina, preverjanje zbirke `ulovi`. |
| NFR-06 | Varnost (MASVS-AUTH) | Aplikacija gesla ne shranjuje; prijava poteka prek Firebase Authentication. Geslo ima vsaj 6 znakov. | Pregled kode, US-01 scenarij »prekratko geslo«. |
| NFR-07 | Varnost (MASVS-AUTH) | Ribič lahko bere samo svoj profil, svoje dovolilnice in rezervacije; dovolilnico drugega ribiča lahko prebere samo uporabnik z vlogo »cuvaj«. Ulove berejo vsi prijavljeni (tedenska lestvica), ustvari in izbriše pa jih lahko samo lastnik. Po nakupu dovolilnice ni mogoče spremeniti; edina izjema je enkratna dodelitev kratke kode dovolilnici, kupljeni pred uvedbo kod (8.12). | Varnostna pravila Firestore (`docs/firestore.rules`), samodejni testi v `test_pravil/` na emulatorju Firestore (`npm test`, 42 testov). |
| NFR-08 | Varnost (MASVS-AUTH) | Ribič si ne more sam dodeliti vloge »cuvaj«. | Pravilo za `uporabniki` (`vloga` se ob posodobitvi ne sme spremeniti). |
| NFR-09 | Varnost (MASVS-NETWORK) | Vsa komunikacija s Firebase poteka prek šifrirane povezave (HTTPS/TLS), ki jo zagotavlja Firebase SDK. | Dokumentacija Firebase. |
| NFR-10 | Varnost (MASVS-STORAGE) | Fotografije ulova so shranjene v zasebni mapi aplikacije, do katere druge aplikacije nimajo dostopa. | Pregled kode (`getApplicationDocumentsDirectory`). |
| NFR-11 | Zasebnost (MASVS-PRIVACY) | Podatki v Firestore so shranjeni v regiji EU. | Firebase konzola, nastavitve baze. |
| NFR-12 | Dostopnost | Vse dotikalne površine (gumbi, stikala, čipi, ikone) so velike vsaj 48 × 48 dp (Android) oziroma 44 × 44 pt (iOS); ikone brez besedila imajo opis (tooltip) za bralnik zaslona. | Tema določa najmanjšo velikost gumbov (`tema/tema.dart`); pregled zaslonov s Flutter Inspector in TalkBack. |
| NFR-13 | Združljivost | Aplikacija deluje na Androidu 7.0 (API 24) ali novejšem in na iOS 15.0 ali novejšem. | `minSdk` 24 (`android/app/build.gradle.kts`, privzeto v Flutterju) in `IPHONEOS_DEPLOYMENT_TARGET` 15.0 (projekt Xcode). Preizkušeno na emulatorju z Androidom 7.0 (API 24): prijava, domači zaslon, revirji z vremenom, zemljevid, dovolilnica s QR kodo, album in profil delujejo. Različico za iOS je mogoče zgraditi le na macOS z Xcode, zato je na napravah preizkušena samo različica za Android. |
| NFR-14 | Zanesljivost | Sesutja izdajne različice se samodejno zabeležijo v Firebase Crashlytics (v razvojni različici je zbiranje izklopljeno). | Firebase konzola, razdelek Crashlytics. |
| NFR-15 | Zmogljivost | Namestitveni paket za telefon (APK za arm64) je manjši od 35 MB. | `flutter build apk --release --split-per-abi`; izmerjeno 30,0 MB. |
| NFR-16 | Uporabnost | Aplikacija ima svetlo in temno temo, ki sledi nastavitvi telefona; v obeh so vsa besedila in ikone berljivi (brez besedila v barvi ozadja). | Preklop teme v nastavitvah telefona in pregled vseh zaslonov; testi gradnikov izrišejo zgodovino dovolilnic in kartico ulova za deljenje v obeh temah (`gradniki_test.dart`). |

**Znana omejitev:** točke za ujemi in spusti prišteje aplikacija na napravi. Varnostna pravila dovolijo povečanje za natanko 10 točk le skupaj z novim ulovom z oznako »vrnjena v reko«, ne morejo pa preveriti, ali je bil ulov resničen. V produkcijski različici bi točke prištel strežnik (npr. Cloud Functions), ki bi ulov tudi preveril (npr. s fotografijo).

### 3.1 Osebni podatki in dovoljenja

| Podatek ali dovoljenje | Zakaj ga potrebujemo | Kdaj ga zahtevamo | Kje je shranjen |
|---|---|---|---|
| Ime in priimek | Prikaz na dovolilnici, da čuvaj preveri ribiča; na tedenski lestvici skrajšano (npr. »Janez N.«). | Ob registraciji. | Firebase Authentication in Firestore (`uporabniki`, kopija v dovolilnicah, ulovih in rezervacijah), EU. |
| E-pošta | Prijava v račun. | Ob registraciji. | Firebase Authentication in Firestore (`uporabniki`), EU. |
| Geslo | Prijava v račun. | Ob registraciji. | Samo Firebase Authentication (zgoščeno); aplikacija ga ne hrani. |
| Dovolilnice | Dokazilo o plačilu in veljavnosti. | Ob nakupu. | Firestore (`dovolilnice`), EU, in predpomnilnik na napravi. |
| Ulovi (vrsta, mere, revir, datum) | Dnevnik ulova, ribji album in tedenska lestvica. | Ob vpisu ulova. | Firestore (`ulovi`), EU, in predpomnilnik na napravi. Berejo jih vsi prijavljeni uporabniki (lestvica). |
| Rezervacije (gostilna, termin, število oseb, opomba) | Rezervacija priprave ulova (US-13). | Ob rezervaciji. | Firestore (`rezervacije`), EU; bere jih samo ribič. |
| Fotografija ulova | Dokaz o ulovu, prikaz v seznamu. | Ob tapu »Fotografiraj« ali »Iz galerije«. | Samo na napravi, v zasebni mapi aplikacije. |
| Dovoljenje CAMERA | Fotografiranje ulova (US-07), skeniranje QR kode (US-11). | Šele ob tapu »Fotografiraj« oziroma ob odprtju skenerja, ne ob zagonu. | – |
| Dostop do galerije | Izbira obstoječe fotografije. | Ob tapu »Iz galerije« (sistemski izbirnik fotografij, brez posebnega dovoljenja). | – |
| Približna lokacija (ACCESS_COARSE_LOCATION) | Lega ribiča na zemljevidu (US-16). | Šele ob tapu »Moja lokacija« na zemljevidu. | Nikjer: uporabi se le na napravi in se ne shrani ali pošlje. |
| Obvestila (POST_NOTIFICATIONS) | Opomnik pred potekom dovolilnice (US-14). | Po prvem nakupu dovolilnice ali ob vklopu opomnika v profilu. | Nastavitev opomnika je samo na napravi. |
| Koordinate revirja ali Ljubljane | Vreme ob revirju in v predalu »Dan ob vodi«. | Ob odprtju podrobnosti revirja, kartice revirja na zemljevidu ali predala »Dan ob vodi«. | Pošljejo se storitvi Open-Meteo; to so koordinate revirja oziroma Ljubljane, ne ribiča, zato ne razkrijejo osebnih podatkov. |
| Poročila o sesutjih | Odpravljanje napak (NFR-14). | Samodejno v izdajni različici. | Firebase Crashlytics (sklad klicev, model naprave, različica sistema; brez imena, e-pošte in lokacije). |

Lokacija je samo približna in se ne shrani. Če ribič dovoljenje za kamero zavrne, lahko ulov shrani brez fotografije (US-07); če zavrne lokacijo ali obvestila, aplikacija deluje naprej brez prikaza lege na zemljevidu oziroma brez opomnikov.

---

## 4. Uporabniški vmesnik

### 4.1 Tok zaslonov

```mermaid
flowchart LR
    P[Prijava] -->|Registriraj se| R[Registracija]
    R -->|Ustvari račun| P
    P -->|Prijava| D[Domači zaslon]
    D -->|Revirji| RS[Revirji]
    RS -->|tap na revir| RD[Podrobnosti revirja]
    RD -->|Kupi dovolilnico| N[Nakup dovolilnice]
    N -->|Plačaj in potrdi| QR[Dovolilnica s QR kodo]
    D -->|Dovolilnice| MD[Moje dovolilnice]
    MD -->|tap na dovolilnico| QR
    D -->|Ribji album in ulovi| A[Ribji album / Moji ulovi]
    D -->|Nov ulov| U[Nov ulov]
    A -->|Nov ulov| U
    U -->|Shrani| A
    A -->|tap na ulov| DL[Predogled deljenja]
    D -->|jeziček zlate ure| DV[Dan ob vodi]
    D -->|Profil| PR[Profil]
    PR -->|Zgodovina dovolilnic| ZG[Zgodovina dovolilnic]
    ZG -->|tap na nakup| QR
    PR -->|Odjava| P
```

Domov, Revirji, Dovolilnice, Album in Profil so zavihki spodnje vrstice; gumb Nazaj na drugem zavihku vrne na domači zaslon. Po »Shrani« se zaslon Nov ulov zapre in ribič je spet tam, od koder ga je odprl (domači zaslon ali album). Zasloni Zemljevid (z zaslona Revirji), Lestvica in Gostilne (z domačega zaslona oziroma profila) v diagramu niso prikazani. Diagram velja za ribiča. Čuvaj ima po prijavi svoj tok:

```mermaid
flowchart LR
    P[Prijava] -->|vloga cuvaj| C[Zaslon čuvaja]
    C -->|Skeniraj| PD[Preveri dovolilnico]
    PD -->|Skeniraj naslednjo| PD
    C -->|Odjava| P
```

### 4.2 Zasloni

Zasloni upoštevajo smernice Material Design 3 (privzete komponente Flutterja). Slike so posnetki zaslona z emulatorja.

Aplikacija ima svetlo in temno temo, ki sledi nastavitvi telefona (barve iz sistema oblikovanja »Bistra voda« v `tema/tema.dart`). Spodnja posnetka kažeta temno temo (domači zaslon ponoči in profil), vsi ostali posnetki v tem razdelku so v svetli temi.

<img src="img/domov-temna.png" alt="Domači zaslon v temni temi" width="45%"> <img src="img/profil-temna.png" alt="Profil v temni temi" width="45%">

#### Prijava

<img src="img/prijava.png" alt="Prijava" width="45%">

Ribič vpiše e-pošto in geslo. Napaka se izpiše pod obrazcem. Povezava »Pozabljeno geslo?« pošlje e-pošto za novo geslo, »Nimaš računa? Registriraj se« vodi na registracijo. **Pokriva:** US-02

#### Registracija

<img src="img/registracija.png" alt="Registracija" width="45%">

Ime in priimek, e-pošta in geslo (vsaj 6 znakov). **Pokriva:** US-01

#### Domači zaslon

<img src="img/domov-dan.png" alt="Domači zaslon podnevi" width="45%"> <img src="img/domov-noc.png" alt="Domači zaslon ponoči" width="45%">

Fotografija s pozdravom glede na del dneva, nasvetom dneva in jezičkom do zlate ure (odpre predal »Dan ob vodi« s potjo sonca, vremenom in luno). Pod njo kartica »Moj napredek« (točke in napredek do popusta, število ulovov in zbranih kartic), veljavne dovolilnice s hitrim dostopom do QR kode in ploščice Revirji, Ribji album, Lestvica in Gostilne. Gumb »Nov ulov« spodaj desno, gumb za profil v zgornji vrstici. Videz se spreminja z delom dneva. Levo: podnevi med večerno zlato uro – pozdrav »Zlata ura, tester3«, jeziček kaže, da zlata ura traja še 23 minut (»še 23 min«). Desno: ponoči je fotografija zatemnjena, pozdrav je »Lahko noč, tester3« z luno, jeziček pa kaže čas do jutranje zlate ure (»6 h 31 min do zlate ure«). **Pokriva:** US-06, US-07, US-09

#### Dan ob vodi

<img src="img/dan-ob-vodi-dan.png" alt="Dan ob vodi podnevi" width="45%"> <img src="img/dan-ob-vodi-noc.png" alt="Dan ob vodi ponoči" width="45%">

Predal z domačega zaslona: najboljši čas za ribolov (naslednja zlata ura), pot sonca z vzhodom in zahodom, trenutno vreme z ribolovno napovedjo in časovnica dneva (vzhod, jutranja zlata ura, sončno poldne, večerna zlata ura, zahod). Časi so izračunani za Ljubljano (8.9), vreme in napoved sta iz Open-Meteo (8.10). Levo: podnevi med večerno zlato uro – »Zlata ura je zdaj!«, koliko časa še traja, sonce tik pred zahodom in pretekli dogodki dneva z oznako »minilo«. Desno: ponoči – »Najboljši čas za ribolov« z naslednjo (jutranjo) zlato uro, odštevanje »do zlate ure« in vsi dogodki dneva še pred nami (»čez 5 h«). **Pokriva:** US-04 (enak izračun zlate ure in napovedi kot ob revirju)

#### Revirji

<img src="img/revirji.png" alt="Revirji" width="45%">

Iskalno polje in seznam revirjev s fotografijo, ribiško družino, vrstami rib in ceno dnevne dovolilnice. Gumb »Zemljevid« odpre zemljevid revirjev in gostiln. **Pokriva:** US-03, US-16

#### Podrobnosti revirja

<img src="img/revir.png" alt="Podrobnosti revirja" width="45%">

Fotografija revirja (z Wikimedia Commons, z navedbo avtorja in licence), opis, vreme ob revirju z ribolovno napovedjo in zlato uro, vrste rib, pravila in cene vseh treh vrst dovolilnic ter gumb »Kupi dovolilnico«. **Pokriva:** US-04

#### Nakup dovolilnice

<img src="img/nakup.png" alt="Nakup dovolilnice" width="45%">

Izbira vrste (dnevna, tedenska, letna) in datuma začetka, sporočilo in onemogočen gumb »Plačaj«, če ima ribič za ta revir v izbranem obdobju že dovolilnico iste vrste, stikalo »Unovči točke«, povzetek veljavnosti in cene ter gumb »Plačaj« s potrditvijo simuliranega plačila. **Pokriva:** US-05, US-10

#### Dovolilnica s QR kodo

<img src="img/dovolilnica.png" alt="Dovolilnica" width="45%">

Oznaka stanja (Veljavna, Še ne velja, Potekla), QR koda na belem ozadju, ime ribiča, obdobje veljavnosti, morebitni popust in plačani znesek ter pod QR kodo kratka koda za čuvaja (npr. »ID4821«) za ročni vnos, če skeniranje ne deluje (dokler starejša dovolilnica kode ne dobi, je namesto nje dolga številka). Pri veljavni dovolilnici se obroč okrog QR kode vrti in teče ura, da čuvaj loči živo dovolilnico od posnetka zaslona; pri dovolilnici, ki še ne velja ali je potekla, je QR koda pol prosojna. **Pokriva:** US-06

#### Moje dovolilnice

<img src="img/moje-dovolilnice.png" alt="Moje dovolilnice" width="45%">

Aktivne dovolilnice (veljavne in prihodnje) zgoraj, potekle pod »Zgodovina«. V kotu je animiran lik strica ribiča, ki ribiča brez veljavne dovolilnice opomni na nakup. **Pokriva:** US-06

#### Nov ulov

<img src="img/nov-ulov.png" alt="Nov ulov" width="45%">

Vrsta ribe (obvezno), revir (privzeto »Brez revirja«), dolžina (obvezno; vpis ali drsnik z ravnilom in šaljivim komentarjem velikosti), teža, fotografija (kamera ali galerija) in stikalo »Vrnjena v reko« (»Ujemi in spusti: +10 točk«). **Pokriva:** US-07, US-09

#### Ribji album in Moji ulovi

<img src="img/album.png" alt="Ribji album" width="45%">

Zavihek Album: napredek »Zbranih X / 15« in mreža kartic, odklenjene so obarvane, redke vrste imajo zlat rob. Tap na odklenjeno kartico pokaže vse ulove te vrste. Zavihek Moji ulovi: seznam ulovov s sličico fotografije; tap odpre predogled za deljenje, poteg v levo izbriše ulov. **Pokriva:** US-07, US-08, US-17

#### Predogled deljenja

<img src="img/deljenje.png" alt="Predogled deljenja" width="45%">

Spodnji list s kartico ulova (fotografija ali zeleni preliv s trnkom, oznaka »Vrnjena v reko«, vrsta, dolžina, teža, revir, datum in znak RIBARTes) in gumbom »Deli ulov«, ki odpre sistemski meni za deljenje. Deli se natanko slika, ki je prikazana. **Pokriva:** US-17

#### Profil

<img src="img/profil.png" alt="Profil" width="45%">

Ime, e-pošta, statistika (ulovi, vrnjene ribe, točke, kartice, dovolilnice, največji ulov), 7 značk (8.8), stikalo opomnika pred potekom dovolilnice, povezave na Zgodovino dovolilnic, Lestvico in Gostilne ter odjava. **Pokriva:** US-02, US-14, US-15

#### Zgodovina dovolilnic

<img src="img/zgodovina.png" alt="Zgodovina dovolilnic" width="45%">

Skupna poraba, število dovolilnic, prihranek s točkami, poraba po revirjih (in po letih, če so nakupi v več letih) ter seznam vseh nakupov. **Pokriva:** US-15

#### Zemljevid

<img src="img/zemljevid.png" alt="Zemljevid" width="45%">

Revirji in gostilne kot oznake na zemljevidu OpenStreetMap z legendo, gumbi za povečavo in »Moja lokacija«. Tap na oznako odpre kartico z gumbom »Podrobnosti in nakup« (revir) oziroma »Rezerviraj« (gostilna). **Pokriva:** US-16

#### Tedenska lestvica

<img src="img/lestvica.png" alt="Tedenska lestvica" width="45%">

Obdobje tedna, izbira reke, zmagovalni oder za prva tri mesta in seznam do 10. mesta; lastni ulovi so označeni s »Ti«. Na posnetku je izbrana Ljubljanica, kjer so bili ta teden vpisani trije ulovi, zato so zasedene vse tri stopnice odra. **Pokriva:** US-12

#### Ti ujameš, mi spečemo (Gostilne)

<img src="img/gostilne.png" alt="Gostilne" width="45%">

Moje prihodnje rezervacije z gumbom za preklic in seznam partnerskih gostiln s krajem, delovnim časom, jedjo in ceno na osebo. **Pokriva:** US-13

#### Rezervacija

<img src="img/rezervacija.png" alt="Rezervacija" width="45%">

Izbira dneva, prostih ur (8.11), števila oseb (1–8), ulova, ki naj ga pripravijo (neobvezno; ponujeni so ulovi zadnjih 7 dni, ki niso bili vrnjeni v reko), in opombe. Gumb »Izberi uro« postane »Rezerviraj ob … · cena«, ko je ura izbrana. **Pokriva:** US-13

#### Zaslon čuvaja

<img src="img/cuvaj-dan.png" alt="Zaslon čuvaja podnevi" width="45%"> <img src="img/cuvaj-noc.png" alt="Zaslon čuvaja ponoči" width="45%">

Fotografija s pozdravom, kartica »Preveri dovolilnico« z gumbom »Skeniraj«, podatki čuvaja in odjava. Spodnje vrstice z zavihki ni. Glava se z delom dneva spreminja enako kot na domačem zaslonu ribiča. Levo: podnevi med večerno zlato uro (»Zlata ura, cuvaj2«). Desno: ponoči je fotografija zatemnjena, pozdrav je »Lahko noč, cuvaj2« z luno. **Pokriva:** US-11

#### Preveri dovolilnico

<img src="img/preveri-veljavna.png" alt="Preveri dovolilnico – veljavna" width="45%"> <img src="img/preveri.png" alt="Preveri dovolilnico – potekla" width="45%">

Izbira revirja (prenos dovolilnic za delo brez signala), kamera z okvirjem za QR kodo, svetilka, ročni vnos kode in plošča z rezultatom v bledi barvi izida (zelena, jantarna, rdeča, siva) s podatki dovolilnice in komentarjem strica ribiča. Levo: veljavna dovolilnica za izbrani revir Krka – Žužemberk, preverjena z ročnim vnosom kode »id4010« (zeleno »Veljavna«, med podatki »Koda ID4010«). Desno: potekla dovolilnica (rdeče »Ni veljavna – potekla …«); kupljena je bila pred uvedbo kratke kode in je kot potekla ne dobi, zato je preverjena z dolgo številko. **Pokriva:** US-11

---

## 5. Arhitektura

### 5.1 Kontekst (C4, raven 1)

```mermaid
flowchart TB
    RIB([Ribič]) -->|kupi dovolilnico, vpiše ulov| APP[RIBARTes<br/>mobilna aplikacija]
    CUV([Ribiški čuvaj]) -->|skenira QR kodo| APP
    APP -->|prijava, HTTPS| AUTH[Firebase Authentication]
    APP -->|podatki, HTTPS| FS[Cloud Firestore]
    APP -->|poročila o sesutjih, HTTPS| CR[Firebase Crashlytics]
    APP -->|vreme, HTTPS| OM[Open-Meteo]
    APP -->|ploščice zemljevida, HTTPS| OSM[OpenStreetMap]
```

### 5.2 Vsebniki (C4, raven 2)

Aplikacija nima lastnega strežnika. Kot zaledje uporablja storitve Firebase (Backend as a Service), poleg tega pa dva javna spletna vira brez ključa: Open-Meteo (vreme) in OpenStreetMap (zemljevid).

```mermaid
flowchart LR
    APP[Mobilna aplikacija<br/>Flutter / Dart] -->|Firebase SDK, HTTPS| AUTH[Firebase Authentication<br/>računi in gesla]
    APP -->|Firebase SDK, HTTPS / gRPC| FS[(Cloud Firestore<br/>dokumentna baza, regija EU)]
    APP --> CACHE[(Predpomnilnik Firestore<br/>na napravi)]
    APP --> FILES[(Zasebna mapa aplikacije<br/>fotografije ulovov)]
    APP --> CAM[Kamera naprave]
    APP -->|HTTPS| CR[Firebase Crashlytics<br/>poročila o sesutjih]
    APP -->|HTTPS, JSON| OM[Open-Meteo API<br/>vreme]
    APP -->|HTTPS, PNG| OSM[OpenStreetMap<br/>ploščice zemljevida]
    APP --> GPS[Lokacija naprave<br/>približna]
    APP --> NOT[Lokalna obvestila<br/>opomniki]
```

### 5.3 Plasti aplikacije

Koda v mapi `app/lib` je razdeljena na plasti po Googlovi priporočeni arhitekturi:

- **Zasloni** (`screens/`): Flutter widgeti. Stanje zaslona (vnosna polja, nalaganje, napake) hranijo `StatefulWidget`-i, podatke iz baze pa prikazujejo prek `StreamBuilder`, ki zaslon samodejno osveži ob vsaki spremembi v bazi. Ta del opravlja vlogo plasti ViewModel.
- **Repozitoriji** (`services/`): `AuthService`, `RevirService`, `DovolilnicaService`, `UlovService`, `GostilnaService`, `VremeService` (Open-Meteo), ter storitve naprave `ObvestilaService` (opomniki), `LokacijaService`, `DeljenjeService` in `PorocilaNapak` (Crashlytics). Zasloni Firebase nikoli ne kličejo neposredno, ampak samo metode teh razredov. Repozitoriji tudi prevedejo napake Firebase v sporočila za uporabnika.
- **Modeli** (`models/`): `Revir`, `Dovolilnica`, `Ulov`, `VrstaRibe`, `Gostilna`, `Rezervacija`, `Vreme`, ter čisti izračuni `Popust`, `Znacka`, `NacrtOpomnikov`, `PorabaDovolilnic`, `SoncniCas` in `LuninaMena`. Vsebujejo pretvorbo iz dokumenta Firestore in poslovna pravila (veljavnost, stanje dovolilnice, popust, iskanje, prosti termini gostilne, ribolovna napoved).
- **Viri podatkov:** Firebase Authentication, Cloud Firestore s predpomnilnikom na napravi, lokalne datoteke (fotografije) in Open-Meteo.

```mermaid
flowchart LR
    UI[Zasloni<br/>screens/, widgets/] --> VM[Stanje zaslona<br/>State, StreamBuilder,<br/>ValueNotifier]
    VM --> R[Repozitoriji<br/>services/]
    VM --> M[Modeli<br/>models/]
    R --> M
    R --> AUTH[Firebase Auth]
    R --> FS[(Cloud Firestore<br/>+ predpomnilnik)]
    R --> F[(Lokalne datoteke<br/>path_provider)]
    R --> SP[(shared_preferences)]
    R --> OM[Open-Meteo<br/>http]
```

Knjižnice po plasteh: **zasloni** uporabljajo Flutter z Material 3 (`material_ui`), `qr_flutter` (izris QR kode), `mobile_scanner` (skener, US-11), `flutter_map` in `latlong2` (zemljevid OpenStreetMap) ter `intl` (oblikovanje cen in datumov); **stanje zaslona** je v Flutterjevih `StatefulWidget`, `StreamBuilder` in `ValueNotifier`, brez dodatne knjižnice za upravljanje stanja; **repozitoriji** uporabljajo `firebase_core`, `firebase_auth`, `cloud_firestore`, `firebase_crashlytics`, `http` (Open-Meteo), `image_picker` (kamera, galerija), `geolocator` (lokacija, US-16), `share_plus` (deljenje, US-17) ter `flutter_local_notifications` in `timezone` (opomniki, US-14); **lokalni viri** so `path_provider` (zasebna mapa s fotografijami), `shared_preferences` (nastavitev opomnika) in predpomnilnik Firestore; **modeli** uporabljajo le tipa `DocumentSnapshot` in `Timestamp` iz `cloud_firestore` (pretvorba iz dokumenta) ter ikone Material za značke; izračuni (veljavnost, popust, opomniki, sončni čas, napoved) so čisti Dart.

---

## 6. Podatkovni model

Podatki so v dokumentni bazi Cloud Firestore. Vsaka entiteta je zbirka, vsak zapis dokument. Povezave so izvedene z ID-ji (npr. `dovolilnica.uid` kaže na uporabnika). Nekateri podatki so namenoma podvojeni (npr. `revirIme` v dovolilnici), da se dovolilnica prikaže brez dodatnega branja revirja in da ostane pravilna, tudi če se revir kasneje preimenuje.

```mermaid
erDiagram
    UPORABNIK ||--o{ DOVOLILNICA : "kupi"
    UPORABNIK ||--o{ ULOV : "vpiše"
    REVIR ||--o{ DOVOLILNICA : "velja za"
    REVIR |o--o{ ULOV : "ujet na"
    VRSTA_RIBE ||--o{ ULOV : "je vrste"
    UPORABNIK ||--o{ REZERVACIJA : "rezervira"
    GOSTILNA ||--o{ REZERVACIJA : "sprejme"
    ULOV |o--o{ REZERVACIJA : "pripravijo"
    DOVOLILNICA |o--o| KODA_DOVOLILNICE : "zaseda"

    UPORABNIK {
        string uid PK
        string ime
        string email
        int tocke
        string vloga
        string zadnjiUlov
        datetime ustvarjen
    }
    REVIR {
        string id PK
        string ime
        string reka
        string ribiskaDruzina
        string opis
        array vrste
        array pravila
        map cene
        double lat
        double lng
    }
    DOVOLILNICA {
        string id PK
        string uid FK
        string revirId FK
        string imeRibica
        string revirIme
        string reka
        string vrsta
        datetime veljaOd
        datetime veljaDo
        double polnaCena
        int popust
        int porabljeneTocke
        double cena
        datetime ustvarjena
        string koda
    }
    KODA_DOVOLILNICE {
        string koda PK
        string dovolilnicaId FK
        datetime veljaDo
    }
    ULOV {
        string id PK
        string uid FK
        string vrstaId FK
        string revirId FK
        string imeRibica
        string vrstaIme
        string revirIme
        string reka
        double dolzinaCm
        double tezaKg
        string fotoPot
        bool spuscena
        datetime datum
    }
    VRSTA_RIBE {
        string id PK
        string ime
        string latinsko
    }
    GOSTILNA {
        string id PK
        string ime
        string kraj
        string reka
        string revirId
        string opis
        string ponudba
        double cenaPriprave
        int odpreOb
        int zapreOb
        double lat
        double lng
    }
    REZERVACIJA {
        string id PK
        string uid FK
        string gostilnaId FK
        string ulovId FK
        string imeRibica
        string gostilnaIme
        string kraj
        string ulovOpis
        string opomba
        datetime termin
        int steviloOseb
        double cena
        string stanje
        datetime ustvarjena
    }
```

### Uporabnik (`uporabniki/{uid}`)

| Atribut | Tip | Obvezen | Opis |
|---|---|---|---|
| uid | string | da | ID dokumenta, enak ID-ju v Firebase Authentication. |
| ime | string | da | Ime in priimek. |
| email | string | da | E-poštni naslov. |
| tocke | number | da | Točke ujemi in spusti, začetna vrednost 0. |
| vloga | string | da | `ribic` ali `cuvaj`. Ob registraciji vedno `ribic`; spremeni jo lahko le upravljavec v konzoli. |
| zadnjiUlov | string | ne | ID ulova, ki je nazadnje prinesel točke; varnostna pravila z njim preverijo, da je povečanje točk upravičeno (8.6). |
| ustvarjen | timestamp | da | Čas registracije (strežnik). |

### Revir (`revirji/{id}`)

| Atribut | Tip | Obvezen | Opis |
|---|---|---|---|
| id | string | da | ID dokumenta, npr. `soca-tolmin`. |
| ime | string | da | Npr. »Soča – Tolmin«. |
| reka | string | da | Ime reke. |
| ribiskaDruzina | string | da | Upravljavec revirja. |
| opis | string | ne | Kratek opis. |
| vrste | array<string> | da | Imena vrst rib v revirju. |
| pravila | array<string> | ne | Pravila ribolova. |
| cene | map | da | `dnevna`, `tedenska`, `letna` v evrih, > 0. |
| lat, lng | number | ne | Koordinate za zemljevid in vreme. |

### Dovolilnica (`dovolilnice/{id}`)

| Atribut | Tip | Obvezen | Opis |
|---|---|---|---|
| id | string | da | Naključni ID; vsebina QR kode je `RIBARTES:{id}`. |
| uid | string | da | Lastnik (ribič). |
| imeRibica | string | da | Ime ob nakupu, za čuvaja. |
| revirId, revirIme, reka | string | da | Revir, za katerega velja. |
| vrsta | string | da | `dnevna`, `tedenska` ali `letna`. |
| veljaOd, veljaDo | timestamp | da | Obdobje veljavnosti (pravilo v 8.5). `veljaOd` od danes do 365 dni naprej, `veljaDo` > `veljaOd`, trajanje največ toliko, kot ga dovoli vrsta. |
| polnaCena | number | da | Cena po ceniku revirja. |
| popust | number | da | Popust s točkami v celih evrih (0, če točke niso bile unovčene). |
| porabljeneTocke | number | da | `popust` × 100. |
| cena | number | da | Plačani znesek v evrih (`polnaCena` − `popust`). |
| ustvarjena | timestamp | da | Čas nakupa (strežnik). |
| koda | string | ne | Kratka koda za ročni vnos, »ID« in 4 števke (8.12). Nove dovolilnice jo dobijo ob nakupu, starejše nepotekle pa enkrat naknadno (edina dovoljena sprememba dovolilnice); obakrat jo mora dovolilnica v isti transakciji zasesti v `kode_dovolilnic`. |

### Kratka koda (`kode_dovolilnic/{koda}`)

| Atribut | Tip | Obvezen | Opis |
|---|---|---|---|
| koda | string | da | ID dokumenta, npr. `ID4821`; zato ima koda naenkrat največ eno zasedbo. |
| dovolilnicaId | string | da | Dovolilnica, ki je kodo zasedla; v isti transakciji mora biti ustvarjena ali (starejša, brez kode) dobiti to kodo, z istim uidom. |
| veljaDo | timestamp | da | Enako kot `veljaDo` dovolilnice. Nova dovolilnica sme kodo ponovno zasesti šele 30 dni po tem času. |

Zasedbo berejo vsi prijavljeni (v transakciji nakupa se preveri, ali je koda prosta); osebnih podatkov nima. Brisanje ni dovoljeno.

### Ulov (`ulovi/{id}`)

| Atribut | Tip | Obvezen | Opis |
|---|---|---|---|
| id | string | da | Naključni ID. |
| uid | string | da | Ribič. |
| imeRibica | string | da | Ime ob vpisu (na lestvici skrajšano). |
| vrstaId, vrstaIme | string | da | Vrsta ribe. |
| revirId, revirIme, reka | string | ne | Revir ulova. |
| dolzinaCm | number | da | Dolžina v cm, od 1 do 300. |
| tezaKg | number | ne | Teža v kg, več kot 0 in največ 150. |
| fotoPot | string | ne | Pot do fotografije na napravi. |
| spuscena | bool | da | Ali je bila riba vrnjena v reko. |
| datum | timestamp | da | Čas vpisa (čas naprave, da obstaja tudi brez povezave). Pravila sprejmejo največ 30 dni star in največ 1 uro prihodnji čas. |

### Vrsta ribe (`vrste_rib/{id}`)

| Atribut | Tip | Obvezen | Opis |
|---|---|---|---|
| id | string | da | Npr. `soska-postrv`. |
| ime | string | da | Slovensko ime. |
| latinsko | string | da | Latinsko ime. |

Redke vrste (zlate kartice v albumu) določa aplikacija po ID-ju (`soska-postrv`, `sulec`, `jezerska-zlatovcica`, `som`).

### Gostilna (`gostilne/{id}`)

| Atribut | Tip | Obvezen | Opis |
|---|---|---|---|
| id | string | da | ID dokumenta. |
| ime, kraj, reka | string | da | Npr. »Gostilna Pri Soči«, Tolmin, Soča. |
| revirId | string | ne | Bližnji revir. |
| opis, ponudba | string | da | Kratek opis in jed, ki jo pripravijo iz ulova. |
| cenaPriprave | number | da | Cena priprave na osebo v evrih. |
| odpreOb, zapreOb | number | da | Delovni čas v celih urah (npr. 11 in 21). |
| lat, lng | number | ne | Koordinate za zemljevid. |

### Rezervacija (`rezervacije/{id}`)

| Atribut | Tip | Obvezen | Opis |
|---|---|---|---|
| id | string | da | Naključni ID. |
| uid, imeRibica | string | da | Ribič. |
| gostilnaId, gostilnaIme, kraj | string | da | Gostilna. |
| termin | timestamp | da | V prihodnosti; pravila dopuščajo največ 31 dni naprej (aplikacija ponudi dneve do 30 dni naprej, zato je vsak termin znotraj te meje). |
| steviloOseb | number | da | Od 1 do 8. |
| ulovId, ulovOpis | string | ne | Ulov, ki naj ga pripravijo (mora biti ribičev). |
| opomba | string | da | Do 200 znakov, lahko prazna. |
| cena | number | da | `cenaPriprave` × `steviloOseb`; plača se ob prihodu. |
| stanje | string | da | `potrjena` ali `preklicana`. Preklicati je mogoče le potrjeno rezervacijo, katere termin še ni minil; to je edina dovoljena sprememba. |
| ustvarjena | timestamp | da | Čas rezervacije (strežnik). |

### Podatki samo na napravi

| Podatek | Kje | Oblika | Opis |
|---|---|---|---|
| Fotografije ulovov | zasebna mapa aplikacije (`path_provider`), podmapa `ulovi/` | datoteka `{čas v ms}.jpg` | Kopija posnete ali izbrane fotografije; pot je v polju `fotoPot` ulova. Izbriše se z ulovom. |
| Vklop opomnika | `shared_preferences`, ključ `obvestila.potek` | bool, privzeto `true` | Stikalo »Pred potekom dovolilnice« v profilu (US-14). |
| Dovoljenje za obvestila že zahtevano | `shared_preferences`, ključ `obvestila.vprasano` | bool | Da aplikacija za dovoljenje ne vpraša večkrat. |
| Načrtovani opomniki | sistem Android/iOS (`flutter_local_notifications`) | do 20 obvestil | Ob vsaki spremembi dovolilnic se načrt obnovi, ob odjavi izbriše. |
| Predpomnilnik Firestore | podatkovna baza SDK na napravi | kopije dokumentov | Zadnji prebrani revirji, vrste rib, dovolilnice, ulovi, gostilne in rezervacije ter zapisi ulovov, ki še čakajo na pošiljanje. |

**Hramba:** glavni vir podatkov je Cloud Firestore (regija EU). Firestore samodejno hrani kopijo prebranih podatkov na napravi, zato so seznami in QR kode na voljo tudi brez povezave. Zapisi ulovov brez povezave se shranijo na napravo in se pošljejo, ko je povezava; ob konfliktu velja zadnji zapis na strežniku. Nakup dovolilnice je transakcija, ki brez povezave ne uspe (glej 8.1). Fotografije so samo na napravi, kjer so bile posnete.

---

## 7. Zunanji vmesniki

Aplikacija do Firebase dostopa prek uradnega Firebase SDK za Flutter, ki komunicira s strežniki prek HTTPS. Spodaj so opisani klici, ki jih aplikacija uporablja. Lastnega strežnika aplikacija nima, zato datoteke `docs/openapi.yaml` ni.

### 7.1 Firebase Authentication

| | |
|---|---|
| **Namen** | Registracija, prijava, odjava in pomnjenje prijave. |
| **Dokumentacija** | https://firebase.google.com/docs/auth/flutter/password-auth |
| **Avtentikacija** | API ključ projekta (v `lib/firebase_options.dart`), ni skrivnost. |
| **Omejitve** | Ob prevelikem številu neuspešnih prijav Firebase začasno blokira poskuse (`too-many-requests`). |

**Zahteva (registracija):**

```dart
FirebaseAuth.instance.createUserWithEmailAndPassword(
  email: 'janez@primer.si', password: 'ribolov123');
```

**Odgovor** (polja, ki jih uporabljamo):

```json
{ "user": { "uid": "Xk3…", "email": "janez@primer.si", "displayName": "Janez Novak" } }
```

**Napake:** koda napake se prevede v sporočilo za uporabnika: `email-already-in-use` → »Račun s to e-pošto že obstaja.«, `weak-password` → »Geslo mora imeti vsaj 6 znakov.«, `invalid-credential` → »Napačna e-pošta ali geslo.«, `network-request-failed` → »Ni povezave. Preveri internet in poskusi znova.«, `too-many-requests` → »Preveč poskusov. Poskusi znova čez nekaj minut.«

### 7.2 Cloud Firestore

| | |
|---|---|
| **Namen** | Branje revirjev, vrst rib in gostiln, shranjevanje profila, dovolilnic, ulovov in rezervacij. |
| **Dokumentacija** | https://firebase.google.com/docs/firestore |
| **Avtentikacija** | Prijavljeni uporabnik (Firebase Authentication); dostop omejujejo varnostna pravila (`docs/firestore.rules`). |
| **Omejitve** | Brezplačni paket Spark: 50 000 branj in 20 000 zapisov na dan. |

**Zahteve, ki jih aplikacija uporablja** (razvrščanje in filtriranje po več poljih poteka na napravi, zato Firestore ne potrebuje sestavljenih indeksov):

| Operacija | Klic | Zgodba |
|---|---|---|
| Profil ob registraciji | `uporabniki/{uid}.set({ime, email, tocke: 0, vloga: 'ribic', ustvarjen})` | US-01 |
| Moj profil (v živo) | `uporabniki/{uid}.snapshots()` | US-09, US-10 |
| Seznam revirjev (v živo) | `revirji.orderBy('ime').snapshots()` | US-03 |
| Vrste rib (v živo) | `vrste_rib.orderBy('ime').snapshots()` | US-07, US-08 |
| Moje dovolilnice (v živo) | `dovolilnice.where('uid', isEqualTo: uid).snapshots()` | US-05, US-06, US-14, US-15 |
| Moji ulovi (v živo) | `ulovi.where('uid', isEqualTo: uid).snapshots()` | US-07, US-08 |
| Nakup (s popustom in kratko kodo) | `runTransaction`: `tx.get(uporabniki/{uid})`, `tx.get(kode_dovolilnic/{koda})` (do 10 naključnih kod), `tx.update(…, {tocke: increment(−P × 100)})`, `tx.set(kode_dovolilnic/{koda}, {dovolilnicaId, veljaDo})`, `tx.set(dovolilnice/{nov id}, {…, koda})` | US-05, US-10, US-11 |
| Ali že imam to vrsto | `ulovi.where('uid', ==).where('vrstaId', ==).limit(1).get()` | US-08 |
| Vpis ulova in točke | `batch.set(ulovi/{nov id})` + `batch.set(uporabniki/{uid}, {tocke: increment(10), zadnjiUlov: id}, merge)` | US-07, US-09 |
| Brisanje ulova | `batch.delete(ulovi/{id})` + (pri vrnjeni ribi) `tocke: increment(−10)` | US-07, US-09 |
| Preverjanje dovolilnice | `dovolilnice/{id}.get(source: server)`, brez povezave `get(source: cache)` | US-11 |
| Dodelitev kode starejši dovolilnici | `runTransaction`: `tx.get(dovolilnice/{id})`, `tx.get(kode_dovolilnic/{koda})`, `tx.set(kode_dovolilnic/{koda}, …)`, `tx.update(dovolilnice/{id}, {koda})` | US-11 |
| Preverjanje po kratki kodi | `dovolilnice.where('koda', isEqualTo: 'ID4821').get(source: server)`, brez povezave `get(source: cache)` | US-11 |
| Prenos dovolilnic revirja | `dovolilnice.where('revirId', isEqualTo: id).get(source: server)` | US-11 |
| Ulovi tega tedna | `ulovi.where('datum', isGreaterThanOrEqualTo: ponedeljek 00:00).snapshots()` | US-12 |
| Gostilne (v živo) | `gostilne.orderBy('ime').snapshots()` | US-13 |
| Moje rezervacije (v živo) | `rezervacije.where('uid', isEqualTo: uid).snapshots()` | US-13 |
| Rezervacija, preklic | `runTransaction(tx.set(rezervacije/{nov id}, …))`, `runTransaction(tx.update(…, {stanje: 'preklicana'}))` | US-13 |

**Primer dokumenta (dovolilnica):**

```json
{
  "uid": "Xk3…",
  "imeRibica": "Janez Novak",
  "revirId": "soca-tolmin",
  "revirIme": "Soča – Tolmin",
  "reka": "Soča",
  "vrsta": "dnevna",
  "veljaOd": "2026-11-28T00:00:00+01:00",
  "veljaDo": "2026-11-28T23:59:59+01:00",
  "polnaCena": 65,
  "popust": 0,
  "porabljeneTocke": 0,
  "cena": 65,
  "ustvarjena": "2026-11-25T10:12:00+01:00",
  "koda": "ID4821"
}
```

**Napake:** `unavailable` (ni povezave) pri nakupu → »Nakup ni uspel, ni povezave. Denar ni bil bremenjen.«; branje brez povezave vrne podatke iz predpomnilnika; zapis ulova brez povezave se shrani lokalno in pošlje kasneje; `permission-denied` pomeni kršitev varnostnih pravil in se prikaže kot splošna napaka (npr. »Nakup ni uspel (permission-denied). Poskusi znova.«).

### 7.3 Open-Meteo (vreme)

| | |
|---|---|
| **Namen** | Trenutno vreme ter sončni vzhod in zahod ob revirju (US-04) in na kartici revirja na zemljevidu; trenutno vreme za Ljubljano v predalu »Dan ob vodi«. |
| **Dokumentacija** | https://open-meteo.com/en/docs |
| **Avtentikacija** | Brez (brezplačno za nekomercialno uporabo). |
| **Omejitve** | Do 10 000 klicev na dan; aplikacija rezultat za iste koordinate hrani 15 minut. |

**Zahteva:**

```http
GET https://api.open-meteo.com/v1/forecast?latitude=46.18&longitude=13.73
    &current=temperature_2m,weather_code,wind_speed_10m
    &daily=sunrise,sunset&forecast_days=1&timezone=Europe/Ljubljana
```

**Odgovor** (polja, ki jih uporabljamo):

```json
{
  "current": { "temperature_2m": 7.4, "weather_code": 3, "wind_speed_10m": 5.1 },
  "daily": { "sunrise": ["2026-11-28T07:21"], "sunset": ["2026-11-28T16:24"] }
}
```

**Napake:** ob napaki ali brez povezave (čas 8 s) aplikacija vreme izpusti in izpiše »Vreme trenutno ni na voljo«; ostali podatki revirja so prikazani.

**Certifikat:** Open-Meteo uporablja certifikat Let's Encrypt s korenskim certifikatom ISRG Root X1, ki ga Android pozna šele od različice 7.1.1. Aplikacija ga zato priloži (`assets/certifikati/isrg-root-x1.pem`, javni certifikat, velja do 2035) in mu pri klicih Open-Meteo zaupa poleg sistemskih, da vreme deluje tudi na Androidu 7.0 (NFR-13).

### 7.4 OpenStreetMap (zemljevid)

| | |
|---|---|
| **Namen** | Ploščice zemljevida revirjev in gostiln (US-16). |
| **Dokumentacija** | https://operations.osmfoundation.org/policies/tiles/ |
| **Avtentikacija** | Brez; knjižnica `flutter_map` se predstavi z imenom paketa aplikacije (`si.ribartes.ribartes`). |
| **Omejitve** | Pravila uporabe OSM: brez množičnega prenašanja, obvezna navedba vira »© OpenStreetMap contributors«, ki je na zemljevidu. |

**Zahteva:**

```http
GET https://tile.openstreetmap.org/{z}/{x}/{y}.png
User-Agent: si.ribartes.ribartes
```

**Odgovor:** slika PNG velikosti 256 × 256 pikslov (ena ploščica zemljevida).

**Napake:** brez povezave ali ob napaki strežnika se prikažejo le že naložene ploščice, manjkajoče ostanejo prazne; oznake revirjev in gostiln, gumb »Moja lokacija« in kartice z »Podrobnosti in nakup« ter »Rezerviraj« delujejo naprej, ker so njihovi podatki iz Firestore.

### 7.5 Firebase Crashlytics

| | |
|---|---|
| **Namen** | Poročila o sesutjih in neujetih napakah v izdajni različici (NFR-14). |
| **Dokumentacija** | https://firebase.google.com/docs/crashlytics/flutter/get-started |
| **Avtentikacija** | API ključ projekta (v `lib/firebase_options.dart`), kot pri ostalih storitvah Firebase. |
| **Omejitve** | Brezplačno; poročila se v konzoli običajno prikažejo v 5 minutah, sesutje se pošlje ob naslednjem zagonu aplikacije. |

**Zahteva** (v `services/porocila_napak.dart`):

```dart
FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(!kDebugMode);
FlutterError.onError = crashlytics.recordFlutterFatalError;
PlatformDispatcher.instance.onError = (napaka, sled) {
  crashlytics.recordError(napaka, sled, fatal: true);
  return true;
};
```

**Odgovor:** aplikacija odgovora ne uporablja; poročilo (sled sklada, model naprave, različica sistema) je vidno v konzoli Firebase.

**Napake:** brez povezave SDK poročilo shrani na napravi in ga pošlje ob naslednjem zagonu s povezavo; neuspešno pošiljanje na delovanje aplikacije ne vpliva. Razvojna različica poročil ne pošilja.

### 7.6 API-ji naprave

| API | Dovoljenje | Za kaj |
|---|---|---|
| Kamera (`image_picker`) | CAMERA | Fotografiranje ulova (US-07). |
| Sistemski izbirnik fotografij (`image_picker`) | brez (Android Photo Picker) | Izbira fotografije iz galerije (US-07). |
| Datotečni sistem (`path_provider`) | brez (zasebna mapa aplikacije) | Shranjevanje fotografij ulova. |
| Kamera (`mobile_scanner`) | CAMERA | Skeniranje QR kode dovolilnice (US-11). |
| Lokacija (`geolocator`) | ACCESS_COARSE_LOCATION | Lega ribiča na zemljevidu (US-16). |
| Lokalna obvestila (`flutter_local_notifications`) | POST_NOTIFICATIONS, RECEIVE_BOOT_COMPLETED | Opomnik pred potekom dovolilnice (US-14); po ponovnem zagonu telefona se obnovi. |
| Sistemski meni za deljenje (`share_plus`) | brez | Deljenje kartice ulova kot slike (US-17). |
| Nastavitve na napravi (`shared_preferences`) | brez | Vklop opomnika (US-14). |

---

## 8. Dinamika

### 8.1 Nakup dovolilnice

```mermaid
sequenceDiagram
    actor R as Ribič
    participant A as Aplikacija
    participant F as Cloud Firestore
    R->>A: izbere vrsto in datum, tapne »Plačaj«
    A-->>R: okno »Potrditev plačila« (simulirano)
    R->>A: »Potrdi plačilo«
    A->>A: izračun veljaOd / veljaDo (8.5)
    A->>F: transakcija: (pri popustu) preberi točke in jih odštej, zasedi prosto kratko kodo (8.12), ustvari dovolilnice/{id}
    alt uspeh
        F-->>A: transakcija potrjena
        A-->>R: »Nakup uspešen«, zaslon s QR kodo
    else točke so se medtem spremenile
        A-->>R: »Stanje točk se je medtem spremenilo. Preveri znesek in poskusi znova.«
    else ni povezave ali čas 15 s potekel
        F-->>A: napaka unavailable / timeout
        A-->>R: »Nakup ni uspel, ni povezave. Denar ni bil bremenjen.«
    end
```

Pred tem aplikacija iz ribičevih dovolilnic preveri, ali ima za ta revir že dovolilnico iste vrste, ki se prekriva z izbranim obdobjem; takrat je »Plačaj« onemogočen (US-05). To preverjanje je samo v aplikaciji, varnostna pravila ga ne izvajajo.

Transakcija je izbrana namenoma: navaden zapis bi Firestore brez povezave postavil v čakalno vrsto in poslal kasneje, ribič pa ne bi vedel, ali je nakup uspel. Točke se v isti transakciji preberejo in odštejejo, zato jih ni mogoče porabiti dvakrat; varnostna pravila preverijo ceno, veljavnost in popust še na strežniku.

### 8.2 Prijava uporabnika

```mermaid
sequenceDiagram
    actor R as Ribič
    participant A as Aplikacija
    participant AU as Firebase Authentication
    R->>A: vpiše e-pošto in geslo, tapne »Prijava«
    A->>A: preverjanje polj (e-pošta vsebuje @, geslo ni prazno)
    A->>AU: signInWithEmailAndPassword
    alt uspeh
        AU-->>A: uporabnik (uid)
        A->>A: authStateChanges sporoči prijavo
        A-->>R: Domači zaslon
    else napačna e-pošta ali geslo
        AU-->>A: invalid-credential
        A-->>R: »Napačna e-pošta ali geslo.«
    else ni povezave
        AU-->>A: network-request-failed
        A-->>R: »Ni povezave. Preveri internet in poskusi znova.«
    end
```

### 8.3 Vpis ulova

```mermaid
sequenceDiagram
    actor R as Ribič
    participant A as Aplikacija
    participant N as Naprava (datoteke)
    participant F as Cloud Firestore
    R->>A: izpolni obrazec, tapne »Shrani«
    opt fotografija je dodana
        A->>N: kopija fotografije v zasebno mapo
    end
    A->>F: ali obstaja ulov te vrste (uid, vrstaId)?
    F-->>A: ni zadetkov → nova kartica
    A->>F: batch: nov ulov (+ točke, če je riba spuščena)
    alt povezava deluje
        F-->>A: zapis potrjen
        A-->>R: »Nova kartica!« (če je nova) in »+10 točk za ujemi in spusti!« ali »Ulov je shranjen.«
    else ni povezave (do 5 s za preverjanje kartice in 5 s za zapis)
        A-->>R: »Ni povezave – ulov bo poslan, ko bo povezava.«
        F-->>A: zapis potrjen, ko se povezava vzpostavi
    end
```

### 8.4 Stanja: dovolilnica in rezervacija

**Dovolilnica.** Stanje se ne shranjuje v bazo, ampak se izračuna iz trenutnega časa ter polj `veljaOd` in `veljaDo`. Dovolilnica nastane šele po potrjenem plačilu, zato stanja »neplačana« ni.

```mermaid
stateDiagram-v2
    [*] --> SeNeVelja : nakup z datumom v prihodnosti
    [*] --> Veljavna : nakup za danes
    SeNeVelja --> Veljavna : nastopi veljaOd
    Veljavna --> Potekla : mine veljaDo
    Potekla --> [*]
    SeNeVelja : Še ne velja
    Veljavna : Veljavna
    Potekla : Potekla
```

**Rezervacija.** Stanje je shranjeno v polju `stanje`. Rezervacija nastane šele, ko transakcija uspe, zato stanja »v obdelavi« ni. Ko termin mine, stanje ostane `potrjena`, rezervacija pa se med »Moje rezervacije« ne prikazuje več in je ni več mogoče preklicati (varnostna pravila).

```mermaid
stateDiagram-v2
    [*] --> Potrjena : »Rezerviraj ob …«, transakcija uspe
    Potrjena --> Preklicana : ribič prekliče, termin še ni minil
    Potrjena --> [*] : termin mine
    Preklicana --> [*]
    Potrjena : potrjena
    Preklicana : preklicana
```

### 8.5 Algoritem: veljavnost dovolilnice

- **Vhod:** vrsta dovolilnice (`dnevna`, `tedenska`, `letna`), izbrani datum začetka *d* (od danes do 365 dni naprej).
- **Izhod:** `veljaOd`, `veljaDo` (datum in čas, lokalni čas naprave).
- **Pravilo:**
  - `veljaOd` = *d* ob 00:00:00
  - dnevna: `veljaDo` = *d* ob 23:59:59
  - tedenska: `veljaDo` = *d* + 6 dni ob 23:59:59 (skupaj 7 koledarskih dni)
  - letna: `veljaDo` = 31. 12. leta *d* ob 23:59:59
- **Robni primeri:** datum v preteklosti → nakup ni mogoč; obdobje se prekriva z dovolilnico iste vrste za isti revir → nakup ni mogoč (US-05), druga vrsta je dovoljena; tedenska čez konec meseca (npr. 28. 11. + 6 dni = 4. 12.) se izračuna pravilno; letna, kupljena 31. 12., velja en dan.
- **Primer:** tedenska, *d* = 28. 11. 2026 → velja od 28. 11. 2026 00:00 do 4. 12. 2026 23:59.

### 8.6 Algoritem: točke ujemi in spusti in popust

- **Vhod:** ulov z oznako `spuscena`; ob nakupu stanje točk *T* in cena dovolilnice *C* v evrih.
- **Izhod:** novo stanje točk; popust *P* v evrih in nova cena.
- **Pravilo:**
  - ulov s `spuscena = true` → *T* = *T* + 10; sicer *T* ostane enak
  - popust (US-10): *P* = min(⌊*T* / 100⌋, ⌊*C* / 2⌋) €; porabljene točke = *P* × 100; nova cena = *C* − *P*
- **Robni primeri:** *T* < 100 → popusta ni (stikalo onemogočeno); popust ne preseže polovice cene; izbris vrnjene ribe odšteje 10 točk, zato je *T* lahko tudi negativen (popusta takrat ni); povečanje točk varnostna pravila dovolijo le skupaj z novim ulovom z oznako `spuscena`, katerega ID je v `zadnjiUlov`.
- **Primer:** *T* = 250, *C* = 25,00 € → *P* = min(2, 12) = 2 € → cena 23,00 €, ostane 50 točk.

### 8.7 Algoritem: odklep kartice v ribjem albumu

- **Vhod:** vrsta novega ulova, vsi dosedanji ulovi ribiča.
- **Izhod:** ali je to nova kartica; za album: število zbranih vrst ter za vsako vrsto število ulovov in največja dolžina.
- **Pravilo:** kartica je nova, če ribič pred tem ni imel nobenega ulova te vrste. Zbrane vrste = število različnih `vrstaId` med ulovi.
- **Robni primeri:** brez povezave in brez podatkov v predpomnilniku se nova kartica ne oznani (album se kljub temu pravilno posodobi, ko se ulovi naložijo).
- **Primer:** ribič ima ulove klena, lipana in 2 × soške postrvi (42 in 50 cm) → »Zbranih 3 / 15«, kartica soške postrvi »×2 · 50 cm«.

### 8.8 Algoritem: značke

- **Vhod:** vsi ulovi ribiča, število vseh vrst rib *V*.
- **Izhod:** za vsako od 7 značk, ali je odklenjena.
- **Pravilo:**

| Značka | Pogoj za odklep |
|---|---|
| Prvi ulov | vsaj 1 ulov |
| Varuh reke | vsaj 5 ulovov z oznako `spuscena` |
| Popotnik | ulovi na vsaj 3 različnih revirjih (ulovi brez revirja ne štejejo) |
| Zbiratelj | vsaj 5 različnih vrst |
| Mojster albuma | vse vrste (*V* > 0) |
| Velikan | ulov, dolg vsaj 60 cm |
| Zgodnja ptica | ulov, vpisan pred 7:00 |

- **Robni primeri:** značke se izračunajo ob vsakem prikazu profila in se ne shranjujejo; izbris ulova lahko značko znova zaklene.
- **Primer:** 6 ulovov (2 vrnjena), 4 vrste, 2 revirja, najdaljši 55 cm, vsi vpisani po 7:00 → odklenjena je le značka »Prvi ulov« (»Značke (1 / 7)«).

### 8.9 Algoritem: sončni vzhod, zahod in zlata ura

- **Vhod:** datum; na domačem zaslonu koordinate Ljubljane, pri revirju odgovor Open-Meteo (7.3).
- **Izhod:** čas vzhoda in zahoda ter jutranja in večerna zlata ura.
- **Pravilo:** na domačem zaslonu aplikacija vzhod in zahod izračuna na napravi s sončno enačbo (natančnost približno 1 minuta, deluje brez povezave in brez dovoljenja za lokacijo); pri revirju uporabi čase iz Open-Meteo. Jutranja zlata ura traja od vzhoda do 1 ure po vzhodu, večerna od 1 ure pred zahodom do zahoda.
- **Robni primeri:** po sončnem zahodu domači zaslon pokaže čase za naslednji dan; drugje po Sloveniji se časi od ljubljanskih razlikujejo za največ približno 10 minut (npr. v Lendavi sonce vzide približno 6 minut prej).
- **Primer:** vzhod 7:21, zahod 16:24 → zlata ura 7:21–8:21 in 15:24–16:24.

### 8.10 Algoritem: ribolovna napoved

- **Vhod:** koda vremena WMO *k*, temperatura *t* (°C), hitrost vetra *v* (km/h) iz Open-Meteo.
- **Izhod:** ocena od 1 do 5 in opis (»Slabo – ostani doma«, »Bolj tako«, »Solidno«, »Dobro«, »Odlično – hitro k vodi!«).
- **Pravilo:** začetna ocena 3; +1 ob delno oblačnem ali oblačnem vremenu (*k* = 2 ali 3); +1 ob rahlem dežju ali pršenju (*k* = 51–61 ali 80); −1 ob močnem dežju (*k* = 63–67, 81, 82); −2 ob nevihti (*k* ≥ 95); −1 ob jasnem ali pretežno jasnem vremenu (*k* ≤ 1) nad 25 °C; −1 pod 2 °C; −1 ob vetru nad 30 km/h. Rezultat se omeji na 1–5.
- **Robni primeri:** brez povezave napovedi ni (»Vreme trenutno ni na voljo«); več slabih pogojev hkrati ne zniža ocene pod 1.
- **Primer:** oblačno (*k* = 3), 12 °C, veter 10 km/h → 3 + 1 = 4 »Dobro«.

### 8.11 Algoritem: prosti termini v gostilni

- **Vhod:** izbrani dan, delovni čas gostilne `odpreOb`–`zapreOb`, trenutni čas.
- **Izhod:** seznam ur, ki jih je mogoče rezervirati.
- **Pravilo:** termini so na 30 minut od `odpreOb` do `zapreOb` − 1 ure; izpuščeni so termini, ki niso več kot 30 minut od zdaj.
- **Robni primeri:** če za danes ni več terminov, se izpiše »Za ta dan ni več prostih terminov. Izberi drug dan.«; če izbrani termin med izbiranjem mine, se izbira razveljavi.
- **Primer:** delovni čas 11–21, zdaj 14:00 → 15:00, 15:30 … 20:00 (11 terminov).

### 8.12 Algoritem: kratka koda dovolilnice

- **Vhod:** ob nakupu `veljaDo` nove dovolilnice in obstoječe zasedbe v `kode_dovolilnic`; ob preverjanju besedilo, ki ga čuvaj vpiše.
- **Izhod:** ob nakupu koda »ID« + 4 števke (string), ki je v isti transakciji zasedena; ob preverjanju dovolilnica s to kodo ali »Dovolilnica ne obstaja«.
- **Pravilo:**
  - nakup: aplikacija naključno izbere število 0000–9999 (`Random.secure`) in v transakciji prebere `kode_dovolilnic/ID{število}`; koda je prosta, če zasedbe ni ali je prejšnja dovolilnica potekla pred več kot 30 dnevi (aplikacija zaradi ure telefona upošteva 31 dni). Največ 10 poskusov, nato nakup ne uspe z »Nakup ni uspel. Poskusi znova.« Zasedba in dovolilnica se zapišeta v isti transakciji.
  - preverjanje: vnos se pretvori v velike črke, presledki in vezaji se odstranijo; »ID« + 4 števke ali samo 4 števke → koda »ID« + števke, drugače se vnos obravnava kot dolga številka. Poišče se dovolilnica z `koda` = koda; če jih je več (koda je bila ponovno dodeljena), velja tista z najpoznejšim `veljaDo`.
- **Starejše dovolilnice:** ob vsakem nalaganju ribičevih dovolilnic aplikacija vsaki nepotekli dovolilnici brez kode po enakem pravilu dodeli kodo (transakcija: zasedba + polje `koda`); brez povezave poskusi ob naslednjem nalaganju.
- **Robni primeri:** koda se ponovi le po poteku in 30-dnevnem premoru, zato čuvaj s kodo pravkar potekle dovolilnice ne dobi tuje; naenkrat je lahko zasedenih največ 10 000 kod; brez povezave čuvaj najde le dovolilnice revirja, ki jih je prej prenesel; potekle starejše dovolilnice kode ne dobijo in se preverijo z dolgo številko.
- **Primer:** vnos » id 4821 « → »ID4821« → dovolilnica Krka – Žužemberk, dnevna, 15. 12. 2026 → »Veljavna«.

---

## 9. Sledljivost

| Zgodba | Prioriteta | Zasloni | Preverjanje | Stanje |
|---|---|---|---|---|
| US-01 Registracija | Must | Registracija | ročni test po scenarijih | narejeno |
| US-02 Prijava in odjava | Must | Prijava, Profil | ročni test po scenarijih | narejeno |
| US-03 Pregled in iskanje revirjev | Must | Revirji | ročni test po scenarijih, testi enot (`Revir.ustreza`) | narejeno |
| US-04 Podrobnosti revirja | Must | Podrobnosti revirja, Dan ob vodi | ročni test po scenarijih, testi enot (`Vreme`, `SoncniCas`) | narejeno |
| US-05 Nakup dovolilnice | Must | Nakup dovolilnice | ročni test po scenarijih, letalski način, testi enot (veljavnost), testi pravil | narejeno |
| US-06 Moje dovolilnice s QR kodo | Must | Moje dovolilnice, Dovolilnica | ročni test po scenarijih, letalski način, testi enot (stanje dovolilnice) | narejeno |
| US-07 Vpis ulova | Must | Nov ulov, Moji ulovi | ročni test po scenarijih, letalski način, testi pravil | narejeno |
| US-08 Ribji album | Must | Ribji album | ročni test po scenarijih | narejeno |
| US-09 Točke ujemi in spusti | Should | Nov ulov, Domači zaslon | ročni test po scenarijih, testi pravil (točke) | narejeno |
| US-10 Popust s točkami | Should | Nakup dovolilnice | ročni test po scenarijih, testi enot (`modeli_test.dart`) | narejeno |
| US-11 Preverjanje dovolilnice | Should | Zaslon čuvaja, Preveri dovolilnico, Dovolilnica s QR kodo | demonstracija na zagovoru, testi enot (kratka koda), testi pravil (`test_pravil/`, tudi zasedba kod) | narejeno |
| US-12 Tedenska lestvica | Could | Lestvica | ročni test po scenarijih, testi enot (`Ulov.javnoIme`, začetek tedna) | narejeno |
| US-13 Rezervacija v gostilni | Could | Gostilne, Rezervacija | ročni test po scenarijih, testi enot (`prostiTermini`), testi pravil | narejeno |
| US-14 Opomniki | Could | Profil (Opomniki) | testi enot (`dodatki_test.dart`), ročni test | narejeno |
| US-15 Zgodovina dovolilnic | Could | Zgodovina dovolilnic | testi enot in gradnikov | narejeno |
| US-16 Moja lokacija na zemljevidu | Could | Zemljevid | ročni test | narejeno |
| US-17 Deljenje ulova | Could | Ribji album (Moji ulovi), Predogled deljenja | test gradnika, ročni test | narejeno |

---

## 10. Zgodovina sprememb

| Različica | Datum | Spremembe |
|---|---|---|
| 0.1 | 24. 11. 2026 | Prva različica: uvod, uporabniške zgodbe, sledljivost |
| 0.2 | 25. 11. 2026 | Nefunkcionalne zahteve, osebni podatki in dovoljenja, vmesnik, arhitektura, podatkovni model, zunanji vmesniki, dinamika in algoritmi; posodobljena sledljivost (US-01–US-09) |
| 0.3 | 14. 12. 2026 | Nove zgodbe US-14–US-17 (opomnik pred potekom dovolilnice, zgodovina dovolilnic, moja lokacija na zemljevidu, deljenje ulova); US-11 preverjanje brez signala in ločen zaslon čuvaja (vidi samo preverjanje); NFR-14 (Crashlytics), NFR-15 (velikost paketa); NFR-07 s samodejnimi testi pravil; lokacija, obvestila in poročila o sesutjih v 3.1; sledljivost US-10–US-17 |
| 0.4 | 15. 12. 2026 | Pregled skladnosti z aplikacijo: nove scenarije za pozabljeno geslo, odjavo, vreme ob revirju, opozorilo ob dvojnem nakupu, spremembo točk med nakupom, brisanje ulova, drug revir, neobstoječo dovolilnico, ročni vnos pri čuvaju, preklic in rezervacijo brez povezave; popravljeni scenariji US-04 in US-13; obseg z lestvico, gostilnami, zemljevidom in vremenom; tok zaslonov (registracija vodi na prijavo, odjava v profilu) in opisi zaslonov; NFR-07 (ulove berejo vsi prijavljeni, 33 testov); osebni podatki (rezervacije, lestvica, Open-Meteo); podatkovni model z gostilnami, rezervacijami in polji za popust; zunanja vmesnika Open-Meteo in OpenStreetMap; tikanje v vseh sporočilih. Drugi pregled: scenariji za iskanje po reki, neveljavno dolžino, redko in zaklenjeno kartico, dovolilnico, ki še ne velja, in pozabljeno geslo brez e-pošte; natančnejši scenarij prostih ur v gostilni; algoritmi 8.8–8.11 (značke, zlata ura, ribolovna napoved, prosti termini); omejitve iz varnostnih pravil v podatkovnem modelu; vse poizvedbe v 7.2; testi v sledljivosti; posnetki vseh zaslonov v 4.2 (tudi profil, zgodovina, zemljevid, lestvica, gostilne, rezervacija in oba zaslona čuvaja); pri čuvaju ima potekla dovolilnica prednost pred drugim revirjem |
| 0.5 | 15. 12. 2026 | Uskladitev s predlogo predmeta: nemerljive besede v zgodbah in uporabnikih zamenjane s konkretnimi; US-17 z robnima scenarijema (ulov brez fotografije, deljenje ne uspe); US-14 s scenarijem zavrnjenega dovoljenja za obvestila; merljiva NFR-02 in NFR-05; zaslona Dan ob vodi in Predogled deljenja v 4.1 in 4.2; plast stanja zaslona in knjižnice po plasteh v 5.3; podatki samo na napravi v 6; OpenStreetMap in Crashlytics s primerom zahteve, odgovora in napak, API-ji naprave kot zadnji podrazdelek 7; diagram stanj rezervacije v 8.4; gumb rezervacije s ceno v US-13 |
| 0.6 | 15. 12. 2026 | Kratka koda dovolilnice (»ID« + 4 števke) za ročni vnos pri čuvaju: scenarij v US-11, pojem v slovarju, zbirka `kode_dovolilnic` in polje `koda` v podatkovnem modelu, poizvedbi v 7.2, algoritem 8.12; starejše nepotekle dovolilnice kodo dobijo naknadno; NFR-07 z 42 testi pravil |
| 0.7 | 15. 12. 2026 | Končni pregled: iskanje revirjev ne loči šumnikov (US-03); sporočilo ob zaklenjeni kartici brez napačnega sklona (US-08); posnetki domačega zaslona, predala Dan ob vodi in zaslona čuvaja podnevi in ponoči; ročni vnos kode v obsegu (1.3); natančnejši opis knjižnic modelov (5.3) |
| 0.8 | 21. 12. 2026 | Pregled skladnosti s predlogo: robni scenarij »spuščena riba brez povezave« (US-09); konkretni najnižji različici Androida in iOS (NFR-13); dotikalne površine 48 × 48 dp (NFR-12); nemerljivi »nekaj minut« zamenjani s številko ali opisom (US-14, 7.5, 8.9); vloga gostilne v enem stavku (1.2); svetla in temna tema s posnetkoma v temni temi (4.2) in NFR-16; pol prosojna QR koda neveljavne dovolilnice (4.2); vsi posnetki zaslonov enako široki (45 %), da se v PDF-ju ne razlomijo čez stran; preizkus na Androidu 7.0 (NFR-13) in priložen korenski certifikat za Open-Meteo (7.3); nakup ni mogoč, če se izbrano obdobje prekriva z že kupljeno dovolilnico iste vrste za isti revir (US-05, 8.1, 8.5); natančnejši pogoj vročega jasnega vremena v ribolovni napovedi (8.10) |
