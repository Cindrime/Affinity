function prefissoPremi(attivo, account) {
  if (attivo !== true || typeof account !== "string" || !/^[\w-]+$/.test(account)) return null;
  return `premi-daily:${account}:`;
}

function regaloDaSblocco(chiave, sblocco, prefisso) {
  if (!chiave.startsWith(prefisso) || sblocco?.versione !== 1 || sblocco.ritirato === true) return null;
  const oggetto = chiave.slice(prefisso.length);
  if (!/^[a-z0-9-]{1,48}$/.test(oggetto)) return null;
  const regalo = sblocco.regalo;
  if (regalo?.id !== chiave || regalo.oggetto !== oggetto || regalo.monete !== 0) return null;
  return { id: chiave, oggetto, monete: 0 };
}

// Il chiamante passa l'ID della sessione verificata. I badge si leggono dal
// registro degli sblocchi, così la coda ordinaria della Posta non li può scartare.
export async function regaliDailyInAttesa(st, { attivo = false, account } = {}) {
  const prefisso = prefissoPremi(attivo, account);
  if (!prefisso) return [];

  const regali = [];
  for (const [chiave, sblocco] of await st.list({ prefix: prefisso })) {
    const regalo = regaloDaSblocco(chiave, sblocco, prefisso);
    if (regalo) regali.push(regalo);
  }
  return regali;
}

export async function confermaRegaliDaily(st, { attivo = false, account, ids } = {}) {
  const prefisso = prefissoPremi(attivo, account);
  if (!prefisso || !Array.isArray(ids)) return;

  const chiavi = [...new Set(ids.filter(id => typeof id === "string" && id.startsWith(prefisso)))];
  if (chiavi.length === 0) return;
  await st.transaction(async txn => {
    for (const chiave of chiavi) {
      const sblocco = await txn.get(chiave);
      if (regaloDaSblocco(chiave, sblocco, prefisso)) {
        await txn.put(chiave, { ...sblocco, ritirato: true });
      }
    }
  });
}
