import {cache_pubblica as base} from './cataloghi_lotti_5a.js';

// Una mappa per istanza Durable Object e per sezione. Sostituirla evita che
// una richiesta iniziata prima di una modifica ripopoli la cache invalidata.
const sezioni = new WeakMap();
const valida = c => c?.version === base.version && typeof c.attivo === 'boolean'
  && Number.isInteger(c.secondi) && c.secondi >= 1 && c.secondi <= 60;

export function invalida(st, nome) {
  const s = sezioni.get(st)?.get(nome);
  if (s) s.valori = new Map();
}

async function sezione(st, nome) {
  if (!sezioni.has(st)) sezioni.set(st, new Map());
  const m = sezioni.get(st);
  if (!m.has(nome)) {
    const stato = {valori:new Map()};
    stato.config = st.get('cache5a:'+nome).then(c => valida(c) ? c : base).catch(() => {
      if (m.get(nome) === stato) m.delete(nome);
      return base;
    });
    m.set(nome, stato);
  }
  const s = m.get(nome);
  return {config:await s.config, valori:s.valori};
}

export async function lettura(st, nome, chiave, periodo, ora) {
  const {config,valori} = await sezione(st,nome);
  if (!config.attivo) return null;
  const voce = valori.get(chiave);
  return {
    valore: voce && voce.periodo === periodo && ora >= voce.inizio && ora < voce.fine
      ? voce.dati : undefined,
    salva(dati) {
      valori.set(chiave,{periodo, inizio:ora, fine:ora+config.secondi*1000, dati});
    }
  };
}

export async function pannelloCache(req,st,token,nome) {
  const url = new URL(req.url);
  if (!token || url.searchParams.get('k') !== token) return new Response(null,{status:403});
  if (req.method === 'POST') {
    if (req.headers.get('origin') !== url.origin) return new Response(null,{status:403});
    const f = await req.formData().catch(()=>null);
    const c = {version:base.version,attivo:f?.get('attivo')==='1',secondi:Number(f?.get('secondi'))};
    if (!valida(c) || !['0','1'].includes(f?.get('attivo'))) return new Response(null,{status:400});
    await st.put('cache5a:'+nome,c);
    sezioni.get(st)?.delete(nome);
    return Response.redirect(req.url,303);
  }
  if (req.method !== 'GET') return new Response(null,{status:405});
  const {config:c} = await sezione(st,nome);
  const headers = {'cache-control':'no-store','referrer-policy':'no-referrer'};
  if (url.searchParams.has('json')) return Response.json(c,{headers});
  return new Response(`<meta charset=utf-8><h1>Cache · ${nome}</h1>
    <form method=post><label>Durata in secondi <input type=number name=secondi min=1 max=60 required value="${c.secondi}"></label>
    <select name=attivo><option value=0>Spenta</option><option value=1 ${c.attivo?'selected':''}>Attiva</option></select>
    <button>Salva e svuota</button></form>`,{headers:{...headers,'content-type':'text/html;charset=utf-8',
      'content-security-policy':"default-src 'none'; frame-ancestors 'none'; form-action 'self'"}});
}
export function scartaConfig(st,nome) { sezioni.get(st)?.delete(nome); }
