// Il backup notturno deve includere i giocatori (8/12/2026: «0 chiavi giocatori» perché l'Archivio non aveva il token).
import { test } from "node:test";
import assert from "node:assert/strict";
import { crea, storage } from "./ambiente.mjs";
import { Archivio } from "../worker.js";

function archivio(voltiUtenti) {
  const sorgente = (voci, richiedeToken) => ({ idFromName: () => 1, get: () => ({ fetch: async (r) => {
    if (richiedeToken && r.headers.get("x-admin") !== "tok-giusto") return Response.json({ errore: "no" }, { status: 403 });
    return Response.json({ voci, finito: true, dopo: voci.at(-1)?.[0] });
  } }) });
  const env = { AFFINITY_TOKEN: "tok-giusto", UTENTI: sorgente([["u:1", { id: "1" }]], true), RACCOLTA: sorgente([["q:1", {}], ["q:2", {}]], false) };
  return new Archivio({ storage: storage() }, env);
}
const backup = async (arch) => (await arch.fetch(new Request("https://x/backup", { method: "POST", body: "{}" }))).json();

test("backup: salva anche i giocatori anche se nel modulo c'era il token di un altro ambiente", async () => {
  await crea({ AFFINITY_TOKEN: "altro-ambiente" }).chiama("/api/diario"); // lascia nel modulo un token diverso
  const j = await backup(archivio());
  assert.equal(j.backup.chiavi.utenti, 1, JSON.stringify(j));
  assert.equal(j.backup.chiavi.raccolta, 2);
  assert.equal(j.ok, true);
});

test("backup: se i giocatori risultano 0 lo dice, non finge che vada tutto bene", async () => {
  const arch = archivio();
  arch.env.UTENTI = { idFromName: () => 1, get: () => ({ fetch: async () => Response.json({ errore: "no" }, { status: 403 }) }) };
  const j = await backup(arch);
  assert.equal(j.ok, false);
  assert.match(j.errore, /nessun giocatore/);
});
