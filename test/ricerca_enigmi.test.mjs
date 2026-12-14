// «Crea con ricerca» (14/12/2026): Mira sceglie i passi della navigazione fatta dal telefono
// e scrive l'enigma solo con fatti delle fonti; l'enigma entra in «Da approvare» con le fonti.
import { test, afterEach } from "node:test";
import assert from "node:assert/strict";
import { crea } from "./ambiente.mjs";
import { leggiScheda, frasiCopiate, contieneParola, enigmaDaRicerca } from "../eco/ricerca-enigmi.js";

const originale = globalThis.fetch;
afterEach(() => { globalThis.fetch = originale; });

const pagine = [
  { titolo: "Faro — enciclopedia", url: "https://enciclopedia.esempio.org/faro", testo: "Il faro è una torre costruita sulla costa con una luce potente in cima che guida le navi di notte. La lente di Fresnel concentra la luce in un fascio. Ogni faro ha una sequenza di lampi diversa che i marinai riconoscono sulle carte nautiche." },
  { titolo: "Fari d'Italia", url: "https://www.marina.esempio.it/fari", testo: "I guardiani del faro vivevano un tempo nella torre per tenere accesa la lanterna. Oggi quasi tutti i fari sono automatici e controllati a distanza. Le torri sono spesso dipinte a strisce per essere viste anche di giorno." },
];
const scheda = {
  fatti: [{ testo: "Ha una luce in cima che guida le navi", fonte: 1 }, { testo: "Un tempo ci viveva un guardiano", fonte: 2 }],
  indizi: ["Spesso è dipinto a strisce per farsi notare anche di giorno.", "Un tempo qualcuno ci abitava per tenere accesa la lanterna.",
    "Ogni esemplare lampeggia con un ritmo tutto suo, segnato sulle carte nautiche.", "Una lente speciale concentra la sua luce in un fascio.",
    "Torre sulla costa che di notte guida le navi con la sua luce."],
  fonti_indizi: [2, 2, 1, 1, 1], accettate: ["faro", "fari"], difficolta: "normal",
};
const lingua = (p) => JSON.stringify({ parola: p, accettate: [p], indizi: ["Uno due tre.", "Quattro cinque.", "Sei sette.", "Otto nove.", "Dieci undici."] });

function mira(risposte) {
  const chieste = [];
  globalThis.fetch = async (url, opz = {}) => {
    const u = String(url);
    if (!u.includes("/v1/surrexi2/completions")) throw new Error("rete non prevista " + u);
    const corpo = JSON.parse(opz.body);
    const testo = corpo.messages.at(-1).content;
    chieste.push(testo);
    return Response.json({ choices: [{ message: { content: risposte(testo) } }] });
  };
  return chieste;
}
const ambiente = () => crea({ AEHTRA_CHATPOD: { attuale: async () => ({ id: "podprova", token: "tok-mira" }) } });

test("passo: Mira sceglie, il server accetta solo id del diario; all'ultimo giro niente ricerche nuove", async () => {
  const a = ambiente(), admin = await a.giocatore("capo", { admin: true });
  const diario = [{ tipo: "ricerca", query: "faro", risultati: [{ id: "R1", titolo: "Faro", url: "https://enciclopedia.esempio.org/faro", estratto: "torre" }] }];
  let risposta = '{"azione":"apri","id":["R1","R7"]}';
  const chieste = mira(() => risposta);
  let r = await a.chiama("/api/gestione/ricerca-enigma-passo", { token: admin.token, corpo: { parola: "faro", diario, giriRimasti: 3 } });
  assert.equal(r.status, 200, JSON.stringify(r.j));
  assert.deepEqual(r.j, { azione: "apri", id: ["R1"] });
  assert.match(chieste[0], /navigatore web di Mira/); assert.match(chieste[0], /«faro»/); assert.match(chieste[0], /R1\. Faro/);
  risposta = '{"azione":"cerca","query":"faro storia"}';
  r = await a.chiama("/api/gestione/ricerca-enigma-passo", { token: admin.token, corpo: { parola: "faro", diario, giriRimasti: 0 } });
  assert.deepEqual(r.j, { azione: "basta" });
  const g = await a.giocatore("normale");
  assert.equal((await a.chiama("/api/gestione/ricerca-enigma-passo", { token: g.token, corpo: { parola: "faro", diario, giriRimasti: 1 } })).status, 403);
});

test("crea: scheda dalle fonti, 5 lingue, in «Da approvare» con fonti e fatti", async () => {
  const a = ambiente(), admin = await a.giocatore("capo", { admin: true });
  const parole = { inglese: "lighthouse", spagnolo: "faro", portoghese: "farol", francese: "phare", tedesco: "Leuchtturm" };
  const chieste = mira((t) => {
    if (t.includes("SCHEDA MADRE")) return JSON.stringify(scheda);
    const l = Object.keys(parole).find((k) => t.includes("la rendi in " + k));
    return lingua(parole[l]);
  });
  const r = await a.chiama("/api/gestione/ricerca-enigma-crea", { token: admin.token, corpo: { parola: "Faro", categoria: "Luoghi", pagine } });
  assert.equal(r.status, 200, JSON.stringify(r.j));
  assert.equal(r.j.salvato, true);
  assert.match(chieste[0], /\[1\] Faro — enciclopedia/); assert.match(chieste[0], /guida le navi/);
  const e = r.j.enigma;
  assert.equal(e.origine, "mira-ricerca"); assert.equal(e.portata, "internazionale");
  assert.deepEqual(Object.keys(e.lingue).sort(), ["de", "en", "es", "fr", "it", "pt"]);
  assert.equal(e.lingue.de.accettate[0], "Leuchtturm");
  assert.deepEqual(e.fonti.map((f) => f.n), [1, 2]);
  assert.match(e.motivo, /1→\[2\] marina\.esempio\.it\/fari/);
  const elenco = (await a.chiama("/api/gestione/enigmi?filtro=nuovi", { token: admin.token })).j.enigmi;
  assert.ok(elenco.some((x) => x.parola === "faro" && x.origine === "mira-ricerca"));
  // la stessa parola con «Importa» o v2 non blocca, ma due «con ricerca» uguali sì
  const di_nuovo = await a.chiama("/api/gestione/ricerca-enigma-crea", { token: admin.token, corpo: { parola: "faro", pagine } });
  assert.equal(di_nuovo.j.salvato, false); assert.match(di_nuovo.j.scartato.motivo, /doppione/);
});

test("crea: indizi copiati o con la parola vengono rifatti; senza fonti niente enigma", async () => {
  const a = ambiente(), admin = await a.giocatore("capo", { admin: true });
  let volte = 0;
  const chieste = mira((t) => {
    if (!t.includes("SCHEDA MADRE")) return lingua("x");
    volte++;
    return JSON.stringify(volte === 1 ? { ...scheda, indizi: ["Il faro è una torre costruita sulla costa con una luce potente.", ...scheda.indizi.slice(1)] } : scheda);
  });
  const r = await a.chiama("/api/gestione/ricerca-enigma-crea", { token: admin.token, corpo: { parola: "faro", pagine } });
  assert.equal(r.status, 200, JSON.stringify(r.j)); assert.equal(volte, 2);
  assert.match(chieste[1], /problemi, correggili: .*indizio 1 contiene la parola nascosta.*indizio 1 copia una frase/);
  assert.equal((await a.chiama("/api/gestione/ricerca-enigma-crea", { token: admin.token, corpo: { parola: "faro", pagine: [] } })).status, 400);
});

test("controlli: frasi copiate, parola nascosta, lingue mancanti", () => {
  assert.equal(frasiCopiate("Questa torre guida le navi di notte con la sua luce.", [pagine[0].testo]), false);
  assert.equal(frasiCopiate("Ha una luce potente in cima che guida le navi.", [pagine[0].testo]), true);
  assert.equal(contieneParola("Le api fanno il miele", "ape"), false);
  assert.equal(contieneParola("Un ape sul fiore", "ape"), true);
  assert.equal(contieneParola("Lo specchietto della bici", "specchio"), true);
  assert.match(leggiScheda(JSON.stringify({ ...scheda, fonti_indizi: [1, 2, 9, 1, 1] }), "faro", pagine).problemi[0], /indizio 3 non dice da quale fonte/);
  const e = enigmaDaRicerca("faro", "", leggiScheda(JSON.stringify(scheda), "faro", pagine).scheda, { en: { accettate: ["lighthouse"], indizi: [] } }, pagine);
  assert.equal(e.portata, "da completare"); assert.match(e.motivo, /Lingue mancanti: es, pt, fr, de/);
});
