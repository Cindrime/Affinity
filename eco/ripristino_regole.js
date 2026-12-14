import {sezioniAggiuntive,inRaccolta} from './sezioni_ripristino_5a.js';
import {invalida,scartaConfig} from "./cache_pubblica.js";
import {valori} from './nuovi.js';
import eventi from './eventi_5a.json' with {type:'json'};

const sezioni = new Map([
  ...sezioniAggiuntive,
  ['badge',['Badge automatici','config:badge6']],
  ['sfida',['Sfida diretta','config:sfida-diretta']],
  ['fasce',['Qualificazioni regionali','cfg:fasce:v1']],
  ['eventi',['Calendario eventi','eventi:v1']],
  ['nuovi',['Nuovi giocatori']],
  ['bentornato',['Bentornato','cfg:bentornato']],
  ['parola',['Parola della settimana','cfg:parola-settimana']],
  ['limiti',['Limiti giornalieri','cfg:limiti-scritture']]
]);

const conferme = new Map([
  ['annuncio-giorno','Cancella le date e i sei testi personalizzati dell’annuncio'],
  ['eccezioni-nomi','Svuota l’elenco dei nomi ammessi in eccezione']
]);

export async function ripristina(req,st,token,env) {
  const url = new URL(req.url);
  if (!token || url.searchParams.get('k')!==token) return new Response(null,{status:403});
  if ((await st.get("cfg:reset-regole:v1"))?.attivo === false) return new Response(null,{status:404});
  if (req.method==='GET') {
    const moduli = [...sezioni].map(([id,[titolo]])=>{
      const conferma = conferme.has(id)
        ? `<label><input type="checkbox" name="conferma" value="${id}" required> ${conferme.get(id)}</label>` : '';
      return `<form method=post>${conferma}<button name=sezione value="${id}">Ripristina valori iniziali · ${titolo}</button></form>`;
    });
    return new Response('<meta charset=utf-8><h1>Regole</h1><p>Le bozze degli eventi restano salvate. Le impostazioni senza modifiche rimangono invariate.</p>'+moduli.join(''),
      {headers:{'content-type':'text/html;charset=utf-8','cache-control':'no-store','referrer-policy':'no-referrer',
        'content-security-policy':"default-src 'none'; frame-ancestors 'none'; form-action 'self'"}});
  }
  if (req.method!=='POST') return new Response(null,{status:405});
  if (req.headers.get('origin')!==url.origin) return new Response(null,{status:403});
  const f=await req.formData().catch(()=>null);
  const id=f?.get('sezione');
  if (!sezioni.has(id) || f.getAll('sezione').length!==1) return new Response(null,{status:400});
  if (conferme.has(id) && (f.get('conferma')!==id || f.getAll('conferma').length!==1)) return new Response(null,{status:400});
  const [,key]=sezioni.get(id);
  if (id==='nuovi') {
    if (!env.ASPETTO) return new Response(null,{status:503});
    const archivio=env.ASPETTO.get(env.ASPETTO.idFromName('aspetto'));
    const r=await archivio.fetch(new Request('https://x/regole-nuovi',{
      method:'POST',body:JSON.stringify({version:1,campi:valori()})}));
    if (!r.ok) return new Response(null,{status:503});
  } else if (id==='eventi') {
    await st.transaction(async tx=>{
      const c=await tx.get(key);
      if (c) await tx.put(key,{...c,attivo:eventi.attivo,eventi:c.eventi.map(e=>({...e,attivo:false}))});
    });
  } else if (!inRaccolta.has(id)) {
    // Solo chiavi di configurazione. Il lettore riprende i valori di fabbrica.
    await st.delete(key);
    if (key.startsWith('cache5a:')) scartaConfig(st,key.slice(8));
  }
  invalida(st,"classifica");
  invalida(st,"eventi");
  const rac = env.RACCOLTA.get(env.RACCOLTA.idFromName("principale"));
  const headers = inRaccolta.has(id) ? {'x-ripristina-sezione':id, authorization:'Bearer '+token} : {};
  const r = await rac.fetch(new Request("https://interno/invalida-daily-int",{method:"POST",headers}));
  if (!r.ok) return new Response(null,{status:503});
  return Response.redirect(req.url,303);
}
