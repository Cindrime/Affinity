import {caso_settimana_5a as base} from './cataloghi_lotti_5a.js';
import {romaGiorno} from './temi_feste.js';

export function sceltaSettimanale(ora) {
  // Solo date civili italiane, così la settimana del cambio d’ora vale sempre sette giorni.
  const giorni = (Date.parse(romaGiorno(new Date(ora))) - Date.parse(base.lunedi))/86400000;
  if (base.version !== 1 || !Number.isInteger(giorni) || giorni < 0 || !base.ciclo.length) return null;
  return base.ciclo[Math.floor(giorni/7) % base.ciclo.length];
}

export async function casoSettimana(req,st,env,ora) {
  if (req.method !== 'GET') return new Response(null,{status:405});
  const risposta = caso => Response.json({caso},{headers:{'cache-control':'no-store'}});
  const stato = await st.get('caso-settimana:v1') ?? base;
  const titoli = sceltaSettimanale(ora);
  if (stato.attivo !== true || !titoli) return risposta(null);
  const rac = env.RACCOLTA.get(env.RACCOLTA.idFromName('principale'));
  const r = await rac.fetch(new Request('https://interno/api/casi?grezzo=1'));
  if (!r.ok) return risposta(null);
  const {casi} = await r.json();
  const caso = casi.find(c => c.titolo === titoli.it && /^caso-\d+$/.test(c.id));
  return risposta(caso ? {id:caso.id,titoli} : null);
}
