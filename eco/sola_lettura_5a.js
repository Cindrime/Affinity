import {sola_lettura_5a as base} from './cataloghi_lotti_5a.js';

export const solaLettura = async st => ((await st.get('sola-lettura:v1')) ?? base).attivo === true;

const consultazioni = new Set([
  'io','classifica','profilo-pubblico','amici','regali','sfide','inviti','club-cerca',
  'economia','prodotti','proposte','email-stato','attivita-amici','espansioni',
  'pubblicita-regole','aethra-stato','premio-circuito'
]);

export async function verificaLettura(req,url,env) {
  const path = url.pathname;
  if (!env.UTENTI || !path.startsWith('/api/') || req.method === 'OPTIONS') return false;
  const utenti = env.UTENTI.get(env.UTENTI.idFromName('utenti'));
  const stato = await utenti.fetch(new Request('https://interno/sola-lettura-int'));
  if (stato.status !== 423) return false;
  return filtroLettura(req,url,env);
}

// Riutilizzato nel servizio account anche quando la chiamata non passa dal Worker.
export async function filtroLettura(req,url,env = {}) {
  const path = url.pathname;
  const get = req.method === 'GET' || req.method === 'HEAD';
  if (path.startsWith('/api/acc/')) {
    const nome = path.slice('/api/acc/'.length);
    if ((get || req.method === 'POST') && consultazioni.has(nome)) return true;
    if (get && ['percorso','nick','eta'].includes(nome)) return true;
  } else if (get) return true;

  // Il gestore verifica anche origine e sezione prima di disattivare la sola lettura.
  if (path === '/api/admin/ripristino-regole' && req.method === 'POST' &&
      env.AFFINITY_TOKEN && url.searchParams.get('k') === env.AFFINITY_TOKEN &&
      req.headers.get('origin') === url.origin &&
      req.headers.get('content-type')?.split(';')[0] === 'application/x-www-form-urlencoded') {
    const f = await req.clone().formData().catch(()=>null);
    if (f?.get('sezione') === 'sola-lettura' && f.getAll('sezione').length === 1) return true;
  }
  // Solo lo spegnimento prosegue verso i normali controlli di sessione e ruolo admin.
  let corpo;
  if (req.method === 'POST' && Number(req.headers.get('content-length') || 0) <= 1600000 && (path.startsWith('/api/acc/') || path === '/api/gestione/interruttori'))
    corpo = await req.clone().json().catch(()=>null);
  if (path === '/api/gestione/interruttori' && corpo?.id === 'sola-lettura' && corpo.acceso === false)
    return true;
  const lingua = String(corpo?.lingua || url.searchParams.get('lingua') ||
    req.headers.get('accept-language') || 'it').slice(0,2).toLowerCase();
  const codice = lingua === 'pt' ? 'pt-BR' : lingua;
  const errore = Object.hasOwn(base.testi,codice) ? base.testi[codice] : base.testi.it;
  return Response.json({errore,solaLettura:true},{status:503,headers:{'cache-control':'no-store'}});
}
