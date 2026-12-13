import {salvaRegole} from './registro_regole.js';
// Pubblicità gentili di Allusive (dicembre 2026, piano approvato da Andrei l'8/12).
// - Video con premio solo quando li sceglie il giocatore (monete, indizio extra, scudo serie, doppio premio Daily, ruota),
//   con un tetto al giorno. Restano anche per chi ha comprato «Togli pubblicità».
// - Interstiziali (a tutto schermo, tra una partita e l'altra) molto rari: mai nel Daily, nella Classificata o durante
//   una partita, niente nei primi giorni di un giocatore nuovo, niente subito dopo un video con premio.
//   Partono solo dal giorno scelto dall'admin (al lancio: una settimana dopo).
// - Niente banner.
// - «Togli pubblicità»: acquisto unico (App Store), toglie gli interstiziali per sempre.
// Tutto si cambia dal pannello admin senza una nuova build: le regole stanno in «cfg:pubblicita» (Durable Object Utenti).

export const PRODOTTO_SENZA_PUBBLICITA = "allusive_senza_pubblicita";
export const chiaveSenzaPubblicita = (uid) => "nopub:" + uid;

export const PREDEFINITE = {
  // INTERRUTTORE GENERALE «Guadagni» (8/12, Andrei: niente partita IVA per ora): spento = niente pubblicità
  // e niente acquisti con soldi veri, tutto nascosto nell'app e rifiutato dal server. Spento di base.
  guadagni: false,
  // video con premio
  video: true, // interruttore generale dei video con premio
  videoAlGiorno: 6, // tetto di tutti i video con premio insieme (negozio, indizio, scudo, Daily, ruota)
  videoMonete: 25, // monete per un video nel negozio
  premioIndizio: true, // indizio extra in partita (mai nel Daily)
  premioScudo: true, // uno scudo serie al giorno (la «vita» del Daily)
  premioDoppioDaily: true, // dopo il Daily vinto: raddoppia le monete con un video
  premioRuota: true, // un giro della Ruota delle stelle al giorno
  // interstiziali
  interstiziali: false, // acceso dall'admin
  interstizialiDal: "", // AAAA-MM-GG: prima di questo giorno niente interstiziali (lancio + 7 giorni)
  ogniPartite: 5, // al massimo 1 ogni N partite finite
  minutiTra: 4, // minimo di minuti tra due interstiziali
  giorniNuovo: 3, // niente interstiziali nei primi N giorni di un giocatore nuovo
  maxGiorno: 6, // massimo di interstiziali al giorno
  saltaDopoVideo: true, // se ha appena visto un video con premio, il prossimo interstiziale salta
  // offerta «Togli pubblicità»
  senzaPubblicita: true, // l'offerta si vede nel negozio
  prezzoSenzaPubblicita: "2,99 €", // prezzo mostrato finché l'App Store non dà il suo (quello vero si cambia in App Store Connect)
};

const LIMITI = {
  videoAlGiorno: [0, 20], videoMonete: [0, 200], ogniPartite: [2, 30], minutiTra: [1, 120], giorniNuovo: [0, 30], maxGiorno: [0, 20],
};
const SI_NO = ["guadagni", "video", "premioIndizio", "premioScudo", "premioDoppioDaily", "premioRuota", "interstiziali", "saltaDopoVideo", "senzaPubblicita"];

export function completa(c) {
  return { ...PREDEFINITE, ...(c || {}) };
}

// Controlla e applica le modifiche dell'admin; restituisce { regole } oppure { errore }
export function applica(prima, b) {
  const v = completa(prima);
  for (const k of SI_NO) if (b[k] != null) v[k] = !!b[k];
  for (const [k, [min, max]] of Object.entries(LIMITI)) if (b[k] != null) {
    const n = Math.floor(+b[k]);
    if (!Number.isFinite(n) || n < min || n > max) return { errore: `Valore non valido per ${k}: da ${min} a ${max}.` };
    v[k] = n;
  }
  if (b.interstizialiDal != null) {
    const d = String(b.interstizialiDal).trim();
    if (d && !/^\d{4}-\d{2}-\d{2}$/.test(d)) return { errore: "Data non valida: usa AAAA-MM-GG." };
    v.interstizialiDal = d;
  }
  if (b.prezzoSenzaPubblicita != null) {
    const p = String(b.prezzoSenzaPubblicita).replace(/[<>\u0000-\u001f]/g, "").trim().slice(0, 16);
    if (!p) return { errore: "Scrivi un prezzo." };
    v.prezzoSenzaPubblicita = p;
  }
  return { regole: v };
}

// POST /api/acc/admin-pubblicita (solo dal worker, con il token admin): legge o cambia le regole
export async function admin(cx, b) {
  const { st, ora } = cx;
  const prima = await st.get("cfg:pubblicita");
  const cambia = Object.keys(b || {}).some((k) => k !== "chi");
  if (!cambia) return J({ regole: completa(prima) });
  const r = applica(prima, b);
  if (r.errore) return J({ errore: r.errore }, 400);
  const audit = [...((prima && prima.audit) || []), { t: new Date(ora).toISOString(), chi: cx.nick }].slice(-30);
  await st.transaction(tx=>salvaRegole(tx,"cfg:pubblicita", { ...r.regole, audit },'pubblicita',PREDEFINITE));
  return J({ ok: true, regole: r.regole });
}

// Regole per l'app (GET /api/pubblicita): senza registro delle modifiche
export async function pubbliche(st) {
  const c = completa(await st.get("cfg:pubblicita"));
  delete c.audit;
  return c;
}

// Guadagni accesi? (pubblicità e acquisti con soldi veri)
export async function guadagniAccesi(st) {
  return completa(await st.get("cfg:pubblicita")).guadagni === true;
}

// GET /api/acc/pubblicita-stato: se questo giocatore ha comprato «Togli pubblicità»
export async function stato(cx) {
  const p = await cx.st.get(chiaveSenzaPubblicita(cx.uid));
  return J({ senzaPubblicita: !!p, dal: p ? p.t : null });
}

const J = (o, st = 200) => new Response(JSON.stringify(o), { status: st, headers: { "content-type": "application/json" } });
