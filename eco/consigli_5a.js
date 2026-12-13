import base from './consigli_5a.json' with {type:'json'};

export async function consigliCaricamento(req,st) {
  if (req.method !== 'GET') return new Response(null,{status:405});
  const stato = await st.get('consigli-caricamento:v1') ?? base;
  const consigli = stato.attivo === true && base.version === 1 ? base.consigli : [];
  return Response.json({consigli},{headers:{'cache-control':'no-store'}});
}
