import catalogo from "./premi_daily.json" with { type: "json" };
import { assegnaPremiDailyMensili } from "./premi_daily.js";
import { confermaRegaliDaily, regaliDailyInAttesa } from "./premi_daily_posta.js";

// Collega i badge mensili del Daily (4, 12 e 24 giorni risolti nel mese, senza monete) al server.
export const CHIAVE_PREMI_DAILY = "cfg:premi-daily:v1";
const roma = new Intl.DateTimeFormat("sv-SE", { timeZone: "Europe/Rome" });
const chiaveGiorni = id => "daily-risolti:" + id;
const acceso = async st => (await st.get(CHIAVE_PREMI_DAILY))?.attivo !== false;

// I giorni restano in un registro del server: lo storico salvato dall'app tiene solo le ultime 150 partite.
async function aggiungiGiorni(st, id, mese, nuovi) {
  return st.transaction(async tx => {
    const prima = await tx.get(chiaveGiorni(id));
    const giorni = new Set(prima?.mese === mese ? prima.giorni : []);
    const quanti = giorni.size;
    for (const g of nuovi) giorni.add(g);
    const tutti = [...giorni].sort();
    if (tutti.length > quanti) await tx.put(chiaveGiorni(id), { mese, giorni: tutti });
    return tutti;
  });
}

/** Daily di oggi risolto con la parola controllata dal server. */
export async function segnaDailyRisolto(st, id, ora) {
  const giorno = roma.format(ora);
  await aggiungiGiorni(st, id, giorno.slice(0, 7), [giorno]);
}

/** Assegna i badge raggiunti nel mese in corso. Si chiama quando il giocatore apre la Posta. */
export async function premiaDailyDelMese(st, id, ora) {
  if (!await acceso(st)) return;
  const giorno = roma.format(ora), mese = giorno.slice(0, 7);
  const storico = (await st.get("d:" + id))?.dati?.nativa?.storico;
  const risolti = (Array.isArray(storico) ? storico : [])
    .filter(x => x?.m === "daily" && x.r === true && typeof x.q === "string")
    .map(x => x.q.slice(0, 10))
    .filter(g => /^\d{4}-\d{2}-\d{2}$/.test(g) && g.startsWith(mese) && g <= giorno);
  const giorni = await aggiungiGiorni(st, id, mese, risolti);
  await assegnaPremiDailyMensili(st, {
    attivo: true, account: id, giorno, catalogo,
    esiti: giorni.map(g => ({ account: id, giorno: g, risolta: true, sospetto: "" })),
  });
}

/** Le lettere con i badge ancora da ritirare, nella lingua del giocatore. */
export async function lettereDaily(st, id, lingua) {
  const regali = await regaliDailyInAttesa(st, { attivo: await acceso(st), account: id });
  const l = lingua === "pt" ? "pt-BR" : lingua;
  const testo = Object.hasOwn(catalogo.testi, l) ? catalogo.testi[l] : catalogo.testi.it;
  return regali.flatMap(r => {
    const obiettivo = catalogo.obiettivi.find(o => o.id === r.oggetto);
    return obiettivo ? [{ ...r, punti: 0, gettoni: 0, scudi: 0, messaggio: testo.replace("{n}", obiettivo.soglia) }] : [];
  });
}

export async function confermaLettereDaily(st, id, ids) {
  await confermaRegaliDaily(st, { attivo: true, account: id, ids });
}
