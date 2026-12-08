// Supporto (dicembre 2026): l'admin elimina l'account di un giocatore che lo chiede per email,
// oppure gli rimanda il codice per una nuova password. Gli account admin non si toccano.
import { test } from "node:test";
import assert from "node:assert/strict";
import { crea } from "./ambiente.mjs";

const pausa = () => new Promise((r) => setTimeout(r, 20));

test("elimina account dal pannello: conferma col nome utente, tutto cancellato, registro, admin intoccabili", async () => {
  const a = crea();
  const ad = await a.giocatore("capo", { admin: true });
  const altro = await a.giocatore("vice", { admin: true });
  const g = await a.giocatore("mario");
  const amica = await a.giocatore("lucia");
  const st = a.U.ctx.storage;
  await a.chiama("/api/acc/amico-aggiungi", { token: amica.token, corpo: { codice: "mario" } });
  await st.put("pt:telefono-di-mario", { id: g.id, lingua: "it" });
  await st.put("gc:" + g.id, 7);
  await st.put("pw:2026-49:" + g.id, { p: 10 });
  await st.put("own:" + g.id + ":cornice", { si: true });

  // solo gli admin
  assert.equal((await a.chiama("/api/gestione/elimina-account", { token: amica.token, corpo: { nick: "mario", conferma: "mario" } })).status, 403);
  // conferma sbagliata: non si cancella niente
  const no = await a.chiama("/api/gestione/elimina-account", { token: ad.token, corpo: { nick: "mario", conferma: "mari" } });
  assert.equal(no.status, 400);
  assert.ok(await st.get("u:" + g.id));
  // un altro admin non si elimina da qui
  const noAdmin = await a.chiama("/api/gestione/elimina-account", { token: ad.token, corpo: { nick: "vice", conferma: "vice" } });
  assert.equal(noAdmin.status, 403);
  assert.ok(await st.get("u:" + altro.id));

  const ok = await a.chiama("/api/gestione/elimina-account", { token: ad.token, corpo: { nick: "@mario", conferma: "@Mario" } });
  assert.equal(ok.status, 200);
  assert.equal(ok.j.ok, true);
  for (const k of ["u:", "d:", "percorso:", "gc:", "pw:2026-49:", "own:"]) {
    const resti = [...(await st.list({ prefix: k })).keys()].filter((x) => x.includes(g.id));
    assert.deepEqual(resti, [], "resta " + k);
  }
  assert.equal(await st.get("n:mario"), undefined);
  assert.equal(await st.get("e:mario@prova.it"), undefined);
  assert.equal(await st.get("pt:telefono-di-mario"), undefined);
  assert.ok(!((await st.get("am:" + amica.id)) || []).includes(g.id));
  // la sessione di mario non vale più; il nickname torna libero
  assert.equal((await a.chiama("/api/acc/io", { token: g.token })).status, 401);
  assert.equal((await a.chiama("/api/acc/nick?n=mario")).j.libero, true);
  // gli altri restano
  assert.ok(await st.get("u:" + amica.id));
  // registro azioni
  await pausa();
  const reg = await a.chiama("/api/gestione/registro", { token: ad.token });
  assert.ok(reg.j.azioni.some((x) => x.azione.startsWith("ACCOUNT ELIMINATO @mario") && x.chi === "capo"));
  // già eliminato
  assert.equal((await a.chiama("/api/gestione/elimina-account", { token: ad.token, corpo: { nick: "mario", conferma: "mario" } })).status, 404);
});

test("elimina account dall'app (giocatore): stessa cancellazione completa", async () => {
  const a = crea();
  const g = await a.giocatore("anna");
  const st = a.U.ctx.storage;
  await st.put("dinv:" + g.id, [{ da: "x" }]);
  const r = await a.chiama("/api/acc/elimina-account", { token: g.token, corpo: { conferma: "ELIMINA" } });
  assert.equal(r.status, 200);
  assert.equal(await st.get("u:" + g.id), undefined);
  assert.equal(await st.get("dinv:" + g.id), undefined);
  assert.equal(await st.get("n:anna"), undefined);
});

test("rimanda il codice per una nuova password: email al giocatore nella sua lingua, non agli admin", async () => {
  const inviate = [];
  const a = crea({ EMAIL: { send: async (m) => { inviate.push(m); } } });
  const ad = await a.giocatore("capo", { admin: true });
  const g = await a.giocatore("paolo");
  const r = await a.chiama("/api/gestione/codice-password", { token: ad.token, corpo: { nick: "paolo" } });
  assert.equal(r.status, 200);
  assert.equal(r.j.email, "paolo@prova.it");
  assert.equal(inviate.length, 1);
  assert.equal(inviate[0].to, "paolo@prova.it");
  const codice = /\b(\d{6})\b/.exec(inviate[0].text)[1];
  // con quel codice il giocatore sceglie la nuova password dall'app
  const re = await a.chiama("/api/acc/reimposta", { corpo: { email: "paolo@prova.it", codice, password: "nuova-password-1" } });
  assert.equal(re.status, 200);
  assert.equal(re.j.profilo.id, g.id);
  // admin: no
  assert.equal((await a.chiama("/api/gestione/codice-password", { token: ad.token, corpo: { nick: "capo" } })).status, 403);
  // account Apple/Google: niente password
  const st = a.U.ctx.storage, u = await st.get("u:" + g.id); u.provider = "apple"; await st.put("u:" + g.id, u);
  const ap = await a.chiama("/api/gestione/codice-password", { token: ad.token, corpo: { nick: "paolo" } });
  assert.equal(ap.status, 400);
  assert.match(ap.j.errore, /Apple/);
});
