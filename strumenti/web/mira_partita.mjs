// node strumenti/web/mira_partita.mjs [spettacolo|asta|classica] > partita.json
// Solo per la prova guidata. Nessuna stanza, connessione o credenziale reale.
// Ogni scena conserva le due viste del motore, mai lo stato interno della sala.
import assert from "node:assert/strict";
import { pathToFileURL } from "node:url";
import base from "../../party/formati.json" with { type: "json" };
import * as motore from "../../eco/party_motore.js";
import { segna } from "../../eco/party_missioni.js";
import { conMaratone } from "../../eco/party_scalette.js";

const formati = conMaratone(base);

const ospiti = [
  ["Andrei", "bardo"], ["Sofia", "astronoma"], ["Luca", "drago"], ["Giulia", "bibliotecaria"],
];
const [andrei, sofia, luca, giulia] = ospiti.map(([nome]) => nome.toLowerCase());

// Enigmi di scena e valori illustrativi. L'anteprima non consulta né modifica
// il vocabolario, le affinità o il Daily. I punti li calcola sempre il motore.
const sipario = {
  id: "teatro", parola: "sipario",
  indizi: [
    "Se mi alzo, in sala cala il silenzio.",
    "Se mi abbasso, di solito partono gli applausi.",
    "Sono la tenda fra il palco e la platea.",
  ],
};
const classica = [
  { id: "luce", parola: "ombra", indizi: [
    "Ti seguo spesso, ma non faccio rumore.",
    "Al tramonto divento lunghissima.",
    "Mi disegni sul muro mettendo le mani davanti a una lampada.",
  ] },
  { id: "porto", parola: "faro" },
  { id: "film", parola: "banana" },
  { id: "tempo", parola: "clessidra", indizi: [
    "Ho due stanze e un passaggio molto stretto.",
    "Quando mi capovolgi, ricomincio a contare.",
    "Ogni granello di sabbia mi avvicina alla fine.",
  ] },
];
const percentuali = new Map(Object.entries({
  riflesso: 62, fantasma: 34, sagoma: 85, lampada: 45, orologio: 83, sabbia: 72,
  teatro: 47, attore: 28, pubblico: 35, velluto: 52, palco: 64, tenda: 92, sipario: 100,
}));
const aste = [
  { parola: "vulcano", offerte: ["4", "3", "2", "passo"], indizi: "lava cratere", risposta: "vulcano" },
  { parola: "bussola", offerte: ["3", "2", "1"], indizi: "nord", risposta: "bussola" },
  { parola: "cometa", offerte: ["3", "2", "passo"], indizi: "coda cielo", risposta: "aquilone" },
];

function corona() {
  // La lavagna invia una polilinea alla volta, come un dito che si solleva.
  const penna = (colore, punti) => colore + punti.flat().map(n => n.toString(16).padStart(2, "0")).join("");
  const cerchio = (x, y) => penna(0, Array.from({ length: 19 }, (_, i) =>
    [x + Math.round(7 * Math.cos(i*Math.PI/9)), y + Math.round(7 * Math.sin(i*Math.PI/9))]));
  const gemma = (x, y, colore) => penna(colore, [[x, y-15],[x+10,y],[x,y+15],[x-10,y],[x,y-15]]);
  return [
    penna(0, [[57,168],[30,82],[81,121],[128,54],[174,121],[226,82],[199,168],[57,168]]),
    penna(0, [[57,168],[57,194],[199,194],[199,168]]),
    cerchio(30,75), cerchio(128,47), cerchio(226,75),
    gemma(128,123,2), gemma(84,145,1), gemma(172,145,1),
    penna(1, [[67,181],[189,181]]),
    penna(2, [[35,27],[35,52]]), penna(2, [[23,40],[47,40]]),
    penna(1, [[206,38],[206,63]]), penna(1, [[194,51],[218,51]]),
  ];
}

const valida = r => assert.ok(!r.errore, r.errore);

export async function partita(serata = "spettacolo") {
  assert.ok(["spettacolo", "asta", "classica"].includes(serata), "Scegli spettacolo, classica o asta.");
  const asta = serata === "asta";
  const enigmi = serata === "classica" ? classica : [sipario];
  const ctx = {
    // La prima estrazione rende copione, ruoli e premi ripetibili tra le prove.
    formati, ora: 1_000_000, rnd: () => 0,
    servizi: {
      enigma: ({ usati }) => asta ? { id: String(usati.length), parola: aste[usati.length].parola } : enigmi[usati.length],
      valuta: ({ enigma, parola }) => {
        const esatta = parola === enigmi.find(e => e.id === enigma).parola;
        return { esatta, pct: esatta ? 100 : percentuali.get(parola) };
      },
      vicinanza: () => 55,
    },
  };
  const codice = { asta: "42619", classica: "96817", spettacolo: "74192" }[serata];
  const sala = motore.nuovaStanza({ codice, ...ctx });
  sala.serata = serata;
  sala.momentiAttivi = true;
  sala.opzioni.missioni = !asta;
  const scene = [];
  function scena(etichetta, ms, id = andrei) {
    const chi = sala.giocatori.find(persona => persona.id === id);
    assert.ok(chi || !sala.giocatori.length, "Giocatore mancante: " + id);
    if (sala.scadenza) {
      // La regia comprime l'attesa, ma non deve restare ferma a zero.
      ms = Math.min(ms, sala.scadenza - ctx.ora - 250);
      assert.ok(ms >= 1000, "Troppo poco tempo per " + etichetta);
    }
    const vista = chi => structuredClone(motore.vista(sala, chi, formati, ctx.ora));
    scene.push({ tv: vista(null), tel: vista(chi), etichetta, ms });
    ctx.ora += ms;
  }
  async function invia(id, azione) {
    valida(await motore.azione(sala, id, azione, ctx));
  }
  const parola = (id, testo) => invia(id, { testo });
  const vota = (id, voto) => invia(id, { voto });
  const scegli = (id, scelta) => invia(id, { scelta });
  const conferma = id => valida(segna(sala, id, true));
  async function scade() {
    assert.ok(sala.scadenza >= ctx.ora);
    ctx.ora = sala.scadenza;
    valida(await motore.scaduto(sala, ctx));
  }
  async function presenta(tipo, id = andrei) {
    assert.equal(sala.round.tipo, tipo);
    if (sala.fase === "presenta") {
      scena(sala.round.titolo, 5000, id);
      await scade();
    }
  }
  async function svela(testata, id = andrei) {
    if (sala.fase !== "svela") await scade();
    assert.equal(sala.fase, "svela");
    scena(testata, sala.round.tipo === "storia" ? 7400 : 5100, id);
    await scade();
    if (sala.fase === "classifica") {
      const primo = motore.classifica(sala)[0];
      scena("Classifica", 4200, primo.id);
      await scade();
    }
  }

  scena("La sala si apre", 3700);
  for (const [nome, avatar] of ospiti) {
    const id = nome.toLowerCase();
    valida(motore.entra(sala, { id, nome, avatar, ora: ctx.ora }));
    scena("Entra " + nome, id === giulia ? 3500 : 2400, id);
  }
  valida(await motore.avvia(sala, ctx));

  if (asta) {
    for (const turno of aste) {
      await presenta("asta");
      const r = sala.round.dati;
      const rilancio = (id, testo) => invia(id, { testo, scelta: r.turno });
      for (const offerta of turno.offerte) {
        const cap = r.capitani[r.tocca];
        scena(r.banco === null ? "Apre " + sala.squadreAsta[r.tocca].nome : "Il rilancio", 3100, cap);
        await rilancio(cap, offerta);
      }
      const cap = r.capitani[r.banco], voce = r.portavoce[r.banco];
      scena("Gli indizi del capitano", 4000, cap);
      await rilancio(cap, turno.indizi);
      scena("Tocca al portavoce", 5000, voce);
      await rilancio(voce, turno.risposta);
      await svela("Il verdetto", voce);
    }
    assert.equal(sala.fase, "fine");
    scena("Sole e Luna", 11000);
    return scene;
  }

  async function serataClassica() {
    await presenta("indovina", luca);
    scena("In cerca della parola", 3300, luca);
    await parola(sofia, "riflesso");
    await parola(andrei, "sagoma");
    await parola(giulia, "fantasma");
    await parola(luca, "ombra");
    scena("Luca al primo colpo", 3100, luca);
    await svela("La risposta", luca);

    await presenta("telepatia", sofia);
    scena("Cosa c’è in cucina?", 3300, giulia);
    for (const id of [sofia, giulia, andrei]) await parola(id, "padella");
    await parola(luca, "mestolo");
    await svela("Luca fuori dal coro", luca);

    await presenta("momento");
    const sceglie = sala.round.dati.sceglie;
    scena("Il primo sceglie la sfida", 3700, sceglie);
    await scegli(sceglie, 0);
    await svela("La sfida in salotto", giulia);

    await presenta("impostore");
    scena("Il ruolo di Andrei", 3400);
    await parola(sofia, "luce");
    await parola(andrei, "onda");
    scena("La parola di Sofia", 3400, sofia);
    await parola(giulia, "scogliera");
    await parola(luca, "porto");
    scena("Chi sta fingendo?", 4400, giulia);
    await vota(sofia, andrei);
    await vota(luca, andrei);
    await vota(giulia, andrei);
    await vota(andrei, sofia);
    scena("Ultima possibilità", 4600, andrei);
    await parola(andrei, "faro");
    await svela("Il colpo dell’impostore");

    await presenta("scrivi_vota", luca);
    scena("La prima al cinema", 3200, sofia);
    await parola(andrei, "Il buono, il brutto e la buccia");
    await parola(luca, "Un casco per due");
    await parola(giulia, "Matura per finta");
    await parola(sofia, "Scivolata sul tappeto rosso");
    scena("I titoli in gara", 6300, giulia);
    await vota(andrei, sofia);
    await vota(sofia, luca);
    await vota(luca, sofia);
    await vota(giulia, sofia);
    conferma(luca);
    await svela("Il premio della critica", sofia);

    await presenta("indovina");
    scena("Tutto per tutto", 4200, luca);
    await parola(andrei, "orologio");
    await parola(giulia, "clessidra");
    await parola(sofia, "sabbia");
    ctx.ora = sala.scadenza - 5000;
    scena("Ultimi secondi", 4750, sofia);
    await parola(luca, "clessidra");
    await svela("Una corsa contro il tempo", giulia);
  }

  async function talenti() {
    await presenta("chi_di_noi", sofia);
    scena("Missione segreta", 4400, sofia);
    await vota(sofia, giulia);
    await vota(andrei, giulia);
    scena("Chi improvvisa la sigla?", 3500, andrei);
    await vota(giulia, sofia);
    await vota(luca, giulia);
    await svela("La scelta del gruppo", giulia);

    await presenta("mimo");
    scena("Solo il mimo vede la parola", 4000);
    await parola(giulia, "acrobata");
    await parola(sofia, "giocoliere");
    scena("Un primo tentativo", 3900, giulia);
    await parola(luca, "il giocoliere");
    scena("Due su tre", 3000, luca);
    await svela("Il gesto giusto", sofia);

    await presenta("telepatia", luca);
    scena("Pensate alla stessa cosa?", 4000, luca);
    for (const id of [sofia, giulia, andrei]) await parola(id, "specchio");
    scena("Manca solo Luca", 3500, sofia);
    await parola(luca, "specchio");
    await svela("Quattro menti, una parola", luca);

    await presenta("disegno", sofia);
    const disegno = sala.round.dati;
    assert.equal(disegno.parola, "corona");
    assert.equal(disegno.artista, sofia);
    scena("La tela di Sofia", 3200, sofia);
    for (const [i, tratto] of corona().entries()) {
      await scegli(sofia, [sala.scadenza, disegno.revisione, tratto].join("/"));
      if (i === 0) scena("Il primo tratto", 2000, sofia);
      if (i === 2) {
        await parola(luca, "castello");
        scena("Un castello?", 2700, luca);
      }
      if (i === 5) scena("Compaiono le gemme", 2200, sofia);
    }
    await parola(giulia, "corona");
    await parola(andrei, "corona");
    scena("Giulia e Andrei ci sono", 3700, giulia);
    conferma(sofia);
    await svela("La corona di Sofia", sofia);

    await presenta("processo", luca);
    scena("Luca alla sbarra", 4100, luca);
    await parola(luca, "I biglietti erano veri. Il pubblico era immaginario!");
    scena("La difesa di Luca", 4500, giulia);
    await scegli(giulia, 0);
    await scegli(andrei, 1);
    scena("La giuria decide", 3200, andrei);
    await scegli(sofia, 0);
    await svela("Il verdetto", luca);

    await presenta("intesa", giulia);
    scena("L’assistente di Giulia", 4400, giulia);
    for (const id of [giulia, andrei, sofia]) await parola(id, "coniglio");
    scena("Tre risposte in segreto", 3400, sofia);
    await parola(luca, "pinguino");
    await svela("Un coniglio nel cilindro", giulia);

    await presenta("non_ridere");
    scena("Il monologo di Andrei", 5000);
    await scegli(sofia, 0);
    await scegli(giulia, 1);
    scena("Chi ha riso?", 3700, luca);
    await scegli(luca, 0);
    await svela("Risate in sala");

    await presenta("storia");
    const copione = [
      "«Leggo il testamento della ciabatta», annunciò.",
      "«Lascio il teatro al coniglio di Giulia.»",
      "Il coniglio mise in vendita i biglietti.",
      "Luca li comprò tutti. Finalmente un pubblico vero!",
    ];
    for (const frase of copione) {
      const id = sala.round.dati.protagonista;
      scena(sala.giocatori.find(x => x.id === id).nome + " continua la storia", 4400, id);
      await parola(id, frase);
    }
    conferma(giulia);
    await svela("Il colpo di scena", giulia);

    await presenta("traditore", sofia);
    scena("Chi ha seminato dubbi?", 4000, giulia);
    await vota(giulia, andrei);
    await vota(luca, andrei);
    scena("I sospetti della sala", 3700, sofia);
    await vota(andrei, luca);
    await vota(sofia, andrei);
    await svela("Giù la maschera", giulia);

    await presenta("indovina", giulia);
    const inizio = ctx.ora, intervallo = sala.round.dati.indiziOgni * 1000;
    scena("Il primo indizio", 4200, giulia);
    await parola(giulia, "teatro");
    await parola(luca, "attore");
    await parola(andrei, "pubblico");
    ctx.ora = inizio + intervallo;
    scena("A caccia della parola", 4700);
    await parola(sofia, "palco");
    await parola(giulia, "velluto");
    ctx.ora = inizio + intervallo * 2;
    scena("Tre indizi sul tabellone", 4000, sofia);
    await parola(luca, "tenda");
    await parola(andrei, "sipario");
    scena("La prima soluzione", 4200);
    await parola(giulia, "sipario");
    ctx.ora = sala.scadenza - 5000;
    scena("Gli ultimi cinque secondi", 4750, luca);
    await svela("La parola era «sipario»");
  }

  if (serata === "classica") await serataClassica();
  else await talenti();
  assert.equal(sala.fase, "fine");

  const finale = motore.vista(sala, null, formati, ctx.ora).finale;
  if (finale) {
    for (const m of finale.momenti) scena("Ricordi · Round " + m.round, finale.durata, m.id);
  }
  scena("Il podio", 11000, motore.classifica(sala)[0].id);
  scena("Missioni svelate", 7600, giulia);
  return scene;
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  process.stdout.write(JSON.stringify(await partita(process.argv[2])));
}
