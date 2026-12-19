import test from "node:test";
import assert from "node:assert/strict";
import { correggiIndiziUnaVolta, CORREZIONI_INDIZI } from "../worker.js";

const memoria = () => { const m = new Map(); return { m, get: async (k) => m.get(k), put: async (k, v) => { m.set(k, v); } }; };

test("SCIMMIA: gli indizi fuorvianti si correggono una volta sola sul server", async () => {
  const st = memoria();
  st.m.set("q:000000167", { id: "aehtra-167", parola: "scimmia", forme: ["scimmia", "scimmie"], stato: "ok",
    indizi: ["Ogni sera mi prendo con la cena.", "Sono piccolissima e curiosa.", "Vivo negli alberi.", "Giro la coda quando ho fame.", "x"],
    lingue: { it: { accettate: ["scimmia", "scimmie"], indizi: [] }, es: { indizi: ["Cada noche me entrego a la cena."] } }, lingueAggiunte: { es: {} } });
  st.m.set("qVersione", 7);
  assert.equal(await correggiIndiziUnaVolta(st), 1);
  const v = st.m.get("q:000000167");
  assert.deepEqual(v.indizi, CORREZIONI_INDIZI[0].indizi);
  assert.deepEqual(Object.keys(v.lingue), ["it"]);
  assert.equal(v.stato, "ok");
  assert.equal(v.storia.length, 5);
  assert.equal(st.m.get("qVersione"), 8);
  // seconda volta: niente
  assert.equal(await correggiIndiziUnaVolta(st), 0);
  // un enigma già rifatto dall'admin (testo diverso) non si tocca
  const st2 = memoria();
  st2.m.set("q:000000167", { id: "aehtra-167", indizi: ["Altro indizio"], stato: "ok" });
  assert.equal(await correggiIndiziUnaVolta(st2), 0);
  assert.deepEqual(st2.m.get("q:000000167").indizi, ["Altro indizio"]);
});
