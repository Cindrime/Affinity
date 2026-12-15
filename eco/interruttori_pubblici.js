import {avviso} from './manutenzione.js';
import dati from './interruttori_pubblici.json' with {type:'json'};
import {leggiRegolaApi} from './regole_api_5a.js';
const base=leggiRegolaApi('interruttori_pubblici',dati);

// Elenco chiuso derivato dalle chiamate a funzione() del client.
// Una regola scaduta torna al valore di fabbrica del client (true).
export async function interruttori(req,st,env,ora) {
  if(req.method!=='GET') return new Response(null,{status:405});
  const headers={'cache-control':'no-store'};
  if(!base) return Response.json({version:1,errore:'indisponibile'},{status:503,headers});
  try {
    const manifesto=await env.ASPETTO.get(env.ASPETTO.idFromName('aspetto')).fetch(new Request('https://x/manifesto'));
    if(!manifesto.ok) throw Error();
    const {regole}=await manifesto.json();
    const attivi=base.funzioni.filter(k=>{
      const r=regole?.[k];
      if(!r || (r.dal && Date.parse(r.dal)>ora) || (r.al && Date.parse(r.al)<=ora)) return true;
      return r.valore===true;
    });
    const pubblici=[
      ['eventi:v1','eventi','versione'],['cfg:fasce:v1','fasce','versione'],
      ['config:sfida-diretta','sfida-diretta','version'],['cfg:parola-settimana','parola-settimana','version']
    ];
    const cfg=await st.get(pubblici.map(([k])=>k));
    for(const [k,nome,v] of pubblici){
      const r=cfg.get(k);
      if(r?.[v]===1 && r.attivo===true) attivi.push(nome);
    }
    const manutenzione=await avviso(st,ora);
    return Response.json({version:base.version,attivi:attivi.sort(),...(manutenzione?{manutenzione}:{})},{headers});
  }catch{
    return Response.json({version:base.version,errore:'indisponibile'},{status:503,headers});
  }
}
