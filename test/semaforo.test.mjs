// Prove del semaforo degli enigmi e della revisione rapida nell'admin (dicembre 2026).
import { test } from "node:test";
import assert from "node:assert/strict";
import { crea } from "./ambiente.mjs";
import { miraFinta } from "./mira-finta.mjs";
import { valuta } from "../eco/semaforo.js";

const BUONI = [
  "È un ambiente naturale che si può attraversare a piedi.",
  "Ci vivono piante e animali capaci di resistere a condizioni difficili.",
  "Piove raramente e la vegetazione è molto scarsa.",
  "Il vento vi accumula la sabbia formando dune.",
  "È una vasta regione molto arida, dove l'acqua scarseggia tutto l'anno.",
];

test("semaforo: verde se passa tutto, rosso con la parola, giallo con i dubbi", () => {
  assert.equal(valuta({ parola: "deserto", indizi: BUONI }).colore, "verde");
  const parola = valuta({ parola: "deserto", indizi: [...BUONI.slice(0, 4), "Un deserto famoso è il Sahara."] });
  assert.equal(parola.colore, "rosso");
  assert.match(parola.motivi[0], /indizio 5: contiene la parola nascosta/);
  assert.equal(valuta({ parola: "deserto", indizi: [...BUONI.slice(0, 3), "Ci sono 3 tipi di dune.", BUONI[4]] }).colore, "verde", "numeri e date ammessi");
  assert.equal(valuta({ parola: "deserto", indizi: ["Il 14/7/1969 ci passarono in due.", "Nel XX secolo lo attraversarono in mille.", ...BUONI.slice(2)] }).colore, "verde");
  assert.equal(valuta({ lingua: "en", parola: "desert", indizi: ["It was crossed on 14 July 1969.", ...["Plants there resist.", "It rarely rains there.", "The wind piles up sand.", "It is a vast dry region."]] }).colore, "verde");
  const mai = valuta({ parola: "deserto", indizi: BUONI, solutore: { it: null }, fattiDubbi: { it: { 2: "piove spesso" } }, fattiLetti: false });
  assert.equal(mai.colore, "giallo");
  assert.match(mai.motivi[0], /solutore non l'ha mai indovinato.*italiano/);
  assert.match(mai.motivi[1], /indizio 3: fatto da controllare: piove spesso/);
  assert.match(mai.motivi[2], /controllo dei fatti non è riuscito/);
  assert.equal(mai.perIndizio.it[2].length, 1);
  assert.equal(valuta({ parola: "deserto", indizi: BUONI, solutore: { it: 5 }, fattiLetti: true }).colore, "verde");
  assert.equal(valuta({ parola: "deserto", indizi: BUONI.slice(0, 4) }).colore, "rosso", "servono 5 indizi");
  const formula = valuta({ parola: "acqua", indizi: ["La sua formula è H2O.", ...BUONI.slice(1)] });
  assert.ok(formula.motivi.some((m) => /formula o simbolo chimico troppo presto/.test(m)));
  assert.ok(!valuta({ parola: "acqua", indizi: [...BUONI.slice(0, 3), "La sua formula è H2O.", BUONI[4]] }).motivi.some((m) => /formula/.test(m)), "nel quarto indizio la formula va bene");
  assert.ok(valuta({ parola: "acqua", indizi: [...BUONI.slice(0, 2), "La sua formula è H2O.", ...BUONI.slice(3)] }).motivi.some((m) => /formula/.test(m)), "nel terzo ancora no");
  assert.ok(valuta({ parola: "ruota", indizi: [...BUONI.slice(0, 3), "Si trova sotto ogni carrozza.", "Una volta fatta, gira."] }).colore === "verde");
  assert.ok(valuta({ parola: "palla", indizi: ["È costruita in cuoio e si calcia.", ...BUONI.slice(1)] }).motivi.some((m) => /genere/.test(m)), "participio accordato");
  const giallo = valuta({ parola: "deserto", indizi: [BUONI[0], "Lo attraversò Napoleone con le sue truppe stanche.", ...BUONI.slice(2)], voti: { su: 0, giu: 2 } });
  assert.equal(giallo.colore, "giallo");
  assert.ok(giallo.motivi.some((m) => /nome proprio troppo presto/.test(m)));
  assert.ok(giallo.motivi.some((m) => /non piace/.test(m)));
  assert.ok(valuta({ parola: "deserto", indizi: BUONI, origine: "giocatore" }).colore === "giallo", "le proposte dei giocatori le legge sempre l'admin");
});

test("semaforo: con le 6 lingue controlla anche le traduzioni; una lingua che manca non è un errore", () => {
  const lingue = {
    it: { accettate: ["deserto"], indizi: BUONI },
    en: { accettate: ["desert"], indizi: ["It is a natural place.", "Plants there resist.", "It rarely rains there.", "The wind piles up sand.", "It is a vast dry region."] },
    es: { accettate: ["desierto"], indizi: ["Es un lugar natural.", "Allí resisten plantas.", "Llueve muy poco.", "El viento acumula arena.", "Es una región muy árida."] },
    pt: { accettate: ["deserto"], indizi: ["É um lugar natural.", "Ali vivem plantas.", "Chove raramente.", "O vento acumula areia.", "É uma região muito árida."] },
    fr: { accettate: ["désert"], indizi: ["C'est un milieu naturel.", "Des plantes y vivent.", "Il y pleut rarement.", "Le vent y accumule le sable.", "C'est une région très aride."] },
    de: { accettate: ["Wüste"], indizi: ["Es ist ein natürlicher Ort.", "Dort leben Pflanzen.", "Es regnet selten.", "Der Wind häuft Sand an.", "Es ist eine sehr trockene Region."] },
  };
  assert.equal(valuta({ parola: "deserto", indizi: BUONI, lingue }).colore, "verde");
  const tradotta = structuredClone(lingue);
  tradotta.en.indizi[4] = "Like the Sahara desert, it is very dry.";
  const r = valuta({ parola: "deserto", indizi: BUONI, lingue: tradotta });
  assert.equal(r.colore, "rosso");
  assert.ok(r.motivi.some((m) => /^EN indizio 5/.test(m)));
  const senzaDe = structuredClone(lingue); delete senzaDe.de;
  const parziale = valuta({ parola: "deserto", indizi: BUONI, lingue: senzaDe });
  assert.equal(parziale.colore, "verde");
  assert.deepEqual(parziale.lingue, ["it", "en", "es", "pt", "fr"]);
  assert.deepEqual(parziale.mancano, ["de"]);
  // senza italiano la scheda è nella lingua di base
  const { en, es } = lingue, inglese = valuta({ lingua: "en", parola: "desert", indizi: en.indizi, lingue: { en, es } });
  assert.deepEqual([inglese.colore, inglese.lingue, inglese.mancano], ["verde", ["en", "es"], ["it", "pt", "fr", "de"]]);
  assert.equal(valuta({ lingua: "en", parola: "desert", indizi: tradotta.en.indizi }).colore, "rosso");
  assert.equal(valuta({ parola: "deserto", indizi: [] }).colore, "rosso");
});

async function prepara(extra) {
  const a = crea(extra);
  const admin = await a.giocatore("admin1", { admin: true });
  const st = a.R.ctx.storage;
  const metti = async (n, v) => st.put("q:" + String(n).padStart(9, "0"), { id: "aehtra-" + n, stato: "nuovo", difficolta: "normal", creato: new Date(Date.UTC(2026, 11, 1, 0, n)).toISOString(), ...v });
  await metti(1, { parola: "deserto", indizi: BUONI });
  await metti(2, { parola: "deserto", indizi: [...BUONI.slice(0, 4), "Un deserto famoso è il Sahara."] });
  await metti(3, { parola: "deserto", indizi: [BUONI[0], "Lo attraversò Napoleone con le sue truppe stanche.", ...BUONI.slice(2)] });
  await st.put("qN", 3);
  return { a, admin, st };
}

test("admin: elenco ordinato per qualità con il semaforo, e approvazione in blocco dei soli verdi", async () => {
  const { a, admin, st } = await prepara();
  const r = await a.chiama("/api/gestione/enigmi?filtro=nuovi", { token: admin.token });
  assert.equal(r.status, 200);
  assert.deepEqual(r.j.enigmi.map((x) => x.semaforo.colore), ["verde", "giallo", "rosso"]);
  assert.equal(r.j.conta.verdi, 1);
  const recenti = await a.chiama("/api/gestione/enigmi?filtro=nuovi&ordine=recenti", { token: admin.token });
  assert.deepEqual(recenti.j.enigmi.map((x) => x.id), ["aehtra-3", "aehtra-2", "aehtra-1"]);
  const v = await a.chiama("/api/gestione/enigmi-approva-verdi", { token: admin.token, corpo: { ids: ["aehtra-1", "aehtra-2"] } });
  assert.equal(v.status, 200, JSON.stringify(v.j));
  assert.deepEqual(v.j.approvati, ["aehtra-1"]);
  assert.deepEqual(v.j.saltati, ["aehtra-2"], "il rosso non si approva anche se chiesto");
  assert.equal((await st.get("q:000000001")).stato, "ok");
  assert.equal((await st.get("q:000000002")).stato, "nuovo");
  const g = await a.giocatore("anna");
  assert.equal((await a.chiama("/api/gestione/enigmi-approva-verdi", { token: g.token, corpo: {} })).status, 403);
});

test("admin: correzione di un indizio con un tocco (versioni pronte scritte da Mira e filtrate dal semaforo)", async (t) => {
  const m = miraFinta(() => JSON.stringify({ alternative: [
    "Le sue dune cambiano forma con il vento.", "È un deserto enorme.", "Ci sono 3 oasi.", "Qui 沙 si vede.", "Di giorno scotta e di notte gela."] }));
  t.after(m.ripristina);
  const chiamate = m.chiamate;
  const { a, admin, st } = await prepara(m.env);
  const r = await a.chiama("/api/gestione/indizio-alternative", { token: admin.token, corpo: { id: "aehtra-2", indice: 4 } });
  assert.equal(r.status, 200, JSON.stringify(r.j));
  assert.deepEqual(r.j.alternative, ["Le sue dune cambiano forma con il vento.", "Ci sono 3 oasi.", "Di giorno scotta e di notte gela."], "via quelle con la parola o caratteri estranei");
  assert.equal(chiamate.length, 1);
  const s = await a.chiama("/api/gestione/indizio-sostituisci", { token: admin.token, corpo: { id: "aehtra-2", indice: 4, testo: r.j.alternative[0] } });
  assert.equal(s.status, 200, JSON.stringify(s.j));
  assert.equal(s.j.enigma.semaforo.colore, "verde");
  const v = await st.get("q:000000002");
  assert.equal(v.indizi[4], "Le sue dune cambiano forma con il vento.");
  assert.equal(v.correzioni[0].prima, "Un deserto famoso è il Sahara.");
  assert.equal(v.correzioni[0].chi, "admin1");
  m.spegni();
  const senza = await prepara(m.env);
  const n = await senza.a.chiama("/api/gestione/indizio-alternative", { token: senza.admin.token, corpo: { id: "aehtra-2", indice: 4 } });
  assert.equal(n.status, 503);
});
