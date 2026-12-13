// Fascia d'età (13/12/2026): solo fasce, «sotto14» mai legata all'account, admin vede solo conteggi.
import { test } from "node:test";
import assert from "node:assert/strict";
import { crea } from "./ambiente.mjs";

test("fascia d'età: salvata sull'account, sotto14 solo conteggio anonimo, cruscotto con soli numeri", async () => {
  const a = crea();
  const ad = await a.giocatore("capo", { admin: true });
  const g = await a.giocatore("mario");
  const h = await a.giocatore("lucia");
  const st = a.U.ctx.storage;

  // giocatore registrato: la fascia va sull'account e si rilegge (nuovo telefono)
  let r = await a.chiama("/api/acc/eta", { token: g.token, corpo: { fascia: "25-34" } });
  assert.equal(r.status, 200);
  assert.equal(r.j.fascia, "25-34");
  assert.equal((await st.get("u:" + g.id)).eta.f, "25-34");
  assert.equal((await a.chiama("/api/acc/eta", { token: g.token })).j.fascia, "25-34");

  // valori strani o «sotto14»: si cancella dall'account, mai salvato
  await a.chiama("/api/acc/eta", { token: h.token, corpo: { fascia: "18-24" } });
  r = await a.chiama("/api/acc/eta", { token: h.token, corpo: { fascia: "sotto14", conta: 1 } });
  assert.equal(r.j.fascia, null);
  assert.equal((await st.get("u:" + h.id)).eta, undefined);
  assert.ok(!JSON.stringify([...(await st.list())]).includes(h.id + '"sotto14'));
  await a.chiama("/api/acc/eta", { token: g.token, corpo: { fascia: "1990-05-03" } });
  assert.equal((await st.get("u:" + g.id)).eta, undefined);
  await a.chiama("/api/acc/eta", { token: g.token, corpo: { fascia: "nd" } });
  assert.equal((await st.get("u:" + g.id)).eta.f, "nd");

  // ospite (senza account): conta solo il contatore anonimo, la fascia non si salva da nessuna parte
  r = await a.chiama("/api/acc/eta", { corpo: { fascia: "35-44", conta: 1 } });
  assert.equal(r.status, 200);
  assert.equal(r.j.fascia, null);
  assert.deepEqual(await st.get("eta-anon"), { sotto14: 2 });
  await a.chiama("/api/acc/eta", { corpo: { conta: -1 } });
  await a.chiama("/api/acc/eta", { corpo: { conta: 50 } }); // ignorato
  assert.deepEqual(await st.get("eta-anon"), { sotto14: 1 });

  // pannello admin: solo conteggi per fascia
  assert.equal((await a.chiama("/api/gestione/cruscotto", { token: g.token })).status, 403);
  const c = await a.chiama("/api/gestione/cruscotto", { token: ad.token });
  assert.equal(c.status, 200);
  const n = Object.fromEntries(c.j.eta.fasce.map((f) => [f.id, f.n]));
  assert.equal(n.sotto14, 1);
  assert.equal(n.nd, 1);
  assert.equal(n["25-34"], 0);
  assert.equal(c.j.eta.registrati, 3);
  assert.equal(c.j.eta.sconosciuta, 2);
  assert.equal(c.j.eta.minorenni, 1);
  assert.ok(!JSON.stringify(c.j.eta).includes("mario"));
});
