const campi = [
  ['cfg:eco','scritture'], ['cfg:pagamenti','attivi'], ['cfg:pubblicita','guadagni'],
  ['cfg:fasce:v1','attivo'], ['config:badge6','attivo'],
];

export async function indicatori(st, req, token) {
  if (!token || req.headers.get('x-admin') !== token) return new Response(null,{status:403});
  let giocatori = 0, start = 'u:';
  for (;;) {
    const pagina = await st.list({prefix:'u:',start,limit:500});
    giocatori += pagina.size;
    if (pagina.size < 500) break;
    start = [...pagina.keys()].at(-1)+'\u0000';
  }
  const valori = await Promise.all(campi.map(async ([k,c]) => (await st.get(k))?.[c] === true));
  return Response.json({giocatori,accesi:valori.filter(Boolean).length});
}

export async function paginaStato(req,env,token) {
  if (!token || new URL(req.url).searchParams.get('k') !== token) return new Response(null,{status:403});
  if (req.method !== 'GET') return new Response(null,{status:405});
  const headers = {'cache-control':'no-store','referrer-policy':'no-referrer',
    'content-security-policy':"default-src 'none'; frame-ancestors 'none'; style-src 'unsafe-inline'",
    'content-type':'text/html; charset=utf-8'};
  async function leggi(db,nome,path) {
    const r = await db.get(db.idFromName(nome)).fetch(new Request('https://x/'+path,{headers:{'x-admin':token}}));
    if (!r.ok) throw Error();
    return r.json();
  }
  try {
    const [{giocatori,accesi},{errori},{backup}] = await Promise.all([
      leggi(env.UTENTI,'utenti','api/acc/admin-stato-5a'),
      leggi(env.RACCOLTA,'principale','api/errori'),
      leggi(env.ARCHIVIO,'archivio','elenco'),
    ]);
    const ora = Date.now();
    const recenti = errori.filter(e => Date.parse(e.ultimo)>=ora-86400000 && Date.parse(e.ultimo)<=ora).length;
    const tempi = backup.filter(b=>!b.errori?.length && b.chiavi?.utenti>0 && b.pezzi?.raccolta>=0)
      .map(b=>Date.parse(b.quando)).filter(t=>t<=ora);
    if (![giocatori,accesi].every(Number.isSafeInteger)) throw Error();
    const righe = [['Giocatori',giocatori],['Interruttori accesi su 5',accesi],
      ['Errori distinti nelle ultime 24 ore (max 100)',recenti],
      ['Minuti dall’ultimo backup completo',tempi.length?Math.floor((ora-Math.max(...tempi))/60000):'—']];
    return new Response(`<!doctype html><html lang="it"><meta name="viewport" content="width=device-width, initial-scale=1">
      <title>Stato</title><style>body{font:18px system-ui;max-width:34rem;margin:3rem auto;padding:1rem}
      dd{font-size:2rem;margin:0 0 1rem;border-bottom:1px solid #ccc}</style>
      <h1>Stato</h1><dl>${righe.map(([k,v])=>'<dt>'+k+'</dt><dd>'+v+'</dd>').join('')}</dl></html>`,{headers});
  } catch {
    return new Response('Dati non disponibili',{status:503,headers});
  }
}
