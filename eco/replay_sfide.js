// I soli record già visibili ai partecipanti, con tempo relativo misurato
// sul server. Vivono nella stessa voce temporanea del duello (dl:codice).
// Nessuna nuova richiesta, nessun testo del giocatore o orario assoluto.
export function attivo(regola, ora) {
  if (regola?.valore !== false) return true;
  return Date.parse(regola.dal) > ora || Date.parse(regola.al) <= ora;
}

const limite = 400;
const valore = g => g.risolta ? 10000 : Math.min(9999, Math.round((g.best || 0) * 100));

export function record(d) {
  if (!d.b || d.b.rivale || d.b.bot || !Number.isFinite(d.via)) return null;
  return [valore(d.a), valore(d.b)];
}

const coincide = (coppia, riga) => coppia && coppia[0] === riga[1] && coppia[1] === riga[2];

export function registra(d, ora, prima) {
  const dopo = record(d);
  if (!dopo || d.traccia === null) return;
  const traccia = d.traccia ??= [];
  const ultimo = traccia.at(-1) || [0, 0, 0];
  // null è definitivo per questo duello. La prima mossa dopo un aggiornamento
  // o una riattivazione non può attribuirsi i record già ottenuti in precedenza.
  if (!coincide(prima, ultimo)) { d.traccia = null; return; }
  if (coincide(dopo, ultimo)) return;
  // Il client conta fino a 200 tentativi a testa. Oltre il limite non
  // comprimere due cambi di guida in un unico istante fittizio.
  if (traccia.length >= limite) { d.traccia = null; return; }
  traccia.push([Math.max(ultimo[0], ora - d.via), ...dopo]);
}

export function concluso(d, mio) {
  if (!d.vincitore || d.annullato || !d.b || !Array.isArray(d.traccia) || d.traccia.length < 2 ||
      (d.a.id !== mio && d.b.id !== mio) || !coincide(record(d), d.traccia.at(-1))) return {};
  const ordine = d.a.id === mio;
  return { replay: d.traccia.map(([ms, a, b]) => ordine ? [ms, a, b] : [ms, b, a]) };
}
