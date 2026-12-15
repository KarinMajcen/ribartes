// Testi varnostnih pravil Firestore (docs/firestore.rules), NFR-07 in NFR-08.
// Zagon: npm test (zažene emulator Firestore, teste in emulator ustavi).
import { readFileSync } from 'node:fs';
import { after, before, beforeEach, describe, it } from 'node:test';

import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  Timestamp,
  deleteDoc,
  doc,
  getDoc,
  getDocs,
  collection,
  increment,
  query,
  serverTimestamp,
  setDoc,
  setLogLevel,
  updateDoc,
  where,
  writeBatch,
} from 'firebase/firestore';

const URA = 3600 * 1000;
let okolje;

// ───────────────────────────────────────────── pomožno

const ribic = () => okolje.authenticatedContext('janez').firestore();
const drugRibic = () => okolje.authenticatedContext('mojca').firestore();
const cuvaj = () => okolje.authenticatedContext('cuvaj').firestore();
const neprijavljen = () => okolje.unauthenticatedContext().firestore();

/** Začetni podatki brez preverjanja pravil (kot vnos v konzoli). */
async function napolni() {
  await okolje.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, 'uporabniki/janez'), { ime: 'Janez Novak', email: 'j@p.si', tocke: 250, vloga: 'ribic' });
    await setDoc(doc(db, 'uporabniki/mojca'), { ime: 'Mojca Kos', email: 'm@p.si', tocke: 0, vloga: 'ribic' });
    await setDoc(doc(db, 'uporabniki/cuvaj'), { ime: 'Čuvaj', email: 'c@p.si', tocke: 0, vloga: 'cuvaj' });
    await setDoc(doc(db, 'revirji/soca'), {
      ime: 'Soča – Tolmin', reka: 'Soča', cene: { dnevna: 65, tedenska: 250, letna: 600 },
    });
    await setDoc(doc(db, 'vrste_rib/lipan'), { ime: 'lipan' });
    await setDoc(doc(db, 'gostilne/kolpa'), { ime: 'Domačija Kolpa', cenaPriprave: 10 });
    await setDoc(doc(db, 'dovolilnice/obstojeca'), {
      uid: 'janez', revirId: 'soca', vrsta: 'dnevna', veljaOd: Timestamp.now(), veljaDo: Timestamp.now(),
    });
    await setDoc(doc(db, 'ulovi/spuscen'), { uid: 'janez', spuscena: true, dolzinaCm: 40 });
    await setDoc(doc(db, 'ulovi/obdrzan'), { uid: 'janez', spuscena: false, dolzinaCm: 30 });
  });
}

/** Polnoč danes (lokalno) in dovolilnica, kot jo zapiše aplikacija. */
function nakup(spremembe = {}) {
  const z = new Date();
  const od = new Date(z.getFullYear(), z.getMonth(), z.getDate());
  const doo = new Date(z.getFullYear(), z.getMonth(), z.getDate(), 23, 59, 59);
  return {
    uid: 'janez', imeRibica: 'Janez Novak', revirId: 'soca', revirIme: 'Soča – Tolmin', reka: 'Soča',
    vrsta: 'dnevna', veljaOd: Timestamp.fromDate(od), veljaDo: Timestamp.fromDate(doo),
    polnaCena: 65, popust: 0, porabljeneTocke: 0, cena: 65, ustvarjena: serverTimestamp(),
    ...spremembe,
  };
}

function ulov(spremembe = {}) {
  return {
    uid: 'janez', imeRibica: 'Janez Novak', vrstaId: 'lipan', vrstaIme: 'lipan', revirId: 'soca',
    revirIme: 'Soča – Tolmin', reka: 'Soča', dolzinaCm: 42, tezaKg: 0.8, fotoPot: null,
    spuscena: false, datum: Timestamp.now(), ...spremembe,
  };
}

function rezervacija(spremembe = {}) {
  return {
    uid: 'janez', imeRibica: 'Janez Novak', gostilnaId: 'kolpa', gostilnaIme: 'Domačija Kolpa',
    kraj: 'Vinica', termin: Timestamp.fromMillis(Date.now() + 24 * URA), steviloOseb: 2,
    ulovId: null, ulovOpis: null, opomba: '', cena: 20, stanje: 'potrjena',
    ustvarjena: serverTimestamp(), ...spremembe,
  };
}

before(async () => {
  setLogLevel('silent'); // zavrnjene zahteve so v teh testih pričakovane
  okolje = await initializeTestEnvironment({
    projectId: 'demo-ribartes',
    firestore: { rules: readFileSync('../docs/firestore.rules', 'utf8') },
  });
});
beforeEach(async () => {
  await okolje.clearFirestore();
  await napolni();
});
after(async () => okolje?.cleanup());

// ───────────────────────────────────────────── uporabniki

describe('uporabniki (US-01, NFR-08)', () => {
  it('registracija z 0 točkami in vlogo ribič uspe', async () => {
    const db = okolje.authenticatedContext('nov').firestore();
    await assertSucceeds(setDoc(doc(db, 'uporabniki/nov'), {
      ime: 'Nov Ribič', email: 'n@p.si', tocke: 0, vloga: 'ribic', ustvarjen: serverTimestamp(),
    }));
  });

  it('registracija z vlogo čuvaj ali točkami je zavrnjena', async () => {
    const db = okolje.authenticatedContext('nov').firestore();
    await assertFails(setDoc(doc(db, 'uporabniki/nov'), { ime: 'X', email: 'x', tocke: 0, vloga: 'cuvaj' }));
    await assertFails(setDoc(doc(db, 'uporabniki/nov'), { ime: 'X', email: 'x', tocke: 500, vloga: 'ribic' }));
  });

  it('profil bere samo lastnik', async () => {
    await assertSucceeds(getDoc(doc(ribic(), 'uporabniki/janez')));
    await assertFails(getDoc(doc(drugRibic(), 'uporabniki/janez')));
    await assertFails(getDoc(doc(neprijavljen(), 'uporabniki/janez')));
  });

  it('ribič si ne more dodeliti vloge čuvaj', async () => {
    await assertFails(updateDoc(doc(ribic(), 'uporabniki/janez'), { vloga: 'cuvaj' }));
  });

  it('točk ni mogoče kar povečati', async () => {
    await assertFails(updateDoc(doc(ribic(), 'uporabniki/janez'), { tocke: 10000 }));
    await assertFails(updateDoc(doc(ribic(), 'uporabniki/janez'), { tocke: increment(10) }));
  });

  it('+10 točk le skupaj z novim vrnjenim ulovom v istem paketu (US-09)', async () => {
    const db = ribic();
    const b = writeBatch(db);
    b.set(doc(db, 'ulovi/nov1'), ulov({ spuscena: true }));
    b.set(doc(db, 'uporabniki/janez'), { tocke: increment(10), zadnjiUlov: 'nov1' }, { merge: true });
    await assertSucceeds(b.commit());
  });

  it('+10 točk za obdržano ribo ali za že obstoječi ulov je zavrnjeno', async () => {
    const db = ribic();
    const b = writeBatch(db);
    b.set(doc(db, 'ulovi/nov2'), ulov({ spuscena: false }));
    b.set(doc(db, 'uporabniki/janez'), { tocke: increment(10), zadnjiUlov: 'nov2' }, { merge: true });
    await assertFails(b.commit());

    await assertFails(setDoc(doc(db, 'uporabniki/janez'),
      { tocke: increment(10), zadnjiUlov: 'spuscen' }, { merge: true }));
  });

  it('+20 točk za en ulov je zavrnjeno', async () => {
    const db = ribic();
    const b = writeBatch(db);
    b.set(doc(db, 'ulovi/nov3'), ulov({ spuscena: true }));
    b.set(doc(db, 'uporabniki/janez'), { tocke: increment(20), zadnjiUlov: 'nov3' }, { merge: true });
    await assertFails(b.commit());
  });
});

// ───────────────────────────────────────────── šifranti

describe('revirji, vrste rib, gostilne', () => {
  it('prijavljen bere, nihče ne piše', async () => {
    await assertSucceeds(getDoc(doc(ribic(), 'revirji/soca')));
    await assertFails(getDoc(doc(neprijavljen(), 'revirji/soca')));
    await assertFails(setDoc(doc(ribic(), 'revirji/soca'), { ime: 'x' }));
    await assertFails(updateDoc(doc(cuvaj(), 'gostilne/kolpa'), { cenaPriprave: 1 }));
    await assertFails(setDoc(doc(ribic(), 'vrste_rib/som'), { ime: 'som' }));
  });
});

// ───────────────────────────────────────────── dovolilnice

describe('dovolilnice (US-05, US-06, US-10, US-11)', () => {
  it('nakup po ceniku uspe', async () => {
    await assertSucceeds(setDoc(doc(ribic(), 'dovolilnice/d1'), nakup()));
  });

  it('napačna cena, tuj uid ali neznana vrsta so zavrnjeni', async () => {
    await assertFails(setDoc(doc(ribic(), 'dovolilnice/d1'), nakup({ polnaCena: 1, cena: 1 })));
    await assertFails(setDoc(doc(ribic(), 'dovolilnice/d1'), nakup({ cena: 10 })));
    await assertFails(setDoc(doc(ribic(), 'dovolilnice/d1'), nakup({ uid: 'mojca' })));
    await assertFails(setDoc(doc(ribic(), 'dovolilnice/d1'), nakup({ vrsta: 'vecna' })));
    await assertFails(setDoc(doc(ribic(), 'dovolilnice/d1'), nakup({ dodatno: true })));
  });

  it('predolga veljavnost (dnevna, ki velja teden) je zavrnjena', async () => {
    const d = nakup();
    const doo = Timestamp.fromMillis(d.veljaOd.toMillis() + 7 * 24 * URA);
    await assertFails(setDoc(doc(ribic(), 'dovolilnice/d1'), nakup({ veljaDo: doo })));
  });

  it('popust: točke se v isti transakciji odštejejo (US-10)', async () => {
    const db = ribic();
    const b = writeBatch(db);
    b.set(doc(db, 'dovolilnice/d1'), nakup({ popust: 2, porabljeneTocke: 200, cena: 63 }));
    b.update(doc(db, 'uporabniki/janez'), { tocke: increment(-200) });
    await assertSucceeds(b.commit());
  });

  it('popust brez odštetja točk ali večji od točk je zavrnjen', async () => {
    const db = ribic();
    await assertFails(setDoc(doc(db, 'dovolilnice/d1'), nakup({ popust: 2, porabljeneTocke: 200, cena: 63 })));

    const b = writeBatch(db);
    b.set(doc(db, 'dovolilnice/d2'), nakup({ popust: 3, porabljeneTocke: 300, cena: 62 }));
    b.update(doc(db, 'uporabniki/janez'), { tocke: increment(-300) }); // ima le 250
    await assertFails(b.commit());
  });

  it('popust ne sme preseči polovice cene', async () => {
    await okolje.withSecurityRulesDisabled((ctx) =>
      updateDoc(doc(ctx.firestore(), 'uporabniki/janez'), { tocke: 100000 }));
    const db = ribic();
    const b = writeBatch(db);
    b.set(doc(db, 'dovolilnice/d1'), nakup({ popust: 40, porabljeneTocke: 4000, cena: 25 }));
    b.update(doc(db, 'uporabniki/janez'), { tocke: increment(-4000) });
    await assertFails(b.commit());
  });

  it('dovolilnice po nakupu ni mogoče spremeniti ali izbrisati', async () => {
    await assertFails(updateDoc(doc(ribic(), 'dovolilnice/obstojeca'), { veljaDo: Timestamp.now() }));
    await assertFails(deleteDoc(doc(ribic(), 'dovolilnice/obstojeca')));
  });

  it('dovolilnico bere lastnik in čuvaj, drug ribič ne (NFR-07)', async () => {
    await assertSucceeds(getDoc(doc(ribic(), 'dovolilnice/obstojeca')));
    await assertSucceeds(getDoc(doc(cuvaj(), 'dovolilnice/obstojeca')));
    await assertFails(getDoc(doc(drugRibic(), 'dovolilnice/obstojeca')));
  });

  it('čuvaj prebere tudi neobstoječo dovolilnico (izid »ne obstaja«, ne napaka)', async () => {
    const snap = await assertSucceeds(getDoc(doc(cuvaj(), 'dovolilnice/ponarejena')));
    if (snap.exists()) throw new Error('dokument ne bi smel obstajati');
  });

  it('ribič, ki ni čuvaj, ne more preverjati tujih številk', async () => {
    await assertFails(getDoc(doc(drugRibic(), 'dovolilnice/ponarejena')));
  });

  it('čuvaj sme prenesti dovolilnice revirja za preverjanje brez povezave', async () => {
    const q = query(collection(cuvaj(), 'dovolilnice'), where('revirId', '==', 'soca'));
    await assertSucceeds(getDocs(q));
    const tuje = query(collection(drugRibic(), 'dovolilnice'), where('revirId', '==', 'soca'));
    await assertFails(getDocs(tuje));
  });

  it('ribič sme brati seznam svojih dovolilnic', async () => {
    const q = query(collection(ribic(), 'dovolilnice'), where('uid', '==', 'janez'));
    await assertSucceeds(getDocs(q));
  });
});

// ───────────────────────────────────────────── kratke kode dovolilnic

describe('kratka koda dovolilnice (US-11, ročni vnos)', () => {
  /** Nakup s kodo: dovolilnica in zasedba kode v istem paketu. */
  function nakupSKodo(db, id, koda, spremembe = {}, kodaSpremembe = {}) {
    const d = nakup({ koda, ...spremembe });
    const b = writeBatch(db);
    b.set(doc(db, `dovolilnice/${id}`), d);
    b.set(doc(db, `kode_dovolilnic/${koda}`), { dovolilnicaId: id, veljaDo: d.veljaDo, ...kodaSpremembe });
    return b.commit();
  }

  it('nakup s prosto kodo uspe', async () => {
    await assertSucceeds(nakupSKodo(ribic(), 'd1', 'ID4821'));
  });

  it('koda brez zasedbe ali z napačno obliko je zavrnjena', async () => {
    await assertFails(setDoc(doc(ribic(), 'dovolilnice/d1'), nakup({ koda: 'ID4821' })));
    await assertFails(nakupSKodo(ribic(), 'd1', 'ID48211'));
    await assertFails(nakupSKodo(ribic(), 'd1', 'XX4821'));
  });

  it('zasedba mora kazati na novo dovolilnico z isto kodo in koncem veljavnosti', async () => {
    await assertFails(nakupSKodo(ribic(), 'd1', 'ID4821', {}, { dovolilnicaId: 'obstojeca' }));
    await assertFails(nakupSKodo(ribic(), 'd1', 'ID4821', {}, { veljaDo: Timestamp.now() }));
    await assertFails(setDoc(doc(ribic(), 'kode_dovolilnic/ID4821'), { dovolilnicaId: 'obstojeca', veljaDo: Timestamp.now() }));
  });

  it('zasedene kode ne more prevzeti druga dovolilnica', async () => {
    await assertSucceeds(nakupSKodo(ribic(), 'd1', 'ID4821'));
    await assertFails(nakupSKodo(drugRibic(), 'd2', 'ID4821', { uid: 'mojca', imeRibica: 'Mojca Kos' }));
  });

  it('koda se ponovno dodeli šele 30 dni po poteku prejšnje dovolilnice', async () => {
    await okolje.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, 'kode_dovolilnic/ID1111'), { dovolilnicaId: 'stara1', veljaDo: Timestamp.fromMillis(Date.now() - 10 * 24 * URA) });
      await setDoc(doc(db, 'kode_dovolilnic/ID2222'), { dovolilnicaId: 'stara2', veljaDo: Timestamp.fromMillis(Date.now() - 40 * 24 * URA) });
    });
    await assertFails(nakupSKodo(ribic(), 'd1', 'ID1111'));
    await assertSucceeds(nakupSKodo(ribic(), 'd2', 'ID2222'));
  });

  it('zasedbo kod berejo prijavljeni, briše je nihče', async () => {
    await assertSucceeds(nakupSKodo(ribic(), 'd1', 'ID4821'));
    await assertSucceeds(getDoc(doc(drugRibic(), 'kode_dovolilnic/ID4821')));
    await assertFails(getDoc(doc(neprijavljen(), 'kode_dovolilnic/ID4821')));
    await assertFails(deleteDoc(doc(ribic(), 'kode_dovolilnic/ID4821')));
  });

  it('starejša dovolilnica brez kode sme enkrat dobiti kodo', async () => {
    const db = ribic();
    const obstojeca = (await getDoc(doc(db, 'dovolilnice/obstojeca'))).data();
    const b = writeBatch(db);
    b.update(doc(db, 'dovolilnice/obstojeca'), { koda: 'ID7777' });
    b.set(doc(db, 'kode_dovolilnic/ID7777'), { dovolilnicaId: 'obstojeca', veljaDo: obstojeca.veljaDo });
    await assertSucceeds(b.commit());

    // Druge kode ne more dobiti, koda pa ne more spremeniti še česa drugega.
    const b2 = writeBatch(db);
    b2.update(doc(db, 'dovolilnice/obstojeca'), { koda: 'ID8888' });
    b2.set(doc(db, 'kode_dovolilnic/ID8888'), { dovolilnicaId: 'obstojeca', veljaDo: obstojeca.veljaDo });
    await assertFails(b2.commit());
  });

  it('dodelitev kode ne sme spremeniti drugih polj ali tuje dovolilnice', async () => {
    const db = ribic();
    const obstojeca = (await getDoc(doc(db, 'dovolilnice/obstojeca'))).data();
    const b = writeBatch(db);
    b.update(doc(db, 'dovolilnice/obstojeca'), { koda: 'ID7777', veljaDo: Timestamp.fromMillis(Date.now() + 99 * 24 * URA) });
    b.set(doc(db, 'kode_dovolilnic/ID7777'), { dovolilnicaId: 'obstojeca', veljaDo: obstojeca.veljaDo });
    await assertFails(b.commit());

    const tuj = drugRibic();
    const b2 = writeBatch(tuj);
    b2.update(doc(tuj, 'dovolilnice/obstojeca'), { koda: 'ID7777' });
    b2.set(doc(tuj, 'kode_dovolilnic/ID7777'), { dovolilnicaId: 'obstojeca', veljaDo: obstojeca.veljaDo });
    await assertFails(b2.commit());
  });

  it('čuvaj sme iskati dovolilnico po kodi, drug ribič ne', async () => {
    await assertSucceeds(getDocs(query(collection(cuvaj(), 'dovolilnice'), where('koda', '==', 'ID4821'))));
    await assertFails(getDocs(query(collection(drugRibic(), 'dovolilnice'), where('koda', '==', 'ID4821'))));
  });
});

// ───────────────────────────────────────────── ulovi

describe('ulovi (US-07, US-09, US-12)', () => {
  it('veljaven ulov uspe, tudi brez revirja', async () => {
    await assertSucceeds(setDoc(doc(ribic(), 'ulovi/u1'), ulov()));
    await assertSucceeds(setDoc(doc(ribic(), 'ulovi/u2'),
      ulov({ revirId: null, revirIme: null, reka: null, tezaKg: null })));
  });

  it('nesmiselne mere, neznana vrsta ali tuj uid so zavrnjeni', async () => {
    await assertFails(setDoc(doc(ribic(), 'ulovi/u1'), ulov({ dolzinaCm: 0 })));
    await assertFails(setDoc(doc(ribic(), 'ulovi/u1'), ulov({ dolzinaCm: 500 })));
    await assertFails(setDoc(doc(ribic(), 'ulovi/u1'), ulov({ tezaKg: 1000 })));
    await assertFails(setDoc(doc(ribic(), 'ulovi/u1'), ulov({ vrstaId: 'zmaj' })));
    await assertFails(setDoc(doc(ribic(), 'ulovi/u1'), ulov({ uid: 'mojca' })));
  });

  it('datum: do 30 dni nazaj (brez povezave), ne v prihodnost', async () => {
    const pred10dnevi = Timestamp.fromMillis(Date.now() - 10 * 24 * URA);
    await assertSucceeds(setDoc(doc(ribic(), 'ulovi/u1'), ulov({ datum: pred10dnevi })));
    const pred40dnevi = Timestamp.fromMillis(Date.now() - 40 * 24 * URA);
    await assertFails(setDoc(doc(ribic(), 'ulovi/u2'), ulov({ datum: pred40dnevi })));
    const jutri = Timestamp.fromMillis(Date.now() + 24 * URA);
    await assertFails(setDoc(doc(ribic(), 'ulovi/u3'), ulov({ datum: jutri })));
  });

  it('ulove berejo vsi prijavljeni (lestvica), neprijavljeni ne', async () => {
    await assertSucceeds(getDoc(doc(drugRibic(), 'ulovi/obdrzan')));
    await assertFails(getDoc(doc(neprijavljen(), 'ulovi/obdrzan')));
  });

  it('ulova ni mogoče urejati', async () => {
    await assertFails(updateDoc(doc(ribic(), 'ulovi/obdrzan'), { spuscena: true }));
  });

  it('obdržan ulov izbriše lastnik, tuj ribič ne', async () => {
    await assertFails(deleteDoc(doc(drugRibic(), 'ulovi/obdrzan')));
    await assertSucceeds(deleteDoc(doc(ribic(), 'ulovi/obdrzan')));
  });

  it('vrnjen ulov se izbriše le skupaj z −10 točkami', async () => {
    await assertFails(deleteDoc(doc(ribic(), 'ulovi/spuscen')));
    const db = ribic();
    const b = writeBatch(db);
    b.delete(doc(db, 'ulovi/spuscen'));
    b.set(doc(db, 'uporabniki/janez'), { tocke: increment(-10) }, { merge: true });
    await assertSucceeds(b.commit());
  });
});

// ───────────────────────────────────────────── rezervacije

describe('rezervacije (US-13)', () => {
  it('rezervacija po ceniku gostilne uspe', async () => {
    await assertSucceeds(setDoc(doc(ribic(), 'rezervacije/r1'), rezervacija()));
  });

  it('napačna cena, preveč oseb ali termin v preteklosti so zavrnjeni', async () => {
    await assertFails(setDoc(doc(ribic(), 'rezervacije/r1'), rezervacija({ cena: 1 })));
    await assertFails(setDoc(doc(ribic(), 'rezervacije/r1'), rezervacija({ steviloOseb: 20, cena: 200 })));
    await assertFails(setDoc(doc(ribic(), 'rezervacije/r1'),
      rezervacija({ termin: Timestamp.fromMillis(Date.now() - URA) })));
    await assertFails(setDoc(doc(ribic(), 'rezervacije/r1'), rezervacija({ stanje: 'preklicana' })));
  });

  it('ulov v rezervaciji mora biti ribičev', async () => {
    await okolje.withSecurityRulesDisabled((ctx) =>
      setDoc(doc(ctx.firestore(), 'ulovi/mojcin'), { uid: 'mojca', spuscena: false }));
    await assertSucceeds(setDoc(doc(ribic(), 'rezervacije/r1'),
      rezervacija({ ulovId: 'obdrzan', ulovOpis: 'lipan, 30 cm' })));
    await assertFails(setDoc(doc(ribic(), 'rezervacije/r2'),
      rezervacija({ ulovId: 'mojcin', ulovOpis: 'lipan, 30 cm' })));
  });

  it('preklic je edina dovoljena sprememba; brisanje ni dovoljeno', async () => {
    await assertSucceeds(setDoc(doc(ribic(), 'rezervacije/r1'), rezervacija()));
    await assertFails(updateDoc(doc(ribic(), 'rezervacije/r1'), { steviloOseb: 1 }));
    await assertFails(updateDoc(doc(drugRibic(), 'rezervacije/r1'), { stanje: 'preklicana' }));
    await assertSucceeds(updateDoc(doc(ribic(), 'rezervacije/r1'), { stanje: 'preklicana' }));
    await assertFails(deleteDoc(doc(ribic(), 'rezervacije/r1')));
  });

  it('rezervacijo bere samo lastnik', async () => {
    await assertSucceeds(setDoc(doc(ribic(), 'rezervacije/r1'), rezervacija()));
    await assertSucceeds(getDoc(doc(ribic(), 'rezervacije/r1')));
    await assertFails(getDoc(doc(drugRibic(), 'rezervacije/r1')));
  });
});
