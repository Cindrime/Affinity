// Traduzioni degli enigmi approvati che esistono solo in italiano (14/12/2026, richiesta di Andrei:
// «solo 36 enigmi tradotti? bisogna inserirne di più»). Una regola per tutto l'archivio:
// - Mira traduce (strumenti/traduzioni_enigmi/traduci.py) e manda le lingue che hanno passato i controlli
//   (revisora madrelingua, giocatore che non conosce la soluzione, soluzione nel vocabolario della lingua);
// - l'enigma resta approvato (non torna in «Da approvare») e le lingue nuove valgono subito;
// - una lingua che non passa dopo 3 correzioni resta mancante con il motivo: l'enigma continua in italiano;
// - l'admin vede tutto nella pagina «Traduzioni aggiunte» e può togliere una lingua con un tocco.
export const LINGUE = ["it", "en", "es", "pt", "fr", "de"];
const ESTERE = LINGUE.slice(1);
const pad9 = (n) => String(n).padStart(9, "0");
const testo = (t, n) => String(t == null ? "" : t).replace(/[<>\u0000-\u001f]/g, " ").replace(/\s+/g, " ").trim().slice(0, n);

export function chiaveQ(id) {
  const m = /^aehtra-(\d+)$/.exec(String(id || ""));
  return m && +m[1] > 0 ? "q:" + pad9(+m[1]) : null;
}

// Una lingua c'è se ha risposte accettate e almeno 3 indizi (stessa regola di haLingua nell'app).
export function haLingua(v, l) {
  if (l === "it") return true;
  const x = v && v.lingue && v.lingue[l];
  return !!x && Array.isArray(x.accettate) && x.accettate.length > 0 && Array.isArray(x.indizi) && x.indizi.length >= 3;
}

export function mancanti(v) {
  return ESTERE.filter((l) => !haLingua(v, l));
}

// La versione italiana come lingua (serve a completoIn6 e all'app per tornare all'italiano).
function versioneItaliana(v) {
  const acc = [...new Set([v.parola, ...(Array.isArray(v.forme) ? v.forme : [])].map((x) => String(x || "").trim().toLowerCase()).filter(Boolean))];
  return { accettate: acc, indizi: [...v.indizi], ...(Array.isArray(v.spiegazioni) && v.spiegazioni.length ? { spiegazioni: [...v.spiegazioni] } : {}) };
}

// Controlla una lingua mandata da Mira: stesso numero di indizi dell'italiano, testi non vuoti, risposte di una parola.
export function linguaValida(v, l, x) {
  if (!ESTERE.includes(l)) return "lingua non valida";
  if (!x || typeof x !== "object") return "dati mancanti";
  const n = (v.indizi || []).length;
  const indizi = Array.isArray(x.indizi) ? x.indizi.map((s) => testo(s, 240)) : [];
  if (indizi.length !== n || indizi.some((s) => s.length < 3)) return `servono ${n} indizi`;
  const acc = Array.isArray(x.accettate) ? [...new Set(x.accettate.map((s) => testo(s, 60).toLowerCase()).filter(Boolean))] : [];
  if (!acc.length) return "manca la soluzione";
  if (acc.some((s) => s.split(" ").length > 3)) return "soluzione troppo lunga";
  const sp = Array.isArray(x.spiegazioni) ? x.spiegazioni.map((s) => testo(s, 300)) : [];
  const tipi = Array.isArray(x.tipi) ? x.tipi.map((s) => testo(s, 20)) : [];
  return { accettate: acc.slice(0, 10), indizi, ...(sp.length === n ? { spiegazioni: sp } : {}), ...(tipi.length === n ? { tipi } : {}) };
}

// GET (pod): approvati con almeno una lingua mancante. Le lingue già fallite si saltano, salvo riprova=1.
export async function daTradurre(st, { riprova = false, limite = 2000 } = {}) {
  const out = [];
  for (const [, v] of await st.list({ prefix: "q:" })) {
    if (!v || v.stato !== "ok" || !Array.isArray(v.indizi) || v.indizi.length < 3) continue;
    if (v.portata && v.portata !== "internazionale") continue;
    const fallite = v.traduzioneFallita || {};
    const manca = mancanti(v).filter((l) => riprova || !fallite[l]);
    if (!manca.length) continue;
    out.push({ id: v.id, parola: v.parola, forme: v.forme || [], indizi: v.indizi, spiegazioni: v.spiegazioni || [],
      difficolta: v.difficolta || "normal", categoria: v.categoria || null, mancanti: manca,
      lingue: v.lingue || {} });
    if (out.length >= limite) break;
  }
  return out;
}

// POST (pod): { id, lingue: { en: {accettate, indizi, spiegazioni?, tipi?}, ... }, fallite: { de: "motivo" }, chi }
// Aggiunge solo le lingue che mancano (mai sovrascrive una traduzione esistente). L'enigma resta approvato.
export async function aggiungi(st, corpo, ora = Date.now()) {
  const k = chiaveQ(corpo && corpo.id);
  const v = k && (await st.get(k));
  if (!v) return { errore: "Enigma non trovato.", status: 404 };
  if (v.stato !== "ok") return { errore: "Si traducono solo gli enigmi approvati.", status: 409 };
  const quando = new Date(ora).toISOString(), chi = testo(corpo.chi || "mira", 40);
  const aggiunte = [], rifiutate = {};
  const nuove = corpo.lingue && typeof corpo.lingue === "object" ? corpo.lingue : {};
  for (const [l, x] of Object.entries(nuove)) {
    if (haLingua(v, l)) { rifiutate[l] = "c'è già"; continue; }
    const ok = linguaValida(v, l, x);
    if (typeof ok === "string") { rifiutate[l] = ok; continue; }
    v.lingue = v.lingue && typeof v.lingue === "object" ? v.lingue : {};
    if (!haLingua(v, "it") || !v.lingue.it) v.lingue.it = versioneItaliana(v);
    v.lingue[l] = ok;
    v.lingueAggiunte = { ...(v.lingueAggiunte || {}), [l]: { quando, chi } };
    if (v.traduzioneFallita) delete v.traduzioneFallita[l];
    aggiunte.push(l);
  }
  const fallite = corpo.fallite && typeof corpo.fallite === "object" ? corpo.fallite : {};
  for (const [l, motivo] of Object.entries(fallite)) {
    if (!ESTERE.includes(l) || haLingua(v, l)) continue;
    v.traduzioneFallita = { ...(v.traduzioneFallita || {}), [l]: { motivo: testo(motivo, 400), quando } };
  }
  if (!v.portata) v.portata = "internazionale";
  await st.put(k, v);
  if (aggiunte.length) {
    const reg = (await st.get("trAgg")) || [];
    reg.push({ id: v.id, parola: v.parola, lingue: aggiunte, quando, chi });
    await st.put("trAgg", reg.slice(-3000));
    await st.put("qVersione", ((await st.get("qVersione")) || 0) + 1);
  }
  return { ok: true, aggiunte, rifiutate, mancanti: mancanti(v) };
}

// Admin: toglie una lingua aggiunta da Mira (l'enigma torna a non uscire in quella lingua).
export async function togli(st, corpo, ora = Date.now()) {
  const k = chiaveQ(corpo && corpo.id), l = String(corpo && corpo.lingua || "");
  const v = k && (await st.get(k));
  if (!v) return { errore: "Enigma non trovato.", status: 404 };
  if (!ESTERE.includes(l) || !(v.lingueAggiunte || {})[l]) return { errore: "Questa lingua non è stata aggiunta da Mira.", status: 400 };
  delete v.lingue[l];
  delete v.lingueAggiunte[l];
  v.traduzioneFallita = { ...(v.traduzioneFallita || {}), [l]: { motivo: "tolta dall'admin" + (corpo.chi ? " (" + testo(corpo.chi, 40) + ")" : ""), quando: new Date(ora).toISOString() } };
  await st.put(k, v);
  await st.put("qVersione", ((await st.get("qVersione")) || 0) + 1);
  return { ok: true };
}

// Riepilogo per l'admin: numeri per lingua, ultime aggiunte, fallite con il motivo.
export async function riepilogo(st) {
  const per = Object.fromEntries(ESTERE.map((l) => [l, { tradotti: 0, mancanti: 0, fallite: 0, daMira: 0 }]));
  let approvati = 0, in6 = 0;
  const fallite = [];
  for (const [, v] of await st.list({ prefix: "q:" })) {
    if (!v || v.stato !== "ok") continue;
    approvati++;
    if (!mancanti(v).length) in6++;
    for (const l of ESTERE) {
      if (haLingua(v, l)) { per[l].tradotti++; if ((v.lingueAggiunte || {})[l]) per[l].daMira++; }
      else { per[l].mancanti++; if ((v.traduzioneFallita || {})[l]) { per[l].fallite++; fallite.push({ id: v.id, parola: v.parola, lingua: l, motivo: v.traduzioneFallita[l].motivo }); } }
    }
  }
  const ultime = ((await st.get("trAgg")) || []).slice(-200).reverse();
  return { approvati, in6, per, ultime, fallite: fallite.slice(0, 300) };
}

const NOMI = { en: "inglese", es: "spagnolo", pt: "portoghese", fr: "francese", de: "tedesco" };
const e = (s) => String(s == null ? "" : s).replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));

// Pagina web dell'admin (/api/admin/traduzioni?k=…): numeri, ultime traduzioni con «Togli», lingue non riuscite.
export function pagina(r, token, avviso = "") {
  const k = encodeURIComponent(token);
  const righe = ESTERE.map((l) => `<tr><td>${NOMI[l]}</td><td>${r.per[l].tradotti}</td><td>${r.per[l].daMira}</td><td>${r.per[l].mancanti}</td><td>${r.per[l].fallite}</td></tr>`).join("");
  const ultime = r.ultime.map((x) => `<tr><td><b>${e(x.parola)}</b><br><small>${e(x.id)}</small></td><td>${e(String(x.quando).slice(0, 16).replace("T", " "))}</td><td>` +
    x.lingue.map((l) => `<form method=post style="display:inline"><input type=hidden name=id value="${e(x.id)}"><input type=hidden name=lingua value="${e(l)}">` +
      `<button title="Togli la traduzione in ${NOMI[l] || l}">${e(l)} ✕</button></form>`).join(" ") + `</td></tr>`).join("");
  const fallite = r.fallite.map((x) => `<tr><td><b>${e(x.parola)}</b></td><td>${e(NOMI[x.lingua] || x.lingua)}</td><td><small>${e(x.motivo)}</small></td></tr>`).join("");
  return `<!doctype html><html lang=it><meta charset=utf-8><meta name=viewport content="width=device-width,initial-scale=1"><meta name=robots content=noindex>
<title>Traduzioni degli enigmi</title><style>body{font:15px system-ui;background:#09091a;color:#f8f3ff;padding:14px;max-width:60rem;margin:auto}
table{border-collapse:collapse;width:100%}td,th{border-bottom:1px solid #333;padding:6px;text-align:left;vertical-align:top}
button{background:#3a2350;color:#fff;border:0;border-radius:8px;padding:4px 8px}a{color:#c9b8ff}.ok{color:#9f9}</style>
<p><a href="/api/admin?k=${k}">← Pannello</a></p><h1>Traduzioni degli enigmi</h1>${avviso ? `<p class=ok>${e(avviso)}</p>` : ""}
<p>Enigmi approvati: <b>${r.approvati}</b>, in tutte e 6 le lingue: <b>${r.in6}</b>. Le traduzioni le fa Mira; una lingua che non passa i controlli resta mancante e l'enigma continua in italiano.</p>
<table><tr><th>Lingua</th><th>Tradotti</th><th>di cui da Mira</th><th>Mancanti</th><th>Non riusciti</th></tr>${righe}</table>
<h2>Ultime traduzioni aggiunte</h2><p><small>«✕» toglie quella lingua dall'enigma (non la rifà da sola).</small></p>
<table><tr><th>Enigma</th><th>Quando</th><th>Lingue</th></tr>${ultime || "<tr><td colspan=3>Ancora nessuna.</td></tr>"}</table>
<h2>Lingue non riuscite</h2><table><tr><th>Enigma</th><th>Lingua</th><th>Motivo</th></tr>${fallite || "<tr><td colspan=3>Nessuna.</td></tr>"}</table></html>`;
}
