import {promemoria_daily_5a as base} from './cataloghi_lotti_5a.js';

const roma = new Intl.DateTimeFormat('sv-SE',{timeZone:'Europe/Rome'});
export async function promemoriaDaily(st, utente, ora) {
  if (base.version !== 1) return;
  const {id,creato,lingua} = utente;
  if (!id || id.startsWith('bot:') || !Number.isFinite(Date.parse(creato))) return;
  const oggi = roma.format(ora);
  if (roma.format(Date.parse(creato)) >= oggi) return;
  // Sottrazione sul calendario civile per i giorni di 23 e 25 ore.
  const ieri = new Date(Date.parse(oggi+'T00:00:00Z')-86400000).toISOString().slice(0,10);
  const chiave = 'promemoria-daily:'+id;
  await st.transaction(async tx=>{
    if (await tx.get(chiave) === oggi || (await tx.get('cfg:posta-daily:v1') ?? base).attivo === false) return;
    const n = (await tx.get('d:'+id))?.dati?.nativa;
    if (!n || [ieri,oggi].some(g=>n.ultimaDaily===g || Object.hasOwn(n.giorniDaily ?? {},g))) return;
    const posta = await tx.get('r:'+id) ?? [];
    if (posta.length >= 50) return;
    const l = lingua==='pt'?'pt-BR':lingua;
    const messaggio = Object.hasOwn(base.testi,l)?base.testi[l]:base.testi.it;
    posta.push({id:'daily-'+oggi,quando:new Date(ora).toISOString(),messaggio,
      monete:0,gettoni:0,scudi:0,oggetto:''});
    await tx.put('r:'+id,posta);
    await tx.put(chiave,oggi);
  });
}
