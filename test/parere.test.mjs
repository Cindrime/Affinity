// «Invia un parere» (dicembre 2026): anche da ospite, con foto facoltativa, letto dal pannello admin.
import { test } from "node:test";
import assert from "node:assert/strict";
import { crea } from "./ambiente.mjs";

test("parere: ospite e giocatore, foto a parte, nome dell'iPhone e numerino admin", async () => {
  const a = crea();
  const io = await a.giocatore("luna");
  const vuoto = await a.chiama("/api/acc/parere", { corpo: { testo: "" } });
  assert.equal(vuoto.status, 400);
  const r1 = await a.chiama("/api/acc/parere", { token: io.token, corpo: { stelle: 5, testo: "Bellissimo", lingua: "it", modello: "iPhone16,1", ios: "19.1", versione: "1.26.2+658", dove: "Menu" } });
  assert.equal(r1.status, 200);
  const r2 = await a.chiama("/api/acc/parere", { corpo: { stelle: 2, testo: "Lento", lingua: "en", modello: "iPhone14,5", foto: "aGVsbG8=", dispositivo: "x" }, intestazioni: { "cf-connecting-ip": "1.2.3.4" } });
  assert.equal(r2.status, 200);
  const adm = await a.chiama("/api/acc/admin-pareri", { corpo: {}, intestazioni: { "x-admin": "segreto-di-prova" } });
  assert.equal(adm.status, 200);
  assert.equal(adm.j.pareri.length, 2);
  assert.equal(adm.j.nuovi, 2);
  assert.equal(adm.j.media, 3.5);
  const ospite = adm.j.pareri.find((x) => x.nick === null);
  assert.equal(ospite.telefono, "iPhone 13");
  assert.equal(ospite.foto, true);
  assert.equal(adm.j.pareri.find((x) => x.nick === "luna").telefono, "iPhone 15 Pro");
  const f = await a.chiama("/api/acc/admin-pareri", { corpo: { foto: ospite.id }, intestazioni: { "x-admin": "segreto-di-prova" } });
  assert.equal(f.j.foto, "aGVsbG8=");
  const letto = await a.chiama("/api/acc/admin-pareri", { corpo: { tuttiLetti: true }, intestazioni: { "x-admin": "segreto-di-prova" } });
  assert.equal(letto.j.nuovi, 0);
  // senza la chiave admin non si legge niente
  const no = await a.chiama("/api/acc/admin-pareri", { corpo: {} });
  assert.equal(no.status, 403);
  // al massimo 5 al giorno a testa
  for (let i = 0; i < 4; i++) await a.chiama("/api/acc/parere", { token: io.token, corpo: { stelle: 4 } });
  const troppi = await a.chiama("/api/acc/parere", { token: io.token, corpo: { stelle: 4 } });
  assert.equal(troppi.status, 429);
});
