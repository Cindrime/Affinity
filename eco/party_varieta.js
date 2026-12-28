// Memoria privata della stanza, mai inclusa nelle viste di TV e telefoni.
// Usiamo il testo prima di sostituire i nomi. Vale anche fra serate diverse
// nella stessa stanza e non richiede un account né un archivio permanente.
const chiave = x => x.normalize("NFC").trim().toLowerCase().replace(/\s+/g," ");
const MAX_RECENTI = 96;

export function estraiTesto(s, lista, rnd) {
  const scegli = a => a[Math.floor(rnd() * a.length)];
  if (!s.varietaAttiva || !lista.length) return scegli(lista);
  const recenti = s.testiRecenti ??= [];
  const nuovi = lista.filter(x => !recenti.includes(chiave(x)));
  // Quando l'intero gruppo è già uscito, riapri la metà meno recente.
  // Evita sia il doppione al cambio di giro sia un ordine fisso per sempre.
  const candidati = nuovi.length ? nuovi : [...lista].sort((a,b) =>
    recenti.indexOf(chiave(b)) - recenti.indexOf(chiave(a))
  ).slice(0, Math.ceil(lista.length / 2));
  const testo = scegli(candidati);
  ricorda(s, testo);
  return testo;
}

function ricorda(s, testo) {
  const k = chiave(testo);
  s.testiRecenti = [k,...(s.testiRecenti || []).filter(x => x !== k)].slice(0, MAX_RECENTI);
}

// Nei momenti la carta giocata conta più delle alternative solo mostrate.
export function opzioniMomento(s, mescolate, n) {
  if (!s.varietaAttiva) return mescolate.slice(0,n);
  const viste = s.testiRecenti || [];
  const carte = mescolate.sort((a,b) => viste.indexOf(chiave(a))-viste.indexOf(chiave(b))).slice(0,n);
  for (const carta of carte) ricorda(s,carta);
  return carte;
}

export function segnaMomento(s) {
  const r = s.round.dati;
  if (s.varietaAttiva && r.carte?.[r.scelta]) ricorda(s,r.carte[r.scelta]);
}

// Una probabilità strettamente positiva per tutti: conoscere gli ultimi
// sorteggi non permette di escludere nessuno dal voto.
export function ruoloSegreto(s, gruppo, tipo, rnd) {
  if (!s.varietaAttiva) return gruppo[Math.floor(rnd()*gruppo.length)];
  const attivi = gruppo.filter(g => g.online !== false);
  if (!attivi.length) return null;
  const storico = s.ruoliRecenti ??= {};
  const ultimi = storico[tipo] ??= [];
  const pesi = attivi.map(g => {
    const volte = ultimi.filter(id => id === g.id).length;
    return (ultimi[0] === g.id ? 0.3 : 1) / (1 + volte);
  });
  let soglia = rnd() * pesi.reduce((a,b)=>a+b,0);
  let i = 0;
  while (i < pesi.length-1 && soglia >= pesi[i]) soglia -= pesi[i++];
  ultimi.unshift(attivi[i].id);
  ultimi.length = Math.min(ultimi.length, 2 * attivi.length);
  return attivi[i];
}
