// Pubblicità gentili (8/12/2026): regole dal pannello admin senza nuove build, video con premio dal server.
import { test } from "node:test";
import assert from "node:assert/strict";
import { crea } from "./ambiente.mjs";

test("regole della pubblicità: predefinite gentili, le cambia solo l'admin, con controlli", async () => {
  const a = crea();
  const admin = await a.giocatore("capo", { admin: true });
  const g = await a.giocatore("vera");
  const r0 = await a.chiama("/api/pubblicita");
  assert.equal(r0.status, 200);
  assert.equal(r0.j.guadagni, false, "all'uscita niente pubblicità né acquisti con soldi veri");
  assert.equal(r0.j.interstiziali, false, "al lancio niente interstiziali");
  assert.equal(r0.j.ogniPartite, 5);
  assert.equal(r0.j.minutiTra, 4);
  assert.equal(r0.j.giorniNuovo, 3);
  assert.equal(r0.j.videoAlGiorno, 6);
  assert.equal(r0.j.prezzoSenzaPubblicita, "2,99 €");
  assert.equal(r0.j.audit, undefined);
  assert.equal((await a.chiama("/api/gestione/pubblicita", { token: g.token, corpo: { interstiziali: true } })).status, 403, "solo admin");
  const r1 = await a.chiama("/api/gestione/pubblicita", { token: admin.token, corpo: { interstiziali: true, interstizialiDal: "2026-12-21", ogniPartite: 6, prezzoSenzaPubblicita: "1,99 €" } });
  assert.equal(r1.status, 200, JSON.stringify(r1.j));
  const r2 = (await a.chiama("/api/pubblicita")).j;
  assert.equal(r2.interstiziali, true);
  assert.equal(r2.interstizialiDal, "2026-12-21");
  assert.equal(r2.ogniPartite, 6);
  assert.equal(r2.prezzoSenzaPubblicita, "1,99 €");
  assert.equal((await a.chiama("/api/gestione/pubblicita", { token: admin.token, corpo: { ogniPartite: 1 } })).status, 400, "mai più di 1 ogni 2 partite");
  assert.equal((await a.chiama("/api/gestione/pubblicita", { token: admin.token, corpo: { interstizialiDal: "domani" } })).status, 400);
  const lettura = await a.chiama("/api/gestione/pubblicita", { token: admin.token });
  assert.equal(lettura.j.regole.ogniPartite, 6);
});

test("video nel negozio: monete e tetto al giorno decisi dal pannello; doppio premio del Daily una volta", async () => {
  const a = crea();
  const admin = await a.giocatore("capo", { admin: true });
  const g = await a.giocatore("vera", { monete: 100 });
  const r = await a.chiama("/api/gestione/economia", { token: admin.token, corpo: { scritture: true, conferma: "ATTIVA", nota: "prova" } });
  assert.equal(r.status, 200, JSON.stringify(r.j));
  await a.chiama("/api/acc/economia-avvia", { token: g.token });
  const mv = (voce, extra = {}) => a.chiama("/api/acc/movimento", { token: g.token, corpo: { voce, chiave: "k-" + Math.random().toString(36).slice(2), ...extra } });
  assert.equal((await mv("video")).j.monete, 0, "«Guadagni» spento di base: i video non danno monete");
  await a.chiama("/api/gestione/pubblicita", { token: admin.token, corpo: { guadagni: true } });
  assert.equal((await mv("video")).j.monete, 25);
  await a.chiama("/api/gestione/pubblicita", { token: admin.token, corpo: { videoMonete: 40, videoAlGiorno: 2 } });
  assert.equal((await mv("video")).j.monete, 40, "importo nuovo dal pannello");
  assert.equal((await mv("video")).j.monete, 0, "tetto di 2 al giorno");
  assert.equal((await mv("video-daily", { monete: 70 })).j.monete, 70);
  assert.equal((await mv("video-daily", { monete: 70 })).j.monete, 0, "una volta al giorno");
  await a.chiama("/api/gestione/pubblicita", { token: admin.token, corpo: { video: false } });
  assert.equal((await mv("video")).j.monete, 0, "video spenti dall'admin");
});

test("«Togli pubblicità»: lo stato del giocatore parte spento", async () => {
  const a = crea();
  const g = await a.giocatore("vera");
  const s = await a.chiama("/api/acc/pubblicita-stato", { token: g.token });
  assert.equal(s.status, 200);
  assert.equal(s.j.senzaPubblicita, false);
  await a.U.ctx.storage.put("nopub:" + g.id, { t: "2026-12-08T10:00:00Z" });
  assert.equal((await a.chiama("/api/acc/pubblicita-stato", { token: g.token })).j.senzaPubblicita, true);
});

test("«Guadagni» spento: niente acquisti con soldi veri, Surrexi «soldi» nascosta; acceso: torna tutto", async () => {
  const a = crea({ APPLE_IAP_KEY_ID: "k", APPLE_IAP_ISSUER_ID: "i", APPLE_IAP_PRIVATE_KEY: "p", APPLE_BUNDLE_ID: "com.affinityla.affinity" });
  const admin = await a.giocatore("capo", { admin: true });
  const g = await a.giocatore("vera");
  await a.U.ctx.storage.put("cfg:pagamenti", { attivi: true, sandbox: true });
  await a.R.ctx.storage.put("cfg:surrexi-giocatori", { chat: "soldi", plus: "soldi" });
  const v = await a.chiama("/api/acc/acquisto-verifica", { token: g.token, corpo: { transazione: "123456789" } });
  assert.equal(v.status, 503, "acquisti rifiutati");
  assert.equal((await a.chiama("/api/acc/prodotti", { token: g.token })).j.attivi, false);
  const s0 = (await a.chiama("/api/surrexi-giocatori")).j;
  assert.equal(s0.chat, "spenta"); assert.equal(s0.plus, "spenta"); assert.equal(s0.soldiPronti, false); assert.equal(s0.guadagni, false);
  await a.chiama("/api/gestione/pubblicita", { token: admin.token, corpo: { guadagni: true } });
  assert.equal((await a.chiama("/api/acc/prodotti", { token: g.token })).j.attivi, true);
  const s1 = (await a.chiama("/api/surrexi-giocatori")).j;
  assert.equal(s1.chat, "soldi"); assert.equal(s1.guadagni, true);
});
