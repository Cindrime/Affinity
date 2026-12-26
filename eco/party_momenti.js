// I momenti usano solo fatti già mostrati in "svela". Mai il testo dei tentativi,
// messaggi liberi, carte segrete o voti individuali. L'unico testo ripreso è
// una singola parola del tabellone pubblico di Telepatia.
const parola = p => typeof p === "string" && /^\p{L}[\p{L}'’-]{0,20}$/u.test(p);

export function momentoRound(round, giocatori, prima, dopo) {
  const d = round.dati;
  if (giocatori.length < 2) return;
  if (round.tipo === "telepatia") {
    const parole = giocatori.map(g => d.parole[g.id]);
    if (parole.every(parola)) {
      const gruppi = new Set(parole);
      if (gruppi.size === 1) return { tipo: "coro", parola: parole[0], quanti: parole.length };
      if (gruppi.size === 2 && parole.length >= 3) {
        const solo = parole.findIndex(p => parole.indexOf(p) === parole.lastIndexOf(p));
        if (solo !== -1) return {
          tipo: "solista", id: giocatori[solo].id, parola: parole[solo],
          comune: parole.find(p => p !== parole[solo]),
        };
      }
    }
  }
  if (round.tipo === "impostore" && d.preso === false && !d.senzaVerdetto && Object.keys(d.conta || {}).length &&
      giocatori.some(g => g.id === d.impostore)) {
    return { tipo: "impostore", id: d.impostore };
  }
  const capi = giocatori.filter(g => dopo.get(g.id) === 1);
  if (capi.length === 1 && prima.get(capi[0].id) > 1) {
    return { tipo: "rimonta", id: capi[0].id, posto: prima.get(capi[0].id) };
  }
  if (round.tipo === "indovina") {
    const vicini = giocatori.filter(g => !d.trovate.includes(g.id) && d.migliori[g.id]?.pct >= 90)
      .sort((a,b) => d.migliori[b.id].pct - d.migliori[a.id].pct);
    if (vicini.length) return { tipo: "soffio", id: vicini[0].id, pct: d.migliori[vicini[0].id].pct };
    const id = d.trovate.find(id => giocatori.some(g => g.id === id) && d.tentativi[id]?.length === 1);
    if (id) return { tipo: "lampo", id };
  }
}

// Una scena per tipo, al massimo tre e in ordine di gioco. La data di fine
// rimane del server, così un rientro non fa ripartire il montaggio da capo.
export function finaleParty(s, presenti, ora) {
  if (!s.momentiAttivi || s.saltaMomenti || s.squadreAsta || s.fase !== "fine") return;
  const durata = 4600, momenti = [];
  for (const [i, round] of s.storia.entries()) {
    const m = round.momento;
    if (!m || (m.id && !presenti.some(g => g.id === m.id)) || momenti.some(x => x.tipo === m.tipo)) continue;
    momenti.push({ ...m, round: i + 1 });
    if (momenti.length === 3) break;
  }
  if (momenti.length && ora < s.finita + momenti.length * durata)
    return { inizio: s.finita, durata, momenti };
}
