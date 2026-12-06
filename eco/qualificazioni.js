import {esisteRivale} from "./rivali.js";
import {muoviTxn} from "./ledger.js";

export const QUOTA_QUALIFICAZIONE = 100;
export const POSTI_QUALIFICAZIONE = 8;
const oreRoma = new Intl.DateTimeFormat("sv-SE", {timeZone:"Europe/Rome", hour:"2-digit", hourCycle:"h23"});
const giornoRoma = new Intl.DateTimeFormat("sv-SE", {timeZone:"Europe/Rome"});
const data = ora => new Date(ora).toISOString();
const giornoMs = 86400000;
export const prenotazione = (settimana, uid) => "qualifica:" + settimana + ":" + uid;
export const ingressoGratis = uid => "qualifica-gratis:" + uid;

export function orariQualificazioni(ora) {
  const oggi = new Date(giornoRoma.format(new Date(ora)) + "T12:00:00Z");
  const lunedi = +oggi - (oggi.getUTCDay()+6)%7 * giornoMs;
  const orari = [];
  for (const [giorno, oraLocale] of [[2,21],[4,21],[5,16],[6,21]]) {
    const utc = lunedi + giorno * giornoMs + (oraLocale - 12) * 3600000;
    const inizio = utc - (Number(oreRoma.format(new Date(utc))) - oraLocale) * 3600000;
    if (inizio > ora) orari.push({fascia:"qual" + data(utc).slice(0,10).replaceAll("-",""),
      settimana:data(lunedi).slice(0,10), inizio:data(inizio)});
  }
  return orari;
}

export async function rimborsaQualificazione(txn, t, g, ora) {
  if (g.quotaPagata) await muoviTxn(txn,g.id,{chiave:"q-rimborso:"+g.movimento,
    tipo:"torneo-rimborso",monete:g.quotaPagata,rif:t.id},ora);
  if (g.gratis) await txn.put(ingressoGratis(g.id),true);
  await txn.delete(prenotazione(t.qualificazione,g.id));
}

// Se vince un rivale simulato tiene il suo ticket (gli serve per la finale), ma ticket e ingresso
// gratuito vanno comunque anche al primo giocatore vero: nessuno perde il premio per colpa di un rivale.
export async function premiaQualificazione(txn,t,classifica,veri=classifica) {
  const vincitore = classifica.find(g=>g.punti>0);
  const umano = veri.find(g=>g.punti>0);
  for (const g of new Set([vincitore, umano].filter(Boolean))) {
    if (!(await esisteRivale(txn,g.id) || await txn.get("u:"+g.id))) continue;
    const k = "ticket-weekend:"+g.id;
    const ticket = await txn.get(k) || [];
    if (!ticket.includes(t.id)) await txn.put(k,[...ticket,t.id]);
    await txn.put(ingressoGratis(g.id),true);
    const riga = classifica.find(x=>x.id===g.id);
    if (riga) riga.premioCircuito = "Ticket e prossimo ingresso gratuito";
  }
}
