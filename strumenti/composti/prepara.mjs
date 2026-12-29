// Elenco dei composti riconosciuti dal gioco (29/12/2026, Andrei: «permettere gli spazi, in futuro molte più parole composte»).
//   node strumenti/composti/prepara.mjs
// Scrive data/composti/<lingua>.json = { formato, versione, lingua, voci: ["libero professionista", …] }.
// Le voci hanno la grafia vera (minuscole, NFC, uno spazio, accenti, trattini e apostrofi). App e server portano a queste
// voci tutto ciò che scrive il giocatore: attaccato, con trattino, senza accenti, con un refuso.
// Per aggiungerne: comuni.json, oppure aggiunte/*.json ({ "it": ["…"], "en": […] }). Non serve una build: l'app scarica l'elenco.
// Fonti: concetti_15000.json (Wikidata CC0 e schede nostre), catalogo del gioco, comuni.json, aggiunte/.
import { createHash } from "node:crypto";
import { existsSync, readFileSync, readdirSync, writeFileSync, mkdirSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { piana, pulisciComposto } from "../../eco/composti.js";

const radice = fileURLToPath(new URL("../../", import.meta.url));
const leggi = (f) => JSON.parse(readFileSync(radice + f, "utf8"));
const LINGUE = ["it", "en", "es", "pt", "fr", "de"];
const trovate = Object.fromEntries(LINGUE.map((l) => [l, new Map()]));
const vocabolari = Object.fromEntries(LINGUE.map((l) => [l, new Set(readFileSync(radice +
  (l === "it" ? "apps/gioco/assets/dati/vocabolario.txt" : `data/motore/${l}/vocabolario.txt`), "utf8").split("\n").map(piana))]));

function metti(l, testo) {
  if (!trovate[l] || typeof testo !== "string") return;
  const v = pulisciComposto(testo);
  if (!/[ '-]/.test(v) || v.length < 4 || v.length > 40) return;
  // solo le lettere della tastiera di quella lingua (le altre non si possono scrivere)
  if (!/^[\p{L}][\p{L}' -]*[\p{L}]$/u.test(v)) return;
  // sigle del nazismo raccolte da Wikidata
  if (l === "de" && /^(ss|sa|hj|nsdap|ns)[ -]/.test(v)) return;
  const k = piana(v);
  // attaccata è già una parola del gioco («week-end»): il gioco la riconosce da solo
  if (k.length < 4 || vocabolari[l].has(k)) return;
  if (!trovate[l].has(k)) trovate[l].set(k, v);
}

const comuni = leggi("strumenti/composti/comuni.json");
for (const l of LINGUE) for (const v of comuni[l]) metti(l, v);
const cat = leggi("apps/gioco/assets/dati/enigmi.json");
for (const e of [...cat.enigmi, ...cat.classicaExtra]) for (const f of [e.parola, ...(e.forme || [])]) metti("it", f);
for (const e of Object.values(leggi("apps/gioco/assets/dati/enigmi_lingue.json")))
  for (const [l, v] of Object.entries(e.lingue || {})) for (const f of v.accettate || []) metti(l, f);
for (const p of leggi("strumenti/enigmi_nuovi/concetti_15000.json").parole) for (const l of LINGUE) metti(l, p.parole[l]);
const cartella = radice + "strumenti/composti/aggiunte/";
if (existsSync(cartella)) for (const f of readdirSync(cartella).filter((x) => x.endsWith(".json")).sort()) {
  const j = JSON.parse(readFileSync(cartella + f, "utf8"));
  for (const l of LINGUE) for (const v of j[l] || []) metti(l, v);
}

mkdirSync(radice + "data/composti", { recursive: true });
const ordinate = Object.fromEntries(LINGUE.map((l) => [l, [...trovate[l].values()].sort()]));
const versione = createHash("sha256").update(JSON.stringify(ordinate)).digest("hex").slice(0, 12);
for (const l of LINGUE) {
  writeFileSync(radice + `data/composti/${l}.json`, JSON.stringify({ formato: 1, versione, lingua: l, voci: ordinate[l] }));
  console.log(l, ordinate[l].length);
}
