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
// - `scene` = dove suona: casa (Home e menu), solo, duello, battaglia (stanze e tornei), party, telepatia,
//   impostore, finale, premiazione, detective, avventura. Senza `scene` è musica generale, come «casa».
//   I nomi sono quelli di `scenaMusica` nelle schermate (apps/gioco/lib/widget/scena_musica.dart).
// - `v` = versione del file: se si sostituisce un file con lo stesso nome va cambiata, così i telefoni
//   lo riscaricano.
// Fonte: brani creati da Andrei con Suno (piano Pro, uso commerciale), indicato nei Crediti.
// I brani Celestial vengono dall'album di Andrei (Suno, stesso abbonamento): AAC 96 kbps.
// File: AAC 112 kbps 44,1 kHz, volume uniforme (~-15,5 LUFS), dissolvenza di 1,5 s all'inizio e 3 s alla fine.

import { FESTE, istanza, romaGiorno } from "./temi_feste.js";

export const BRANI = [
  { id: "candlelit_christmas_eve", titolo: "Candlelit Christmas Eve", file: "/musica/candlelit_christmas_eve.m4a", durata: 132.4, festa: "natale", v: 1 },
  { id: "hidden_winter_magic", titolo: "Hidden Winter Magic", file: "/musica/hidden_winter_magic.m4a", durata: 128.0, festa: "natale", v: 1 },
  { id: "hidden_winter_magic_2", titolo: "Hidden Winter Magic 2", file: "/musica/hidden_winter_magic_2.m4a", durata: 122.8, festa: "natale", v: 1 },
  { id: "hidden_magic", titolo: "Hidden Magic", file: "/musica/hidden_magic.m4a", durata: 125.8, v: 1 },
  { id: "hidden_discovery", titolo: "Hidden Discovery", file: "/musica/hidden_discovery.m4a", durata: 144.8, v: 1 },
  // Celestial Edition (22/12/2026): ogni modalità ha i suoi brani
  { id: "oltre_l_orbita", titolo: "Oltre l’orbita", file: "/musica/oltre_l_orbita.m4a", durata: 95.0, scene: ["casa", "solo"], v: 1 },
  { id: "la_terza_parola", titolo: "La terza parola", file: "/musica/la_terza_parola.m4a", durata: 30.9, scene: ["casa", "solo"], v: 1 },
  { id: "polvere_di_luna", titolo: "Polvere di luna", file: "/musica/polvere_di_luna.m4a", durata: 72.0, scene: ["solo"], v: 1 },
  { id: "gravita", titolo: "Gravità", file: "/musica/gravita.m4a", durata: 105.0, scene: ["duello"], v: 1 },
  { id: "cambio_di_rotta", titolo: "Cambio di rotta", file: "/musica/cambio_di_rotta.m4a", durata: 31.4, scene: ["duello"], v: 1 },
  { id: "rotta_di_collisione", titolo: "Rotta di collisione", file: "/musica/rotta_di_collisione.m4a", durata: 80.0, scene: ["battaglia"], v: 1 },
  { id: "l_ultima_parola", titolo: "L’ultima parola", file: "/musica/l_ultima_parola.m4a", durata: 100.0, scene: ["finale", "battaglia"], v: 1 },
  { id: "stasera_si_gioca", titolo: "Stasera si gioca", file: "/musica/stasera_si_gioca.m4a", durata: 105.0, scene: ["party"], v: 1 },
  { id: "la_sala_si_accende", titolo: "La sala si accende", file: "/musica/la_sala_si_accende.m4a", durata: 93.0, scene: ["party"], v: 1 },
  { id: "luci_in_sala", titolo: "Luci in sala", file: "/musica/luci_in_sala.m4a", durata: 80.0, scene: ["party"], v: 1 },
  { id: "il_voto_segreto", titolo: "Il voto segreto", file: "/musica/il_voto_segreto.m4a", durata: 76.0, scene: ["party"], v: 1 },
  { id: "sulla_stessa_onda", titolo: "Sulla stessa onda", file: "/musica/sulla_stessa_onda.m4a", durata: 90.0, scene: ["telepatia"], v: 1 },
  { id: "una_sola_onda", titolo: "Una sola onda", file: "/musica/una_sola_onda.m4a", durata: 80.0, scene: ["telepatia"], v: 1 },
  { id: "sotto_copertura", titolo: "Sotto copertura", file: "/musica/sotto_copertura.m4a", durata: 94.8, scene: ["impostore"], v: 1 },
  { id: "doppio_gioco", titolo: "Doppio gioco", file: "/musica/doppio_gioco.m4a", durata: 72.0, scene: ["impostore"], v: 1 },
  { id: "il_giro_d_onore", titolo: "Il giro d’onore", file: "/musica/il_giro_d_onore.m4a", durata: 102.0, scene: ["premiazione"], v: 1 },
  { id: "l_alibi", titolo: "L’alibi", file: "/musica/l_alibi.m4a", durata: 80.6, scene: ["detective"], v: 1 },
  { id: "il_sentiero_di_vetro", titolo: "Il sentiero di vetro", file: "/musica/il_sentiero_di_vetro.m4a", durata: 86.4, scene: ["avventura"], v: 1 },
  { id: "l_atlante_dei_sogni", titolo: "L’atlante dei sogni", file: "/musica/l_atlante_dei_sogni.m4a", durata: 99.2, scene: ["avventura"], v: 1 },
  { id: "la_porta_del_cielo", titolo: "La porta del cielo", file: "/musica/la_porta_del_cielo.m4a", durata: 97.7, scene: ["avventura"], v: 1 },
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
    if (b.scene) voce.scene = b.scene;
    if (b.festa) {
      const p = periodoFesta(b.festa, ora, 72 * 3600000);
      if (!p) continue;
      Object.assign(voce, { festa: b.festa, dal: p.dal, al: p.al });
    }
    out.push(voce);
  }
  return { brani: out };
}
