// Prova dal vivo di Allusive Party su cindrime.eu (19/12/2026): crea una serata, TV e 3 telefoni via WebSocket,
// il capo avvia, si aspetta il passaggio automatico dal tempo, si risponde, poi via HTTP (ripiego delle TV vecchie).
// Uso: node strumenti/verifica_server/party_vivo.mjs [https://cindrime.eu]
const B = process.argv[2] || "https://cindrime.eu", WS = B.replace(/^http/, "ws");
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const ok = (c, m) => { if (!c) { console.log("ERRORE: " + m); process.exit(1); } console.log("ok  " + m); };
const pag = await fetch(B + "/party/"); ok(pag.ok && (await pag.text()).includes("party.js"), "pagina /party/ " + pag.status);
const qr = await fetch(B + "/party/12345"); ok(qr.ok && (await qr.text()).includes("Allusive Party"), "indirizzo del QR /party/12345 " + qr.status);
for (const f of ["/party/party.js", "/party/party.css", "/party/qrcode.js", "/party/manifest.webmanifest", "/gioco/assets/assets/grafica/arte/lanterne.webp", "/gioco/assets/assets/grafica/avatar/avatar_bardo.webp", "/gioco/assets/assets/caratteri/DMSans.ttf", "/gioco/assets/assets/grafica/marchio/a_allusive.png"]) {
  const r = await fetch(B + f); ok(r.ok, f + " " + r.status);
}
const cfg = await (await fetch(B + "/api/party/config")).json(); ok(cfg.attivo === true, "interruttore acceso");
const c = await (await fetch(B + "/api/party/crea", { method: "POST", body: "{}" })).json(); ok(/^\d{5}$/.test(c.codice), "serata creata " + c.codice);
function apri() {
  const ws = new WebSocket(`${WS}/api/party/${c.codice}/ws`), o = { ws, stati: [], esiti: [] };
  ws.onmessage = (e) => { const m = JSON.parse(e.data); if (m.t === "stato") o.stati.push(m.stato); if (m.t === "esito") o.esiti.push(m); };
  return new Promise((r, no) => { ws.onopen = () => r(o); ws.onerror = () => no(Error("WebSocket non aperto")); });
}
const tv = await apri(); tv.ws.send(JSON.stringify({ ruolo: "tv", chiave: c.tv, azione: { t: "ciao" } })); await sleep(500);
const g = [];
for (const n of ["Prova A", "Prova B", "Prova C"]) { const o = await apri(); o.ws.send(JSON.stringify({ azione: { t: "entra", nome: n } })); await sleep(600); o.io = o.esiti.at(-1); g.push(o); }
ok(g.every((o) => o.io?.id), "3 telefoni dentro");
ok(tv.stati.at(-1)?.giocatori.length === 3, "la TV vede 3 giocatori in tempo reale");
const A = (o, az) => o.ws.send(JSON.stringify({ ruolo: "tel", id: o.io.id, chiave: o.io.chiave, azione: az }));
A(g[0], { t: "serata", id: "veloce" }); await sleep(500);
A(g[0], { t: "avvia" }); await sleep(800);
ok(tv.stati.at(-1).fase === "presenta", "avvio: presentazione del round");
await sleep(9500);
const s = tv.stati.at(-1); ok(s.fase === "gioco" && s.round.tipo === "indovina" && s.round.indizi.length === 3, "il tempo fa partire il round (allarme del server)");
A(g[1], { t: "risposta", testo: "casa" }); await sleep(1500);
const e = g[1].esiti.at(-1); ok(e && (e.pct != null || e.sconosciuta), "risposta valutata: " + JSON.stringify({ pct: e.pct, errore: e.errore }));
const h = await (await fetch(`${B}/api/party/${c.codice}/stato?ruolo=tel&id=${g[2].io.id}&chiave=${g[2].io.chiave}`)).json();
ok(h.stato?.fase === "gioco" && h.stato.io.nome === "Prova C", "ripiego HTTP");
const ax = await (await fetch(`${B}/api/party/${c.codice}/azione`, { method: "POST", body: JSON.stringify({ ruolo: "tv", chiave: c.tv, azione: { t: "avanti" } }) })).json();
ok(ax.stato?.fase === "svela", "la TV va avanti: svelamento");
for (const o of [tv, ...g]) o.ws.close();
console.log("TUTTO OK");
process.exit(0);
