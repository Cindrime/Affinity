// Duelli 1v1 senza ripetizioni (24/12/2026, Andrei: «nelle partite 1v1 escono spesso gli stessi enigmi»).
// Prima l'enigma lo proponeva il telefono di chi apriva la ricerca: il server non ricordava le partite passate
// e di chi entrava per secondo non guardava niente. Ora il server tiene per ogni giocatore gli enigmi già usciti
// nei duelli («dvis:<id>», dal più vecchio al più recente), ci unisce quelli salvati nei suoi progressi
// (risolti e recenti, anche delle altre modalità) e sceglie un enigma nuovo per TUTTI E DUE.
// Finiti i nuovi, tornano solo quelli giocati da più tempo.
// Interruttore admin: «Duelli senza ripetizioni» (cfg:duelli-vari:v1, campo attivo; acceso di base).
import { percorsi, scegliDuello, enigmaDa, idsV2, vaBenePer } from './percorsi.js';
import { parolaComune } from './lingue_enigma.js';

export const CHIAVE_CFG = 'cfg:duelli-vari:v1';
const chiave = (uid) => 'dvis:' + uid;
const MASSIMO = 600;

export const attivo = async (st) => (await st.get(CHIAVE_CFG))?.attivo !== false;
const caso = (n) => crypto.getRandomValues(new Uint32Array(1))[0] % n;
// Si confronta la parola, non solo l'id: due enigmi con la stessa soluzione per chi gioca sono una ripetizione.
const parolaDi = (id) => (enigmaDa(id) && parolaComune(enigmaDa(id))) || id;

/** Quante partite fa il giocatore ha visto ogni parola (0 = l'ultima). Chi non c'è non l'ha mai vista. */
async function distanze(st, uid) {
  const nativa = (await st.get('d:' + uid))?.dati?.nativa;
  const lista = (x) => Array.isArray(x) ? x.filter((id) => typeof id === 'string') : [];
  const visti = [...lista(nativa?.risolti), ...lista(nativa?.recenti), ...lista(await st.get(chiave(uid)))];
  return new Map(visti.map((id, i) => [parolaDi(id), visti.length - 1 - i]));
}

/**
 * L'enigma di un duello tra i giocatori [uids]. [proposto] (dal telefono) si tiene se è nuovo per tutti.
 * [esclusi]: mai (le vittorie già contate per la Classificata); [fermi]: sospesi o tolti dall'admin;
 * [lingue]: quelle di chi gioca, l'enigma deve esserci in tutte; [portate]: catalogo reso di una lingua sola dall'admin;
 * [varia]: la Classica pesca anche dagli enigmi approvati di Mira (interruttore «Classica varia»).
 */
export async function scegli(st, { classica, proposto, uids, esclusi = [], fermi = new Set(), varia = true, lingue, portate }) {
  if (!await attivo(st)) return scegliDuello(classica, proposto, esclusi, { lingue, portate });
  const fissi = classica ? percorsi.classica : percorsi.classificata;
  const pool = [...fissi, ...(!classica || varia ? idsV2() : [])]
    .filter((id) => !esclusi.includes(id) && !fermi.has(id) && vaBenePer(id, lingue, portate));
  if (!pool.length) return scegliDuello(classica, proposto, esclusi, { lingue, portate });
  const viste = await Promise.all(uids.map((uid) => distanze(st, uid)));
  const daQuanto = (id) => Math.min(...viste.map((v) => v.get(parolaDi(id)) ?? Infinity));
  const conEta = pool.map((id) => ({ id, eta: daQuanto(id) }));
  let scelta = conEta.filter((x) => x.eta === Infinity);
  if (!scelta.length) scelta = conEta.sort((a, b) => b.eta - a.eta).slice(0, Math.ceil(conEta.length / 4));
  return scelta.some((x) => x.id === proposto) ? proposto : scelta[caso(scelta.length)].id;
}

/** Il duello è cominciato: l'enigma entra nella memoria dei giocatori veri. */
export async function segna(st, enigma, uids) {
  for (const uid of uids) {
    if (String(uid).startsWith('bot:')) continue;
    const prima = await st.get(chiave(uid)) || [];
    await st.put(chiave(uid), [...prima.filter((id) => id !== enigma), enigma].slice(-MASSIMO));
  }
}

/** Da quale elenco viene l'enigma di un duello già creato (chi entra col codice non cambia tipo di partita). */
export const diClassica = (d) => percorsi.classica.includes(d.enigma) || (!percorsi.classificata.includes(d.enigma) && !!d.amichevole);
