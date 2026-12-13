import {erroreRotta} from './errore_rotta.js';
const ORIGINE = "https://cindrime.eu";
const IMMAGINE = ORIGINE + "/icon-512.png";

const TESTI = {
  it: {
    locale: "it_IT", tag: "it", pulsante: "Scarica su App Store", attesa: "Allusive arriverà su App Store.",
    titoli: { daily: "Il Daily di Allusive", vittoria: "Una sfida su Allusive" },
    sfida: "Riesci a fare meglio?", invito: "Prova a trovare la parola.",
    daily: "Ho risolto il Daily", vittoria: "Ho trovato la parola",
    uno: " con un indizio", molti: n => ` con ${n} indizi`,
  },
  en: {
    locale: "en_US", tag: "en", pulsante: "Download on the App Store", attesa: "Allusive is coming to the App Store.",
    titoli: { daily: "The Allusive Daily", vittoria: "An Allusive challenge" },
    sfida: "Can you beat me?", invito: "Try to find the hidden word.",
    daily: "I solved the Daily", vittoria: "I found the hidden word",
    uno: " with one clue", molti: n => ` with ${n} clues`,
  },
  es: {
    locale: "es_ES", tag: "es", pulsante: "Descargar en App Store", attesa: "Allusive llegará a App Store.",
    titoli: { daily: "El Daily de Allusive", vittoria: "Un reto en Allusive" },
    sfida: "¿Puedes superarme?", invito: "Intenta encontrar la palabra oculta.",
    daily: "Resolví el Daily", vittoria: "Encontré la palabra oculta",
    uno: " con una pista", molti: n => ` con ${n} pistas`,
  },
  fr: {
    locale: "fr_FR", tag: "fr", pulsante: "Télécharger sur l’App Store", attesa: "Allusive arrive sur l’App Store.",
    titoli: { daily: "Le Daily d’Allusive", vittoria: "Un défi sur Allusive" },
    sfida: "Tu peux faire mieux ?", invito: "Essaie de trouver le mot caché.",
    daily: "J’ai résolu le Daily", vittoria: "J’ai trouvé le mot caché",
    uno: " avec un indice", molti: n => ` avec ${n} indices`,
  },
  de: {
    locale: "de_DE", tag: "de", pulsante: "Im App Store laden", attesa: "Allusive kommt in den App Store.",
    titoli: { daily: "Das Daily von Allusive", vittoria: "Eine Herausforderung in Allusive" },
    sfida: "Schaffst du es besser?", invito: "Versuch, das geheime Wort zu finden.",
    daily: "Ich habe das Daily gelöst", vittoria: "Ich habe das geheime Wort gefunden",
    uno: " – mit einem Hinweis", molti: n => ` – mit ${n} Hinweisen`,
  },
  "pt-br": {
    locale: "pt_BR", tag: "pt-BR", pulsante: "Baixar na App Store", attesa: "Allusive vai chegar à App Store.",
    titoli: { daily: "O Daily do Allusive", vittoria: "Um desafio no Allusive" },
    sfida: "Será que você consegue me superar?", invito: "Tente descobrir a palavra secreta.",
    daily: "Resolvi o Daily", vittoria: "Descobri a palavra secreta",
    uno: " com uma dica", molti: n => ` com ${n} dicas`,
  },
};

const escapeHtml = testo => testo.replace(/[&"<>]/g, c => ({ "&": "&amp;", '"': "&quot;", "<": "&lt;", ">": "&gt;" })[c]);

function linkAppStore(valore) {
  if (!valore || !URL.canParse(valore)) return null;
  const url = new URL(valore);
  if (url.origin !== "https://apps.apple.com" || url.username || url.password ||
      !/^\/(?:[a-z]{2}\/)?app\/(?:[^/]+\/)?id\d+\/?$/.test(url.pathname)) return null;
  return url.href;
}

export function paginaCondivisione(req, env, percorso) {
  if (env.ALLUSIVE_CONDIVISIONE_ATTIVA !== "1") return erroreRotta(404, {}, req);
  const rotta = /^\/condividi\/([a-z-]+)\/(daily|vittoria)(?:\/([1-5]))?\/?$/.exec(percorso);
  if (!rotta || !Object.hasOwn(TESTI, rotta[1])) return erroreRotta(404, {}, req);
  if (req.method !== "GET" && req.method !== "HEAD") {
    return erroreRotta(405, { Allow: "GET, HEAD" }, req);
  }

  const [, lingua, modo, indizi] = rotta;
  const t = TESTI[lingua];
  const titolo = escapeHtml(t.titoli[modo]);
  const conteggio = indizi === "1" ? t.uno : indizi ? t.molti(indizi) : "";
  const descrizione = escapeHtml(`${t[modo]}${conteggio}. ${t.sfida}`);
  const canonica = `${ORIGINE}/condividi/${lingua}/${modo}${indizi ? "/" + indizi : ""}`;
  const store = linkAppStore(env.ALLUSIVE_APP_STORE_URL);
  const azione = store
    ? `<a class="azione" href="${escapeHtml(store)}">${escapeHtml(t.pulsante)}</a>`
    : `<button class="azione" type="button" disabled>${escapeHtml(t.pulsante)}</button><p>${escapeHtml(t.attesa)}</p>`;
  const html = `<!DOCTYPE html>
<html lang="${t.tag}"><head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>${titolo}</title>
<link rel="canonical" href="${canonica}">
<meta name="description" content="${descrizione}">
<meta property="og:type" content="website">
<meta property="og:site_name" content="Allusive">
<meta property="og:title" content="${titolo}">
<meta property="og:description" content="${descrizione}">
<meta property="og:locale" content="${t.locale}">
<meta property="og:url" content="${canonica}">
<meta property="og:image" content="${IMMAGINE}">
<meta property="og:image:type" content="image/png">
<meta property="og:image:width" content="512">
<meta property="og:image:height" content="512">
<meta property="og:image:alt" content="Allusive">
<style>
body{margin:0;background:#0d1020;color:#f3ecff;font:1rem/1.55 system-ui,sans-serif}
main{max-width:32rem;margin:auto;padding:4rem 1.5rem;text-align:center}
h1{color:#e9c88d;font:2rem Georgia,serif}
img{border-radius:1rem}
.azione{display:inline-block;margin-top:1rem;padding:.65rem 1rem;border:0;border-radius:.5rem;font:inherit;font-weight:700}
a.azione{background:#e9c88d;color:#21132a;text-decoration:none}
button.azione{background:#26263b;color:#c9c0e6}
</style>
</head><body><main>
<img src="${IMMAGINE}" width="96" height="96" alt="Allusive">
<h1>${titolo}</h1>
<p>${descrizione}</p><p>${escapeHtml(t.invito)}</p>
${azione}
</main></body></html>`;
  return new Response(req.method === "HEAD" ? null : html, {
    headers: { "content-type": "text/html; charset=utf-8", "cache-control": "no-store" },
  });
}
