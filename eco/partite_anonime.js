// Partite anonime per migliorare Mira (Andrei 19/12/2026).
// Il server copia da solo, ogni 15 minuti (dal controllo periodico della Raccolta), le partite finite in un archivio
// privato SENZA nick, id giocatore o autore dell'enigma. Dal pannello admin un tasto le scarica quando servono.
// Dopo 24 mesi il nick sparisce anche dagli eventi originali (resta solo la versione anonima).
// Interruttore: cfg:partite-anonime:v1 {attivo} (acceso se manca). Spento: né copia né scarico.
const ARCH = "partite-anon:v1:", CURSORE = "partite-anon-cursore:v1", CURSORE_PULIZIA = "partite-anon-pulizia:v1";
const LOTTO = 500;
export const chiaveCfg = "cfg:partite-anonime:v1";
const MODI = new Set(["classica", "daily", "solo", "party", "detective", "lampo", "allenamento", "al_contrario", "categorie", "avventura", "duello", "battaglia"]);
const pulisci = (t, n) => String(t == null ? "" : t).replace(/[\u0000-\u001f<>]/g, " ").trim().slice(0, n);

export async function attivo(st) { return (await st.get(chiaveCfg))?.attivo !== false; }

// fascia di livello a gradini di 200 (il livello esatto potrebbe riconoscere una persona)
const fascia = (elo) => { const n = Math.max(400, Math.min(2600, Math.floor(+elo || 1000))); return Math.floor(n / 200) * 200; };

export function anonimizza(e) {
  if (!e || e.tipo !== "partita" || typeof e.parola !== "string") return null;
  const tent = (Array.isArray(e.tentativi) ? e.tentativi : []).slice(0, 80).map((x) => {
    const w = pulisci(Array.isArray(x) ? x[0] : x, 30).toLowerCase();
    const p = Array.isArray(x) && Number.isFinite(+x[1]) ? Math.round(+x[1] * 100) / 100 : null;
    return w ? [w, p] : null;
  }).filter(Boolean);
  const modo = pulisci(e.modo, 20).toLowerCase();
  return {
    giorno: typeof e.ricevuto === "string" ? e.ricevuto.slice(0, 10) : null,
    enigma: pulisci(e.enigma, 60), parola: pulisci(e.parola, 40).toLowerCase(),
    ...(e.parolaLingua ? { parolaLingua: pulisci(e.parolaLingua, 40).toLowerCase() } : {}),
    lingua: pulisci(e.lingua || "it", 8), modo: MODI.has(modo) ? modo : "altro",
    risolta: !!e.risolta, indizi: Math.max(0, Math.min(20, Math.floor(+e.indizi || 0))),
    secondi: Math.max(0, Math.min(86400, Math.floor(+e.secondi || 0))), tentativi: tent,
    livello: fascia(e.elo),
  };
}

// Copia un lotto di partite nuove nell'archivio anonimo. Restituisce quante ne ha copiate.
export async function copiaNuove(st, ora = Date.now()) {
  if (!(await attivo(st))) return 0;
  const cur = (await st.get(CURSORE)) || "e:";
  const m = await st.list({ prefix: "e:", start: cur === "e:" ? "e:" : cur + "\0", limit: LOTTO });
  let n = 0, ultimo = cur;
  const scrivi = {};
  for (const [k, e] of m) {
    ultimo = k;
    const a = anonimizza(e);
    if (a) { scrivi[ARCH + k.slice(2)] = a; n++; }
  }
  if (n) await st.put(scrivi);
  if (ultimo !== cur) await st.put(CURSORE, ultimo);
  return n;
}

function soglia24(ora) {
  const d = new Date(ora), mese = d.getUTCMonth();
  d.setUTCFullYear(d.getUTCFullYear() - 2);
  if (d.getUTCMonth() !== mese) d.setUTCDate(0);
  return +d;
}
// Dopo 24 mesi toglie il nick (e l'autore) dagli eventi «partita» originali, anche in archivio. Prima copia l'anonima.
export async function pulisciVecchie(st, ora = Date.now()) {
  const limite = soglia24(ora);
  let tot = 0;
  for (const base of ["e:", "archivio-partite:v1:"]) {
    const chiaveCur = CURSORE_PULIZIA + ":" + base;
    const cur = (await st.get(chiaveCur)) || "";
    const m = await st.list({ prefix: base, start: cur ? cur + "\0" : base, limit: LOTTO });
    let ultimo = cur;
    for (const [k, e] of m) {
      if (e?.tipo === "partita" && typeof e.ricevuto === "string" && Date.parse(e.ricevuto) >= limite) break; // gli eventi sono in ordine di tempo
      ultimo = k;
      if (e?.tipo === "partita" && (e.giocatore || e.autore)) {
        const a = anonimizza(e);
        if (a) await st.put(ARCH + k.slice(base.length), a);
        const { giocatore, autore, ...resto } = e;
        await st.put(k, resto); tot++;
      }
    }
    if (ultimo !== cur) await st.put(chiaveCur, ultimo);
  }
  return tot;
}

// Pannello admin: ?k=TOKEN  → pagina con numeri e tasto «Scarica»; &scarica=1[&dopo=ID] → file JSONL (fino a 5000 partite per file)
export async function pannello(req, st, token) {
  const u = new URL(req.url), q = u.searchParams;
  if (!token || q.get("k") !== token) return new Response(null, { status: 403 });
  if (req.method !== "GET") return new Response(null, { status: 405 });
  if (!(await attivo(st))) return new Response(null, { status: 404 });
  const dopo = q.get("dopo") || "";
  if (dopo && !/^\d{9,16}$/.test(dopo)) return new Response(null, { status: 400 });
  const h = { "cache-control": "no-store", "referrer-policy": "no-referrer", "x-frame-options": "DENY" };
  if (q.get("scarica") === "1") {
    const m = await st.list({ prefix: ARCH, start: ARCH + (dopo ? dopo + "\0" : ""), limit: 5000 });
    const righe = [...m].map(([k, v]) => JSON.stringify({ id: k.slice(ARCH.length), ...v }));
    const ultimo = m.size ? [...m.keys()].pop().slice(ARCH.length) : "";
    return new Response(righe.join("\n") + (righe.length ? "\n" : ""), { headers: { ...h,
      "content-type": "application/x-ndjson; charset=utf-8", "x-ultimo-id": ultimo, "x-ancora": m.size === 5000 ? "si" : "no",
      "content-disposition": 'attachment; filename="partite-anonime-' + new Date().toISOString().slice(0, 10) + (dopo ? "-dopo-" + dopo : "") + '.jsonl"' } });
  }
  const tutte = await st.list({ prefix: ARCH });
  let n = 0, ultimo = "";
  for (const k of tutte.keys()) { n++; ultimo = k.slice(ARCH.length); }
  const cur = await st.get(CURSORE);
  const info = { version: 1, partite: n, ultimoId: ultimo, copiatoFinoA: cur || null };
  if (q.has("json")) return Response.json(info, { headers: h });
  const k = encodeURIComponent(token);
  return new Response("<meta charset=utf-8><meta name=viewport content='width=device-width,initial-scale=1'><title>Partite anonime</title><style>body{font:15px system-ui;background:#09091a;color:#f8f3ff;padding:14px}a{color:#71e1f4}</style>" +
    "<h1>Partite anonime per Mira</h1><p>Il server le salva da solo, senza nick né id giocatore. Qui ce ne sono <b>" + n + "</b>.</p>" +
    "<p><a href='?k=" + k + "&scarica=1'>Scarica (file .jsonl, prime 5000)</a></p>" +
    (n > 5000 ? "<p>Per le successive: <code>?k=…&amp;scarica=1&amp;dopo=ID_ULTIMO</code> (l'ultimo id sta nell'intestazione <code>x-ultimo-id</code>).</p>" : "") +
    "<p>Si spegne dall'elenco Interruttori («Partite anonime per Mira»).</p>", { headers: { ...h, "content-type": "text/html;charset=utf-8" } });
}
