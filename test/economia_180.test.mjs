// Banco locale. Nessuna chiamata alla rete né acquisto reale.
// node --import ./test/registra.mjs --test test/economia_180.test.mjs
import test from "node:test";
import assert from "node:assert/strict";
import {storage} from "./ambiente.mjs";
import {partitaEsito, movimento} from "../eco/utenti.js";
import {enigmi} from "../eco/percorsi.js";
import * as C from "../eco/config.js";

const giorni = 180, inizio = Date.UTC(2027, 0, 1, 10), iniziale = 120;
const scenari = [
  {nome:"occasionale", n:2, successo:0.55, tentativi:12, indizi:4},
  {nome:"abituale", n:20, successo:0.75, tentativi:7, indizi:3},
  {nome:"esperto", n:50, successo:0.90, tentativi:4, indizi:2},
];

// Come Progressi.livello e Progressi.registra, con il tetto lato server applicato da movimento().
const livello = xp => 1 + Math.min(98, Math.floor(xp / 400));
async function semestre(profilo, riciclo, recupero) {
  const {n, successo, tentativi, indizi} = profilo;
  const st = storage(), uid = "simulato", cx = {st, uid, ora:inizio};
  cx.env = {ASPETTO: {idFromName: () => 1, get: () => ({
    fetch: async () => Response.json({regole:{"funzioni.recupero_premi":{valore:recupero}}}),
  })}};
  // Il flusso di ricambio ipotizza enigmi dinamici approvati dalla Raccolta.
  cx.rac = async percorso => ({premiabile: /^id-premiabile\?id=aehtra-1\d{5}$/.test(percorso)});
  await st.put({"cfg:eco":{scritture:true}, ["d:"+uid]:{dati:{nativa:{monete:iniziale}}}});
  const ids = [...enigmi.keys()];
  let seme = 73, numero = 0, progressivo = 0;
  let saldo = iniziale, xp = 0;
  const r = {partite:0, vincite:0, ripetute:0, nuove:0, monetePartite:0,
    altriPremi:0, spesa:0, escluse:0, giorniAlTetto:0, prima500:null,
    giorno99:null, saldo30:null, saldo180:null, saldo120:null,
    accantonate:0, recuperate:0, daRecuperare:0, ultimoRecupero:null};
  async function varia(voce, monete, rif) {
    const risposta = await movimento(cx, {voce, monete, rif, chiave:"movimento-"+(++progressivo)});
    assert.equal(risposta.status, 200);
    const m = await risposta.json();
    saldo += m.monete;
    assert.equal(m.saldo.monete, saldo);
    if (m.monete < 0) r.spesa -= m.monete;
    else r.altriPremi += m.monete;
  }
  for (let giorno = 1; giorno <= giorni; giorno++) {
    cx.ora = inizio + (giorno - 1) * 86400000;
    let oggi = 0, riscosse = 0;
    if (giorno === 1) await varia("tutorial", C.VOCI.tutorial.monete);
    await varia("accesso", 0);
    for (let i=0; i<n; i++) {
      seme = (Math.imul(seme,1664525) + 1013904223) >>> 0;
      const risolta = seme / 2**32 < successo;
      const enigma = riciclo ? ids[numero % ids.length] : "aehtra-" + (100000 + numero);
      const dati = {partita:"sessione-"+(++numero),enigma,tentativi,indizi,secondi:60,risolta};
      const risposta = await partitaEsito(cx, dati);
      assert.equal(risposta.status, 200);
      const esito = await risposta.json();
      r.partite++;
      const prima = livello(xp);
      xp += esito.xp;
      saldo += esito.monete;
      assert.equal(esito.saldo.monete, saldo);
      assert.equal(esito.saldo.xp, xp);
      oggi += esito.monete;
      const {accantonate=0, recuperate=0, daRecuperare=0} = esito;
      if (!recupero || !risolta) {
        assert.equal(accantonate + recuperate, 0);
      }
      if (recuperate) {
        assert.equal(esito.xp,0);
        assert.ok(recuperate <= r.daRecuperare);
        r.ultimoRecupero = giorno;
      }
      riscosse += recuperate;
      r.accantonate += accantonate;
      r.recuperate += recuperate;
      r.daRecuperare += accantonate - recuperate;
      if (risolta) assert.equal(daRecuperare, r.daRecuperare);
      if (risolta) {
        r.vincite++;
        if (esito.xp > 0) {
          r.nuove++;
          r.escluse += C.moneteDiPartita(tentativi,indizi) - esito.monete;
        } else {
          assert.equal(esito.monete,recuperate);
          r.ripetute++;
        }
        if (!i) await varia("daily-bonus", C.VOCI["daily-bonus"].monete);
      }
      if (livello(xp) > prima) await varia("livello", 5 + (livello(xp)%10===0 ? 25 : 0), String(livello(xp)));
      if (livello(xp)===99) r.giorno99 ??= giorno;
      if (saldo>=C.PREZZI_ESPANSIONI.grande) r.prima500 ??= giorno;
      cx.ora += 60000;
    }
    const prezzo = C.PREZZI_AIUTI["aiuto-gettoni3"];
    if (giorno%7===0 && saldo >= prezzo) await varia("spesa:aiuto-gettoni3", prezzo);
    assert.ok(oggi <= C.TETTO_MONETE_PARTITE_GIORNO);
    assert.ok(riscosse <= 60);
    if (oggi===C.TETTO_MONETE_PARTITE_GIORNO) r.giorniAlTetto++;
    r.monetePartite += oggi;
    if ([30,120,180].includes(giorno)) r["saldo"+giorno] = saldo;
  }
  return {...r,xp,livello:livello(xp)};
}

for (const profilo of scenari) {
  test("180 giorni, "+profilo.nome, async t => {
    const fisso = await semestre(profilo,true,false);
    const nuovi = await semestre(profilo,false,false);
    const dopo = await semestre(profilo,true,true);
    const ricambio = await semestre(profilo,false,true);
    t.diagnostic(JSON.stringify({inclusi:enigmi.size,fisso,nuovi,dopo,ricambio}));
    for (const r of [fisso,nuovi,dopo,ricambio]) {
      assert.equal(r.partite, giorni*profilo.n);
      assert.equal(r.saldo180, iniziale+r.monetePartite+r.altriPremi-r.spesa);
      assert.equal(r.xp, C.xpDiPartita(profilo.tentativi,profilo.indizi)*r.nuove);
      assert.equal(r.vincite, r.nuove+r.ripetute);
      assert.equal(r.monetePartite+r.escluse-r.recuperate, r.nuove*C.moneteDiPartita(profilo.tentativi,profilo.indizi));
    }
    assert.equal(fisso.vincite,nuovi.vincite);
    assert.equal(nuovi.ripetute,0);
    assert.ok(fisso.nuove <= enigmi.size);
    if (fisso.partite<=enigmi.size) assert.deepEqual(fisso,nuovi);
    if (profilo.n===50) assert.ok(nuovi.giorniAlTetto > 0);
    // Senza rivincite, il residuo non si trasforma in denaro spendibile.
    assert.deepEqual(ricambio,{...nuovi,accantonate:nuovi.escluse,daRecuperare:nuovi.escluse});
    assert.equal(dopo.accantonate,dopo.escluse);
    assert.equal(dopo.daRecuperare,0);
    assert.equal(dopo.recuperate,dopo.accantonate);
    assert.equal(dopo.saldo180,fisso.saldo180+fisso.escluse);
    assert.equal(dopo.xp,fisso.xp);
    assert.equal(dopo.altriPremi,fisso.altriPremi);
    if (profilo.n===50) assert.ok(dopo.recuperate>0);
  });
}
