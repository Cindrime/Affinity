// Imbuto dei nuovi giocatori e link di sfida (dicembre 2026).
//
// Misure: installazione → prima partita → prima parola trovata → tornato il giorno dopo →
// ancora attivo dopo 7 giorni. Solo conteggi per giorno: il codice anonimo del telefono
// (già presente negli eventi dell'app) non si salva mai così com'è, ma solo come impronta
// SHA-256 con un sale segreto del server, e non è collegato a nickname, email o IP.
//
// Le misure si ricavano dal registro degli eventi del gioco (/api/fb/eventi, chiavi «e:»)
// con un cursore: così valgono subito anche per le build già uscite (eventi «partita») e,
// al primo giro, ricostruiscono anche i giorni passati. Le build nuove mandano in più
// l'evento «avvio» (una volta al giorno, con primo:true alla prima apertura), che non
// finisce nel registro: serve solo qui.

export const LINGUE = ["it", "en", "es", "fr", "de", "pt"];
export const APP_STORE_PREDEFINITO = "https://apps.apple.com/app/id6844633164";
// Team Apple + bundle dell'app (per i link universali, quando l'app avrà «Associated Domains»)
export const APP_ID_APPLE = "B3WZBQYVT9.com.affinityla.affinity";
export const CLIC = ["app", "web", "store"];
const PASSI = ["inst", "gioc", "trov", "g2", "g7"];
// Primi 3 minuti (13/12/2026): com'è andata la prima partita, per giorno di installazione.
// introV/introS/introX = vinta/svelata/saltata; introT = tentativi delle vinte (per la media); introA = aiuti dati.
const INTRO = { vinta: "introV", svelata: "introS", saltata: "introX" };
// Salvaserie: per giorno dell'evento (non di installazione): scudo usato, serie fermata, serie ricucita dall'Archivio.
export const SERIE = { scudo: "scudo", fermata: "fermata", ricucita: "ricucita" };

const giornoRoma = (ms) => new Intl.DateTimeFormat("sv-SE", { timeZone: "Europe/Rome" }).format(new Date(ms));
export const piuGiorni = (g, n) => new Date(Date.parse(g + "T12:00:00Z") + n * 86400000).toISOString().slice(0, 10);
const distanza = (a, b) => Math.round((Date.parse(b + "T12:00:00Z") - Date.parse(a + "T12:00:00Z")) / 86400000);

async function sale(st) {
  let s = await st.get("imbSale");
  if (!s) {
    s = [...crypto.getRandomValues(new Uint8Array(16))].map((b) => b.toString(16).padStart(2, "0")).join("");
    await st.put("imbSale", s);
  }
  return s;
}

async function impronta(s, id) {
  const h = new Uint8Array(await crypto.subtle.digest("SHA-256", new TextEncoder().encode(s + "|" + id)));
  return [...h.slice(0, 12)].map((b) => b.toString(16).padStart(2, "0")).join("");
}

const idValido = (d) => typeof d === "string" && d.length >= 4 && d.length <= 80;

/** Il momento dell'evento: «quando» se ha il fuso (web), altrimenti quando è arrivato al server. */
function momento(x, adesso) {
  const q = typeof x.quando === "string" && /(Z|[+-]\d\d:?\d\d)$/.test(x.quando) ? Date.parse(x.quando) : NaN;
  const r = Date.parse(x.ricevuto || "");
  const ms = Number.isFinite(q) ? q : Number.isFinite(r) ? r : adesso;
  return ms > adesso + 600000 || ms < adesso - 400 * 86400000 ? adesso : ms;
}

/**
 * Aggiorna l'imbuto con un gruppo di eventi (in ordine di arrivo). Le impronte si calcolano
 * prima di toccare lo storage, così letture e scritture restano una di seguito all'altra.
 */
export async function contaEventi(st, eventi, adesso = Date.now()) {
  const validi = eventi.filter((x) => x && typeof x === "object" && idValido(x.dispositivo));
  if (!validi.length) return 0;
  const s = await sale(st);
  const perId = new Map();
  for (const x of validi) {
    if (!perId.has(x.dispositivo)) perId.set(x.dispositivo, { h: await impronta(s, x.dispositivo), web: x.dispositivo.startsWith("web-"), ev: [] });
    perId.get(x.dispositivo).ev.push(x);
  }
  const chiaviR = [...perId.values()].map((v) => "imbv:" + v.h);
  const record = await st.get(chiaviR);
  const somme = new Map(); // giorno → { app: {...}, web: {...} }
  const piu = (giorno, web, passo, n = 1) => {
    if (!somme.has(giorno)) somme.set(giorno, {});
    const g = somme.get(giorno), p = web ? "web" : "app";
    g[p] = g[p] || {};
    g[p][passo] = (g[p][passo] || 0) + n;
  };
  const piuSerie = (giorno, cosa) => {
    if (!somme.has(giorno)) somme.set(giorno, {});
    const g = somme.get(giorno);
    g.serie = g.serie || {};
    g.serie[cosa] = (g.serie[cosa] || 0) + 1;
  };
  const nuovi = {};
  for (const v of perId.values()) {
    const k = "imbv:" + v.h;
    let r = record.get(k) || null;
    const prima = JSON.stringify(r);
    for (const x of v.ev) {
      const giorno = giornoRoma(momento(x, adesso));
      if (r && (!r.u || r.u < giorno)) r.u = giorno;
      // salvaserie: conta per giorno dell'evento e non fa da installazione (chi ha una serie gioca da giorni)
      if (x.tipo === "serie") { if (SERIE[x.cosa]) piuSerie(giorno, SERIE[x.cosa]); continue; }
      if (!r) {
        // chi aveva già l'app prima delle misure (prima apertura di una build nuova): non è un'installazione
        if (x.tipo === "avvio" && x.primo === false) { r = { c: null, u: giorno }; continue; }
        r = { c: giorno, u: giorno };
        if (v.web) r.w = 1;
        piu(giorno, v.web, "inst");
        r.ritorni = 0;
        piu(giorno, v.web, "baseRitorni");
      }
      if (!r.c) continue;
      if (x.tipo === "intro" && INTRO[x.esito] && !r.i) {
        r.i = 1;
        piu(r.c, v.web, INTRO[x.esito]);
        const n = Math.max(0, Math.min(200, Math.round(+x.tentativi || 0))), a = Math.max(0, Math.min(50, Math.round(+x.aiuti || 0)));
        if (x.esito === "vinta") piu(r.c, v.web, "introT", n);
        piu(r.c, v.web, "introA", a);
      }
      if (x.tipo === "partita") {
        if (!r.p) { r.p = 1; piu(r.c, v.web, "gioc"); }
        if (x.risolta === true && !r.t) { r.t = 1; piu(r.c, v.web, "trov"); }
      }
      const d = distanza(r.c, giorno);
      const bit = d === 1 ? 1 : d === 7 ? 2 : d === 30 ? 4 : 0;
      if (bit && Number.isInteger(r.ritorni) && !(r.ritorni & bit)) {
        r.ritorni |= bit;
        piu(r.c, v.web, "esatto" + d);
      }
      if (d === 1 && !r.r1) { r.r1 = 1; piu(r.c, v.web, "g2"); }
      if (d >= 7 && !r.r7) { r.r7 = 1; piu(r.c, v.web, "g7"); }
    }
    if (r && JSON.stringify(r) !== prima) nuovi[k] = r;
  }
  if (somme.size) {
    const chiaviG = [...somme.keys()].map((g) => "imb:" + g);
    const attuali = await st.get(chiaviG);
    for (const [g, add] of somme) {
      const t = attuali.get("imb:" + g) || {};
      for (const [p, passi] of Object.entries(add)) {
        t[p] = t[p] || {};
        for (const [passo, n] of Object.entries(passi)) t[p][passo] = (t[p][passo] || 0) + n;
      }
      nuovi["imb:" + g] = t;
    }
  }
  const voci = Object.entries(nuovi);
  for (let i = 0; i < voci.length; i += 100) await st.put(Object.fromEntries(voci.slice(i, i + 100)));
  return validi.length;
}

// Privacy (13/12/2026, deciso da Andrei): l'impronta del telefono si cancella dopo 90 giorni senza attività.
// Giorni (ora di Roma) in cui le installazioni dal browser sono prove automatiche nostre: non si mostrano.
export const PROVE_DAL = "2026-12-15", PROVE_AL = "2026-12-18";

export const GIORNI_CONSERVAZIONE = 90;

/**
 * Cancella le impronte dei telefoni senza eventi da più di [giorni] giorni (giorno di Roma dell'ultimo evento
 * in «u»). Le impronte salvate prima di questa regola non hanno «u»: il conto parte da oggi. I conteggi
 * per giorno («imb:») restano, perché non contengono impronte.
 */
export async function pulisciImpronte(st, adesso = Date.now(), giorni = GIORNI_CONSERVAZIONE) {
  const oggi = giornoRoma(adesso), limite = piuGiorni(oggi, -giorni);
  let start, tolte = 0;
  for (;;) {
    const m = await st.list({ prefix: "imbv:", limit: 1000, ...(start ? { start: start + "\u0000" } : {}) });
    if (!m.size) break;
    const via = [], datare = {};
    for (const [k, r] of m) {
      start = k;
      const u = r && r.u;
      if (!u) datare[k] = { ...(r || {}), u: oggi };
      else if (u < limite) via.push(k);
    }
    for (let i = 0; i < via.length; i += 128) await st.delete(via.slice(i, i + 128));
    const d = Object.entries(datare);
    for (let i = 0; i < d.length; i += 100) await st.put(Object.fromEntries(d.slice(i, i + 100)));
    tolte += via.length;
    if (m.size < 1000) break;
  }
  return tolte;
}

/** Legge dal registro degli eventi quelli non ancora contati (al massimo [massimo] per volta). */
export async function recupera(st, massimo = 3000, adesso = Date.now()) {
  const tot = (await st.get("eN")) || 0;
  let cur = (await st.get("imbCur")) || 0, letti = 0;
  while (cur < tot && letti < massimo) {
    const m = await st.list({ prefix: "e:", start: "e:" + String(cur + 1).padStart(9, "0"), limit: Math.min(1000, massimo - letti) });
    if (!m.size) { cur = tot; break; }
    const lotto = [];
    for (const [k, v] of m) { lotto.push(v); cur = +k.slice(2); }
    letti += m.size;
    await contaEventi(st, lotto, adesso);
    await st.put("imbCur", cur);
  }
  if (cur >= tot) await st.put("imbCur", tot);
  // una volta al giorno: via le impronte ferme da più di 90 giorni
  const oggi = giornoRoma(adesso);
  if ((await st.get("imbPulito")) !== oggi) {
    await st.put("imbPulito", oggi);
    try { await pulisciImpronte(st, adesso); } catch (e) {}
  }
  return { letti, mancano: Math.max(0, tot - cur) };
}

/** Un passaggio dalla pagina del link di sfida: visita, anteprima dei social, o tocco su un tasto. */
export async function contaLink(st, cosa, adesso = Date.now()) {
  if (!["visite", "anteprime", ...CLIC].includes(cosa)) return false;
  const k = "imbl:" + giornoRoma(adesso), d = (await st.get(k)) || {};
  d[cosa] = (d[cosa] || 0) + 1;
  await st.put(k, d);
  return true;
}

export async function linkAppStore(st) {
  const x = await st.get("imbAppStore");
  return x && typeof x.url === "string" ? x.url : APP_STORE_PREDEFINITO;
}

export function urlAppStoreValido(s) {
  s = String(s == null ? "" : s).trim();
  if (!s) return "";
  return /^https:\/\/(apps|itunes)\.apple\.com\/[\w\-./?=&%]{1,200}$/.test(s) ? s : null;
}

/** Riepilogo per il pannello admin: ultimi [giorni] giorni di installazioni e di link. */
export async function riepilogo(st, giorni = 30, adesso = Date.now()) {
  const recupero = await recupera(st, 10000, adesso);
  const oggi = giornoRoma(adesso);
  const elenco = Array.from({ length: giorni }, (_, i) => piuGiorni(oggi, -i));
  const dati = await st.get(elenco.map((g) => "imb:" + g));
  const link = await st.get(elenco.map((g) => "imbl:" + g));
  const vuoto = () => Object.fromEntries(PASSI.map((p) => [p, 0]));
  const righe = [], totale = { ...vuoto(), web: 0 }, maturi = { inst: 0, g2: 0, instG7: 0, g7: 0 };
  const intro = { vinta: 0, svelata: 0, saltata: 0, tentativiVinte: 0, aiuti: 0 }, serie = { scudo: 0, fermata: 0, ricucita: 0 };
  for (const g of elenco) {
    let t = dati.get("imb:" + g) || {};
    // 18/12/2026 (Andrei): i «web» del 15–18/12 erano quasi tutti prove nostre; si nascondono qui, i dati grezzi restano
    if (g >= PROVE_DAL && g <= PROVE_AL && t.web) t = { ...t, web: {} };
    const r = vuoto();
    for (const p of PASSI) r[p] = ((t.app || {})[p] || 0) + ((t.web || {})[p] || 0);
    const somma = (k) => ((t.app || {})[k] || 0) + ((t.web || {})[k] || 0);
    r.introV = somma("introV");
    r.introS = somma("introS");
    r.introX = somma("introX");
    intro.vinta += r.introV; intro.svelata += r.introS; intro.saltata += r.introX;
    intro.tentativiVinte += somma("introT"); intro.aiuti += somma("introA");
    for (const k of Object.keys(serie)) serie[k] += (t.serie || {})[k] || 0;
    r.web = (t.web || {}).inst || 0;
    // da dove arrivano (17/12): installazioni e passi separati per app e browser
    const w = t.web || {}, ap = t.app || {};
    r.webGioc = w.gioc || 0; r.appGioc = ap.gioc || 0;
    r.appInst = ap.inst || 0;
    r.webIntro = (w.introV || 0) + (w.introS || 0) + (w.introX || 0);
    r.appIntro = (ap.introV || 0) + (ap.introS || 0) + (ap.introX || 0);
    const eta = distanza(g, oggi);
    r.giorno = g;
    r.g2Pronto = eta >= 2; // il giorno dopo è finito
    r.g7Pronto = eta >= 8;
    for (const p of PASSI) totale[p] += r[p];
    totale.web += r.web;
    if (r.g2Pronto) { maturi.inst += r.inst; maturi.g2 += r.g2; }
    if (r.g7Pronto) { maturi.instG7 += r.inst; maturi.g7 += r.g7; }
    if (r.inst || r.gioc || r.trov || r.g2 || r.g7 || r.introV || r.introS || r.introX) righe.push(r);
  }
  const pc = (a, b) => (b ? Math.round((a / b) * 100) : null);
  const tl = { visite: 0, anteprime: 0, app: 0, web: 0, store: 0 }, righeLink = [];
  for (const g of elenco) {
    const d = link.get("imbl:" + g);
    if (!d) continue;
    for (const k of Object.keys(tl)) tl[k] += d[k] || 0;
    righeLink.push({ giorno: g, visite: d.visite || 0, anteprime: d.anteprime || 0, app: d.app || 0, web: d.web || 0, store: d.store || 0 });
  }
  return {
    giorni, oggi, righe, totale,
    percentuali: {
      gioc: pc(totale.gioc, totale.inst),
      trov: pc(totale.trov, totale.inst),
      g2: pc(maturi.g2, maturi.inst),
      g7: pc(maturi.g7, maturi.instG7),
    },
    link: { totale: tl, righe: righeLink },
    // primi 3 minuti: la prima partita (solo build nuove); salvaserie: scudi, serie fermate e ricucite
    intro: {
      ...intro,
      giocate: intro.vinta + intro.svelata + intro.saltata,
      vinte: pc(intro.vinta, intro.vinta + intro.svelata + intro.saltata),
      mediaTentativi: intro.vinta ? Math.round((intro.tentativiVinte / intro.vinta) * 10) / 10 : null,
    },
    serie,
    appStore: await linkAppStore(st),
    ricostruzione: recupero.mancano ? { mancano: recupero.mancano } : null,
  };
}

/** Rotte interne del Durable Object Raccolta (le raggiunge solo il Worker). */
export async function rotteImbuto(st, pth, req) {
  if (pth === "/api/imbuto-int/riepilogo") return Response.json(await riepilogo(st));
  if (pth === "/api/imbuto-int/link" && req.method === "POST") {
    let b = {}; try { b = await req.json(); } catch (e) {}
    return Response.json({ ok: await contaLink(st, String(b.cosa || "")) });
  }
  if (pth === "/api/imbuto-int/app-store") {
    if (req.method === "POST") {
      let b = {}; try { b = await req.json(); } catch (e) {}
      const url = urlAppStoreValido(b.url);
      if (url === null) return Response.json({ errore: "Il link deve iniziare con https://apps.apple.com/" }, { status: 400 });
      await st.put("imbAppStore", { url, quando: new Date().toISOString() });
    }
    return Response.json({ appStore: await linkAppStore(st) });
  }
  return null;
}

// ---------------------------------------------------------------- pagina del link di sfida

const TESTI = {
  it: { titolo: "Una sfida su Allusive", sfida: "Un amico ti sfida a trovare la parola nascosta di questo enigma.", desc: "Cinque indizi, una parola nascosta. Riesci a trovarla?", app: "Apri in Allusive", web: "Gioca subito nel browser", webNota: "Senza scaricare niente: tocca «Entra come ospite».", store: "Scarica Allusive dall'App Store", noApp: "Non si è aperto niente? Allora non hai ancora l'app: gioca nel browser o scaricala.", codice: "Codice dell'enigma", codiceNota: "Nell'app: Amici → Gioca un enigma condiviso, e incolla questo codice." },
  en: { titolo: "A challenge on Allusive", sfida: "A friend challenges you to find the hidden word of this puzzle.", desc: "Five clues, one hidden word. Can you find it?", app: "Open in Allusive", web: "Play now in your browser", webNota: "Nothing to download: tap “Play as guest”.", store: "Get Allusive on the App Store", noApp: "Nothing opened? Then you don't have the app yet: play in your browser or download it.", codice: "Puzzle code", codiceNota: "In the app: Friends → Play a shared riddle, and paste this code." },
  es: { titolo: "Un reto en Allusive", sfida: "Un amigo te reta a encontrar la palabra oculta de este enigma.", desc: "Cinco pistas, una palabra oculta. ¿Puedes encontrarla?", app: "Abrir en Allusive", web: "Jugar ya en el navegador", webNota: "Sin descargar nada: toca «Entrar como invitado».", store: "Descarga Allusive en el App Store", noApp: "¿No se abrió nada? Entonces aún no tienes la app: juega en el navegador o descárgala.", codice: "Código del enigma", codiceNota: "En la app: Amigos → Jugar un enigma compartido, y pega este código." },
  fr: { titolo: "Un défi sur Allusive", sfida: "Un ami te défie de trouver le mot caché de cette énigme.", desc: "Cinq indices, un mot caché. Sauras-tu le trouver ?", app: "Ouvrir dans Allusive", web: "Jouer tout de suite dans le navigateur", webNota: "Rien à télécharger : touche « Jouer en invité ».", store: "Télécharger Allusive sur l'App Store", noApp: "Rien ne s'est ouvert ? Tu n'as donc pas encore l'app : joue dans le navigateur ou télécharge-la.", codice: "Code de l'énigme", codiceNota: "Dans l'app : Amis → Jouer une énigme partagée, puis colle ce code." },
  de: { titolo: "Eine Herausforderung bei Allusive", sfida: "Ein Freund fordert dich heraus, das versteckte Wort dieses Rätsels zu finden.", desc: "Fünf Hinweise, ein verstecktes Wort. Findest du es?", app: "In Allusive öffnen", web: "Sofort im Browser spielen", webNota: "Ohne Download: tippe auf „Als Gast spielen“.", store: "Allusive im App Store laden", noApp: "Nichts geöffnet? Dann hast du die App noch nicht: spiel im Browser oder lade sie herunter.", codice: "Rätselcode", codiceNota: "In der App: Freunde → Geteiltes Rätsel spielen, und diesen Code einfügen." },
  pt: { titolo: "Um desafio no Allusive", sfida: "Um amigo desafia você a encontrar a palavra escondida deste enigma.", desc: "Cinco pistas, uma palavra escondida. Consegue encontrá-la?", app: "Abrir no Allusive", web: "Jogar já no navegador", webNota: "Sem baixar nada: toque em «Entrar como convidado».", store: "Baixe o Allusive na App Store", noApp: "Nada abriu? Então você ainda não tem o app: jogue no navegador ou baixe-o.", codice: "Código do enigma", codiceNota: "No app: Amigos → Jogar um enigma compartilhado, e cole este código." },
};

function linguaDaTag(tag) {
  const lingua = tag.trim().toLowerCase().match(/^([a-z]{2})(?:-[a-z0-9]{1,8})*$/)?.[1];
  return LINGUE.includes(lingua) ? lingua : null;
}

/** La lingua esplicita prevale sulle preferenze del browser, anche con un tag regionale. */
export function linguaVisitatore(req) {
  const esplicita = linguaDaTag(new URL(req.url).searchParams.get("l") ?? "");
  if (esplicita) return esplicita;

  const voci = (req.headers.get("accept-language") ?? "").split(",").map(x => x.trim()).filter(Boolean);
  const preferite = voci.map(voce => {
    const [tag, ...parametri] = voce.split(";");
    const peso = parametri.map(p => p.trim()).find(p => /^q=/i.test(p));
    return { lingua: linguaDaTag(tag), peso: peso === undefined ? 1 : Number(peso.slice(2)) };
  }).filter(({ lingua, peso }) => lingua && peso > 0 && peso <= 1)
    .sort((a, b) => b.peso - a.peso);
  return preferite[0]?.lingua ?? (voci.length ? "en" : "it");
}

const ROBOT = /bot|crawler|spider|facebookexternalhit|whatsapp|telegram|slack|discord|linkedin|embedly|preview|skypeuripreview|applebot|google-?inspectiontool|vkshare|pinterest|redditbot|iframely/i;
export const eRobot = (req) => ROBOT.test(String(req.headers.get("user-agent") || ""));

const esc = (s) => String(s).replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));

/** Pagina HTML di cindrime.eu/e/<id>. */
export function paginaSfida({ id, lingua, origine, appStore }) {
  const t = TESTI[lingua] || TESTI.it;
  const idE = encodeURIComponent(id);
  const url = origine + "/e/" + idE;
  const appId = (String(appStore || "").match(/id(\d{6,12})/) || [])[1];
  const web = "/gioco/?e=" + idE;
  const alternative = LINGUE.map((l) => `<link rel="alternate" hreflang="${l}" href="${esc(url + "?l=" + l)}">`).join("");
  return `<!DOCTYPE html><html lang="${lingua}"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>${esc(t.titolo)}</title><meta name="description" content="${esc(t.desc)}">
<meta property="og:type" content="website"><meta property="og:site_name" content="Allusive"><meta property="og:title" content="${esc(t.titolo)}">
<meta property="og:description" content="${esc(t.sfida + " " + t.desc)}"><meta property="og:url" content="${esc(url)}">
<meta property="og:image:alt" content="Allusive"><meta property="og:image:type" content="image/png">
<meta property="og:image" content="${esc(origine)}/anteprima-allusive.png"><meta property="og:image:width" content="1200"><meta property="og:image:height" content="630">
<meta property="og:locale" content="${{ it: "it_IT", en: "en_US", es: "es_ES", fr: "fr_FR", de: "de_DE", pt: "pt_BR" }[lingua]}">
<meta name="twitter:card" content="summary_large_image"><meta name="twitter:title" content="${esc(t.titolo)}"><meta name="twitter:description" content="${esc(t.desc)}"><meta name="twitter:image" content="${esc(origine)}/anteprima-allusive.png">
${appId ? `<meta name="apple-itunes-app" content="app-id=${appId}, app-argument=${esc(url)}">` : ""}
<link rel="canonical" href="${esc(url)}">${alternative}<link rel="icon" href="/icon-192.png"><link rel="apple-touch-icon" href="/apple-touch-icon.png">
<style>body{margin:0;min-height:100vh;display:flex;align-items:center;justify-content:center;background:#0d1020;color:#f3ecff;font-family:system-ui,sans-serif;text-align:center}
.c{max-width:420px;padding:28px}h1{color:#e9c88d;font-family:Georgia,serif;letter-spacing:.08em}p{color:#c9c0e6;line-height:1.5}
a.b{display:block;margin:12px 0;padding:16px;border-radius:14px;font-weight:800;font-size:18px;text-decoration:none}
a.oro{background:linear-gradient(#f3dfb0,#c9a46a);color:#21132a}a.vuoto{border:1px solid #8a7049;color:#f6d999;background:#1b1738}
small{display:block;color:#a99fca;margin:-4px 0 10px}#noapp{display:none;border:1px solid #8a7049;border-radius:12px;padding:10px 12px;color:#f6d999}
details{margin-top:22px;color:#a99fca}code{display:block;margin:10px 0;padding:12px;border:1px solid #8a7049;border-radius:12px;background:#1b1738;color:#f6d999;font-size:16px;word-break:break-all}</style></head>
<body><div class="c"><h1>Allusive</h1><p>${esc(t.sfida)}</p>
<a class="b oro" id="app" href="affinity://enigma/${idE}" data-c="app">${esc(t.app)}</a>
<p id="noapp">${esc(t.noApp)}</p>
<a class="b vuoto" id="web" href="${esc(web)}" data-c="web">${esc(t.web)}</a><small>${esc(t.webNota)}</small>
${appStore ? `<a class="b vuoto" id="store" href="${esc(appStore)}" data-c="store">${esc(t.store)}</a>` : ""}
<details><summary>${esc(t.codice)}</summary><code>${esc(id)}</code><p>${esc(t.codiceNota)}</p></details></div>
<script>
(function(){
  var apple=/iPhone|iPad|iPod/.test(navigator.userAgent)||(navigator.platform==="MacIntel"&&navigator.maxTouchPoints>1);
  if(!apple){var a=document.getElementById("app");a.style.display="none";var w=document.getElementById("web");w.className="b oro";}
  function conta(c){try{navigator.sendBeacon("/api/imbuto/link",JSON.stringify({cosa:c}));}catch(e){}}
  document.querySelectorAll("a[data-c]").forEach(function(a){a.addEventListener("click",function(){conta(a.getAttribute("data-c"));
    if(a.id==="app"){setTimeout(function(){if(document.visibilityState==="visible")document.getElementById("noapp").style.display="block";},1600);}});});
})();
</script></body></html>`;
}

/** File che dice ad iOS quali link di cindrime.eu aprono l'app (entitlement applinks:cindrime.eu nelle build store).
 *  Formato nuovo (appIDs + components) e vecchio (appID + paths) insieme, come consiglia Apple. */
export function associazioneApple() {
  return { applinks: { apps: [], details: [{ appIDs: [APP_ID_APPLE], appID: APP_ID_APPLE, paths: ["/e/*", "/a/*"], components: [{ "/": "/e/*" }, { "/": "/a/*" }] }] } };
}
