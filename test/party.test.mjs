import test from "node:test";
import assert from "node:assert/strict";
import formati from "../party/formati.json" with { type: "json" };
import * as M from "../eco/party_motore.js";
import { Party, rottaParty } from "../eco/party.js";
import { storage } from "./ambiente.mjs";

// Allusive Party (19/12/2026): motore delle serate, file dei contenuti e server (HTTP; il WebSocket si prova dal vivo).

const servizi = {
  async enigma({ usati }) { const n = usati.length; return { id: "e" + n, parola: "candela", forme: ["candela", "candele"], indizi: ["uno", "due", "tre", "quattro"] }; },
  async valuta({ parola }) { return parola === "candela" ? { pct: 100, esatta: true } : parola === "zzz" ? null : { pct: parola.length * 10, esatta: false }; },
  async vicinanza({ a, b }) { return a[0] === b[0] ? 80 : 10; },
};
const ctx = (ora) => ({ formati, ora, rnd: () => 0.1, servizi });

test("formati.json: serate valide, tipi esistenti, liste presenti", () => {
  assert.ok(formati.serate.length >= 1);
  assert.ok(formati.serate.some((s) => s.id === formati.predefinita));
  const ids = new Set();
  for (const s of formati.serate) {
    assert.ok(s.id && !ids.has(s.id), "id serata unico: " + s.id); ids.add(s.id);
    assert.ok(s.nome && Array.isArray(s.round) && s.round.length, "serata " + s.id);
    for (const r of s.round) {
      assert.ok(M.TIPI[r.tipo], "tipo sconosciuto «" + r.tipo + "» in " + s.id);
      assert.ok(typeof r.titolo === "string" && r.titolo.trim(), "titolo in " + s.id);
      if (r.tipo === "telepatia") assert.ok((r.temi || formati.temi || []).length, "temi");
      if (r.tipo === "scrivi_vota") assert.ok((r.spunti || formati.spunti || []).length, "spunti");
      if (r.tipo === "momento") assert.ok((r.testi || formati.momenti?.[r.lista] || []).length, "momenti " + r.lista);
      if (r.opzione) assert.ok((formati.opzioni || []).some((o) => o.id === r.opzione), "opzione " + r.opzione);
    }
  }
  const stat = new Set(["migliorePct", "trovate", "tentativi", "telepatia", "fatteFranche", "votiRicevuti"]);
  for (const t of formati.titoli || []) assert.ok(stat.has(t.stat), "statistica sconosciuta " + t.stat);
  const testo = JSON.stringify(formati).toLowerCase();
  for (const vietata in { "after dark": 1, "18+": 1, "sesso": 1 }) assert.ok(!testo.includes(vietata), "niente 18+");
});

async function serata(nGiocatori, idSerata = "classica") {
  let ora = 1000;
  const s = M.nuovaStanza({ codice: "12345", ora, formati });
  s.serata = idSerata;
  for (let i = 0; i < nGiocatori; i++) M.entra(s, { id: "g" + i, chiave: "k" + i, nome: ["Andrei", "Giulia", "Marco", "Sara"][i], avatar: "bardo", ora });
  return { s, ora: () => ora, passa: (ms) => (ora += ms) };
}

test("serata classica con 3 giocatori: tutti i round fino al podio", async () => {
  const { s, ora, passa } = await serata(3);
  assert.equal(s.giocatori[0].capo, true);
  assert.equal(s.giocatori[1].avatar, "", "avatar già preso → nessuno");
  assert.ok((await M.avvia(s, ctx(ora()))).ok);
  assert.equal(s.fase, "presenta");
  // round 1: indovina
  await M.avanti(s, ctx(ora()));
  assert.equal(s.round.tipo, "indovina"); assert.equal(s.fase, "gioco");
  assert.equal((await M.azione(s, "g0", { testo: "zzz" }, ctx(ora()))).sconosciuta, true);
  assert.equal((await M.azione(s, "g0", { testo: "cera" }, ctx(ora()))).pct, 40);
  assert.ok((await M.azione(s, "g0", { testo: "cera" }, ctx(ora()))).errore, "già provata");
  await M.azione(s, "g1", { testo: "candela" }, ctx(ora()));
  const tv = M.vista(s, null, formati, ora());
  assert.equal(tv.round.indizi.length, 3);
  assert.equal(tv.round.vicinanza.find((x) => x.id === "g0").parola, undefined, "la TV non vede le parole durante il gioco");
  assert.equal(M.vista(s, s.giocatori[0], formati, ora()).round.indizi, null, "il telefono non ha gli indizi");
  passa(91000); await M.scaduto(s, ctx(ora()));
  assert.equal(s.fase, "svela");
  assert.equal(s.giocatori[1].ultimiPunti, 150); assert.equal(s.giocatori[0].ultimiPunti, 40); assert.equal(s.giocatori[2].ultimiPunti, 0);
  assert.equal(M.vista(s, null, formati, ora()).round.soluzione, "candela");
  passa(15000); await M.scaduto(s, ctx(ora())); assert.equal(s.fase, "classifica");
  passa(11000); await M.scaduto(s, ctx(ora())); assert.equal(s.fase, "presenta");
  // round 2: telepatia (finisce quando tutti hanno scritto)
  await M.avanti(s, ctx(ora()));
  assert.equal(s.round.tipo, "telepatia");
  for (const [g, p] of [["g0", "mare"], ["g1", "monti"], ["g2", "sole"]]) await M.azione(s, g, { testo: p }, ctx(ora()));
  assert.equal(s.fase, "svela");
  assert.equal(s.round.punti.g0, 45); // (80+10)/2
  await M.avanti(s, ctx(ora())); await M.avanti(s, ctx(ora()));
  // round 3: momento, sceglie il primo (Giulia)
  await M.avanti(s, ctx(ora()));
  assert.equal(s.round.tipo, "momento"); assert.equal(s.fase, "scelta"); assert.equal(s.round.dati.sceglie, "g1");
  assert.ok((await M.azione(s, "g0", { scelta: 0 }, ctx(ora()))).errore);
  await M.azione(s, "g1", { scelta: 2 }, ctx(ora()));
  assert.equal(s.fase, "svela"); assert.match(s.round.dati.opzioni[2], /Marco|Sara|Andrei/);
  await M.avanti(s, ctx(ora())); await M.avanti(s, ctx(ora()));
  // round 4: impostore
  await M.avanti(s, ctx(ora()));
  assert.equal(s.round.tipo, "impostore");
  const imp = s.round.dati.impostore, altri = ["g0", "g1", "g2"].filter((x) => x !== imp);
  assert.equal(M.vista(s, s.giocatori.find((g) => g.id === imp), formati, ora()).round.parola, undefined, "l'impostore non vede la parola");
  assert.ok((await M.azione(s, altri[0], { testo: "Candela" }, ctx(ora()))).errore, "non si scrive la parola");
  for (const g of ["g0", "g1", "g2"]) await M.azione(s, g, { testo: "luce" }, ctx(ora()));
  assert.equal(s.fase, "vota");
  for (const g of altri) await M.azione(s, g, { voto: imp }, ctx(ora()));
  await M.azione(s, imp, { voto: altri[0] }, ctx(ora()));
  assert.equal(s.fase, "ultima");
  await M.azione(s, imp, { testo: "candela" }, ctx(ora()));
  assert.equal(s.fase, "svela");
  assert.equal(s.round.punti[imp], 100); assert.equal(s.round.punti[altri[0]], 50);
  await M.avanti(s, ctx(ora())); await M.avanti(s, ctx(ora()));
  // round 5: scrivi e vota
  await M.avanti(s, ctx(ora()));
  assert.equal(s.round.tipo, "scrivi_vota");
  for (const g of ["g0", "g1", "g2"]) await M.azione(s, g, { testo: "risposta di " + g }, ctx(ora()));
  assert.equal(s.fase, "vota");
  assert.ok((await M.azione(s, "g0", { voto: "g0" }, ctx(ora()))).errore);
  await M.azione(s, "g0", { voto: "g2" }, ctx(ora())); await M.azione(s, "g1", { voto: "g2" }, ctx(ora())); await M.azione(s, "g2", { voto: "g0" }, ctx(ora()));
  assert.equal(s.fase, "svela"); assert.equal(s.round.punti.g2, 100);
  await M.avanti(s, ctx(ora())); await M.avanti(s, ctx(ora()));
  // round 6: gran finale, punti doppi
  await M.avanti(s, ctx(ora()));
  await M.azione(s, "g2", { testo: "candela" }, ctx(ora()));
  passa(100000); await M.scaduto(s, ctx(ora()));
  assert.equal(s.giocatori[2].ultimiPunti, 300);
  await M.avanti(s, ctx(ora())); await M.avanti(s, ctx(ora()));
  assert.equal(s.fase, "fine");
  const fine = M.vista(s, null, formati, ora());
  assert.ok(fine.titoli.some((t) => t.nome.includes("Detective")));
});

test("sfide spente dal capo e impostore saltato con 2 giocatori", async () => {
  const { s, ora } = await serata(2);
  s.opzioni.sfide = false;
  await M.avvia(s, ctx(ora()));
  const tipi = [];
  for (let i = 0; i < 60 && s.fase !== "fine"; i++) { if (s.fase === "presenta") tipi.push(s.round.tipo); await M.avanti(s, ctx(ora())); }
  assert.equal(s.fase, "fine");
  assert.deepEqual(tipi, ["indovina", "telepatia", "scrivi_vota", "indovina"]);
});

test("entrare: massimo 10, nomi doppi, non a serata iniziata, il capo passa a un altro", async () => {
  const { s, ora } = await serata(0);
  for (let i = 0; i < 10; i++) assert.ok(M.entra(s, { id: "x" + i, chiave: "k", nome: "Luca", ora: ora() }).ok);
  assert.equal(s.giocatori[1].nome, "Luca 2");
  assert.ok(M.entra(s, { id: "y", chiave: "k", nome: "Z", ora: ora() }).errore);
  M.esci(s, "x0");
  assert.equal(s.giocatori[0].capo, true);
  await M.avvia(s, ctx(ora()));
  assert.ok(M.entra(s, { id: "nuovo", chiave: "k", nome: "Tardi", ora: ora() }).errore);
  assert.ok(M.entra(s, { id: "x3", chiave: "k", nome: "Luca", ora: ora() }).ok, "chi c'era rientra");
});

// ---- server: Durable Object Party via HTTP (stessa strada che usano le TV senza WebSocket)
function ambiente() {
  const oggetti = new Map();
  const env = { ASPETTO: null, ASSETS: { fetch: async () => new Response("{}") } };
  env.PARTY = {
    idFromName: (n) => n,
    get: (n) => {
      if (!oggetti.has(n)) {
        const st = storage();
        st.deleteAll = async () => st.mem.clear();
        oggetti.set(n, new Party({ storage: st, getWebSockets: () => [], acceptWebSocket() {} }, env));
        oggetti.get(n).servizi = servizi;
      }
      return { fetch: (r) => oggetti.get(n).fetch(r) };
    },
  };
  const chiama = async (percorso, corpo) => {
    const r = await rottaParty(new Request("https://cindrime.eu" + percorso, corpo ? { method: "POST", body: JSON.stringify(corpo), headers: { "content-type": "application/json" } } : {}), env);
    return { status: r.status, j: await r.json() };
  };
  return { env, chiama, oggetti };
}

test("server: crea, due telefoni entrano, il capo avvia, si gioca via HTTP", async () => {
  const { chiama } = ambiente();
  const c = await chiama("/api/party/crea", {});
  assert.equal(c.status, 200); assert.match(c.j.codice, /^\d{5}$/); assert.ok(c.j.tv);
  const cod = c.j.codice, base = "/api/party/" + cod;
  const a = await chiama(base + "/azione", { azione: { t: "entra", nome: "Andrei", avatar: "bardo" } });
  const b = await chiama(base + "/azione", { azione: { t: "entra", nome: "Giulia", avatar: "volpe" } });
  assert.ok(a.j.id && a.j.chiave && b.j.id);
  assert.equal(a.j.stato.io.capo, true);
  const nonCapo = await chiama(base + "/azione", { ruolo: "tel", id: b.j.id, chiave: b.j.chiave, azione: { t: "avvia" } });
  assert.equal(nonCapo.status, 400);
  const falso = await chiama(base + "/azione", { ruolo: "tel", id: a.j.id, chiave: "sbagliata", azione: { t: "avvia" } });
  assert.equal(falso.status, 400);
  const tv = await chiama(base + "/stato?ruolo=tv&chiave=" + c.j.tv);
  assert.equal(tv.j.stato.giocatori.length, 2); assert.equal(tv.j.stato.io, undefined);
  const via = await chiama(base + "/azione", { ruolo: "tel", id: a.j.id, chiave: a.j.chiave, azione: { t: "avvia" } });
  assert.equal(via.j.stato.fase, "presenta");
  await chiama(base + "/azione", { ruolo: "tv", chiave: c.j.tv, azione: { t: "avanti" } });
  const r = await chiama(base + "/azione", { ruolo: "tel", id: b.j.id, chiave: b.j.chiave, azione: { t: "risposta", testo: "candela" } });
  assert.equal(r.j.esatta, true);
  const tardi = await chiama(base + "/azione", { azione: { t: "entra", nome: "Tardi" } });
  assert.equal(tardi.status, 400);
  assert.equal((await chiama("/api/party/99999/stato")).status, 404);
});
