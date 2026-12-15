// Limiti v1 da mantenere anche se manca una rotta nel file.
const rotte={
  registra:{nome:24,nick:16},
  profilo:{nome:24,nick:16},
  parere:{testo:1500},
  'segnala-problema':{testo:1500},
  'giocatore-segnala':{motivo:300},
  'regala-monete':{messaggio:80},
  'admin-regalo':{messaggio:300},
  'club-crea':{nome:24,motto:80,sigla:4},
  'club-modifica':{annuncio:200,motto:80,sigla:4}
};
const positive=n=>Number.isSafeInteger(n) && n>0;
export const giorniValidi=n=>positive(n) && n<=30;

function stessiCampi(d,modello){
  return d!=null && typeof d==='object' && !Array.isArray(d) &&
    Object.keys(d).length===Object.keys(modello).length &&
    Object.keys(modello).every(k=>Object.hasOwn(d,k));
}
function lunghezzeValide(d){
  return stessiCampi(d,rotte) && Object.keys(rotte).every(r=>
    stessiCampi(d[r],rotte[r]) && Object.values(d[r]).every(positive));
}

// Una nuova chiave pubblica richiede anche l'aggiornamento esplicito della lista v1.
const pubbliche=new Set([
  'al_contrario','allenamento','avventura','bacheca','categorie','catena','detective',
  'diario','enigma_settimana','filo','intruso','lampo','mappa','ordina','ponte',
  'primi_guidati','raccolta','salvaserie','svela'
].map(k=>'funzioni.'+k));

const regole={
  durata_sessioni:[d=>giorniValidi(d.giorni),{version:1,giorni:30}],
  dimensione_corpo:[d=>positive(d.massimoByte),{version:1,massimoByte:4194304}],
  lunghezze:[d=>lunghezzeValide(d.rotte),{version:1,rotte}],
  interruttori_pubblici:[d=>Array.isArray(d.funzioni) && d.funzioni.length===pubbliche.size &&
    new Set(d.funzioni).size===pubbliche.size && d.funzioni.every(k=>pubbliche.has(k)),null]
};

export function leggiRegolaApi(nome,d,avvisa=console.warn){
  if(!Object.hasOwn(regole,nome)) throw Error('Regola sconosciuta');
  const [valida,riserva]=regole[nome];
  if(d?.version===1 && valida(d)) return d;
  avvisa(nome+'.json incompatibile');
  return riserva;
}
