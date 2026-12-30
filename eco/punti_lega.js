// I punti della Lega alimentano anche settimana e mese. Sono distinti
// dal punteggio della manche, dagli XP e dal rating dei duelli.
const bonusDifficolta = new Map([
  ["easy", 0], ["normal", 2], ["hard", 4], ["expert", 6],
  ["legendary", 8], ["mythic", 10], ["impossible", 12],
]);

export function puntiVittoria(indizi, tentativi, difficolta, daily) {
  const base = 60 - 10 * (indizi - 1);
  const precisione = !tentativi ? 0 : tentativi === 1 ? 8 : tentativi <= 3 ? 5 : tentativi <= 10 ? 2 : 0;
  return base + precisione + (bonusDifficolta.get(difficolta) ?? 0) + (daily ? 20 : 0);
}

// Il gruppo contiene al massimo 30 utenti. Una lettura multipla per la
// stessa graduatoria nel riepilogo, nella schermata Lega e alla premiazione.
export async function partecipanti(st, lg) {
  const ids = Object.keys(lg.membri);
  if (!ids.length) return [];
  const profili = await st.get(ids.map(id => "u:" + id));
  return ids.filter(id => {
    const u = profili.get("u:" + id);
    return u && !u.bloccato && !u.prova;
  }).map(id => ({ id, nick: profili.get("u:" + id).nick, m: lg.membri[id] }));
}

export function ordinaLega(lista) {
  // A parità di punti resta l'ordine d'ingresso, anche dopo un sorpasso.
  return [...lista].sort((a, b) => b.m.p - a.m.p);
}

export function posizioneLega(lista, id) {
  return ordinaLega(lista).findIndex(x => x.id === id) + 1 || null;
}

// Per i vecchi client manca l'ID. Il timestamp originale distingue due
// tentativi reali dallo stesso messaggio ritrasmesso dalla coda offline.
export function riferimento(b, giorno) {
  if (b.partita != null) return typeof b.partita === "string" && b.partita.length > 0 &&
      b.partita.length <= 160 ? b.partita : null;
  if (b.risolta) return ""; // la parola è già la chiave unica per settimana
  return JSON.stringify([giorno, b.quando, String(b.enigma ?? "").slice(0, 100),
    b.indizi, b.tentativi, b.secondi, b.modo === "daily"]);
}
