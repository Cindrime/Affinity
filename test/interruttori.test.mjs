// Interruttori del pannello admin (13/12/2026): un solo elenco per tutte le funzioni accendibili.
import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync, readdirSync, statSync } from "node:fs";
import { join } from "node:path";
import { crea, storage } from "./ambiente.mjs";
import { Aspetto } from "../eco/aspetto.js";
import { INTERRUTTORI, SEZIONI } from "../eco/interruttori.js";
import { calendario } from "../eco/fasce_tornei.js";
import { guadagniAccesi } from "../eco/pubblicita.js";
import { scrittureAttive } from "../eco/utenti.js";

function ambiente() {
  const D = new Aspetto({ storage: storage() }, {});
  return crea({ ASPETTO: { idFromName: () => 1, get: () => ({ fetch: (r) => D.fetch(r) }) } });
}

test("elenco: solo admin, tutte le voci con sezione, nome in italiano e stato", async () => {
  const a = ambiente();
  const ad = await a.giocatore("capo", { admin: true });
  const g = await a.giocatore("mario");
  assert.equal((await a.chiama("/api/gestione/interruttori", { token: g.token })).status, 403);
  const r = await a.chiama("/api/gestione/interruttori", { token: ad.token });
  assert.equal(r.status, 200);
  assert.equal(r.j.voci.length, INTERRUTTORI.length);
  const sezioni = new Set(SEZIONI.map((s) => s.id));
  for (const v of r.j.voci) {
    assert.ok(sezioni.has(v.sezione), v.id);
    assert.ok(v.nome && v.cosa, v.id);
    assert.equal(typeof v.acceso, "boolean", v.id);
    if (!v.cloudflare) assert.equal(v.acceso, v.predefinito, v.id + " parte dal predefinito");
    assert.equal(v.nonLetto, undefined, v.id + " letto");
  }
  // in arrivo e Cloudflare: si vedono ma non si cambiano
  const arrivo = r.j.voci.find((v) => v.id === "conferma-email.premiValore");
  assert.equal(arrivo.modificabile, false);
  assert.equal((await a.chiama("/api/gestione/interruttori", { token: ad.token, corpo: { id: arrivo.id, acceso: true } })).status, 409);
  const saghe = r.j.voci.find((v) => v.id === "ambiente.saghe");
  assert.equal(saghe.acceso, false, "SAGHE_SPENTE=1 nell'ambiente di prova");
  assert.equal((await a.chiama("/api/gestione/interruttori", { token: ad.token, corpo: { id: saghe.id, acceso: true } })).status, 409);
});

test("cambiare un interruttore agisce davvero sulla funzione, senza toccare il resto", async () => {
  const a = ambiente();
  const ad = await a.giocatore("capo", { admin: true });
  const st = a.U.ctx.storage;
  const cambia = (id, acceso) => a.chiama("/api/gestione/interruttori", { token: ad.token, corpo: { id, acceso } });

  // fasce per fuso: il calendario di New York passa alla fascia Est
  const ora = Date.parse("2026-12-14T08:00:00Z");
  assert.ok((await calendario(st, ora, "America/New_York")).every((f) => !f.gruppo));
  const r = await cambia("fasce", true);
  assert.equal(r.status, 200);
  assert.equal(r.j.voce.acceso, true);
  assert.equal(r.j.voce.chi, "capo");
  assert.ok((await calendario(st, ora, "America/New_York")).every((f) => f.gruppo === "est"));

  // Guadagni: si accende senza perdere le altre regole della pubblicità
  await st.put("cfg:pubblicita", { videoAlGiorno: 3 });
  await cambia("pubblicita.guadagni", true);
  assert.equal(await guadagniAccesi(st), true);
  assert.equal((await st.get("cfg:pubblicita")).videoAlGiorno, 3);

  // monete: l'audit registra chi ha spento
  await cambia("monete.scritture", false);
  assert.equal(await scrittureAttive(st), false);
  assert.equal((await st.get("cfg:eco")).audit.at(-1).chi, "capo");

  // carta di una modalità: regola del manifesto letta dall'app
  await cambia("funzioni.lampo", false);
  const m = await a.chiama("/api/aspetto");
  assert.equal(m.j.regole["funzioni.lampo"].valore, false);

  // espansioni (Raccolta): spegnere «pubblica da sola» e poi le bozze automatiche non la riaccende
  await cambia("espansioni.pubblicaDaSola", false);
  await cambia("espansioni.auto", true);
  const rac = a.R.ctx.storage;
  assert.deepEqual([(await rac.get("cfg:espansioni")).auto, (await rac.get("cfg:espansioni")).pubblicaDaSola], [true, false]);

  // Surrexi fuori servizio: il messaggio per i giocatori c'è
  await cambia("surrexi.fuori", true);
  assert.ok((await rac.get("cfg:aethra-fuori")).messaggio.length > 10);

  const dopo = await a.chiama("/api/gestione/interruttori", { token: ad.token });
  const v = Object.fromEntries(dopo.j.voci.map((x) => [x.id, x]));
  assert.equal(v["funzioni.lampo"].acceso, false);
  assert.equal(v["funzioni.lampo"].cambiato, true);
  assert.equal(v["espansioni.pubblicaDaSola"].acceso, false);
  assert.equal(v["fasce"].acceso, true);

  // valori sbagliati
  assert.equal((await cambia("non-esiste", true)).status, 400);
  assert.equal((await cambia("fasce", "si")).status, 400);
});

test("la vecchia rotta delle bozze automatiche non spegne più «pubblica da sola»", async () => {
  const a = ambiente();
  const ad = await a.giocatore("capo", { admin: true });
  await a.chiama("/api/gestione/espansioni-pubblica-da-sola", { token: ad.token, corpo: { si: false } });
  await a.chiama("/api/gestione/espansioni-auto", { token: ad.token, corpo: { auto: true } });
  const c = await a.R.ctx.storage.get("cfg:espansioni");
  assert.equal(c.auto, true);
  assert.equal(c.pubblicaDaSola, false);
});

test("ogni AspettoRemoto.funzione() dell'app ha la sua voce negli interruttori", () => {
  const ids = new Set(INTERRUTTORI.map((x) => x.id));
  const cartelle = ["apps/gioco/lib"];
  const mancanti = [];
  while (cartelle.length) {
    const d = cartelle.pop();
    for (const n of readdirSync(d)) {
      const p = join(d, n);
      if (statSync(p).isDirectory()) { cartelle.push(p); continue; }
      if (!p.endsWith(".dart")) continue;
      const s = readFileSync(p, "utf8");
      for (const [, k] of s.matchAll(/AspettoRemoto\.funzione\('([a-z_]+)'/g)) if (!ids.has("funzioni." + k)) mancanti.push(k + " (" + p + ")");
      for (const [, k] of s.matchAll(/AspettoRemoto\.regola<bool>\('([\w.]+)'/g)) if (!ids.has(k)) mancanti.push(k + " (" + p + ")");
    }
  }
  assert.deepEqual(mancanti, [], "aggiungi queste funzioni a eco/interruttori.js (regola in docs/INTERRUTTORI.md)");
});
