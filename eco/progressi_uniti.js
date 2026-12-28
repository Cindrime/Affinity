// Due sessioni dello stesso account possono salvare in ordine inverso.
// Qui sono ammessi solo traguardi permanenti. Non si sommano saldi,
// gettoni, acquisti, XP, serie correnti o premi riscossi.
const mappa = x => x && typeof x === 'object' && !Array.isArray(x);
const elenco = x => Array.isArray(x) ? x : [];
const valido = x => typeof x === 'string' && x.length && x.length <= 256;
const intero = n => Number.isSafeInteger(n) && n >= 0;

export function unisciTraguardi(n, vecchia) {
  if (!mappa(n) || !mappa(vecchia)) return;
  for (const k of ['punti','record','partite','vittorie','perfetti','risoltiConPoco','tentativi','indizi']) {
    if (intero(vecchia[k]) && (!intero(n[k]) || vecchia[k] > n[k])) n[k] = vecchia[k];
  }
  for (const k of ['avventura','recordMini','giorniDaily']) {
    if (!mappa(vecchia[k])) continue;
    const uniti = Object.assign(Object.create(null), mappa(n[k]) ? n[k] : {});
    for (const [id,v] of Object.entries(vecchia[k])) {
      if (valido(id) && intero(v) && (!intero(uniti[id]) || v > uniti[id])) uniti[id] = v;
    }
    n[k] = uniti;
  }
  if (Array.isArray(vecchia.risolti)) {
    n.risolti = [...new Set([...elenco(n.risolti), ...vecchia.risolti].filter(valido))];
    if (mappa(vecchia.stelle)) {
      const stelle = Object.assign(Object.create(null), mappa(n.stelle) ? n.stelle : {});
      for (const id of n.risolti) {
        const a = stelle[id], b = vecchia.stelle[id];
        if (!mappa(b) || !valido(b.p)) continue;
        if (!mappa(a) || !valido(a.p)) { stelle[id] = b; continue; }
        const dataA = typeof a.q === 'string' ? a.q : '';
        const dataB = typeof b.q === 'string' ? b.q : '';
        const diverse = !dataA.startsWith(dataB) && !dataB.startsWith(dataA);
        if (diverse ? dataB < dataA : b.prima && !a.prima || !dataA && !a.prima) {
          stelle[id] = b;
        }
      }
      n.stelle = stelle;
    }
  }
  for (const [giorno, serie] of [['ultimaDaily','serie'],['accessoUltimo','accessoSerie']]) {
    const data = vecchia[giorno];
    if (typeof data !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(data) || !Number.isFinite(Date.parse(data))) continue;
    if (data === n[giorno] && intero(vecchia[serie]) && (!intero(n[serie]) || vecchia[serie] > n[serie])) {
      n[serie] = vecchia[serie];
    } else if (data > (n[giorno] || '')) {
      n[giorno] = data;
      if (intero(vecchia[serie])) n[serie] = vecchia[serie];
    }
  }
}
