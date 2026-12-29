// Tutte le parole sul server vero (29/12/2026). Uso: node strumenti/verifica_server/parole_vivo.mjs [https://cindrime.eu]
// Per ogni lingua prende 40 parole a caso da data/parole e controlla che il server risponda come il file.
import { readFile } from "node:fs/promises";
import { gunzipSync } from "node:zlib";
const B = process.argv[2] || "https://cindrime.eu", radice = new URL("../../data/parole/", import.meta.url);
let guasti = 0;
const ok = (c, m) => { if (!c) guasti++; console.log((c ? "ok  " : "ERRORE  ") + m); };
const chiedi = async (l, p) => (await fetch(`${B}/api/parola/${l}/${encodeURIComponent(p)}`)).json();
for (const l of ["it", "en", "es", "pt", "fr", "de"]) {
  const testa = JSON.parse(await readFile(new URL(l + "/testa.json", radice))), rotte = [], ms = [];
  for (let i = 0; i < 40; i++) {
    const righe = gunzipSync(await readFile(new URL(`${l}/p${Math.floor(Math.random() * testa.parti)}.txt.gz`, radice))).toString().trim().split("\n");
    const [k, somiglia = "", voce = ""] = righe[Math.floor(Math.random() * righe.length)].split("\t");
    const t = performance.now(), r = await chiedi(l, voce || k); ms.push(performance.now() - t);
    if (!r.nota || r.somiglia !== somiglia || r.voce !== (voce || k)) rotte.push(`${voce || k}: ${JSON.stringify(r)}`);
  }
  ms.sort((a, b) => a - b);
  ok(!rotte.length, `${l}: ${testa.parole} parole e ${testa.composte} composte sul server, 40 provate, risposta ${Math.round(ms[20])} ms (la più lenta ${Math.round(ms[39])}) ${rotte.slice(0, 5).join(" | ")}`);
  ok(!(await chiedi(l, "xqzwkjhq")).nota, l + ": una parola inventata resta sconosciuta");
}
console.log(guasti ? guasti + " ERRORI" : "TUTTO OK");
process.exit(guasti ? 1 : 0);
