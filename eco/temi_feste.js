import { MODELLI_VISTA_APERTI, testoRisposta } from "./modelli_aperti.js";
import nomiFesteJson from "./temi_feste_lingue.json" with { type: "json" };
import {leggiRegola} from './regole_versionate_5a.js';
const nomiFeste = leggiRegola('temi_feste_lingue', nomiFesteJson).lingue;
// Temi delle feste automatici per la Home di Allusive (dicembre 2026, richiesta di Andrei:
// «non voglio mai mettere mano io nel gioco»).
//
// Come funziona, tutto da solo:
// 1. Qui c'è il calendario delle occasioni (Natale, Capodanno, San Valentino, Carnevale, Pasqua,
//    Ferragosto, Halloween). Pasqua e Carnevale si calcolano ogni anno.
// 2. Tre settimane prima di ogni occasione il cron del Worker (ogni 15 minuti) chiede a FLUX, sul pod
//    di Mira, le immagini del tema: una alla volta, nella coda a bassa priorità delle immagini, senza
//    passare da llama-server (il prompt è già pronto). Le scene della Home partono dagli originali del
//    gioco (img2img), così lo stile resta quello di Allusive. Se il pod è spento si riprova al giro dopo.
// 3. Ogni immagine passa un controllo automatico (niente scritte inventate): se non lo passa si rifà
//    con un altro seme, fino a 4 volte.
// 4. Quando tutte le immagini sono pronte il tema è «pronto» e il manifesto di «Modifica aspetto»
//    (GET /api/aspetto) lo dà al gioco nei giorni giusti. Alla scadenza sparisce da solo.
// Palette (luce, accento) e particelle (neve, coriandoli...) sono solo numeri: le disegna il gioco.
// Dal pannello admin si può guardare, rifare o sospendere un tema, ma non serve farlo.
// Le immagini si fanno in sottofondo: solo quando la A100 è già sveglia per Mira, senza tenerla accesa.

// Scene della Home rifatte a tema (img2img dagli originali) e medaglioni dei tre pulsanti rotondi.
export const SCENE = ["osservatorio", "anfiteatro"];
export const MEDAGLIONI = { competizioni: "a royal crown", solo: "an open ancient book with glowing pages", party: "an elegant masquerade mask" };
export const POSTI = [...SCENE.map((s) => "scena_" + s), ...Object.keys(MEDAGLIONI).map((m) => "medaglione_" + m)];

export const ORIGINALI = "https://raw.githubusercontent.com/Cindrime/Affinity/main/apps/gioco/assets/grafica/arte/";
const STILE_SCENA = "Painterly cosmic fantasy illustration, deep indigo and violet night sky, warm gold highlights, soft glow, no text, no letters, no watermark.";
const STILE_MEDAGLIONE = "Ornate round medallion emblem centered on a deep indigo cosmic background with soft stars, gold filigree rim, painterly fantasy game icon, rich colors, no text, no letters, no watermark.";

// da/a = mese-giorno (anche a cavallo dell'anno); pasqua = giorni prima/dopo Pasqua.
// luce = bagliore colorato sopra il cielo della Home; accento = anelli dei pulsanti e particelle.
// daily = tema della settimana del Daily in quei giorni (eco/tema_settimana.js).
export const FESTE = [
  {
    id: "natale", nome: "Natale nel cosmo", da: "12-08", a: "01-06", priorita: 10, daily: "natale",
    luce: "#E0434F", accento: "#F2C879", effetto: { tipo: "neve", colore: "#EAF6FF" },
    scena: "Christmas version of this scene: fresh snow on roofs and ground, decorated christmas trees with warm golden lights, red and gold ornaments, garlands of holly",
    medaglione: "decorated for Christmas with holly leaves, red berries and a dusting of snow",
  },
  {
    id: "capodanno", nome: "Capodanno tra le stelle", da: "12-31", a: "01-01", priorita: 20, daily: "natale",
    luce: "#F2C879", accento: "#FFE08A", effetto: { tipo: "coriandoli", colore: "#FFE08A" },
    scena: "New Year's Eve version of this scene: golden fireworks bursting in the night sky, champagne-gold sparkles, festive midnight celebration",
    medaglione: "for New Year's Eve, surrounded by golden fireworks sparkles and streamers",
  },
  {
    id: "sanvalentino", nome: "San Valentino", da: "02-10", a: "02-15", priorita: 10, daily: "emozioni",
    luce: "#FF5C9A", accento: "#FF9CC2", effetto: { tipo: "cuori", colore: "#FF8FB8" },
    scena: "Valentine's Day version of this scene: soft pink and rose light, floating glowing hearts, rose petals, romantic warm lanterns",
    medaglione: "for Valentine's Day, adorned with red roses and small glowing hearts",
  },
  {
    id: "carnevale", nome: "Carnevale delle costellazioni", pasqua: [-56, -47], priorita: 10, daily: "arte",
    luce: "#B45CFF", accento: "#7CE0FF", effetto: { tipo: "coriandoli", colore: "#FFD36B" },
    scena: "Venetian carnival version of this scene: colorful confetti, streamers, masquerade masks and festive banners, vivid purple, teal and gold",
    medaglione: "for the Venetian carnival, with colorful confetti, ribbons and feathers",
  },
  {
    id: "pasqua", nome: "Primavera di Pasqua", pasqua: [-7, 1], priorita: 10,
    luce: "#9BE37C", accento: "#FFD9F0", effetto: { tipo: "petali", colore: "#FFD1E8" },
    scena: "Easter spring version of this scene: blooming pink cherry blossoms, fresh green leaves, pastel painted eggs, soft spring light",
    medaglione: "for Easter, wreathed in spring blossoms and pastel painted eggs",
  },
  {
    id: "ferragosto", nome: "Notte delle stelle cadenti", da: "08-08", a: "08-20", priorita: 10, daily: "mare",
    luce: "#3FB6FF", accento: "#FFE7A3", effetto: { tipo: "stelle", colore: "#FFF4C9" },
    scena: "Summer night version of this scene: many shooting stars across a clear summer sky, warm sea breeze, lanterns and seashells, Mediterranean night",
    medaglione: "for a Mediterranean summer night, with seashells and a shooting star",
  },
  {
    id: "halloween", nome: "Notte di Halloween", da: "10-25", a: "11-02", priorita: 10, daily: "miti",
    luce: "#FF7A1A", accento: "#FFB347", effetto: { tipo: "foglie", colore: "#FF9A3C" },
    scena: "Halloween version of this scene: carved glowing jack-o'-lanterns, autumn leaves, wisps of mist, bats against a big orange moon, spooky but friendly",
    medaglione: "for Halloween, with small carved pumpkins, autumn leaves and a crescent moon",
  },
];

// Periodi che cambiano solo il tema del Daily, senza tema della Home.
const SOLO_DAILY = [["01-07", "01-31", "inverno"], ["06-20", "08-31", "mare"]];

const PREPARA_GIORNI = 21; // quanto prima si preparano le immagini
const MOSTRA_PRIMA_ORE = 72; // quanto prima il gioco scarica il tema (così il primo giorno è già pronto)
const TENTATIVI = 4;

export const romaGiorno = (d) => d.toLocaleDateString("sv-SE", { timeZone: "Europe/Rome" }); // AAAA-MM-GG
const piuGiorni = (giorno, n) => { const x = new Date(giorno + "T12:00:00Z"); x.setUTCDate(x.getUTCDate() + n); return x.toISOString().slice(0, 10); };

/** Pasqua (calendario gregoriano) dell'anno, come AAAA-MM-GG. */
export function pasqua(a) {
  const x = a % 19, b = Math.floor(a / 100), c = a % 100, d = Math.floor(b / 4), e = b % 4, f = Math.floor((b + 8) / 25);
  const g = Math.floor((b - f + 1) / 3), h = (19 * x + b - d - g + 15) % 30, i = Math.floor(c / 4), k = c % 4;
  const l = (32 + 2 * e + 2 * i - h - k) % 7, m = Math.floor((x + 11 * h + 22 * l) / 451);
  const mese = Math.floor((h + l - 7 * m + 114) / 31), giorno = ((h + l - 7 * m + 114) % 31) + 1;
  return `${a}-${String(mese).padStart(2, "0")}-${String(giorno).padStart(2, "0")}`;
}

/** Mezzanotte di Roma di quel giorno, come istante ISO (tiene conto dell'ora legale). */
export function mezzanotteRoma(giorno) {
  const prova = new Date(giorno + "T00:00:00Z");
  const nome = new Intl.DateTimeFormat("en-US", { timeZone: "Europe/Rome", timeZoneName: "shortOffset" })
    .formatToParts(prova).find((p) => p.type === "timeZoneName")?.value || "GMT+1";
  const m = /GMT([+-]\d+)(?::(\d+))?/.exec(nome);
  const ore = m ? +m[1] : 1, minuti = m && m[2] ? +m[2] * Math.sign(ore || 1) : 0;
  return new Date(prova.getTime() - (ore * 60 + minuti) * 60000).toISOString();
}

/** L'occasione di quell'anno: id unico (es. natale-2026), primo e ultimo giorno (compresi). */
export function istanza(f, anno) {
  let inizio, fine;
  if (f.pasqua) {
    const p = pasqua(anno);
    inizio = piuGiorni(p, f.pasqua[0]);
    fine = piuGiorni(p, f.pasqua[1]);
  } else {
    inizio = `${anno}-${f.da}`;
    fine = `${f.a < f.da ? anno + 1 : anno}-${f.a}`;
  }
  return { festa: f, id: `${f.id}-${anno}`, inizio, fine, dal: mezzanotteRoma(inizio), al: mezzanotteRoma(piuGiorni(fine, 1)) };
}

/** Le occasioni che toccano i giorni da «oggi» a «oggi + giorni». */
export function occasioni(oggi, giorni = 0) {
  const anno = +oggi.slice(0, 4), limite = piuGiorni(oggi, giorni), out = [];
  for (const a of [anno - 1, anno, anno + 1]) for (const f of FESTE) {
    const x = istanza(f, a);
    if (x.fine >= oggi && x.inizio <= limite) out.push(x);
  }
  return out.sort((x, y) => x.inizio.localeCompare(y.inizio));
}

/** Tema del Daily per quel giorno nelle occasioni (null = settimana normale). */
export function temaDailyOccasione(giorno) {
  const oggi = occasioni(giorno).filter((x) => x.festa.daily).sort((x, y) => y.festa.priorita - x.festa.priorita);
  if (oggi.length) return oggi[0].festa.daily;
  const md = giorno.slice(5);
  for (const [da, a, id] of SOLO_DAILY) if (md >= da && md <= a) return id;
  return null;
}

/** Cosa chiedere a FLUX per un posto del tema. */
export function richiesta(f, posto) {
  if (posto.startsWith("scena_")) {
    return { prompt: `${f.scena}. ${STILE_SCENA}`, larghezza: 768, altezza: 768, forza: 0.78, base: posto.slice(6) };
  }
  const cosa = MEDAGLIONI[posto.slice(11)];
  return { prompt: `${cosa[0].toUpperCase() + cosa.slice(1)} ${f.medaglione}. ${STILE_MEDAGLIONE}`, larghezza: 512, altezza: 512 };
}

/** Temi da dare al gioco adesso: pronti, non sospesi, in corso o in arrivo entro 3 giorni. */
export function temiPubblici(m, ora = Date.now(), lingua = "it") {
  const out = [];
  const nomi = lingua !== "it" && Object.hasOwn(nomiFeste, lingua) ? nomiFeste[lingua] : {};
  for (const [id, t] of Object.entries(m.temi || {})) {
    if (t.stato !== "pronto" || t.sospeso) continue;
    if (Date.parse(t.al) <= ora || Date.parse(t.dal) > ora + MOSTRA_PRIMA_ORE * 3600000) continue;
    const nome = Object.hasOwn(nomi, t.festa) ? nomi[t.festa] : t.nome;
    out.push({ id, nome, dal: t.dal, al: t.al, priorita: t.priorita, luce: t.luce, accento: t.accento, effetto: t.effetto, immagini: t.immagini });
  }
  return out;
}

/** Impronte delle immagini dei temi (per non cancellarle nella pulizia del Durable Object). */
export function immaginiTemi(m) {
  const out = [];
  for (const t of Object.values(m.temi || {})) {
    for (const v of Object.values(t.immagini || {})) out.push(v);
    for (const l of Object.values(t.lavori || {})) if (l && l.ultima) out.push(l.ultima);
  }
  return out;
}

/** Operazioni sul Durable Object (manifesto.temi). Restituisce [azione per il registro, errore]. */
export function operaTemi(m, percorso, b, ora) {
  m.temi = m.temi || {};
  const t = m.temi[b.id];
  if (percorso === "/temi-nuovo") {
    if (t) return [null, null];
    m.temi[b.id] = { ...b.tema, stato: "preparazione", immagini: {}, lavori: {}, creato: ora };
    return ["tema " + b.id + " in preparazione", null];
  }
  if (!t) return [null, "non trovato"];
  if (percorso === "/temi-lavoro") {
    t.lavori = t.lavori || {};
    if (b.lavoro === null) delete t.lavori[b.posto];
    else t.lavori[b.posto] = { ...(t.lavori[b.posto] || {}), ...b.lavoro };
    return [null, null];
  }
  if (percorso === "/temi-immagine") {
    t.immagini[b.posto] = b.impronta;
    if (t.lavori) delete t.lavori[b.posto];
    const pronto = POSTI.every((p) => t.immagini[p]);
    if (pronto && t.stato !== "pronto") { t.stato = "pronto"; t.pronto = ora; return ["tema " + b.id + " pronto (tutte le immagini fatte da FLUX)", null]; }
    return [null, null];
  }
  if (percorso === "/temi-azione") {
    if (b.azione === "sospendi") { t.sospeso = true; return ["tema " + b.id + " sospeso", null]; }
    if (b.azione === "riattiva") { delete t.sospeso; return ["tema " + b.id + " riattivato", null]; }
    if (b.azione === "rifai") {
      const posti = POSTI.includes(b.posto) ? [b.posto] : POSTI;
      for (const p of posti) { delete t.immagini[p]; if (t.lavori) delete t.lavori[p]; }
      t.stato = "preparazione";
      return ["tema " + b.id + ": da rifare " + (b.posto || "tutto"), null];
    }
    return [null, "azione non valida"];
  }
  return [null, "non trovato"];
}

/** Toglie i temi finiti da più di 30 giorni (l'anno dopo si rifanno nuovi). */
export function pulisciTemi(m, ora = Date.now()) {
  for (const [id, t] of Object.entries(m.temi || {})) if (Date.parse(t.al) < ora - 30 * 86400000) delete m.temi[id];
}

function base64(buf) {
  const b = new Uint8Array(buf);
  let s = "";
  for (let i = 0; i < b.length; i += 0x8000) s += String.fromCharCode.apply(null, b.subarray(i, i + 0x8000));
  return btoa(s);
}

/** Controllo automatico: l'immagine contiene scritte? Se il modello non c'è o non risponde, passa. */
export async function haScritte(env, dati) {
  if (!env.AI) return false;
  const url = "data:image/jpeg;base64," + base64(dati);
  const domanda = "Look at this image. Does it contain any written text, letters, words, numbers or signatures? Answer only YES or NO.";
  for (const modello of MODELLI_VISTA_APERTI) {
    try {
      const r = await env.AI.run(modello, { messages: [{ role: "user", content: [{ type: "text", text: domanda }, { type: "image_url", image_url: { url } }] }], max_tokens: 5, temperature: 0 });
      const t = testoRisposta(r).toUpperCase();
      if (t.startsWith("YES")) return true;
      if (t.startsWith("NO")) return false;
    } catch (e) { console.log("TEMI_CONTROLLO", modello, String(e)); }
  }
  return false;
}

/**
 * Un passo del lavoro automatico (lo chiama il cron ogni 15 minuti). Al massimo una richiesta nuova a
 * FLUX per giro, così il pod di Mira non sente il peso. Restituisce cosa ha fatto (per i log e le prove).
 * dip = { manifesto(), opera(percorso, corpo), salvaImmagine(posto, id, dati, tipo), immaginePod(corpo), originale(nome) }
 */
export async function passoTemi(env, dip, ora = Date.now()) {
  const oggi = romaGiorno(new Date(ora));
  let m = await dip.manifesto();
  // 1. le occasioni delle prossime 3 settimane hanno la loro voce
  for (const x of occasioni(oggi, PREPARA_GIORNI)) {
    if (m.temi && m.temi[x.id]) continue;
    const f = x.festa;
    m = await dip.opera("/temi-nuovo", { id: x.id, tema: { festa: f.id, nome: f.nome, dal: x.dal, al: x.al, priorita: f.priorita, luce: f.luce, accento: f.accento, effetto: f.effetto } });
  }
  // 2. il primo posto mancante del tema più vicino
  const daFare = Object.entries(m.temi || {})
    .filter(([, t]) => t.stato === "preparazione" && Date.parse(t.al) > ora)
    .sort(([, a], [, b]) => Date.parse(a.dal) - Date.parse(b.dal));
  for (const [id, t] of daFare) {
    const f = FESTE.find((x) => x.id === t.festa);
    if (!f) continue;
    for (const posto of POSTI) {
      if (t.immagini && t.immagini[posto]) continue;
      const lav = (t.lavori || {})[posto] || {};
      if ((lav.tentativi || 0) >= TENTATIVI && !lav.lavoro) {
        // dopo 4 tentativi con scritte si tiene l'ultima immagine (meglio di niente) e si va avanti
        if (lav.ultima) { await dip.opera("/temi-immagine", { id, posto, impronta: lav.ultima }); return { id, posto, fatto: "tenuta l'ultima" }; }
        continue;
      }
      let r;
      if (lav.lavoro) r = await dip.immaginePod({ lavoro: lav.lavoro });
      else {
        const q = richiesta(f, posto);
        const corpo = { prompt: q.prompt, larghezza: q.larghezza, altezza: q.altezza, riscrivi: false, seme: Math.floor(Math.random() * 2 ** 31) };
        if (q.base) {
          const orig = await dip.originale(q.base);
          if (!orig) return { id, posto, fatto: "originale non scaricato" };
          corpo.base = base64(orig);
          corpo.forza = q.forza;
        }
        r = await dip.immaginePod(corpo);
      }
      if (r.status === 202) { await dip.opera("/temi-lavoro", { id, posto, lavoro: { lavoro: r.lavoro } }); return { id, posto, fatto: "in coda" }; }
      if (r.status !== 200 || !r.immagine) {
        // pod spento o errore: si riprova al prossimo giro (un lavoro perso si richiede da capo)
        if (lav.lavoro) await dip.opera("/temi-lavoro", { id, posto, lavoro: { lavoro: null } });
        return { id, posto, fatto: "pod non disponibile", errore: r.errore };
      }
      const dati = Uint8Array.from(atob(r.immagine), (c) => c.charCodeAt(0));
      const impronta = await dip.salvaImmagine(dati);
      if (await haScritte(env, dati)) {
        await dip.opera("/temi-lavoro", { id, posto, lavoro: { lavoro: null, tentativi: (lav.tentativi || 0) + 1, ultima: impronta } });
        return { id, posto, fatto: "scritte trovate, si rifà" };
      }
      await dip.opera("/temi-immagine", { id, posto, impronta });
      return { id, posto, fatto: "immagine pronta" };
    }
  }
  return { fatto: "niente da fare" };
}
