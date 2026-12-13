// Conferma dell'email con premio (dicembre 2026): codice di 6 cifre per email, 15 minuti, 5 tentativi,
// limiti di invio, premio una volta per account, interruttore «premi di valore» spento.
import { test } from "node:test";
import assert from "node:assert/strict";
import { crea } from "./ambiente.mjs";
import * as Libro from "../eco/ledger.js";

const pausa = () => new Promise((r) => setTimeout(r, 20));
const codiceDa = (m) => /\b(\d{6})\b/.exec(m.text)[1];
const sbagliato = (c) => String((+c + 1) % 1000000).padStart(6, "0").replace(/^0/, "1");

function ambienteConPosta() {
  const inviate = [];
  const a = crea({ EMAIL: { send: async (m) => { inviate.push(m); } } });
  return { a, inviate };
}
async function registra(a, nick, extra = {}) {
  const r = await a.chiama("/api/acc/registra", { corpo: { email: nick + "@prova.it", password: "password-lunga", nick, nome: nick, ...extra } });
  assert.equal(r.status, 200, JSON.stringify(r.j));
  return { id: r.j.profilo.id, token: r.j.token, r };
}

test("registrazione: il codice parte subito nella lingua del giocatore, conferma con premio una volta sola", async () => {
  const { a, inviate } = ambienteConPosta();
  const st = a.U.ctx.storage;
  const g = await registra(a, "nuovo", { conferma: true, lingua: "en" });
  assert.equal(g.r.j.profilo.emailConfermata, false);
  assert.deepEqual(g.r.j.confermaEmail, { inviato: true, premio: 100 });
  assert.equal(inviate.length, 1);
  assert.equal(inviate[0].to, "nuovo@prova.it");
  assert.equal(inviate[0].subject, "Confirm your Allusive email");
  assert.match(inviate[0].text, /100 coins/);
  assert.match(inviate[0].html, /ALLUSIVE/);
  const codice = codiceDa(inviate[0]);
  // sul server resta solo l'impronta del codice
  const salvato = await st.get("ec:" + g.id);
  assert.ok(salvato.h && !JSON.stringify(salvato).includes(codice));

  const stato = await a.chiama("/api/acc/email-stato", { token: g.token });
  assert.deepEqual(stato.j, { confermata: false, daConfermare: true, premio: 100, premiValore: false });

  const no = await a.chiama("/api/acc/email-conferma", { token: g.token, corpo: { codice: sbagliato(codice), lingua: "en" } });
  assert.equal(no.status, 400);
  assert.equal(no.j.errore, "Wrong code.");
  assert.equal(no.j.tentativi, 4);

  const ok = await a.chiama("/api/acc/email-conferma", { token: g.token, corpo: { codice: " " + codice + " ", lingua: "en" } });
  assert.equal(ok.status, 200, JSON.stringify(ok.j));
  assert.equal(ok.j.confermata, true);
  assert.equal(ok.j.premio, 100);
  assert.equal(ok.j.profilo.emailConfermata, true);
  assert.equal(await st.get("ec:" + g.id), undefined);
  // il premio arriva nella Posta (senza saldo sul server lo aggiunge il telefono)
  const regali = (await a.chiama("/api/acc/regali", { token: g.token })).j.regali;
  assert.equal(regali.length, 1);
  assert.equal(regali[0].monete, 100);
  assert.equal(regali[0].messaggio, "Email confirmed: thank you! Here is your reward.");
  assert.equal(regali[0].tipoLedger, undefined);

  // di nuovo: niente secondo premio, niente email
  const ancora = await a.chiama("/api/acc/email-conferma", { token: g.token, corpo: { codice } });
  assert.equal(ancora.j.premio, 0);
  assert.equal((await a.chiama("/api/acc/email-codice", { token: g.token, corpo: {} })).status, 400);
  assert.equal(inviate.length, 1);
  assert.equal((await a.chiama("/api/acc/io", { token: g.token })).j.profilo.emailConfermata, true);
  const conSaluto = (await a.chiama("/api/acc/regali", { token: g.token })).j.regali;
  assert.deepEqual(conSaluto.map(m=>m.monete),[100,0]);
  assert.equal(conSaluto[1].id,"benvenuto-v1");

  // anche se un giorno l'email va confermata di nuovo, il premio non torna
  const u = await st.get("u:" + g.id); delete u.emailConfermata; await st.put("u:" + g.id, u);
  a.orologio.ora += 120000;
  const r2 = await a.chiama("/api/acc/email-codice", { token: g.token, corpo: { lingua: "it" } });
  assert.equal(r2.j.premio, 0);
  assert.doesNotMatch(inviate[1].text, /monete/);
  const ok2 = await a.chiama("/api/acc/email-conferma", { token: g.token, corpo: { codice: codiceDa(inviate[1]) } });
  assert.equal(ok2.j.premio, 0);
  assert.deepEqual((await a.chiama("/api/acc/regali", { token: g.token })).j.regali,conSaluto);
});

test("con il saldo sul server il premio entra nel registro delle monete come «email-confermata»", async () => {
  const { a, inviate } = ambienteConPosta();
  const st = a.U.ctx.storage;
  await st.put("cfg:eco", { scritture: true });
  const g = await registra(a, "saldo", { conferma: true });
  await st.transaction((t) => Libro.assicuraTxn(t, g.id, Date.now()));
  const prima = (await st.get("eco:" + g.id)).monete;
  const ok = await a.chiama("/api/acc/email-conferma", { token: g.token, corpo: { codice: codiceDa(inviate[0]) } });
  assert.equal(ok.j.saldo.monete, prima + 100);
  const voci = await Libro.cronologia(st, g.id, 10);
  assert.equal(voci[0].tipo, "email-confermata");
  assert.equal(voci[0].monete, 100);
  const regali = (await a.chiama("/api/acc/regali", { token: g.token })).j.regali;
  assert.equal(regali[0].accreditato, true);
  // il telefono non può chiedere il premio da solo con «movimento»
  const mv = await a.chiama("/api/acc/movimento", { token: g.token, corpo: { voce: "email-confermata", monete: 100, chiave: "furbetto-12345" } });
  assert.equal(mv.status, 400);
  assert.equal((await st.get("eco:" + g.id)).monete, prima + 100);
});

test("codice: scade dopo 15 minuti e dopo 5 tentativi sbagliati", async () => {
  const { a, inviate } = ambienteConPosta();
  const g = await registra(a, "lento", { conferma: true });
  a.orologio.ora += 15 * 60000 + 1000;
  const tardi = await a.chiama("/api/acc/email-conferma", { token: g.token, corpo: { codice: codiceDa(inviate[0]) } });
  assert.equal(tardi.status, 400);
  assert.match(tardi.j.errore, /scaduto/);

  assert.equal((await a.chiama("/api/acc/email-codice", { token: g.token, corpo: {} })).status, 200);
  const codice = codiceDa(inviate[1]);
  for (let i = 0; i < 5; i++) assert.equal((await a.chiama("/api/acc/email-conferma", { token: g.token, corpo: { codice: sbagliato(codice) } })).j.errore, "Codice sbagliato.");
  const finito = await a.chiama("/api/acc/email-conferma", { token: g.token, corpo: { codice } });
  assert.match(finito.j.errore, /scaduto/);
  assert.equal((await a.chiama("/api/acc/email-stato", { token: g.token })).j.confermata, false);
});

test("limiti di invio: un minuto tra due email e al massimo 5 al giorno; senza «conferma» la registrazione non manda email", async () => {
  const { a, inviate } = ambienteConPosta();
  const vecchia = await registra(a, "vecchiaapp");
  assert.equal(vecchia.r.j.confermaEmail, undefined);
  assert.equal(inviate.length, 0);

  const g = await registra(a, "insistente", { conferma: true, lingua: "de" });
  const subito = await a.chiama("/api/acc/email-codice", { token: g.token, corpo: { lingua: "de" } });
  assert.equal(subito.status, 429);
  assert.match(subito.j.errore, /warte eine Minute/);
  for (let i = 0; i < 4; i++) {
    a.orologio.ora += 61000;
    assert.equal((await a.chiama("/api/acc/email-codice", { token: g.token, corpo: {} })).status, 200);
  }
  a.orologio.ora += 61000;
  const troppe = await a.chiama("/api/acc/email-codice", { token: g.token, corpo: { lingua: "fr" } });
  assert.equal(troppe.status, 429);
  assert.match(troppe.j.errore, /demain/);
  assert.equal(inviate.length, 5);
  // l'ultimo codice mandato è quello che vale
  const ok = await a.chiama("/api/acc/email-conferma", { token: g.token, corpo: { codice: codiceDa(inviate[4]) } });
  assert.equal(ok.j.confermata, true);
});

test("email che non parte: niente codice salvato, errore chiaro; senza invio attivo la registrazione funziona lo stesso", async () => {
  const a = crea({ EMAIL: { send: async () => { throw Object.assign(new Error("indirizzo rifiutato"), { code: "E_X" }); } } });
  const g = await registra(a, "finta", { conferma: true, lingua: "es" });
  assert.equal(g.r.j.confermaEmail.inviato, false);
  assert.match(g.r.j.confermaEmail.errore, /No se pudo enviar/);
  assert.equal(await a.U.ctx.storage.get("ec:" + g.id), undefined);

  const b = crea();
  const h = await registra(b, "senzaposta", { conferma: true });
  assert.equal(h.r.j.confermaEmail.inviato, false);
  assert.equal((await b.chiama("/api/acc/email-codice", { token: h.token, corpo: {} })).status, 501);
});

test("Google e Apple contano come email già confermate; gli account vecchi non sono obbligati", async () => {
  const { a } = ambienteConPosta();
  const st = a.U.ctx.storage;
  const g = await registra(a, "googler");
  const u = await st.get("u:" + g.id); u.provider = "google"; await st.put("u:" + g.id, u);
  const io = await a.chiama("/api/acc/io", { token: g.token });
  assert.equal(io.j.profilo.emailConfermata, true);
  assert.deepEqual((await a.chiama("/api/acc/email-stato", { token: g.token })).j.daConfermare, false);
  assert.equal((await a.chiama("/api/acc/email-codice", { token: g.token, corpo: {} })).status, 400);
  // account email non confermato: gioca normalmente (salvataggio, profilo)
  const v = await registra(a, "vecchio");
  assert.equal((await a.chiama("/api/acc/io", { token: v.token })).status, 200);
});

test("pannello admin: premio regolabile (0-500), interruttore «premi di valore» spento e registro azioni", async () => {
  const { a, inviate } = ambienteConPosta();
  const ad = await a.giocatore("capo", { admin: true });
  const g = await registra(a, "premiato", { conferma: true });
  assert.equal((await a.chiama("/api/gestione/email-conferma", { token: g.token })).status, 403);
  const base = await a.chiama("/api/gestione/email-conferma", { token: ad.token });
  assert.equal(base.j.premio, 100);
  assert.equal(base.j.premiValore, false);
  assert.equal(base.j.premioMax, 500);
  assert.equal(base.j.confermati, 0);
  assert.equal((await a.chiama("/api/gestione/email-conferma", { token: ad.token, corpo: { premio: 600 } })).status, 400);
  const nuovo = await a.chiama("/api/gestione/email-conferma", { token: ad.token, corpo: { premio: 250 } });
  assert.equal(nuovo.j.premio, 250);
  const ok = await a.chiama("/api/acc/email-conferma", { token: g.token, corpo: { codice: codiceDa(inviate[0]) } });
  assert.equal(ok.j.premio, 250);
  assert.equal((await a.chiama("/api/gestione/email-conferma", { token: ad.token })).j.confermati, 1);
  await pausa();
  const reg = await a.chiama("/api/gestione/registro", { token: ad.token });
  assert.ok(reg.j.azioni.some((x) => x.azione === "conferma email: premio 250 monete" && x.chi === "capo"));
});

test("interruttore acceso: tornei pubblici solo con email confermata (Party, Google e confermati passano)", async () => {
  const { a, inviate } = ambienteConPosta();
  const st = a.U.ctx.storage;
  await st.put("cfg:eco", { scritture: true });
  const ad = await a.giocatore("capo", { admin: true });
  const g = await a.giocatore("mario");
  const corpo = { visibilita: "pubblico", formato: "punteggio", capienza: 8 };
  // spento: nessun blocco per l'email
  const spento = await a.chiama("/api/acc/torneo-crea", { token: g.token, corpo });
  assert.notEqual(spento.j?.serveConfermaEmail, true);

  await a.chiama("/api/gestione/email-conferma", { token: ad.token, corpo: { premiValore: true } });
  const bloccato = await a.chiama("/api/acc/torneo-crea", { token: g.token, corpo: { ...corpo, lingua: "pt" } });
  assert.equal(bloccato.status, 403);
  assert.equal(bloccato.j.serveConfermaEmail, true);
  assert.match(bloccato.j.errore, /confirme primeiro/);
  for (const rotta of ["qualificazione-iscriviti", "finale-iscriviti"])
    assert.equal((await a.chiama("/api/acc/" + rotta, { token: g.token, corpo: {} })).j.serveConfermaEmail, true);
  // Party tra amici: niente blocco
  const party = await a.chiama("/api/acc/torneo-crea", { token: g.token, corpo: { visibilita: "party", formato: "punteggio", capienza: 4 } });
  assert.notEqual(party.j?.serveConfermaEmail, true);
  // dopo la conferma passa
  a.orologio.ora += 61000;
  await a.chiama("/api/acc/email-codice", { token: g.token, corpo: {} });
  await a.chiama("/api/acc/email-conferma", { token: g.token, corpo: { codice: codiceDa(inviate.at(-1)) } });
  assert.notEqual((await a.chiama("/api/acc/torneo-crea", { token: g.token, corpo })).j?.serveConfermaEmail, true);
  // registro: acceso
  await pausa();
  const reg = await a.chiama("/api/gestione/registro", { token: ad.token });
  assert.ok(reg.j.azioni.some((x) => /premi di valore solo con email confermata ACCESO/.test(x.azione)));
});

test("eliminando l'account spariscono anche codice, premio e contatori della conferma", async () => {
  const { a, inviate } = ambienteConPosta();
  const st = a.U.ctx.storage;
  const g = await registra(a, "via", { conferma: true });
  await a.chiama("/api/acc/email-conferma", { token: g.token, corpo: { codice: codiceDa(inviate[0]) } });
  a.orologio.ora += 61000;
  const h = await registra(a, "via2", { conferma: true });
  await a.chiama("/api/acc/elimina-account", { token: g.token, corpo: { conferma: "ELIMINA" } });
  await a.chiama("/api/acc/elimina-account", { token: h.token, corpo: { conferma: "ELIMINA" } });
  const resti = [...(await st.list()).keys()].filter((k) => /^(ec|ecp|ecg):/.test(k));
  assert.deepEqual(resti, []);
});
