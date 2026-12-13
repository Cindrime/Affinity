import {allarme_errori_5a as base} from './cataloghi_lotti_5a.js';

const key = 'ultimi-errori:v1';
const accesa = async st => base.version === 1 && Number.isSafeInteger(base.soglia) &&
  base.soglia > 0 && ((await st.get('allarme-errori:v1')) ?? base).attivo === true;
const recenti = (lista, ora) => (lista ?? []).filter(t => t > ora - 3600000 && t <= ora);

// Bastano gli ultimi N+1 istanti, anche se il registro raggruppa le eccezioni uguali.
export async function contaErrore(st,ora) {
  if (!await accesa(st)) return;
  await st.transaction(async tx => {
    const lista = recenti(await tx.get(key),ora);
    lista.push(ora);
    await tx.put(key,lista.slice(-(base.soglia+1)));
  });
}

export async function allarme(st,ora) {
  return await accesa(st) && recenti(await st.get(key),ora).length > base.soglia;
}

export async function avvisoErrori(env,token) {
  try {
    const rac = env.RACCOLTA.get(env.RACCOLTA.idFromName('principale'));
    const r = await rac.fetch(new Request('https://x/api/allarme-int',{headers:{'x-admin':token}}));
    if (r.ok && (await r.json()).attivo === true)
      return '<p role="alert">Attenzione, oltre '+base.soglia+' errori dell’app nell’ultima ora.</p>';
  } catch {
    // Il pannello deve restare accessibile anche se il contatore non risponde.
  }
  return '';
}
