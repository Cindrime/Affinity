import base from './frase_giorno_5a.json' with {type:'json'};
const roma=new Intl.DateTimeFormat('sv-SE',{timeZone:'Europe/Rome'});
export function scegliFrase(ora,codice) {
  const giorno=roma.format(ora);
  const indice=Date.parse(giorno+'T00:00:00Z')/86400000;
  const riga=base.frasi[(indice%60+60)%60];
  const l=String(codice).toLowerCase().split('-')[0];
  const lingua=l==='pt'?'pt-BR':Object.hasOwn(riga,l)?l:'it';
  return {giorno,lingua,frase:riga[lingua]};
}
export async function fraseGiorno(req,st,ora) {
  if(req.method!=='GET') return Response.json({errore:'metodo_non_consentito'},{status:405,headers:{Allow:'GET'}});
  if((await st.get('cfg:frase-giorno:v1'))?.attivo===false)
    return Response.json({errore:'non_trovato'},{status:404,headers:{'cache-control':'no-store'}});
  return Response.json(scegliFrase(ora,new URL(req.url).searchParams.get('lingua')),{headers:{'cache-control':'no-store'}});
}
