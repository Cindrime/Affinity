// Copertina e sfondo dei casi Detective, fatti da Mira con FLUX (6/12/2026).
// Il cron (ogni 15 minuti) prepara le immagini dei casi in anticipo, così appena un giocatore apre un caso
// copertina e sfondo sono già pronti. Poche immagini per giro: la coda del servizio immagini è a bassa
// priorità e cede sempre il passo a Mira e ai video. Il gioco le scarica da /api/casi/img/<id>/<tipo>;
// se un'immagine manca usa lo sfondo di sempre.
import { immaginePod, chiediAI, jsonAI, daBase64, tipoDaByte } from "./aspetto.js";

const PER_GIRO = 2; // richieste nuove al servizio immagini per ogni giro del cron
const LAVORO_SCADUTO = 3 * 3600 * 1000; // un lavoro in coda da più di 3 ore si richiede da capo
// La A100 si spegne da sola dopo 30 minuti senza lavoro. Le copertine non devono tenerla sveglia:
// non contano come uso (opzione sfondo) e partono solo se qualcuno ha usato Mira negli ultimi 10 minuti.
const SVEGLIA_MS = 10 * 60 * 1000;
const FONDO = { sfondo: true, sveglia: (u) => typeof u === "number" && Date.now() - u < SVEGLIA_MS };

/** True se Mira è accesa e qualcuno l'ha usata da poco (la domanda non conta come uso),
 *  oppure se sulla A100 gira già una produzione (enigmi, casi): la macchina resta accesa comunque,
 *  quindi le copertine non allungano niente (7/12/2026: caso-12 approvato era rimasto senza copertina). */
async function macchinaSveglia(env) {
  let pod = null;
  try { pod = await env.AEHTRA_CHATPOD?.attuale({ sfondo: true }); } catch (e) { pod = null; }
  if (!pod) return false;
  if (FONDO.sveglia(pod.ultimoUso)) return true;
  return produzioneInCorso(env);
}

/** La A100 manda il suo stato ogni 30 s (guardiano): vale se è recente e ha lavori attivi. */
export async function produzioneInCorso(env, ora = Date.now()) {
  try {
    const r = await raccolta(env).fetch(new Request("https://x/api/casi-produzione-mira"));
    const m = ((await r.json()).macchine || {}).A100;
    if (!m || ora - Date.parse(m.quando) > 5 * 60000) return false;
    return [m.enigmi, m.casi].some((x) => x && x.processi > 0 && x.stato === "lavora");
  } catch (e) { return false; }
}
export const TIPI_CASO = {
  copertina: { larghezza: 768, altezza: 1024, cosa: "the BOOK COVER of the case: one striking scene that sums up the mystery, vertical composition, dramatic but not gory" },
  sfondo: { larghezza: 768, altezza: 1344, cosa: "the BACKGROUND shown behind the text while the case is read: a calm wide view of the place where the story happens, empty middle area, low contrast, no characters" },
};
const STILE_CASO = "Painterly noir mystery illustration for the mobile word game Allusive: deep indigo and violet night, warm gold light accents, cinematic, highly detailed, no text, no letters, no watermark.";

const archivio = (env) => env.ASPETTO.get(env.ASPETTO.idFromName("aspetto"));
const raccolta = (env) => env.RACCOLTA.get(env.RACCOLTA.idFromName("principale"));

/** Prompt inglese per FLUX dalla storia del caso (Workers AI, non passa da Mira). */
export async function promptCaso(env, caso, tipo, nota = "") {
  const t = await chiediAI(env,
    "You write prompts for the FLUX image model. Write ONE English prompt (max 70 words), concrete visual description only, " +
    "no people's faces in close-up, no blood, no text or letters. The image is " + TIPI_CASO[tipo].cosa + ".\n" +
    (nota ? "The game's editor wants this, follow it closely (it may be in Italian): «" + nota + "».\n" : "") +
    "Detective story (Italian): title «" + caso.titolo + "», setting «" + (caso.tema || "") + "», intro: " + String(caso.intro || "").slice(0, 700) +
    '\nReply only with JSON {"prompt": "..."}.', 300);
  const p = (jsonAI(t)?.prompt || "").toString().trim() ||
    (tipo === "copertina" ? "mystery scene, " : "quiet atmospheric view of ") + (caso.tema || caso.titolo);
  return (p + " " + STILE_CASO).slice(0, 1400);
}

/** Un giro: ritira i lavori finiti e chiede le immagini che mancano (prima i casi approvati, poi i nuovi). */
export async function copertineCasi(env, { perGiro = PER_GIRO } = {}) {
  if (!env.ASPETTO || !env.RACCOLTA) return { saltato: "binding" };
  const ar = archivio(env);
  const indice = await (await ar.fetch("https://x/casi-indice")).json();
  indice.fatte ||= {}; indice.lavori ||= {};
  const r = await raccolta(env).fetch(new Request("https://x/api/casi-revisione?filtro=tutti"));
  const casi = ((await r.json()).casi || []).filter((c) => c.stato !== "no" && /^caso-\d+$/.test(c.id || ""));
  casi.sort((a, b) => (a.stato === "ok" ? 0 : 1) - (b.stato === "ok" ? 0 : 1));
  const esito = { salvate: 0, chieste: 0, in_coda: 0, errori: 0 };
  const salva = async (chiave, base64, prompt) => {
    const dati = daBase64(base64), tipo = tipoDaByte(dati);
    if (!tipo) throw new Error("formato");
    await ar.fetch(new Request("https://x/caso-salva", { method: "POST", body: dati,
      headers: { "x-meta": encodeURIComponent(JSON.stringify({ chiave, tipo, prompt })) } }));
    indice.fatte[chiave] = Date.now(); delete indice.lavori[chiave]; esito.salvate++;
  };
  let spento = false;
  if (indice.proposte && Object.keys(indice.proposte).length) await ritiraProposte(env, ar, indice);
  // 1) lavori già in coda sul servizio immagini
  for (const [chiave, l] of Object.entries(indice.lavori)) {
    if (spento) break;
    if (Date.now() - l.quando > LAVORO_SCADUTO) { delete indice.lavori[chiave]; continue; }
    const x = await immaginePod(env, { lavoro: l.lavoro }, { sfondo: true });
    if (x.status === 200) { try { await salva(chiave, x.immagine, l.prompt); } catch (e) { esito.errori++; delete indice.lavori[chiave]; } }
    else if (x.status === 202) esito.in_coda++;
    else if (x.status === 404) delete indice.lavori[chiave];
    else spento = x.status === 503;
  }
  // 2) immagini che mancano: poche per giro, e solo se il servizio non ha già lavori nostri in coda
  //    e la macchina è già sveglia per qualcuno (altrimenti si aspetta: niente accensioni né attese allungate)
  const mancano = casi.some((c) => Object.keys(TIPI_CASO).some((t) => !indice.fatte[c.id + ":" + t] && !indice.lavori[c.id + ":" + t]));
  if (!mancano) esito.niente = true;
  else if (!spento && Object.keys(indice.lavori).length < perGiro && !(await macchinaSveglia(env))) { spento = true; esito.riposo = true; }
  for (const caso of casi) {
    if (spento || esito.chieste >= perGiro || Object.keys(indice.lavori).length >= perGiro) break;
    for (const tipo of Object.keys(TIPI_CASO)) {
      const chiave = caso.id + ":" + tipo;
      if (indice.fatte[chiave] || indice.lavori[chiave] || esito.chieste >= perGiro) continue;
      const prompt = await promptCaso(env, caso, tipo);
      const { larghezza, altezza } = TIPI_CASO[tipo];
      const x = await immaginePod(env, { prompt, larghezza, altezza, riscrivi: false }, FONDO);
      esito.chieste++;
      if (x.status === 200) { try { await salva(chiave, x.immagine, prompt); } catch (e) { esito.errori++; } }
      else if (x.status === 202 && x.lavoro) { indice.lavori[chiave] = { lavoro: x.lavoro, quando: Date.now(), prompt }; esito.in_coda++; }
      else { if (!x.riposo) esito.errori++; spento = x.status === 503; break; }
    }
  }
  await ar.fetch(new Request("https://x/casi-indice", { method: "POST", body: JSON.stringify(indice) }));
  if (esito.salvate || esito.chieste || esito.errori) console.log("COPERTINE_CASI", JSON.stringify(esito));
  return esito;
}

// ---- Pannello admin (7/12/2026, Andrei): vedere e cambiare copertina e sfondo di ogni caso.
// «Rifai con Mira» chiede 3 proposte (con una nota facoltativa che il prompt deve seguire); l'admin ne sceglie
// una, la vecchia resta come «prima» per tornare indietro. Le proposte si ritirano a ogni apertura del pannello
// e a ogni giro del cron.
const PROPOSTE = 3;
const chiaveOk = (id, tipo) => /^caso-\d{1,7}$/.test(id || "") && Object.hasOwn(TIPI_CASO, tipo || "");

async function ritiraProposte(env, ar, indice) {
  indice.proposte ||= {};
  for (const [chiave, p] of Object.entries(indice.proposte)) {
    for (const l of p.lavori || []) {
      if (l.pronta || l.errore) continue;
      if (Date.now() - l.quando > LAVORO_SCADUTO) { l.errore = "scaduta"; continue; }
      const x = await immaginePod(env, { lavoro: l.lavoro }, { sfondo: true });
      if (x.status === 200) {
        const dati = daBase64(x.immagine), tipo = tipoDaByte(dati);
        if (!tipo) { l.errore = "formato"; continue; }
        await ar.fetch(new Request("https://x/caso-salva", { method: "POST", body: dati,
          headers: { "x-meta": encodeURIComponent(JSON.stringify({ chiave: chiave + ":" + l.n, tipo, prompt: l.prompt })) } }));
        l.pronta = true;
      } else if (x.status === 404) l.errore = "persa";
      else if (x.status === 503) return;
    }
  }
}

/** /api/gestione/casi-copertine (GET elenco, POST {azione: rifai|scegli|ripristina|scarta, id, tipo, nota, n}). */
export async function copertineAdmin(env, req) {
  if (!env.ASPETTO || !env.RACCOLTA) return Response.json({ errore: "Archivio immagini non collegato." }, { status: 503 });
  const ar = archivio(env);
  const indice = await (await ar.fetch("https://x/casi-indice")).json();
  indice.fatte ||= {}; indice.lavori ||= {}; indice.proposte ||= {}; indice.prima ||= {};
  const salvaIndice = () => ar.fetch(new Request("https://x/casi-indice", { method: "POST", body: JSON.stringify(indice) }));
  const copia = async (da, a) => {
    const r = await ar.fetch("https://x/caso/" + da);
    if (!r.ok) return false;
    await ar.fetch(new Request("https://x/caso-salva", { method: "POST", body: await r.arrayBuffer(),
      headers: { "x-meta": encodeURIComponent(JSON.stringify({ chiave: a, tipo: r.headers.get("content-type") || "image/jpeg" })) } }));
    return true;
  };
  if (req.method === "POST") {
    let b; try { b = await req.json(); } catch (e) { return Response.json({ errore: "json" }, { status: 400 }); }
    const { id, tipo } = b, chiave = id + ":" + tipo;
    if (!chiaveOk(id, tipo)) return Response.json({ errore: "Caso o tipo non valido." }, { status: 400 });
    if (b.azione === "rifai") {
      const r = await raccolta(env).fetch(new Request("https://x/api/casi-revisione?filtro=tutti"));
      const caso = ((await r.json()).casi || []).find((c) => c.id === id);
      if (!caso) return Response.json({ errore: "Caso non trovato." }, { status: 404 });
      const nota = String(b.nota || "").replace(/[<>\u0000-\u001f]/g, " ").trim().slice(0, 300);
      const vecchie = indice.proposte[chiave];
      for (const l of (vecchie && vecchie.lavori) || []) if (l.pronta) await ar.fetch(new Request("https://x/caso-togli", { method: "POST", body: JSON.stringify({ chiave: chiave + ":" + l.n }) }));
      const { larghezza, altezza } = TIPI_CASO[tipo], lavori = [];
      for (let n = 1; n <= PROPOSTE; n++) {
        const prompt = await promptCaso(env, caso, tipo, nota);
        const x = await immaginePod(env, { prompt, larghezza, altezza, riscrivi: false }, { sfondo: true });
        if (x.status === 200) {
          const dati = daBase64(x.immagine), t = tipoDaByte(dati);
          if (t) await ar.fetch(new Request("https://x/caso-salva", { method: "POST", body: dati, headers: { "x-meta": encodeURIComponent(JSON.stringify({ chiave: chiave + ":p" + n, tipo: t, prompt })) } }));
          lavori.push({ n: "p" + n, prompt, quando: Date.now(), pronta: Boolean(t), errore: t ? undefined : "formato" });
        } else if (x.status === 202 && x.lavoro) lavori.push({ n: "p" + n, lavoro: x.lavoro, prompt, quando: Date.now() });
        else { if (!lavori.length) return Response.json({ errore: x.errore || "Mira è spenta: riprova quando è accesa." }, { status: 503 }); break; }
      }
      indice.proposte[chiave] = { nota, quando: Date.now(), lavori };
      await salvaIndice();
      return Response.json({ ok: true, proposte: lavori.length });
    }
    if (b.azione === "scegli") {
      const p = indice.proposte[chiave], l = p && (p.lavori || []).find((x) => x.n === b.n && x.pronta);
      if (!l) return Response.json({ errore: "Proposta non pronta." }, { status: 404 });
      if (indice.fatte[chiave] && await copia(chiave, chiave + ":prima")) indice.prima[chiave] = Date.now();
      if (!(await copia(chiave + ":" + l.n, chiave))) return Response.json({ errore: "Proposta sparita." }, { status: 404 });
      indice.fatte[chiave] = Date.now(); delete indice.lavori[chiave];
      for (const x of p.lavori) if (x.pronta) await ar.fetch(new Request("https://x/caso-togli", { method: "POST", body: JSON.stringify({ chiave: chiave + ":" + x.n }) }));
      delete indice.proposte[chiave];
      await salvaIndice();
      return Response.json({ ok: true });
    }
    if (b.azione === "ripristina") {
      if (!indice.prima[chiave] || !(await copia(chiave + ":prima", chiave))) return Response.json({ errore: "Non c'è una versione precedente." }, { status: 404 });
      indice.fatte[chiave] = Date.now(); delete indice.prima[chiave];
      await salvaIndice();
      return Response.json({ ok: true });
    }
    if (b.azione === "scarta") {
      for (const x of (indice.proposte[chiave] || {}).lavori || []) if (x.pronta) await ar.fetch(new Request("https://x/caso-togli", { method: "POST", body: JSON.stringify({ chiave: chiave + ":" + x.n }) }));
      delete indice.proposte[chiave];
      await salvaIndice();
      return Response.json({ ok: true });
    }
    return Response.json({ errore: "Azione sconosciuta." }, { status: 400 });
  }
  await ritiraProposte(env, ar, indice);
  await salvaIndice();
  const r = await raccolta(env).fetch(new Request("https://x/api/casi-revisione?filtro=tutti"));
  const casi = ((await r.json()).casi || []).filter((c) => c.stato !== "no" && /^caso-\d+$/.test(c.id || ""));
  casi.sort((a, b) => (a.stato === "ok" ? 0 : 1) - (b.stato === "ok" ? 0 : 1) || +b.id.slice(5) - +a.id.slice(5));
  return Response.json({ casi: casi.map((c) => ({
    id: c.id, titolo: c.titolo || "", stato: c.stato || "",
    immagini: Object.fromEntries(Object.keys(TIPI_CASO).map((t) => {
      const k = c.id + ":" + t, p = indice.proposte[k];
      return [t, { fatta: indice.fatte[k] || 0, inCoda: Boolean(indice.lavori[k]), prima: Boolean(indice.prima[k]),
        proposte: p ? { nota: p.nota, quando: p.quando, voci: p.lavori.map((l) => ({ n: l.n, pronta: Boolean(l.pronta), errore: l.errore || "" })) } : null }];
    })),
  })) });
}

/** GET /api/gestione/caso-img?chiave=caso-12:copertina[:p1|:prima] (solo admin, niente cache). */
export async function immagineCasoAdmin(env, chiave) {
  if (!env.ASPETTO || !/^caso-\d{1,7}:(copertina|sfondo)(:(p[1-4]|prima))?$/.test(chiave || "")) return new Response("non trovata", { status: 404 });
  const r = await archivio(env).fetch("https://x/caso/" + chiave);
  if (!r.ok) return new Response("non trovata", { status: 404 });
  return new Response(r.body, { headers: { "content-type": r.headers.get("content-type") || "image/jpeg", "cache-control": "no-store" } });
}

/** GET /api/casi/img/<id>/<copertina|sfondo>: pubblica, in cache un'ora (l'admin può cambiarla). */
export async function immagineCaso(env, percorso) {
  const m = /^\/api\/casi\/img\/(caso-\d{1,7})\/(copertina|sfondo)$/.exec(percorso);
  if (!m || !env.ASPETTO) return new Response("non trovata", { status: 404 });
  const r = await archivio(env).fetch("https://x/caso/" + m[1] + ":" + m[2]);
  if (!r.ok) return new Response("non trovata", { status: 404, headers: { "cache-control": "max-age=300" } });
  return new Response(r.body, { headers: { "content-type": r.headers.get("content-type") || "image/jpeg", "cache-control": "public, max-age=3600" } });
}
