// Parole composte e particelle sul server vero (29/12/2026). Uso: node strumenti/verifica_server/particelle_vivo.mjs [https://cindrime.eu]
// 1. Tutti gli enigmi approvati dal vivo, in ogni lingua e scrittura, con la regola del server (rispostaEsatta).
// 2. Una serata Party di prova (sempre in italiano): «l'albero» deve dare la stessa risposta di «albero». Nessun dato dei giocatori.
import { enigmi, formeIn, inLingua, rispostaEsatta } from "../../eco/percorsi.js";
const B = process.argv[2] || "https://cindrime.eu", WS = B.replace(/^http/, "ws");
const pausa = (ms) => new Promise((r) => setTimeout(r, ms));
let guasti = 0;
const ok = (c, m) => { if (!c) guasti++; console.log((c ? "ok  " : "ERRORE  ") + m); };
const davanti = {
  it: ["il ", "la ", "gli ", "un ", "una ", "l'", "l’"], en: ["to ", "the ", "a ", "an "], es: ["el ", "la ", "los ", "una ", "se "],
  pt: ["o ", "a ", "os ", "uma ", "se "], fr: ["le ", "la ", "les ", "une ", "se ", "l'", "s’"], de: ["der ", "die ", "das ", "ein ", "zu ", "sich "],
};
const vivi = await (await fetch(B + "/api/enigmi?approvati=1")).json();
const lista = vivi.enigmi || vivi.lista || vivi;
ok(lista.length > 0, lista.length + " enigmi approvati letti dal server, più " + enigmi.size + " del catalogo");
for (const l of Object.keys(davanti)) {
  const forme = [...enigmi.values()].filter((e) => l === "it" || inLingua(e, l) !== e).map((e) => formeIn(e, l));
  for (const e of lista) {
    const v = e.lingue?.[l], f = [...new Set([...(l === "it" && e.parola ? [e.parola, ...(e.forme || [])] : []), v?.parola, ...(v?.accettate || []), ...(v?.forme || [])].filter((x) => typeof x === "string" && x))];
    if (f.length) forme.push(f);
  }
  let casi = 0; const rotti = [];
  for (const f of forme) for (const p of f)
    for (const t of new Set([p, p.toUpperCase(), ...davanti[l].map((d) => d + p), p.replace(/ /g, ""), p.replace(/ /g, "-"), p.replace(/-/g, " "), p.replace(/'/g, "’")])) {
      casi++; if (!rispostaEsatta(f, t, l)) rotti.push(t + " (" + p + ")");
    }
  ok(!rotti.length, `${l}: ${forme.length} enigmi, ${casi} scritture, ${rotti.length} non riconosciute ${rotti.slice(0, 15).join(" | ")}`);
}

const coppie = {
  it: [["l'albero", "albero"], ["la casa", "casa"], ["un gatto", "gatto"], ["andare via", "andare"], ["libero-professionista", "libero professionista"], ["porta foglio", "portafoglio"], ["il sole", "sole"], ["lo zaino", "zaino"], ["gli amici", "amici"], ["buttare giù", "buttare"], ["prendere-sonno", "prendere sonno"]],
};
for (const [l, prove] of Object.entries(coppie)) {
  const c = await (await fetch(B + "/api/party/crea", { method: "POST", body: "{}" })).json();
  if (!c.codice) { ok(false, l + ": serata non creata"); continue; }
  const apri = () => new Promise((r, no) => {
    const ws = new WebSocket(`${WS}/api/party/${c.codice}/ws`), o = { ws, esiti: [], stati: [] };
    ws.onmessage = (e) => { const m = JSON.parse(e.data); if (m.t === "esito") o.esiti.push(m); if (m.t === "stato") o.stati.push(m.stato); };
    ws.onopen = () => r(o); ws.onerror = () => no(Error("WebSocket"));
  });
  const g = [];
  for (const n of ["Prova A", "Prova B", "Prova C"]) { const o = await apri(); o.ws.send(JSON.stringify({ azione: { t: "entra", nome: n } })); await pausa(600); o.io = o.esiti.at(-1); g.push(o); }
  const manda = async (o, az) => { const n = o.esiti.length; o.ws.send(JSON.stringify({ ruolo: "tel", id: o.io.id, chiave: o.io.chiave, azione: az })); for (let i = 0; i < 40 && o.esiti.length === n; i++) await pausa(200); return o.esiti[n]; };
  await manda(g[0], { t: "serata", id: "veloce" }); await manda(g[0], { t: "avvia" }); await pausa(10500);
  ok(g[1].stati.at(-1)?.fase === "gioco", `${l}: round partito`);
  for (const [scritta, sola] of prove) {
    // due telefoni diversi: la stessa parola due volte non vale
    const a = await manda(g[1], { t: "risposta", testo: scritta }), b = await manda(g[2], { t: "risposta", testo: sola });
    ok(a && b && a.pct === b.pct && !!a.sconosciuta === !!b.sconosciuta, `${l}: «${scritta}» ${a?.pct ?? a?.errore} = «${sola}» ${b?.pct ?? b?.errore}`);
  }
  for (const o of g) o.ws.close();
}
console.log(guasti ? guasti + " ERRORI" : "TUTTO OK");
process.exit(guasti ? 1 : 0);
