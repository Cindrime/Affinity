const nomi = ["funzioni.al_contrario", "funzioni.allenamento", "funzioni.avventura", "funzioni.bacheca", "funzioni.categorie", "funzioni.catena", "funzioni.detective", "funzioni.diario", "funzioni.enigma_settimana", "funzioni.filo", "funzioni.intruso", "funzioni.lampo", "funzioni.mappa", "funzioni.ordina", "funzioni.ponte", "funzioni.primi_guidati", "funzioni.raccolta", "funzioni.salvaserie", "funzioni.svela"];
const key='registro-regole:v1';
export async function leggiRegistro(st) {
  return await st.get(key) ?? [];
}

// I nomi sono definiti dal server. Nessuna nota, nome account o testo libero.
export async function salvaRegole(tx,k,dati,sezione,predefiniti,estrai=x=>x){
  const prima=estrai(await tx.get(k)??{}), dopo=estrai(dati);
  const righe=[];
  const quando=new Date().toISOString();
  for(const [nome,base] of Object.entries(predefiniti)){
    const accetta=v=>typeof v==='boolean'||Number.isFinite(v);
    if (!accetta(base)) continue;
    const valore=o=>typeof o[nome]===typeof base && accetta(o[nome])?o[nome]:base;
    const da=valore(prima), a=valore(dopo);
    if(da!==a) righe.push({quando,chi:'admin',regola:sezione+'.'+nome,da,a});
  }
  await tx.put(k,dati);
  if(righe.length) await tx.put(key,[...righe,...await leggiRegistro(tx)].slice(0,100));
}

export async function registroRegole(req,st,token,env){
  const u=new URL(req.url);
  if(!token || u.searchParams.get('k')!==token) return new Response(null,{status:403});
  if(req.method!=='GET') return new Response(null,{status:405});
  const voci=await leggiRegistro(st);
  if(env.ASPETTO){
    const r=await env.ASPETTO.get(env.ASPETTO.idFromName('aspetto')).fetch(new Request('https://x/registro-regole'));
    if(!r.ok) return new Response(null,{status:503});
    voci.push(...await r.json());
  }
  voci.sort((a,b)=>b.quando.localeCompare(a.quando));
  return Response.json({version:1,voci:voci.slice(0,100)},{headers:{'cache-control':'no-store','referrer-policy':'no-referrer'}});
}

export function impostazioniApp(regole={}) {
  return Object.fromEntries(nomi.map(k=>[k,regole[k]?.valore??true]));
}
