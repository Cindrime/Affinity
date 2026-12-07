// Pannello admin: modificare copertina e sfondo dei casi Detective (7/12/2026).
import { test } from "node:test";
import assert from "node:assert/strict";
import { crea, storage } from "./ambiente.mjs";
import { Aspetto } from "../eco/aspetto.js";

const JPEG = (n) => Buffer.from([0xff, 0xd8, 0xff, 0xe0, n, 2, 3, 4, 5, 6, 7, 8]).toString("base64");

function ambiente() {
  const pod = []; let n = 0;
  const D = new Aspetto({ storage: storage() }, {});
  const a = crea({
    ASPETTO: { idFromName: () => 1, get: () => ({ fetch: (r, i) => D.fetch(typeof r === "string" ? new Request(r, i) : r) }) },
    AI: { run: async (m, { messages }) => { pod.push({ ai: messages[0].content }); return { response: '{"prompt":"a lighthouse in a storm"}' }; } },
    AEHTRA_CHATPOD: { attuale: async () => ({ id: "dziri4eaet9her", token: "tok" }) },
    FETCH_POD: async (url, opz) => {
      const corpo = JSON.parse(opz.body); pod.push(corpo);
      if (corpo.lavoro) return Response.json({ immagine: JPEG(+corpo.lavoro.slice(1)), seme: 1, ms: 10 });
      n++; return Response.json({ lavoro: "l" + n }, { status: 202 });
    },
  });
  return { ...a, pod, D };
}

test("copertine dei casi: rifai con nota, 3 proposte, scegli, ripristina", async () => {
  const a = ambiente();
  const ad = await a.giocatore("capo", { admin: true });
  const g = await a.giocatore("mario");
  await a.R.ctx.storage.put("gc:0000012", { id: "caso-12", titolo: "Il codice sparito nel temporale", stato: "ok", intro: "x", capitoli: [] });
  assert.equal((await a.chiama("/api/gestione/casi-copertine", { token: g.token })).status, 403);

  let r = await a.chiama("/api/gestione/casi-copertine", { token: ad.token });
  assert.equal(r.status, 200);
  const c = r.j.casi.find((x) => x.id === "caso-12");
  assert.ok(c, JSON.stringify(r.j));
  assert.equal(c.immagini.copertina.fatta, 0);

  r = await a.chiama("/api/gestione/casi-copertine", { token: ad.token, corpo: { azione: "rifai", id: "caso-12", tipo: "copertina", nota: "un faro sotto la pioggia" } });
  assert.equal(r.status, 200, JSON.stringify(r.j));
  assert.equal(r.j.proposte, 3);
  assert.ok(a.pod.some((x) => x.ai && x.ai.includes("un faro sotto la pioggia")));

  // aprendo il pannello si ritirano le proposte pronte
  r = await a.chiama("/api/gestione/casi-copertine", { token: ad.token });
  const p = r.j.casi.find((x) => x.id === "caso-12").immagini.copertina.proposte;
  assert.deepEqual(p.voci.map((v) => [v.n, v.pronta]), [["p1", true], ["p2", true], ["p3", true]]);
  const img = await a.chiama("/api/gestione/caso-img?chiave=caso-12:copertina:p2", { token: ad.token });
  assert.equal(img.status, 200);

  r = await a.chiama("/api/gestione/casi-copertine", { token: ad.token, corpo: { azione: "scegli", id: "caso-12", tipo: "copertina", n: "p2" } });
  assert.equal(r.status, 200, JSON.stringify(r.j));
  const pubblica = await a.chiama("/api/casi/img/caso-12/copertina");
  assert.equal(pubblica.status, 200);

  // seconda volta: la prima scelta resta come «prima» e si può tornare indietro
  await a.chiama("/api/gestione/casi-copertine", { token: ad.token, corpo: { azione: "rifai", id: "caso-12", tipo: "copertina" } });
  await a.chiama("/api/gestione/casi-copertine", { token: ad.token });
  r = await a.chiama("/api/gestione/casi-copertine", { token: ad.token, corpo: { azione: "scegli", id: "caso-12", tipo: "copertina", n: "p1" } });
  assert.equal(r.status, 200);
  r = await a.chiama("/api/gestione/casi-copertine", { token: ad.token });
  assert.equal(r.j.casi.find((x) => x.id === "caso-12").immagini.copertina.prima, true);
  r = await a.chiama("/api/gestione/casi-copertine", { token: ad.token, corpo: { azione: "ripristina", id: "caso-12", tipo: "copertina" } });
  assert.equal(r.status, 200, JSON.stringify(r.j));
  assert.equal((await a.chiama("/api/gestione/casi-copertine", { token: ad.token, corpo: { azione: "rifai", id: "caso-99x", tipo: "copertina" } })).status, 400);
});
