import {romaGiorno} from './temi_feste.js';

async function primiDieci(st, mese) {
  const prefix = 'pm:'+mese+':';
  const punteggi = [...await st.list({prefix})].filter(([,v]) => Number.isSafeInteger(v) && v >= 0);
  punteggi.sort((a,b) => b[1]-a[1]);
  const primi = [];
  for (let i=0; i<punteggi.length && primi.length<10; i+=20) {
    const gruppo = punteggi.slice(i,i+20);
    const chiavi = gruppo.map(([k]) => 'u:'+k.slice(prefix.length));
    const utenti = await st.get(chiavi);
    for (const [j, [,punti]] of gruppo.entries()) {
      const u = utenti.get(chiavi[j]);
      if (!u || u.bloccato || typeof u.nick !== 'string' || !u.nick) continue;
      primi.push({pos:primi.length+1,nick:u.nick,punti});
      if (primi.length === 10) break;
    }
  }
  return primi;
}

export async function archivioStagioni(req,st,ora) {
  if (req.method !== 'GET') return new Response(null,{status:405});
  const q = new URL(req.url).searchParams;
  const pagina = q.get('pagina') ?? '1', limite = q.get('limite') ?? '3';
  if (!/^[1-9]\d{0,6}$/.test(pagina) || !/^[1-5]$/.test(limite)) return new Response(null,{status:400});
  const headers = {'cache-control':'no-store'};
  const stagioni = [];
  if ((await st.get('archivio-stagioni:v1'))?.attivo !== true)
    return Response.json({stagioni,totale:0},{headers});
  const corrente = romaGiorno(new Date(ora)).slice(0,7);
  const prefix = 'sgChiusa:';
  const mesi = [...await st.list({prefix,reverse:true})]
    .filter(([,chiusa]) => chiusa === true)
    .map(([k]) => k.slice(prefix.length))
    .filter(m => /^\d{4}-(0[1-9]|1[0-2])$/.test(m) && m < corrente);
  const inizio = (Number(pagina)-1)*Number(limite);
  for (const mese of mesi.slice(inizio,inizio+Number(limite))) {
    stagioni.push({mese,primi:await primiDieci(st,mese)});
  }
  return Response.json({stagioni,totale:mesi.length},{headers});
}
