// Grafica nuova dal server (13/12/2026): skin delle feste dei personaggi e copertine dei casi Detective
// dipinte a mano entrano da sole, senza caricarle una per una dal pannello e senza una build.
// Le immagini stanno nel sito (contenuti/grafica/, file statici del Worker); a ogni giro del cron le prime
// che mancano finiscono nel catalogo Studio (skin) e nell'archivio delle copertine (casi), come se le avesse
// caricate l'admin. Ogni cosa si importa UNA volta: dopo, l'admin la può cambiare, ritirare o
// rifare con Mira dal pannello e il cron non la tocca più.
// Interruttore: funzioni.grafica_server (Impostazioni › Interruttori). Spento = non importa più niente
// (quello già importato resta: si ritira dal pannello Studio o si cambia in «Copertine dei casi»).
import { impronta, tipoDaByte } from "./aspetto.js";
import corvo from "./saghe/eredita-del-corvo.json" with { type: "json" };
import misteri from "./saghe/misteri-dicembre.json" with { type: "json" };

const CARTELLA = "/contenuti/grafica";
const PERSONAGGI = { atlas: "Atlas", echo: "Echo", loki: "Loki", nova: "Nova", nyx: "Nyx" };
const POSE = ["base", "parla", "posa2"];
const SKIN_PER_GIRO = 5;

// Skin delle feste: quelle «evento» le vedono tutti nel periodo (chi gioca una partita in quei giorni se la
// tiene per sempre); la leggendaria si compra nello Studio. Ore di Roma.
export const FESTE_SKIN = {
  natale: {
    nome: { it: "Natale", en: "Christmas", es: "Navidad", pt: "Natal", fr: "Noël", de: "Weihnachten" },
    rarita: "Rara", evento: true, dal: "2026-12-08T00:00:00+01:00", al: "2026-12-31T00:00:00+01:00",
    regola: { misura: "partiteEvento", soglia: 1 },
    come: { it: "Gioca una partita durante le feste di Natale", en: "Play a game during the Christmas holidays", es: "Juega una partida durante las fiestas de Navidad", pt: "Jogue uma partida durante as festas de Natal", fr: "Joue une partie pendant les fêtes de Noël", de: "Spiele während der Weihnachtstage eine Partie" },
  },
  capodanno: {
    nome: { it: "Capodanno", en: "New Year", es: "Año Nuevo", pt: "Ano-Novo", fr: "Nouvel An", de: "Neujahr" },
    rarita: "Epica", evento: true, dal: "2026-12-31T00:00:00+01:00", al: "2027-01-07T00:00:00+01:00",
    regola: { misura: "partiteEvento", soglia: 1 },
    come: { it: "Gioca una partita a Capodanno", en: "Play a game at New Year", es: "Juega una partida en Año Nuevo", pt: "Jogue uma partida no Ano-Novo", fr: "Joue une partie au Nouvel An", de: "Spiele an Neujahr eine Partie" },
  },
  leggendaria: {
    nome: { it: "Leggendaria", en: "Legendary", es: "Legendaria", pt: "Lendária", fr: "Légendaire", de: "Legendär" },
    rarita: "Leggendaria", evento: false, prezzo: 1500, regola: { misura: "manuale" },
    come: { it: "Nello Studio del negozio", en: "In the Shop Studio", es: "En el Estudio de la tienda", pt: "No Estúdio da loja", fr: "Dans le Studio de la boutique", de: "Im Studio des Shops" },
  },
};

// Copertine dipinte: episodio di una saga (eco/saghe/) → cartella in contenuti/grafica/detective/.
export const COPERTINE = [
  ...[1, 2, 3, 4, 5].map((n) => ({ saga: corvo, episodio: n, nome: "corvo_ep" + n })),
  { saga: misteri, episodio: 1, nome: "ricetta" },
  { saga: misteri, episodio: 2, nome: "voce_1812" },
];

const archivio = (env) => env.ASPETTO.get(env.ASPETTO.idFromName("aspetto"));
const raccolta = (env) => env.RACCOLTA.get(env.RACCOLTA.idFromName("principale"));

async function file(env, percorso) {
  const r = await env.ASSETS.fetch(new Request("https://assets.local" + percorso));
  if (!r.ok) return null;
  const dati = new Uint8Array(await r.arrayBuffer());
  return dati.length ? dati : null;
}

const acceso = (m) => m?.regole?.["funzioni.grafica_server"]?.valore !== false;

/** Le skin delle feste che mancano nel catalogo Studio: caricate e pubblicate (al massimo SKIN_PER_GIRO per giro). */
export async function importaSkin(env, m, { perGiro = SKIN_PER_GIRO } = {}) {
  const ar = archivio(env), esito = { skin: 0 };
  for (const [pers, nomePers] of Object.entries(PERSONAGGI)) {
    for (const [festa, f] of Object.entries(FESTE_SKIN)) {
      if (esito.skin >= perGiro) return esito;
      const id = `skin_${pers}_${festa}`;
      if (m.premi?.[id]) continue; // già importata (o creata a mano con lo stesso id): non si tocca
      const pose = {};
      for (const p of POSE) {
        const dati = await file(env, `${CARTELLA}/skin/${pers}/${festa}/${p}.webp`);
        if (!dati) continue;
        const tipo = tipoDaByte(dati), imp = await impronta(dati);
        if (!tipo) continue;
        await ar.fetch(new Request("https://x/carica-immagine", { method: "POST", body: dati,
          headers: { "x-meta": encodeURIComponent(JSON.stringify({ tipo, impronta: imp })) } }));
        pose[p] = imp;
      }
      if (!pose.base) { esito.mancanti = (esito.mancanti || 0) + 1; continue; }
      const nome = Object.fromEntries(Object.entries(f.nome).map(([l, x]) => [l, `${nomePers} · ${x}`]));
      const voce = { tipo: "skin", personaggio: pers, nome, come: f.come, rarita: f.rarita, regola: f.regola, prezzo: f.prezzo ?? null,
        pose, evento: f.evento, ...(f.dal ? { dal: f.dal, al: f.al } : {}) };
      const r = await ar.fetch(new Request("https://x/catalogo-salva-premio", { method: "POST",
        body: JSON.stringify({ nuovoId: id, voce, chi: "grafica nuova" }) }));
      if (!r.ok) { esito.errori = (esito.errori || 0) + 1; continue; }
      await ar.fetch(new Request("https://x/catalogo-stato", { method: "POST", body: JSON.stringify({ id, stato: "pubblicato", chi: "grafica nuova" }) }));
      esito.skin++;
    }
  }
  return esito;
}

const normale = (s) => String(s || "").toLowerCase().replace(/\s+/g, " ").trim();

/** Copertina e sfondo dipinti dei casi delle saghe: al posto di quelli fatti da Mira (che restano come «prima»). */
export async function importaCopertine(env) {
  const ar = archivio(env), esito = { copertine: 0 };
  const indice = await (await ar.fetch("https://x/casi-indice")).json();
  indice.fatte ||= {}; indice.lavori ||= {}; indice.prima ||= {}; indice.dipinte ||= {};
  const r = await raccolta(env).fetch(new Request("https://x/api/casi-revisione?filtro=tutti"));
  const casi = ((await r.json()).casi || []).filter((c) => /^caso-\d+$/.test(c.id || ""));
  let cambiato = false;
  for (const x of COPERTINE) {
    const ep = x.saga.episodi.find((e) => e.episodio === x.episodio);
    const titolo = normale(ep?.lingue?.it?.titolo);
    const caso = titolo && casi.find((c) => normale(c.titolo) === titolo);
    if (!caso) continue; // saga non ancora caricata nel pannello: si riprova al prossimo giro
    for (const tipo of ["copertina", "sfondo"]) {
      const chiave = caso.id + ":" + tipo;
      if (indice.dipinte[chiave]) continue;
      const dati = await file(env, `${CARTELLA}/detective/${x.nome}/${tipo}.jpg`);
      if (!dati) continue;
      if (indice.fatte[chiave]) {
        // quella di Mira resta da parte: «Torna alla precedente» nel pannello la rimette
        const v = await ar.fetch("https://x/caso/" + chiave);
        if (v.ok) {
          await ar.fetch(new Request("https://x/caso-salva", { method: "POST", body: await v.arrayBuffer(),
            headers: { "x-meta": encodeURIComponent(JSON.stringify({ chiave: chiave + ":prima", tipo: v.headers.get("content-type") || "image/jpeg" })) } }));
          indice.prima[chiave] = Date.now();
        }
      }
      await ar.fetch(new Request("https://x/caso-salva", { method: "POST", body: dati,
        headers: { "x-meta": encodeURIComponent(JSON.stringify({ chiave, tipo: tipoDaByte(dati) || "image/jpeg", prompt: "grafica nuova" })) } }));
      indice.fatte[chiave] = Date.now(); delete indice.lavori[chiave];
      indice.dipinte[chiave] = x.nome;
      esito.copertine++; cambiato = true;
    }
  }
  if (cambiato) await ar.fetch(new Request("https://x/casi-indice", { method: "POST", body: JSON.stringify(indice) }));
  return esito;
}

/** Un giro del cron: prima le copertine (poche e leggere), poi le skin che mancano. */
export async function graficaServer(env) {
  if (!env.ASPETTO || !env.RACCOLTA || !env.ASSETS) return { saltato: "binding" };
  const m = await (await archivio(env).fetch(new Request("https://x/manifesto"))).json();
  if (!acceso(m)) return { spento: true };
  const esito = { ...(await importaCopertine(env)), ...(await importaSkin(env, m)) };
  if (esito.copertine || esito.skin || esito.errori) console.log("GRAFICA_SERVER", JSON.stringify(esito));
  return esito;
}
