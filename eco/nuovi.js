import {erroreRotta} from './errore_rotta.js';
import schemaJson from './nuovi.json' with {type:'json'};
import {piuGiorni} from './imbuto.js';
import {leggiRegola} from './regole_versionate_5a.js';
const schema = leggiRegola('nuovi', schemaJson);
const campi=Object.entries(schema.campi);
const valido=(v,min,max)=>Number.isInteger(v)&&v>=min&&v<=max;
export function valori(regole={}){
  return Object.fromEntries(campi.map(([k,[,base,min,max]])=>{
    const v=regole[k]?.valore;
    return [k,valido(v,min,max)?v:base];
  }));
}
export function verifica(b){
  return b?.version===schema.version && b.campi && Object.keys(b.campi).length>0 &&
    Object.keys(b.campi).every(k=>Object.hasOwn(schema.campi,k) && valido(b.campi[k],...schema.campi[k].slice(2)));
}
export function quadro(d){
  const righe=d.righe.filter(r=>r.giorno>=piuGiorni(d.oggi,-6)&&r.giorno<=d.oggi);
  const somma=(k,lista=righe)=>lista.reduce((s,r)=>s+(Number.isSafeInteger(r[k])?r[k]:0),0);
  const maturi=righe.filter(r=>r.g2Pronto);
  return '<section class=box><h2>Nuovi giocatori</h2>Oggi '+somma('inst',righe.filter(r=>r.giorno===d.oggi))+
    ' · Ultimi 7 giorni '+somma('inst')+' (browser '+somma('web')+', app '+(somma('inst')-somma('web'))+')'+' · Prima partita guidata terminata '+(somma('introV')+somma('introS'))+
    ' · Tornati il giorno dopo '+somma('g2',maturi)+' su '+somma('inst',maturi)+' con giornata conclusa</section>';
}
export async function pannello(req,env,token){
  const u=new URL(req.url);
  if(!token || u.searchParams.get('k')!==token) return erroreRotta(403);
  if(!env.ASPETTO) return erroreRotta(503);
  const archivio=env.ASPETTO.get(env.ASPETTO.idFromName('aspetto'));
  if(req.method==='POST'){
    if(req.headers.get('origin')!==u.origin) return erroreRotta(403);
    const f=await req.formData().catch(()=>null), b={version:schema.version,campi:{}};
    if (!f) return erroreRotta(400);
    for(const [k,v] of f){
      if(!Object.hasOwn(schema.campi,k)||!/^\d+$/.test(v)||k in b.campi) return erroreRotta(400);
      b.campi[k]=Number(v);
    }
    if(!verifica(b)) return erroreRotta(400);
    const r=await archivio.fetch(new Request('https://x/regole-nuovi',{method:'POST',body:JSON.stringify(b)}));
    return r.ok?Response.redirect(req.url,303):erroreRotta(r.status);
  }
  if(req.method!=='GET') return erroreRotta(405);
  const m=await (await archivio.fetch(new Request('https://x/manifesto'))).json();
  const v=valori(m.regole);
  if(u.searchParams.has('json')) return Response.json({version:schema.version,campi:v});
  const html=campi.map(([k,[label,,min,max]])=>
    '<form method=post><label>'+label+' <input required type=number name="'+k+'" min="'+min+'" max="'+max+'" value="'+v[k]+'"></label> <button>Salva</button></form>').join('');
  return new Response('<meta charset=utf-8><h1>Nuovi giocatori</h1>'+html,{headers:{'content-type':'text/html;charset=utf-8','cache-control':'no-store'}});
}
