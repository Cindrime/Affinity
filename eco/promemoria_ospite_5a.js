import base from './promemoria_ospite_5a.json' with {type:'json'};

// Il contatore locale serve solo al suggerimento, mai per assegnare premi.
export function suggerimento(config, partite) {
  if (config?.version !== 1 || config.attivo !== true ||
      !Number.isSafeInteger(config.soglia) || config.soglia < 1 ||
      partite !== config.soglia) return null;
  return config.testi;
}

export async function promemoriaOspite(req, st) {
  if (req.method !== 'GET') return new Response(null,{status:405});
  const conteggio = new URL(req.url).searchParams.get('partite');
  if (!/^(0|[1-9]\d{0,8})$/.test(conteggio)) return new Response(null,{status:400});
  let promemoria = null;
  if (!req.headers.has('authorization') && Number(conteggio) === base.soglia) {
    const stato = await st.get('promemoria-ospite:v1');
    promemoria = suggerimento({...base,attivo:stato?.attivo ?? base.attivo},Number(conteggio));
  }
  return Response.json({promemoria},{headers:{'cache-control':'no-store'}});
}
