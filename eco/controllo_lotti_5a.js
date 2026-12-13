// Solo dati distribuiti col server. Le impostazioni salvate hanno lettori propri.
const lingue = ['it','en','es','fr','de','pt-BR'];
const testo = x => typeof x === 'string' && x.trim() !== '';
const oggetto = x => x !== null && typeof x === 'object' && !Array.isArray(x);
const tradotto = x => oggetto(x) && lingue.every(l => testo(x[l]));
const conNumero = x => tradotto(x) && lingue.every(l => x[l].includes('{n}'));
const elenco = (x, valida) => Array.isArray(x) && x.length > 0 && x.every(valida);
const dizionario = x => oggetto(x) && elenco(Object.values(x), tradotto);
const positivo = n => Number.isSafeInteger(n) && n > 0;
const data = x => testo(x) && /^\d{4}-\d\d-\d\d$/.test(x) && Number.isFinite(Date.parse(x)) &&
  new Date(x).toISOString().startsWith(x);
const regole = {
  allarme_errori_5a: d => positivo(d.soglia),
  annuncio_5a: d => tradotto(d.testi) && ((d.dal === '' && d.al === '' && !d.attivo) ||
    (data(d.dal) && data(d.al) && d.dal <= d.al)),
  bonus_orario_5a: d => [2,3].includes(d.moltiplicatore) &&
    ((d.inizio === null && d.fine === null && !d.attivo) ||
      (testo(d.inizio) && testo(d.fine) && Date.parse(d.inizio) < Date.parse(d.fine))),
  cache_pubblica: d => positivo(d.secondi) && d.secondi <= 60,
  caso_settimana_5a: d => data(d.lunedi) && new Date(d.lunedi).getUTCDay() === 1 && elenco(d.ciclo,tradotto),
  categorie_pareri_5a: d => dizionario(d.categorie),
  consigli_5a: d => elenco(d.consigli,tradotto),
  copertura_enigmi_5a: d => positivo(d.sogliaPercentuale) && d.sogliaPercentuale <= 100,
  filtro_nick_5a: d => elenco(d.vietate,testo) && Array.isArray(d.facoltative) && d.facoltative.every(testo),
  frase_giorno_5a: d => elenco(d.frasi,tradotto) && d.frasi.length === 60,
  limite_amici_5a: d => positivo(d.massimo) && d.massimo <= 100 && conNumero(d.testi),
  limite_club_5a: d => positivo(d.massimo) && d.massimo <= 30 && conNumero(d.testi),
  novita_app_5a: d => elenco(d.novita,n => testo(n?.versione) && tradotto(n.testi)),
  promemoria_daily_5a: d => tradotto(d.testi),
  promemoria_ospite_5a: d => positivo(d.soglia) && tradotto(d.testi),
  reazioni_sfide_5a: d => dizionario(d.reazioni),
  sola_lettura_5a: d => tradotto(d.testi),
  stato_profilo_5a: d => dizionario(d.frasi),
  traguardi_posta_5a: d => conNumero(d.testi) && elenco(d.soglie,positivo) &&
    d.soglie.every((n,i) => !i || n > d.soglie[i-1])
};

const riserve = {
  annuncio_5a:{testi:{},dal:'',al:''},
  bonus_orario_5a:{inizio:null,fine:null,moltiplicatore:2},
  cache_pubblica:{secondi:15},
  caso_settimana_5a:{ciclo:[]},
  copertura_enigmi_5a:{sogliaPercentuale:90},
  filtro_nick_5a:{vietate:[],facoltative:[]},
  frase_giorno_5a:{frasi:[]},
  limite_amici_5a:{massimo:100,testi:{it:'Limite amici raggiunto.'}},
  limite_club_5a:{massimo:30,testi:{it:'Il Club è al completo.'}},
  sola_lettura_5a:{testi:{it:'Il server è in sola lettura. Riprova più tardi.'}}
};

export function controlla(nome,dati,avvisa=console.warn) {
  if (!Object.hasOwn(regole,nome)) throw new Error('Catalogo sconosciuto');
  const senzaStato = nome === 'frase_giorno_5a' || nome === 'copertura_enigmi_5a';
  if (oggetto(dati) && dati.version === 1 && (senzaStato || typeof dati.attivo === 'boolean') &&
      regole[nome](dati)) return dati;
  avvisa(nome + '.json incompatibile, uso i valori di riserva');
  // Cache e moduli amministrativi usano la versione anche per le scritture successive.
  const version = ['cache_pubblica','annuncio_5a','bonus_orario_5a'].includes(nome) ? 1 : 0;
  return {version,attivo:false,...riserve[nome]};
}
