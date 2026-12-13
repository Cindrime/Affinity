const valido = x => typeof x?.id === 'string' && /^caso-[1-9]\d{0,7}$/.test(x.id) && (typeof x.risolto === 'boolean' || (x.risolto === undefined && typeof x.accusato === 'string' && x.accusato.trim().length > 0));
const chiave = id => 'gc:' + id.slice(5).padStart(7, '0');

export async function verificaCasi(st, elenco) {
  const casi = elenco.slice(0,100).filter(valido);
  if (!casi.length) return [];
  const dati = await st.get([...new Set(casi.map(x => chiave(x.id)))]);
  const esiti = [];
  for (const {id, accusato, risolto} of casi) {
    const c = dati.get(chiave(id));
    if (c?.id !== id || c.stato !== 'ok' || typeof accusato !== 'string' || !accusato.trim()) continue;
    const mistero = c.tipo === 'mistero';
    const opzioni = mistero ? c.spiegazioni : c.sospettati;
    if (!Array.isArray(opzioni)) continue;
    const scelte = opzioni.filter(o => (mistero ? o?.testo : o?.nome) === accusato);
    if (scelte.length !== 1) continue;
    const giusto = mistero ? scelte[0].vera === true : accusato === c.colpevole;
    if (risolto === undefined || giusto === risolto) esiti.push({id, risolto:giusto});
  }
  return esiti;
}

export async function casiPerBadge(st, env, elenco) {
  if (!Array.isArray(elenco)) return [];
  const casi = elenco.slice(0,100).filter(valido);
  if (!casi.length) return [];
  if ((await st.get('cfg:esito-detective:v1'))?.attivo === false) return casi.filter(c => typeof c.risolto === 'boolean');
  const prove = casi.map(({id,risolto,accusato}) => ({id,risolto,
    accusato:typeof accusato === 'string' && accusato.length <= 1000 ? accusato : null}));
  try {
    const rac = env.RACCOLTA.get(env.RACCOLTA.idFromName('principale'));
    const r = await rac.fetch(new Request('https://interno/esiti-detective-int', {method:'POST',body:JSON.stringify(prove)}));
    const esiti = r.ok && await r.json();
    return Array.isArray(esiti) ? esiti : [];
  } catch {
    // Il salvataggio resta disponibile. La prossima sincronizzazione ritenta la verifica.
    return [];
  }
}
