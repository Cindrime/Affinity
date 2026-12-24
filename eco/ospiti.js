// Duello online anche senza account (15/12/2026, richiesta di Andrei: «non voglio obbligare le persone
// a registrarsi per giocare»). Chi gioca da ospite (telefono o sito) riceve un'identità temporanea:
// un codice segreto (token) che resta sul telefono/browser e un nome tipo «ospite_1234».
// Con quell'identità può SOLO giocare i duelli classici online (ricerca di un avversario o codice di 4 cifre)
// e le Stanze 2v2/Battaglia col codice.
// Niente rating, classifiche, Classificata, monete o premi sul server: quelli restano agli account.
// Interruttore admin: «Duello online senza account» (cfg:ospiti-online:v1, campo attivo; acceso di base).

export const CHIAVE_CFG = "cfg:ospiti-online:v1";
const PREFISSO = "osp_";
const DURATA = 30 * 86400000; // l'identità scade dopo 30 giorni senza giocare
const RINNOVO = 86400000; // la data di ultimo uso si riscrive al massimo una volta al giorno
const PER_IP_ORA = 20; // identità nuove per indirizzo in un'ora (anti-abuso minimo)

// Le sole rotte che un ospite può usare (tutto il resto chiede un account).
// 16/12/2026 (sì di Andrei): anche le Stanze 2v2/Battaglia col codice, partite tra amici senza premi sul server.
export const ROTTE = new Set(["duello-classica-cerca", "duello-annulla", "duello-stato", "duello-mossa", "duello-crea", "duello-entra",
  "stanza-crea", "stanza-entra", "stanza-stato", "stanza-avvia", "stanza-mossa", "stanza-esci"]);

const MESSAGGI = {
  it: "Per questa funzione serve un account.",
  en: "You need an account for this.",
  es: "Necesitas una cuenta para esto.",
  pt: "Você precisa de uma conta para isso.",
  fr: "Il faut un compte pour cela.",
  de: "Dafür brauchst du ein Konto.",
};
const SPENTO = {
  it: "Il duello senza account è momentaneamente spento: accedi per giocare online.",
  en: "Playing online without an account is turned off for now: sign in to play online.",
  es: "Jugar online sin cuenta está desactivado por ahora: inicia sesión para jugar online.",
  pt: "Jogar online sem conta está desativado por enquanto: entre para jogar online.",
  fr: "Le jeu en ligne sans compte est désactivé pour le moment : connecte-toi pour jouer en ligne.",
  de: "Online spielen ohne Konto ist gerade ausgeschaltet: Melde dich an, um online zu spielen.",
};
const TROPPI = {
  it: "Troppe richieste da questa rete. Riprova più tardi.",
  en: "Too many requests from this network. Try again later.",
  es: "Demasiadas solicitudes desde esta red. Inténtalo más tarde.",
  pt: "Muitas solicitações desta rede. Tente mais tarde.",
  fr: "Trop de demandes depuis ce réseau. Réessaie plus tard.",
  de: "Zu viele Anfragen aus diesem Netz. Versuch es später noch einmal.",
};
const testo = (m, lingua) => m[lingua] || m.it;
export const messaggioServeAccount = (lingua) => testo(MESSAGGI, lingua);
export const messaggioSpento = (lingua) => testo(SPENTO, lingua);

export const eOspite = (id) => String(id || "").startsWith(PREFISSO);
export const formatoToken = (t) => /^osp[a-f0-9]{61}$/.test(t);

const hex = (b) => [...new Uint8Array(b)].map((x) => x.toString(16).padStart(2, "0")).join("");
const chiave = async (t) => "so:" + hex(await crypto.subtle.digest("SHA-256", new TextEncoder().encode(t)));

export async function attivo(st) {
  return (await st.get(CHIAVE_CFG))?.attivo !== false;
}

// Contatore in memoria per indirizzo (come i limiti delle rotte: niente IP salvati su disco).
const contatori = new Map();
let ora_ = -1;
function limiteIp(ip, ora) {
  if (!ip) return false;
  const h = Math.floor(ora / 3600000);
  if (h !== ora_) { contatori.clear(); ora_ = h; }
  const n = contatori.get(ip) || 0;
  if (n >= PER_IP_ORA) return true;
  if (contatori.size < 50000) contatori.set(ip, n + 1);
  return false;
}

// POST /api/acc/ospite → { token, nick }. Con un token ospite ancora valido restituisce la stessa identità.
export async function crea(st, req, b, ora = Date.now()) {
  const lingua = String(b?.lingua || "it").slice(0, 2);
  if (req.method !== "POST") return { status: 405, j: { errore: "Usa POST." } };
  if (!(await attivo(st))) return { status: 403, j: { errore: messaggioSpento(lingua), spento: true } };
  const vecchio = (req.headers.get("authorization") || "").replace(/^Bearer /, "");
  if (formatoToken(vecchio)) {
    const s = await sessione(st, vecchio, ora);
    if (s) return { status: 200, j: { ok: true, token: vecchio, nick: s.u.nick } };
  }
  if (limiteIp(req.headers.get("cf-connecting-ip"), ora)) return { status: 429, j: { errore: testo(TROPPI, lingua) } };
  const casuale = crypto.getRandomValues(new Uint8Array(31));
  const token = "osp" + hex(casuale).slice(0, 61);
  const id = PREFISSO + hex(crypto.getRandomValues(new Uint8Array(6)));
  let nick = "";
  for (let i = 0; i < 10 && !nick; i++) {
    const n = "ospite_" + String(1000 + (crypto.getRandomValues(new Uint32Array(1))[0] % 9000));
    if (!(await st.get("n:" + n))) nick = n;
  }
  if (!nick) nick = "ospite_" + id.slice(-6);
  await st.put(await chiave(token), { id, nick, at: ora, creato: ora });
  return { status: 200, j: { ok: true, token, nick } };
}

// Sessione di un ospite: { id, u: { id, nick, ospite: true }, ospite: true } oppure null (scaduta o sconosciuta).
export async function sessione(st, token, ora = Date.now()) {
  if (!formatoToken(token)) return null;
  const k = await chiave(token);
  const v = await st.get(k);
  if (!v) return null;
  if (!Number.isFinite(v.at) || ora - v.at >= DURATA) { await st.delete([k, "dvis:" + v.id]); return null; }
  if (ora - v.at >= RINNOVO) await st.put(k, { ...v, at: ora });
  return { chiaveSessione: k, id: v.id, ospite: true, u: { id: v.id, nick: v.nick, ospite: true } };
}
