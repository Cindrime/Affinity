const lista = x => Array.isArray(x) ? x : [];
const campi = (o,nomi) => Object.fromEntries(nomi.filter(k=>
  ['string','boolean','number'].includes(typeof o?.[k])).map(k=>[k,o[k]]));

// Nessun identificativo in ingresso. L'unico profilo è quello della sessione.
export async function esportaGiocatore(st,sessione) {
  const {id,u} = sessione;
  const dati = await st.get(['d:'+id,'badge6:'+id]);
  const n = dati.get('d:'+id)?.dati?.nativa ?? {};
  const c = dati.get('badge6:'+id) ?? {};
  const badge = xs => lista(xs).filter(x=>typeof x==='string' && /^badge_[a-z0-9_]+$/.test(x));
  const storico = lista(n.storico).filter(x=>typeof x?.id==='string').slice(0,150)
    .map(x=>campi(x,['id','p','r','i','t','s','m','q','b']));
  return Response.json({
    version:1,
    profilo:campi(u,['id','nick','nome','email','creato','lingua','provider']),
    badge:{posseduti:badge(n.posseduti),inviati:badge(c.inviati)},
    partite:{...campi(n,['partite','vittorie','record','punti']),storico}
  },{headers:{'cache-control':'private, no-store','content-disposition':'attachment; filename="allusive.json"',
    'x-content-type-options':'nosniff'}});
}
