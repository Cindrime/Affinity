import base from './manutenzione.json' with {type:'json'};
const key='cfg:manutenzione';
function iso(s) {
  if(typeof s!=='string'||!/^\d{4}-\d\d-\d\dT\d\d:\d\d$/.test(s)) return null;
  const data=new Date(s+'Z');
  return Number.isFinite(+data) && data.toISOString().slice(0,16)===s?s:null;
}

export async function avviso(st,ora) {
  const v=await st.get(key)??base;
  if(v.version!==1 || v.attivo!==true || !iso(v.inizio) || !iso(v.fine)) return null;
  const inizio=v.inizio+'Z', fine=v.fine+'Z';
  return Date.parse(inizio)<=ora && ora<Date.parse(fine)?{inizio,fine,testi:base.testi}:null;
}

export async function pannelloManutenzione(req,st,token) {
  const u=new URL(req.url);
  if(!token || u.searchParams.get('k')!==token) return new Response(null,{status:403});
  if(req.method==='POST'){
    if(req.headers.get('origin')!==u.origin) return new Response(null,{status:403});
    const f=await req.formData().catch(()=>null);
    const inizio=iso(f?.get('inizio')),fine=iso(f?.get('fine')),attivo=f?.has('attivo');
    if(!f || (attivo && (!inizio || !fine || fine<=inizio))) return Response.json({errore:'periodo'},{status:400});
    await st.put(key,{version:1,attivo,inizio,fine,risposte:!f.has("soloAvviso")});
    return Response.redirect(req.url,303);
  }
  if(req.method!=='GET') return new Response(null,{status:405});
  const v=await st.get(key)??base;
  return new Response(`<meta charset=utf-8><h1>Manutenzione</h1><form method=post>
    <label>Inizio UTC <input type=datetime-local name=inizio value="${iso(v.inizio)??''}"></label>
    <label>Fine UTC <input type=datetime-local name=fine value="${iso(v.fine)??''}"></label>
    <label><input type=checkbox name=attivo ${v.attivo===true?'checked':''}>Mostra avviso durante la manutenzione</label>
    <label><input type=checkbox name=soloAvviso ${v.risposte===false?"checked":""}>Solo avviso, lascia accessibili le letture pubbliche</label>
    <button>Salva</button></form>`,{headers:{'content-type':'text/html; charset=utf-8','cache-control':'no-store','referrer-policy':'no-referrer'}});
}

const letture = new Set(['eventi','daily','casi','categorie','difficolta','enigmi','enigmi-amati',
  'enigmi-categoria','enigmi-conta','enigmi-uno','annuncio','frase-del-giorno','caso-settimana',
  'promemoria-ospite','stagioni','novita','consigli-caricamento'].map(nome => '/api/'+nome));

export async function verificaAvviso(req,url,env) {
  if (req.method !== 'GET' || !letture.has(url.pathname)) return;
  const ut = env.UTENTI.get(env.UTENTI.idFromName('utenti'));
  const lingua = url.searchParams.get('lingua') || url.searchParams.get('lang') ||
    req.headers.get('accept-language') || 'it';
  const r = await ut.fetch(new Request('https://interno/manutenzione-int',
    {headers:{'accept-language':lingua.slice(0,80).replace(/[^A-Za-z-].*$/s,'')}}));
  if (r.status === 503) return r;
}

export async function rispostaManutenzione(req,st,ora) {
  const m = await avviso(st,ora);
  if (!m || (await st.get(key))?.risposte === false) return new Response(null,{status:204});
  const codice = req.headers.get('accept-language')?.toLowerCase().split('-')[0];
  const lingua = codice === 'pt' ? 'pt-BR' : codice;
  const messaggio = Object.hasOwn(m.testi,lingua) ? m.testi[lingua] : m.testi.it;
  return Response.json({codice:'manutenzione',errore:messaggio,fine:m.fine},
    {status:503,headers:{'cache-control':'no-store','retry-after':String(Math.ceil((Date.parse(m.fine)-ora)/1000))}});
}
