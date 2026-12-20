// I risultati sono pubblicabili solo il giorno seguente (calendario di Roma).
// Non conserviamo tentativi individuali, testi arbitrari o nomi nel riepilogo.
import catalogo from "../apps/gioco/assets/dati/enigmi.json" with { type: "json" };
import { enigmi, formeIn, inLingua, internazionale, LINGUE_GIOCO, rispostaEsatta } from "./percorsi.js";

const MINIMO = 20, GRUPPO = 5;
const giornoUTC = (g) => Date.parse(g + "T00:00:00Z") / 86400000;
export const ieri = (oggi) => new Date((giornoUTC(oggi) - 1) * 86400000).toISOString().slice(0, 10);

// Stesso indice di Catalogo.daily sul telefono, anche quando il Daily di
// Surrexi è assente o incompleto. La soluzione non arriva mai dal client.
const solo = new Set(catalogo.percorsi.solo);
const ordine = catalogo.daily?.length ? catalogo.daily : catalogo.enigmi.map(e => e.id);
const altri = ordine.filter(id => !solo.has(id));
const giorni = altri.length ? altri : ordine;
export function dailyCatalogo(giorno) {
  const offset = giornoUTC(giorno) - giornoUTC("2026-01-01");
  for (let i = 0; i < giorni.length; i++) {
    const e = enigmi.get(giorni[((offset + i) % giorni.length + giorni.length) % giorni.length]);
    if (e && internazionale(e) && LINGUE_GIOCO.every(l => l === "it" || e.lingue?.[l]?.accettate?.length)) return e;
  }
  return null; // Non aggregare cataloghi incompatibili.
}

// Elenco chiuso di nomi comuni scelti fra le voci del catalogo. Non prendere
// per buone parole inviate dagli utenti o dal catalogo dei contributi online.
const voci = new Set(`
candela bicchiere forchetta pioggia musica pompelmo montagna carbonio bilancia biscotto orso melone zebra
lago pentola cioccolato quercia tram violoncello formaggio sassofono gorilla elicottero aeroporto telefono
farina penisola risotto uva sedia ferro autobus oceano nave limone cuffie microfono modem libellula nebbia
pittura coccinella stalattite serpente imbuto fiume arcobaleno sottomarino miele valigia router foresta tennis
fungo canoa pinza ossigeno lasagna lampada elefante martello tromba lampone portafoglio coniglio cometa
ciliegia magnete pettine stampante melanzana forbici libro caffè ciclismo scimpanzé larice asciugamano
tamburo violino rinoceronte poesia vento grotta museo zanzara orologio termometro ghepardo zaino batteria
aereo tavolo cipolla prisma lievito letto lucchetto cacciavite cavolfiore altoparlante telescopio padella
lattuga delfino duna ombrello scherma pappagallo formica microscopio riso tartaruga neve arcipelago
pallavolo frittata broccolo gelato yogurt calamaro cavallo torta proiettore nuoto terremoto spaghetti chiave
teatro leopardo patata cascata specchio idrogeno stazione camion peperone fotocamera fragola ghiacciaio
tornado anguria orchidea ginnastica rame scoiattolo farfalla polpo ospedale latte granchio nuvola chitarra
biblioteca schermo trattore ragno pane cuscino ghiaccio aglio sci barometro atletica estuario burro fulmine
sedano sapone deserto arrampicata carota vulcano scultura pattinaggio oro pomodoro bottiglia caricabatterie
spazzolino gatto funivia francobollo rugby acqua pianoforte rana isola metropolitana aragosta cane automobile
calcio penna mouse bussola marea pinguino giraffa pipistrello camaleonte castoro riccio ape canguro tastiera
satellite drone algoritmo atomo eclissi fotosintesi romanzo orchestra fotografia frigorifero lavatrice scala
tenda rubinetto spugna bambù cactus girasole castagna ponte treno semaforo ascensore bicicletta faro cuore
polmone pelle sonno scheletro eco ombra evaporazione scacchi puzzle dizionario lettera mappa finestra cappello
sciarpa guanto occhiali bottone cerniera borsa telecomando lavagna gomma aspirapolvere frullatore coltello
tazza tappeto divano sveglia campanello bandiera aquilone altalena ancora paracadute razzo astronauta lumaca
ragnatela nido uovo matita pavone
`.trim().split(/\s+/));
const dizionari = new Map();
function dizionario(lingua) {
  if (!dizionari.has(lingua)) {
    const parole = new Set();
    for (const e of enigmi.values()) {
      if (!voci.has(e.parola) || (lingua !== "it" && !e.lingue?.[lingua]?.accettate?.length)) continue;
      const parola = inLingua(e, lingua).parola;
      if (/^\p{L}{2,32}$/u.test(parola)) parole.add(parola);
    }
    dizionari.set(lingua, parole);
  }
  return dizionari.get(lingua);
}

async function attivo(env) {
  if (!env.ASPETTO) return true;
  let timer;
  try {
    const leggi = async () => {
      const r = await env.ASPETTO.get(env.ASPETTO.idFromName("aspetto")).fetch(new Request("https://x/manifesto"));
      if (!r.ok) return false;
      const regola = (await r.json()).regole?.["funzioni.daily_ieri"];
      if (!regola || Date.parse(regola.dal) > Date.now() || Date.parse(regola.al) <= Date.now()) return true;
      return regola.valore === true;
    };
    return await Promise.race([leggi(), new Promise(resolve => { timer = setTimeout(() => resolve(false), 1000); })]);
  } catch {
    return false;
  } finally {
    clearTimeout(timer);
  }
}

// Due giorni a rotazione, senza scansioni dei singoli risultati. L'impronta
// giornaliera serve solo contro doppi invii, anche con nick o lingua diversi.
const chiave = (g, lingua) => "daily-ieri:" + (giornoUTC(g) % 2) + ":" + lingua;
async function impronta(g, id) {
  const bytes = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(g + ":" + id));
  return Array.from(new Uint8Array(bytes, 0, 16), x => x.toString(16).padStart(2, "0")).join("");
}

export async function riassumi(st, env, giorno, b, dailyServer, oggiRoma) {
  const { accountDaily, lingua, piste, risolta, tentativi } = b;
  if (!accountDaily || !LINGUE_GIOCO.includes(lingua) || !Array.isArray(piste) || piste.length > 30 ||
      typeof risolta !== "boolean" || !Number.isInteger(tentativi) || piste.length > tentativi - Number(risolta)) return;
  const e = dailyServer ?? dailyCatalogo(giorno);
  if (!e?.parola || e.id !== b.enigma || !await attivo(env)) return;
  const parola = inLingua(e, lingua).parola;
  const forme = formeIn(e, lingua);
  const ammesse = dizionario(lingua);
  const valide = new Set(piste.filter(p => ammesse.has(p) && !rispostaEsatta(forme, p, lingua)));
  const firma = await impronta(giorno, accountDaily);
  const indice = "daily-visti:" + firma.slice(0, 2);
  const k = chiave(giorno, lingua);
  await st.transaction(async tx => {
    const precedenti = await tx.get(indice);
    const visti = precedenti?.giorno === giorno ? precedenti.firme : [];
    if (visti.includes(firma)) return;
    const salvato = await tx.get(k);
    const dati = salvato?.giorno === giorno ? salvato :
      { giorno, enigma: e.id, parola, totale: 0, primi: 0, frequenze: {} };
    if (oggiRoma() !== giorno || dati.enigma !== e.id || dati.parola !== parola) return;
    dati.totale++;
    if (risolta && tentativi === 1) dati.primi++;
    for (const p of valide) dati.frequenze[p] = (dati.frequenze[p] || 0) + 1;
    visti.push(firma);
    await tx.put({ [indice]: { giorno, firme: visti }, [k]: dati });
  });
}

export async function riepilogo(st, env, oggi, lingua) {
  const giorno = ieri(oggi);
  const vuoto = { giorno, lingua, disponibile: false };
  if (!await attivo(env)) return vuoto;
  const dati = await st.get(chiave(giorno, lingua));
  if (dati?.giorno !== giorno || dati.totale < MINIMO) return vuoto;
  const { totale, enigma, parola, primi } = dati;
  const pubblicabile = n => n >= GRUPPO && totale - n >= GRUPPO;
  const percentuale = n => Math.round(n * 100 / totale);
  const primoColpo = pubblicabile(primi) ? percentuale(primi) : null;
  const piste = Object.entries(dati.frequenze)
    .filter(([p, n]) => dizionario(lingua).has(p) && pubblicabile(n))
    .sort(([p, a], [q, b]) => b - a || p.localeCompare(q, lingua))
    .slice(0, 3)
    .map(([parola, n]) => ({ parola, percentuale: percentuale(n) }));
  if (primoColpo == null && !piste.length) return vuoto;
  return { giorno, lingua, disponibile: true, enigma, parola, totale, piste, primoColpo };
}
