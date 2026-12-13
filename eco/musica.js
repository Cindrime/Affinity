// Musica di sottofondo di Allusive dal server (13/12/2026, richiesta di Andrei: «la musica la integrerei
// direttamente dal server, quella semi natalizia solo fino alla fine del tema di Natale»).
//
// Come funziona:
// - I brani sono file statici del sito (cartella /musica del repository, serviti da Cloudflare come il resto
//   del sito): per aggiungere, togliere o cambiare un brano basta cambiare questo elenco e i file, e unire.
//   Niente build dell'app: il gioco legge l'elenco dal manifesto (GET /api/aspetto → `musica`).
// - `festa` lega un brano a un tema delle feste di eco/temi_feste.js (stesso calendario: Natale dall'8/12
//   al 6/1 compreso). Fuori da quei giorni il brano non è nell'elenco. Senza `festa` il brano vale sempre.
// - Il gioco li scarica una volta, li tiene sul telefono e li suona in fila (ordine mescolato) con una
//   dissolvenza tra un brano e l'altro, solo se il giocatore ha acceso «Musica ambient» nelle Impostazioni.
// - Interruttore admin «Musica dal server» (funzioni.musica_server, eco/interruttori.js): spento = il gioco
//   torna alla musica dentro l'app.
// - `v` = versione del file: se si sostituisce un file con lo stesso nome va cambiata, così i telefoni
//   lo riscaricano.
// Fonte: brani creati da Andrei con Suno (piano Pro, uso commerciale), indicato nei Crediti.
// File: AAC 112 kbps 44,1 kHz, volume uniforme (~-15,5 LUFS), dissolvenza di 1,5 s all'inizio e 3 s alla fine.

import { FESTE, istanza, romaGiorno } from "./temi_feste.js";

export const BRANI = [
  { id: "candlelit_christmas_eve", titolo: "Candlelit Christmas Eve", file: "/musica/candlelit_christmas_eve.m4a", durata: 132.4, festa: "natale", v: 1 },
  { id: "hidden_winter_magic", titolo: "Hidden Winter Magic", file: "/musica/hidden_winter_magic.m4a", durata: 128.0, festa: "natale", v: 1 },
  { id: "hidden_winter_magic_2", titolo: "Hidden Winter Magic 2", file: "/musica/hidden_winter_magic_2.m4a", durata: 122.8, festa: "natale", v: 1 },
  { id: "hidden_magic", titolo: "Hidden Magic", file: "/musica/hidden_magic.m4a", durata: 125.8, v: 1 },
  { id: "hidden_discovery", titolo: "Hidden Discovery", file: "/musica/hidden_discovery.m4a", durata: 144.8, v: 1 },
];

/** Il periodo della festa che contiene quel momento (o il prossimo entro `prima` ms), null se nessuno. */
function periodoFesta(id, ora, prima = 0) {
  const f = FESTE.find((x) => x.id === id);
  if (!f) return null;
  const anno = +romaGiorno(new Date(ora)).slice(0, 4);
  for (const a of [anno - 1, anno]) {
    const x = istanza(f, a);
    if (Date.parse(x.al) > ora && Date.parse(x.dal) <= ora + prima) return x;
  }
  return null;
}

/**
 * Brani da dare al gioco adesso. I brani delle feste hanno `dal`/`al`: il gioco li suona solo in quei
 * giorni anche se il manifesto salvato sul telefono è vecchio. Si danno già 3 giorni prima, così il
 * telefono li ha scaricati quando la festa comincia.
 */
export function musicaPubblica(ora = Date.now(), brani = BRANI) {
  const out = [];
  for (const b of brani) {
    const voce = { id: b.id, titolo: b.titolo, url: `${b.file}?v=${b.v || 1}`, durata: b.durata };
    if (b.festa) {
      const p = periodoFesta(b.festa, ora, 72 * 3600000);
      if (!p) continue;
      Object.assign(voce, { festa: b.festa, dal: p.dal, al: p.al });
    }
    out.push(voce);
  }
  return { brani: out };
}
