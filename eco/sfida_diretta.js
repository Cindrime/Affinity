import {salvaRegole} from './registro_regole.js';
import {erroreRotta} from './errore_rotta.js';
import {baseSfida as base} from './basi_interruttori_5a.js';
import {linguaVisitatore} from './imbuto.js';
import {enigmaDa} from './percorsi.js';

const key='config:sfida-diretta';
export async function diretta(req,st,token) {
  const u=new URL(req.url), q=u.searchParams;
  const config=await st.get(key);
  const on=config?.version===base.version ? config.attivo===true : base.attivo;
  if(u.pathname==='/api/admin/sfida-diretta'){
    if(!token || q.get('k')!==token) return erroreRotta(403);
    if(req.method==='POST'){
      if(req.headers.get('origin')!==u.origin) return new Response(null,{status:403});
      const v=(await req.formData()).get('attivo');
      if(!['0','1'].includes(v)) return new Response(null,{status:400});
      await st.transaction(tx=>salvaRegole(tx,key,{...base,attivo:v==='1'},'sfida',{attivo:false}));
      return Response.redirect(req.url,303);
    }
    if(req.method!=='GET') return erroreRotta(405);
    return new Response('<meta charset=utf-8><h1>Sfida diretta · '+(on?'attiva':'spenta')+
      '</h1><form method=post><button name=attivo value="'+Number(!on)+'">'+(on?'Disattiva':'Attiva')+'</button></form>',
      {headers:{'content-type':'text/html;charset=utf-8','cache-control':'no-store'}});
  }
  // Il link storico contiene soltanto un id. Nessuna scadenza implicita.
  const id=u.pathname.slice(3);
  const valido=/^[\w.-]{1,80}$/.test(id) && !!enigmaDa(id);
  const scadenza=!q.has('scade') || (/^\d{13}$/.test(q.get('scade')) && Number(q.get('scade'))>Date.now());
  const saltaIntroduzione=on && valido && scadenza && req.method==='GET' &&
    q.get('avvio')==='1' && q.get('ospite')==='1' && !req.headers.has('authorization') &&
    !q.has('giocato') && [...new Set(q.keys())].every(k=>q.getAll(k).length===1);
  return Response.json({version:1,saltaIntroduzione,lingua:linguaVisitatore(req)},
    {headers:{'cache-control':'private, no-store',vary:'accept-language, authorization'}});
}
