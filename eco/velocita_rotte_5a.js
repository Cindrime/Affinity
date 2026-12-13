const key='cfg:velocita-rotte:v1';
const base={version:1,attivo:true,giocatore:120,ip:600};
const letture=new Set(('io classifica profilo-pubblico amici regali sfide inviti club-cerca economia prodotti proposte email-stato attivita-amici espansioni pubblicita-regole aethra-stato premio-circuito stati-profilo sfida-reazioni duello-inviti duello-stato stanza-stato tornei torneo-stato torneo-risultato torneo-preventivo torneo-spettatore lega rivali-circuito collezione-mondiale pubblicita-stato').split(' '));
export const accessi=new Set(['registra','entra','google','apple','recupera','reimposta']);

// Usiamo il Durable Object Utenti condiviso. I contatori volatili non persistono gli IP.
export function creaControllo() {
  const contatori=new Map();
  let finestra;
  return async (st,req,rotta,id,ora)=>{
    if(req.method!=='POST' || letture.has(rotta)) return;
    const cfg={...base,...await st.get(key)};
    if(!cfg.attivo) return;
    const minuto=Math.floor(ora/60000);
    if(finestra!==minuto) {
      contatori.clear();
      finestra=minuto;
    }
    const ip=req.headers.get('cf-connecting-ip');
    const chiavi=[];
    if(ip) chiavi.push(['ip',ip]);
    if(id) chiavi.push(['giocatore',id]);
    const limiti=cfg.rotte?.[rotta] ?? cfg;
    const incrementi=[];
    for(const [tipo,valore] of chiavi) {
      const k=JSON.stringify([rotta,tipo,valore]);
      const n=contatori.get(k)??0;
      if(n>=limiti[tipo] || (!n && contatori.size>=50000)) {
        return Response.json({errore:'troppe_richieste'},{status:429,
          headers:{'retry-after':String(60-Math.floor(ora%60000/1000)),'cache-control':'no-store'}});
      }
      incrementi.push([k,n+1]);
    }
    for(const [k,n] of incrementi) contatori.set(k,n);
  };
}

export async function pannelloVelocita(req,st,token) {
  const u=new URL(req.url);
  if(!token || u.searchParams.get('k')!==token) return new Response(null,{status:403});
  if(req.method==='POST') {
    if(req.headers.get('origin')!==u.origin) return new Response(null,{status:403});
    const f=await req.formData().catch(()=>null);
    const rotta=String(f?.get('rotta')||'').trim();
    const valori={giocatore:Number(f?.get('giocatore')),ip:Number(f?.get('ip'))};
    if(!/^[a-z0-9-]{0,60}$/.test(rotta) || letture.has(rotta) ||
      !Object.values(valori).every(n=>Number.isSafeInteger(n) && n>=1 && n<=60000))
      return new Response('Controlla rotta e soglie.',{status:400});
    await st.transaction(async tx=>{
      const cfg={...base,...await tx.get(key)};
      if(rotta) cfg.rotte={...cfg.rotte,[rotta]:valori};
      else Object.assign(cfg,valori);
      await tx.put(key,cfg);
    });
    return Response.redirect(u.href,303);
  }
  if(req.method!=='GET') return new Response(null,{status:405});
  const cfg={...base,...await st.get(key)};
  return new Response(`<!doctype html><html lang="it"><meta charset="utf-8"><h1>Scritture al minuto</h1>
    <p>Inserisci il nome dopo /api/acc/, ad esempio salva. Lascia vuoto per le soglie generali.</p>
    <form method="post"><label>Rotta <input name="rotta"></label>
    <label>Giocatore <input type="number" min="1" name="giocatore" value="${cfg.giocatore}"></label>
    <label>IP <input type="number" min="1" name="ip" value="${cfg.ip}"></label><button>Salva</button></form>
    <ul>${Object.entries(cfg.rotte||{}).map(([r,v])=>`<li>${r} · giocatore ${v.giocatore} · IP ${v.ip}</li>`).join('')}</ul></html>`,
    {headers:{'content-type':'text/html;charset=utf-8','referrer-policy':'no-referrer','cache-control':'no-store',
      'content-security-policy':"default-src 'none'; frame-ancestors 'none'; form-action 'self'"}});
}
