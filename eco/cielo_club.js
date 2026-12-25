// Una figura per settimana del calendario italiano, una stella per giorno distinto.
const figure = ["Lira", "Cigno", "Delfino", "Corona"];
export function cieloSettimana(settimana) {
  return { settimana, nome: figure[(Number(settimana.slice(-2)) - 1) % figure.length], obiettivo: 5, giorni: {} };
}
const prefisso = club => "atlante-club:" + club.creato + ":" + club.nome.toLowerCase() + ":";

// In produzione la stella viene accesa nella stessa transazione della soluzione.
// Il controllo sull'id consente anche il ripristino idempotente di vecchi invii.
export async function stellaVerificata(txn, club, settimana, giorno, id, nick) {
  const chiave = prefisso(club) + settimana;
  const cielo = await txn.get(chiave) || cieloSettimana(settimana);
  const voci = cielo.giorni[giorno] || [];
  if (voci.some(v => v.id === id)) return;
  cielo.giorni[giorno] = [...voci, {id, nick}];
  await txn.put(chiave, cielo);
}
export function accendiGiorno(st, ...dati) {
  return st.transaction(txn => stellaVerificata(txn, ...dati));
}
function pubblico(cielo) {
  return {...cielo, giorni: Object.fromEntries(Object.entries(cielo.giorni).map(([g,v]) => [g, v.map(x=>x.nick)]))};
}

// Ogni socio può alimentare il faro una volta al giorno. Anche una settimana
// incompleta rimane nella storia del club. Niente secondo contatore da sincronizzare.
const soglie = [0, 4, 15, 50, 150];
export async function atlanteClub(st, club, settimana) {
  const prefix = prefisso(club);
  const tutti = await st.list({prefix, reverse:true});
  const corrente = tutti.get(prefix + settimana) || cieloSettimana(settimana);
  const archivio = [], collezione = {};
  let contributi = 0;
  for (const cielo of tutti.values()) {
    const giorni = Object.values(cielo.giorni);
    for (const soci of giorni) contributi += soci.length;
    if (giorni.length < cielo.obiettivo) continue;
    collezione[cielo.nome] = (collezione[cielo.nome] || 0) + 1;
    if (cielo.settimana !== settimana) archivio.push(pubblico(cielo));
  }
  const livello = soglie.filter(s => contributi >= s).length - 1;
  return {
    corrente: pubblico(corrente), archivio,
    osservatorio: { contributi, livello, prossima: soglie[livello+1] ?? null, collezione },
  };
}
