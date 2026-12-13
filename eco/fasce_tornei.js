import {salvaRegole} from './registro_regole.js';
import {erroreRotta} from './errore_rotta.js';
import {orariQualificazioni} from "./qualificazioni.js";

const key = "cfg:fasce:v1";
const zone = {est:"America/New_York",ovest:"America/Los_Angeles",sud:"America/Sao_Paulo"};
export function regione(fuso) {
  if (typeof fuso !== "string" || !/^America\/[A-Za-z_/-]{1,60}$/.test(fuso)) return "roma";
  try {
    const nome = new Intl.DateTimeFormat("en",{timeZone:fuso}).resolvedOptions().timeZone;
    if (/^America\/(Argentina|Buenos_Aires|Brazil|Sao_Paulo|Montevideo|Santiago|Lima|Bogota|Caracas|La_Paz|Asuncion|Fortaleza|Recife|Manaus|Bahia|Cordoba|Mendoza|Rosario|Belem|Guayaquil|Cayenne|Paramaribo|Guyana|Punta_Arenas|Araguaina|Cuiaba|Maceio|Porto_Velho|Campo_Grande|Rio_Branco|Santarem|Boa_Vista|Noronha)(\/|$)/.test(nome)) return "sud";
    const hour = new Intl.DateTimeFormat("en-GB",{timeZone:nome,hour:"2-digit",hourCycle:"h23"}).format(Date.UTC(2026,0,15,12));
    return Number(hour)<=5 ? "ovest" : "est";
  } catch { return "roma"; }
}

export async function calendario(st,ora,fuso) {
  const cfg = await st.get(key);
  const gruppo = cfg?.versione===1 && cfg.attivo===true ? regione(fuso) : "roma";
  if (gruppo==="roma") return orariQualificazioni(ora);
  const timeZone = zone[gruppo];
  const giorno = new Intl.DateTimeFormat("sv-SE",{timeZone}).format(ora);
  const oggi = Date.parse(giorno+"T00:00Z");
  const lunedi = oggi - (new Date(oggi).getUTCDay()+6)%7*86400000;
  const ore = new Intl.DateTimeFormat("en-GB",{timeZone,hour:"2-digit",hourCycle:"h23"});
  // Il giorno civile del turno resta quello della competizione, anche se in UTC è già lunedì.
  return orariQualificazioni(lunedi).map(f=>{
    const mezzogiorno = Date.parse(f.inizio.slice(0,10)+"T12:00Z");
    const locale = new Date(mezzogiorno).getUTCDay()===6 ? 16 : 21;
    const inizio = new Date(mezzogiorno+(locale-Number(ore.format(mezzogiorno)))*3600000);
    return {...f,fascia:f.fascia+gruppo,gruppo,timeZone,inizio:inizio.toISOString()};
  }).filter(f=>Date.parse(f.inizio)>ora);
}

export async function impostazioni(st,req,b,token) {
  if (!token || req.headers.get("x-admin")!==token) return erroreRotta(403, {}, req);
  if (req.method==="POST") {
    const campo = b?.messaggi !== undefined ? "messaggi" : "attivo";
    if (typeof b?.[campo]!=="boolean") return new Response(null,{status:400});
    await st.transaction(async tx=>{
      const prima=await tx.get(key);
      const cfg=prima?.versione===1 ? prima : {versione:1,attivo:false};
      await salvaRegole(tx,key,{...cfg,[campo]:b[campo]},'fasce',{attivo:false,messaggi:false});
    });
  }
  return Response.json(await st.get(key) || {versione:1,attivo:false});
}
export async function pannello(ut,token,form) {
  const r=await ut.fetch(new Request("https://x/api/acc/admin-fasce",{headers:{"x-admin":token},
    ...(form?{method:"POST",body:JSON.stringify(form.has("messaggi") ? {messaggi:form.get("messaggi")==="1"} : {attivo:form.get("attivo")==="1"})}:{})}));
  if (!r.ok) return "Fasce non disponibili";
  const {attivo,messaggi}=await r.json();
  if (form?.has("messaggi")) return messaggi?"Messaggi fasce attivati":"Messaggi fasce disattivati";
  if (form) return attivo?"Fasce attivate":"Fasce disattivate";
  return '<form class=box method=post><h2>Qualificazioni regionali</h2><input type=hidden name=azione value=fasce><button name=attivo value="'+(attivo?'0">Disattiva':'1">Attiva')+' fasce regionali</button><button name=messaggi value="'+(messaggi?'0">Disattiva':'1">Attiva')+' messaggi nelle sei lingue</button></form>';
}

// Mantiene l'istante UTC originale e aggiunge il giorno civile del giocatore.
export async function orariLocali(st, fasce, fuso) {
  if (typeof fuso !== 'string' || !fuso || fuso.length > 80 ||
      (await st.get('cfg:orari-locali:v1'))?.attivo === false) return fasce;
  let formato;
  try {
    formato = new Intl.DateTimeFormat('sv-SE', {timeZone:fuso, dateStyle:'short', timeStyle:'short', hourCycle:'h23'});
  } catch {
    return fasce;
  }
  return fasce.map(f => ({...f, fusoLocale:formato.resolvedOptions().timeZone,
    inizioLocale:formato.format(Date.parse(f.inizio))}));
}
