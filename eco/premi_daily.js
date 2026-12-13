const VERSIONE = 1;

function giornoValido(giorno) {
  if (typeof giorno !== "string" || !/^\d{4}-\d{2}-\d{2}$/.test(giorno)) return false;
  const data = new Date(giorno + "T00:00:00Z");
  return Number.isFinite(data.getTime()) && data.toISOString().slice(0, 10) === giorno;
}

/**
 * Il chiamante fornisce il giorno deciso dal server e gli esiti associati
 * a un ID account verificato. Le righe storiche con il solo nickname
 * non sono sufficienti. Il registro degli sblocchi è separato dalla consegna.
 */
export async function assegnaPremiDailyMensili(st, {
  attivo = false, account, giorno, esiti = [], catalogo,
} = {}) {
  if (attivo !== true || typeof account !== "string" || !/^[\w-]+$/.test(account) ||
      !giornoValido(giorno) || !Array.isArray(esiti) ||
      catalogo?.versione !== VERSIONE || !Array.isArray(catalogo.obiettivi)) return [];

  const mese = giorno.slice(0, 7);
  const giorni = new Set(esiti.filter(r => r?.account === account && r.risolta === true &&
    r.sospetto === "" && giornoValido(r.giorno) && r.giorno.startsWith(mese) && r.giorno <= giorno
  ).map(r => r.giorno));
  const raggiunti = catalogo.obiettivi.filter(o => o?.regola === "daily_mese" && o.monete === 0 &&
    typeof o.id === "string" && /^[a-z0-9-]{1,48}$/.test(o.id) &&
    Number.isInteger(o.soglia) && o.soglia > 0 && o.soglia <= giorni.size);
  if (raggiunti.length === 0) return [];

  return st.transaction(async txn => {
    const nuovi = [];
    for (const obiettivo of raggiunti) {
      const id = `premi-daily:${account}:${obiettivo.id}`;
      if (await txn.get(id)) continue;
      const assegnazione = { giorno, versione: VERSIONE, regalo: { id, oggetto: obiettivo.id, monete: 0 } };
      await txn.put(id, assegnazione);
      nuovi.push(assegnazione);
    }
    return nuovi;
  });
}
