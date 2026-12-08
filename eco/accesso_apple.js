// Accedi con Apple (App Store 4.8): verifica dell'identityToken che l'app riceve da Apple.
// Il token è un JWT firmato RS256 con le chiavi pubbliche di https://appleid.apple.com/auth/keys.
// Controlli: firma, emittente, destinatario (bundle id dell'app), scadenza.
const CHIAVI_APPLE = "https://appleid.apple.com/auth/keys";
const EMITTENTE = "https://appleid.apple.com";
export const BUNDLE_PREDEFINITO = "com.affinityla.affinity";

let cache = { t: 0, chiavi: null };

function b64uByte(s) {
  s = String(s).replace(/-/g, "+").replace(/_/g, "/");
  while (s.length % 4) s += "=";
  return Uint8Array.from(atob(s), (c) => c.charCodeAt(0));
}
const b64uJson = (s) => JSON.parse(new TextDecoder().decode(b64uByte(s)));

async function chiavi(chiama, ora) {
  if (cache.chiavi && ora - cache.t < 6 * 3600 * 1000) return cache.chiavi;
  const r = await chiama(CHIAVI_APPLE);
  if (!r.ok) throw new Error("chiavi Apple non raggiungibili");
  const j = await r.json();
  cache = { t: ora, chiavi: j.keys || [] };
  return cache.chiavi;
}

/** Restituisce { sub, email, emailVerificata } se il token è valido, altrimenti { errore }. */
export async function verificaTokenApple(token, { bundle = BUNDLE_PREDEFINITO, chiama = fetch, ora = Date.now() } = {}) {
  const pezzi = String(token || "").split(".");
  if (pezzi.length !== 3) return { errore: "Token Apple non valido." };
  let testa, corpo;
  try { testa = b64uJson(pezzi[0]); corpo = b64uJson(pezzi[1]); } catch { return { errore: "Token Apple non leggibile." }; }
  if (testa.alg !== "RS256" || !testa.kid) return { errore: "Token Apple non valido." };
  let elenco;
  try { elenco = await chiavi(chiama, ora); } catch { return { errore: "Apple non risponde: riprova tra poco." }; }
  let jwk = elenco.find((k) => k.kid === testa.kid);
  if (!jwk) { cache.t = 0; try { elenco = await chiavi(chiama, ora); } catch { /* sotto */ } jwk = (elenco || []).find((k) => k.kid === testa.kid); }
  if (!jwk) return { errore: "Token Apple non valido." };
  const chiave = await crypto.subtle.importKey("jwk", { kty: jwk.kty, n: jwk.n, e: jwk.e, alg: "RS256", ext: true },
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" }, false, ["verify"]);
  const ok = await crypto.subtle.verify("RSASSA-PKCS1-v1_5", chiave, b64uByte(pezzi[2]), new TextEncoder().encode(pezzi[0] + "." + pezzi[1]));
  if (!ok) return { errore: "Token Apple non valido." };
  if (corpo.iss !== EMITTENTE) return { errore: "Token Apple non valido." };
  const aud = Array.isArray(corpo.aud) ? corpo.aud : [corpo.aud];
  if (!aud.includes(bundle)) return { errore: "Token Apple di un'altra app." };
  if (!(corpo.exp * 1000 > ora)) return { errore: "Accesso con Apple scaduto: riprova." };
  if (typeof corpo.sub !== "string" || !corpo.sub) return { errore: "Token Apple non valido." };
  const email = typeof corpo.email === "string" ? corpo.email.toLowerCase() : "";
  const emailVerificata = corpo.email_verified === true || corpo.email_verified === "true";
  return { sub: corpo.sub, email, emailVerificata };
}

/** Solo per le prove. */
export function _azzeraCache() { cache = { t: 0, chiavi: null }; }
