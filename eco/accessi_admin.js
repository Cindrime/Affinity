const key='registro:accessi-pannello:v1';

export async function registraAccesso(env,riuscito) {
  const ut=env.UTENTI.get(env.UTENTI.idFromName('utenti'));
  await ut.fetch(new Request('https://x/interno/accesso-pannello',{
    method:'POST',headers:{'x-admin':env.AFFINITY_TOKEN},body:JSON.stringify({riuscito})
  }));
}

export async function accessi(req,st,token,ora) {
  const u=new URL(req.url), interno=u.pathname==='/interno/accesso-pannello';
  if(!token || (interno?req.headers.get('x-admin'):u.searchParams.get('k'))!==token)
    return new Response(null,{status:403});
  if(interno && req.method==='POST'){
    const {riuscito}=await req.json();
    if(typeof riuscito!=='boolean') return new Response(null,{status:400});
    await st.transaction(async tx=>{
      const ultimi=await tx.get(key)??[];
      await tx.put(key,[{ora:new Date(ora).toISOString(),riuscito},...ultimi.slice(0,99)]);
    });
    return new Response(null,{status:204});
  }
  if(interno || req.method!=='GET') return new Response(null,{status:405});
  return Response.json({accessi:await st.get(key)??[]},{headers:{'cache-control':'no-store','referrer-policy':'no-referrer'}});
}
