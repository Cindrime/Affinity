// Conferma dell'email dopo la registrazione (dicembre 2026, richiesta di Andrei).
// Chi si registra con email riceve un codice di 6 cifre (Cloudflare Email Sending, come il recupero password):
// scrivendolo nell'app conferma l'email e riceve un piccolo premio UNA volta per account.
// Non è obbligatoria: account già esistenti e ospiti giocano come prima; Google e Apple contano come già confermati.
// Interruttore per il futuro (SPENTO): «premi di valore solo con email confermata» (oggi: iscrizione ai tornei pubblici).

import { EMAIL_CONFERMATA } from "./config.js";

export const PREMIO_PREDEFINITO = EMAIL_CONFERMATA.monete;
export const PREMIO_MAX = EMAIL_CONFERMATA.max; // tetto del premio che l'admin può scegliere
export const VOCE = EMAIL_CONFERMATA.voce; // tipo del movimento nel registro delle monete
export const DURATA_CODICE_MS = 15 * 60 * 1000;
export const TENTATIVI_MAX = 5; // codici sbagliati prima di doverne chiedere uno nuovo
export const ATTESA_INVIO_MS = 60 * 1000; // tra un invio e l'altro
export const INVII_GIORNO = 5; // email di conferma al giorno per account
export const LINGUE = ["it", "en", "es", "pt", "fr", "de"];
export const lingua = (l) => (LINGUE.includes(l) ? l : "it");

const CFG = "cfg:email-conferma";
export async function config(st) {
  const c = (await st.get(CFG)) || {};
  return {
    premio: Number.isInteger(c.premio) ? c.premio : PREMIO_PREDEFINITO,
    premiValore: c.premiValore === true,
  };
}
export async function salvaConfig(st, b) {
  const c = await config(st);
  if (b.premio != null) {
    const n = Math.floor(+b.premio);
    if (!(n >= 0 && n <= PREMIO_MAX)) return { errore: "Il premio va da 0 a " + PREMIO_MAX + " monete." };
    c.premio = n;
  }
  if (b.premiValore != null) c.premiValore = b.premiValore === true;
  await st.put(CFG, c);
  return c;
}

// Email «vera»: confermata col codice, oppure verificata da Google o da Apple.
export const emailVerificata = (u) => !!u && (u.provider === "google" || u.provider === "apple" || !!u.emailConfermata);
// Solo gli account con email e password hanno un'email da confermare.
export const daConfermare = (u) => !!u && (u.provider || "email") === "email" && !u.emailConfermata;

// Interruttore «premi di valore solo con email confermata»: spento finché Andrei non lo accende dal pannello.
export async function bloccoPremiValore(st, u) {
  if (!daConfermare(u)) return false;
  return (await config(st)).premiValore;
}

// email: [oggetto, saluto, testo, durata, avviso, firma] (stessa forma della mail di recupero)
export const MAIL = {
  it: ["Conferma la tua email di Allusive", "Ciao @{nick},", "ecco il codice per confermare la tua email. Scrivilo nell'app Allusive{premio}:", "Il codice vale 15 minuti.", "Se non hai creato tu un account Allusive, ignora questa email.", "A presto in gioco,\nAllusive"],
  en: ["Confirm your Allusive email", "Hi @{nick},", "here is the code to confirm your email. Enter it in the Allusive app{premio}:", "The code is valid for 15 minutes.", "If you didn't create an Allusive account, just ignore this email.", "See you in the game,\nAllusive"],
  es: ["Confirma tu correo de Allusive", "Hola @{nick}:", "aquí tienes el código para confirmar tu correo. Escríbelo en la app Allusive{premio}:", "El código es válido durante 15 minutos.", "Si no has creado una cuenta de Allusive, ignora este correo.", "Nos vemos en el juego,\nAllusive"],
  pt: ["Confirme o seu e-mail do Allusive", "Olá @{nick},", "aqui está o código para confirmar o seu e-mail. Escreva-o na app Allusive{premio}:", "O código é válido por 15 minutos.", "Se não criou uma conta Allusive, ignore este e-mail.", "Até já no jogo,\nAllusive"],
  fr: ["Confirme ton e-mail Allusive", "Salut @{nick},", "voici le code pour confirmer ton e-mail. Saisis-le dans l'app Allusive{premio} :", "Le code est valable 15 minutes.", "Si tu n'as pas créé de compte Allusive, ignore cet e-mail.", "À bientôt dans le jeu,\nAllusive"],
  de: ["Bestätige deine Allusive-E-Mail", "Hallo @{nick},", "hier ist der Code, um deine E-Mail zu bestätigen. Gib ihn in der Allusive-App ein{premio}:", "Der Code ist 15 Minuten gültig.", "Wenn du kein Allusive-Konto erstellt hast, ignoriere diese E-Mail einfach.", "Bis bald im Spiel,\nAllusive"],
};
const CON_PREMIO = {
  it: " e ricevi {n} monete in regalo", en: " and get {n} coins as a gift", es: " y recibe {n} monedas de regalo",
  pt: " e receba {n} moedas de presente", fr: " et reçois {n} pièces en cadeau", de: " und erhalte {n} Münzen geschenkt",
};
export function testiMail(lg, premio) {
  const m = [...MAIL[lingua(lg)]];
  m[2] = m[2].replace("{premio}", premio > 0 ? CON_PREMIO[lingua(lg)].replace("{n}", premio) : "");
  return m;
}

// messaggio del regalo nella Posta
const REGALO = {
  it: "Email confermata: grazie! Ecco il tuo premio.", en: "Email confirmed: thank you! Here is your reward.",
  es: "Correo confirmado: ¡gracias! Aquí tienes tu premio.", pt: "E-mail confirmado: obrigado! Aqui está o seu prémio.",
  fr: "E-mail confirmé : merci ! Voici ta récompense.", de: "E-Mail bestätigt: danke! Hier ist deine Belohnung.",
};
export const messaggioRegalo = (lg) => REGALO[lingua(lg)];

// errori mostrati nell'app, già nella lingua del giocatore
const ERRORI = {
  scaduto: { it: "Codice scaduto: chiedine uno nuovo.", en: "The code has expired: ask for a new one.", es: "El código ha caducado: pide uno nuevo.", pt: "O código expirou: peça um novo.", fr: "Le code a expiré : demandes-en un nouveau.", de: "Der Code ist abgelaufen: fordere einen neuen an." },
  sbagliato: { it: "Codice sbagliato.", en: "Wrong code.", es: "Código incorrecto.", pt: "Código errado.", fr: "Code incorrect.", de: "Falscher Code." },
  attendi: { it: "Ti abbiamo appena mandato un codice: aspetta un minuto prima di chiederne un altro.", en: "We've just sent you a code: wait a minute before asking for another.", es: "Acabamos de enviarte un código: espera un minuto antes de pedir otro.", pt: "Acabámos de enviar um código: espere um minuto antes de pedir outro.", fr: "On vient de t'envoyer un code : attends une minute avant d'en demander un autre.", de: "Wir haben dir gerade einen Code geschickt: warte eine Minute, bevor du einen neuen anforderst." },
  limite: { it: "Hai chiesto troppi codici oggi: riprova domani.", en: "You've asked for too many codes today: try again tomorrow.", es: "Has pedido demasiados códigos hoy: inténtalo mañana.", pt: "Pediu demasiados códigos hoje: tente amanhã.", fr: "Tu as demandé trop de codes aujourd'hui : réessaie demain.", de: "Du hast heute zu viele Codes angefordert: versuche es morgen wieder." },
  nonEmail: { it: "Questo account entra con Apple o Google: l'email è già confermata.", en: "This account signs in with Apple or Google: the email is already confirmed.", es: "Esta cuenta entra con Apple o Google: el correo ya está confirmado.", pt: "Esta conta entra com Apple ou Google: o e-mail já está confirmado.", fr: "Ce compte se connecte avec Apple ou Google : l'e-mail est déjà confirmé.", de: "Dieses Konto meldet sich mit Apple oder Google an: die E-Mail ist bereits bestätigt." },
  nonAttivo: { it: "La conferma dell'email non è ancora attiva.", en: "Email confirmation isn't active yet.", es: "La confirmación del correo aún no está activa.", pt: "A confirmação do e-mail ainda não está ativa.", fr: "La confirmation de l'e-mail n'est pas encore active.", de: "Die E-Mail-Bestätigung ist noch nicht aktiv." },
  nonPartita: { it: "L'email non è partita: controlla l'indirizzo o riprova tra poco.", en: "The email couldn't be sent: check the address or try again shortly.", es: "No se pudo enviar el correo: revisa la dirección o inténtalo en un rato.", pt: "Não foi possível enviar o e-mail: verifique o endereço ou tente daqui a pouco.", fr: "L'e-mail n'est pas parti : vérifie l'adresse ou réessaie dans un instant.", de: "Die E-Mail konnte nicht gesendet werden: prüfe die Adresse oder versuche es gleich noch einmal." },
  serveConferma: { it: "Per i tornei con premi conferma prima la tua email (Impostazioni › Account).", en: "To join tournaments with prizes, confirm your email first (Settings › Account).", es: "Para los torneos con premios, confirma primero tu correo (Ajustes › Cuenta).", pt: "Para os torneios com prémios, confirme primeiro o seu e-mail (Definições › Conta).", fr: "Pour les tournois avec récompenses, confirme d'abord ton e-mail (Réglages › Compte).", de: "Für Turniere mit Preisen bestätige zuerst deine E-Mail (Einstellungen › Konto)." },
};
export const errore = (chiave, lg) => ERRORI[chiave][lingua(lg)];

// Codice di 6 cifre e la sua impronta (sul server resta solo l'impronta, mai il codice).
export function nuovoCodice() {
  return String(100000 + (crypto.getRandomValues(new Uint32Array(1))[0] % 900000));
}
export async function impronta(codice, id) {
  const b = await crypto.subtle.digest("SHA-256", new TextEncoder().encode("conferma-email:" + codice + ":" + id));
  return [...new Uint8Array(b)].map((x) => x.toString(16).padStart(2, "0")).join("");
}
