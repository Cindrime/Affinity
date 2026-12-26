// I programmi lunghi usano lo stesso catalogo, le stesse regole e un podio
// unico. Ogni capitolo alterna giochi da telefono e giochi da salotto.
const capitoli = [
  ["amici", "intesa", "cena", "spettacolo"],
  ["famiglia", "azienda", "laurea", "scuola"],
  ["giallo", "mezzanotte", "halloween", "caos"],
  ["compleanno", "ferragosto", "capodanno", "matrimonio"],
  ["veloce", "natale", "addio", "classica"],
];

// Il programma da 90 minuti deve funzionare anche in due, senza sfide.
// Queste prove di riserva non richiedono voti, interpreti o carte speciali.
const riserve = [
  { tipo: "disegno", titolo: "Sotto il mare", testo: "Chi ha la parola disegna, gli altri indovinano.", secondi: 75,
    spunti: ["balena", "ancora", "subacqueo", "medusa", "conchiglia", "polpo"] },
  { tipo: "indovina", titolo: "Il forziere", testo: "Tre indizi per aprire il forziere sul fondo del mare.", secondi: 75, indizi: 3, indiziOgni: 15 },
  { tipo: "intesa", titolo: "La rotta", testo: "Scrivete la parola che sceglierà la persona di turno.", secondi: 40,
    spunti: ["Dove sceglierebbe di attraccare {nome}?", "Quale animale terrebbe compagnia a {nome} sulla nave?"] },
  { tipo: "telepatia", titolo: "L’isola", testo: "Scrivete la stessa parola senza consultarvi.", secondi: 35,
    temi: ["Un oggetto portato a riva dalla corrente", "Una cosa utile su un’isola deserta", "Un frutto tropicale"] },
  { tipo: "disegno", titolo: "Terra in vista", testo: "Disegnate il primo oggetto che appare all’orizzonte. Chi lo riconosce?", secondi: 70,
    spunti: ["faro", "vulcano", "gabbiano", "molo", "isola", "barca", "scoglio"] },
  { tipo: "indovina", titolo: "Messaggio in bottiglia", testo: "Scoprite la parola nascosta nella bottiglia. Due tentativi a testa.", secondi: 65, indizi: 3, maxTentativi: 2 },
  { tipo: "storia", titolo: "Il naufragio", testo: "Una frase a testa per fare ritorno a casa.", secondi: 18,
    spunti: ["Dal fondo della stiva arrivò una voce familiare.", "Il capitano scoprì che il timone era un biscotto."] },
];

export function conMaratone(base) {
  const indice = new Map(base.serate.map(s => [s.id, s.round]));
  const talenti = indice.get("spettacolo");
  if (!talenti) return base;
  const chiusura = talenti.slice(-2);
  if (chiusura[0]?.tipo !== "traditore" || chiusura[1]?.tipo !== "indovina") return base;
  const atti = capitoli.map(ids => ids.flatMap(id => indice.get(id) || [])
    .filter(d => d.tipo !== "traditore" && !chiusura.includes(d)
      && d.titolo !== "Gran finale" && d.moltiplicatore !== 2));
  function programma(minuti, nome, apertura, indiceAtto) {
    // Alla rivincita si può scegliere un'altra durata e iniziare da un
    // capitolo diverso. Le riserve coprono i tavoli senza sfide o a due.
    const traccia = [...atti.slice(indiceAtto), ...atti.slice(0, indiceAtto)].flat();
    return {
      id: "maratona" + minuti, nome, minimo: 2, minuti, durata: "circa " + minuti + " minuti",
      descrizione: apertura + (minuti > 30 ? " Un minuto di pausa tra gli atti." : "") +
        " Si accorcia se rispondete in fretta.",
      round: [...traccia, ...riserve, ...chiusura],
    };
  }
  return { ...base, serate: [...base.serate,
    programma(30, "Mezz’ora in scena", "Dalla chat al palcoscenico, fino al bis a punti doppi.", 0),
    programma(60, "Un’ora sulla Luna", "Due atti tra viaggi spaziali e misteri da risolvere.", 1),
    programma(90, "La grande maratona", "Tre atti, un solo podio. Si parte a caccia della Luna rubata.", 2),
  ] };
}

// Solo tracce editoriali, mai risposte o dati dei partecipanti. Restano
// nella sala anche alla rivincita, con un limite per le serate lunghe.
export function pesca(s, opzioni, rnd) {
  const recenti = s.spuntiUsati ??= [];
  const inediti = opzioni.filter(t => !recenti.includes(t));
  const selezione = inediti.length ? inediti : recenti.filter(t => opzioni.includes(t)).slice(0, 1);
  const spunto = selezione[Math.floor(rnd() * selezione.length)];
  s.spuntiUsati = [...recenti.filter(t => t !== spunto).slice(-95), spunto];
  return spunto;
}

const cache = new WeakMap();

// Le opzioni sono bloccate alla partenza. Fissiamo anche la dimensione del
// gruppo, così la caduta di un telefono non può cambiare il round in corso.
export function programmaPerGruppo(serata, n, opzioni, disponibile, secondi) {
  if (!serata.minuti) return serata;
  if (!cache.has(serata)) cache.set(serata, new Map());
  const versioni = cache.get(serata);
  const chiave = [n, opzioni.sfide !== false, opzioni.missioni !== false].join("/");
  if (versioni.has(chiave)) return versioni.get(chiave);
  const lista = serata.round.slice(0, -2).filter(disponibile);
  const finale = serata.round.slice(-2).filter(disponibile);
  const round = [];
  const atti = serata.minuti / 30;
  const intermezzo = {
    tipo: "momento", titolo: "Intervallo", testo: "Un minuto per fare una pausa.",
    testi: ["Ci ritroviamo tra un minuto. Se siete già pronti, chi guida può premere Avanti."],
    presentaSecondi: 0, secondi: 60, svelaSecondi: 3, classifica: false,
  };
  let residui = serata.minuti * 60 - (atti - 1) * secondi(intermezzo)
    - finale.reduce((t, d) => t + secondi(d), 0);
  for (let atto = 0; atto < atti; atto++) {
    if (atto) round.push({ ...intermezzo, titolo: "Intervallo " + atto });
    let margine = residui / (atti - atto);
    while (margine > 0) {
      // Sceglie sempre un gioco diverso dall'ultimo e conserva le prove
      // troppo lunghe (es. Storia con dieci persone) per l'atto successivo.
      const prossimoTipo = atto < atti - 1 ? intermezzo.tipo : finale[0].tipo;
      const i = lista.findIndex(d => d.tipo !== round.at(-1)?.tipo
        && (d.tipo !== prossimoTipo || margine - secondi(d) >= 55)
        && secondi(d) <= margine + 25);
      if (i < 0) break;
      const [d] = lista.splice(i, 1);
      const prova = { ...d, classifica: round.length % 3 === 2 && d.tipo !== "momento" };
      round.push(prova);
      margine -= secondi(prova);
      residui -= secondi(prova);
    }
  }
  round.push(...finale);
  const versione = { ...serata, round };
  versioni.set(chiave, versione);
  return versione;
}
