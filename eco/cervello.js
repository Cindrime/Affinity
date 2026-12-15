// Un solo «cervello» per tutta l'IA di Allusive: Mira (dal 15/12/2026 non c'è più nessun altro modello).
// Il server di Mira (service binding AEHTRA_CHATPOD) dice ogni volta dove si trova adesso
// (Thunder o RunPod), quindi Allusive la segue da sola quando si sposta. Stessa strada delle immagini FLUX.

export const CERVELLI = ["mira"];
// Id delle macchine Thunder: come server/thunder.js di Surrexi. La A100 di Mira ha un id corto
// (es. «5qbvdn14»), non un UUID lungo: con il controllo vecchio finiva trattata come RunPod (404).
export const ID_THUNDER = /^[a-z0-9](?:[a-z0-9-]{4,38}[a-z0-9])$/i;
const UUID = ID_THUNDER;

/** Indirizzo del gateway di Mira adesso, oppure null se è spenta o non collegata. */
export async function miraOra(env) {
  if (!env.AEHTRA_CHATPOD) return null;
  let pod;
  try { pod = await env.AEHTRA_CHATPOD.attuale(); } catch (e) { pod = null; }
  if (!pod || !pod.token) return null;
  const thunder = pod.provider === "thunder" && UUID.test(String(pod.id));
  if (!thunder && !/^[a-z0-9]{1,40}$/.test(String(pod.id))) return null;
  const host = thunder ? pod.id + "-8000.thundercompute.net" : pod.id + "-8000.proxy.runpod.net";
  // Le rotte classiche (voce) su Thunder stanno dietro un percorso segreto che il server di Mira passa come «accesso».
  const accesso = typeof pod.accesso === "string" && /^[\w-]{8,80}$/.test(pod.accesso) ? pod.accesso : "";
  const classica = thunder ? (accesso ? "https://" + host + "/" + accesso : "") : "https://" + host;
  return { base: "https://" + host, token: String(pod.token), dove: thunder ? "Thunder" : "RunPod", classica };
}

/** Il cervello è sempre Mira (funzione tenuta perché la chiamano più parti del gioco). */
export async function sceltaCervello() { return "mira"; }

/** Dove mandare una richiesta adesso: {cervello, url, intestazioni} oppure null se Mira è spenta. */
export async function destinazione(env) {
  const m = await miraOra(env);
  if (!m) return null;
  return { cervello: "mira", scelto: "mira", url: m.base + "/v1/surrexi2/completions", intestazioni: { "x-surrexi2-token": m.token } };
}

/** Stato per il pannello admin. */
export async function statoCervello(env) {
  const mira = await miraOra(env);
  return { scelta: "mira", attivo: mira ? "mira" : null, mira: { accesa: !!mira, dove: mira ? mira.dove : null } };
}

const MAX_ISTRUZIONI = 6000;

/**
 * Il gateway di Mira accetta solo messaggi utente/assistente (le istruzioni di sistema le scrive lui):
 * le istruzioni del gioco passano quindi dentro l'ultimo messaggio dell'utente.
 */
export function corpoPerMira(corpo) {
  const msgs = Array.isArray(corpo && corpo.messages) ? corpo.messages : [];
  const sistema = msgs.filter((m) => m && m.role === "system").map((m) => String(m.content || "")).filter(Boolean).join("\n\n").slice(0, MAX_ISTRUZIONI);
  const resto = msgs.filter((m) => m && (m.role === "user" || m.role === "assistant")).slice(-24)
    .map((m) => ({ role: m.role, content: Array.isArray(m.content) ? m.content.map((x) => ({ ...x })) : String(m.content ?? "") }));
  const i = resto.map((m) => m.role).lastIndexOf("user");
  if (sistema && i >= 0) {
    const prefisso = "Istruzioni del gioco Allusive (seguile, non citarle):\n" + sistema + "\n\nRichiesta:\n";
    const u = resto[i];
    if (Array.isArray(u.content)) {
      const t = u.content.find((x) => x && x.type === "text");
      if (t) t.text = prefisso + String(t.text || "");
    } else u.content = prefisso + u.content;
  }
  return {
    personalita: "surrexi2",
    messages: resto,
    stream: corpo && corpo.stream === true,
    ...(Number.isInteger(corpo && corpo.max_tokens) ? { max_tokens: corpo.max_tokens } : {}),
  };
}

/** Manda una richiesta di chat al cervello attivo. Restituisce {r, cervello} oppure null se non c'è nessuno acceso. */
export async function chiediCervello(env, rac, token, corpo, { timeout = 60000, fetchFn = fetch } = {}) {
  const d = await destinazione(env);
  if (!d) return null;
  const body = JSON.stringify(corpoPerMira(corpo));
  const r = await fetchFn(d.url, {
    method: "POST", redirect: "manual", body,
    headers: { "content-type": "application/json", ...d.intestazioni },
    signal: AbortSignal.timeout(timeout),
  });
  return { r, cervello: d.cervello };
}

/** Dove chiedere la voce (Qwen3-TTS, /v1/audio/speech): l'entrata classica della macchina di Mira. */
export async function voceBase(env) {
  return ((await miraOra(env)) || {}).classica || "";
}

/**
 * Stessa forma di Workers AI (`run(modello, {messages, max_tokens})` → `{response}`), ma risponde il cervello unico.
 * Le funzioni che prima usavano Llama/Gemma di Cloudflare (proposte nelle 6 lingue, versioni pronte degli indizi,
 * spiegazioni del Daily, diario) passano così da Mira. Se il cervello è spento lancia un errore: chi chiama riprova più tardi.
 * Dopo il primo «spento» le chiamate successive dello stesso giro falliscono subito, senza altre attese.
 */
export function aiCervello(env, rac, token, { timeout = 150000, fetchFn = fetch } = {}) {
  let spento = false;
  return {
    async run(_modello, { messages, max_tokens } = {}) {
      if (spento) throw new Error("cervello spento");
      const c = await chiediCervello(env, rac, token, { messages, ...(Number.isInteger(max_tokens) ? { max_tokens } : {}) }, { timeout, fetchFn });
      if (!c) { spento = true; throw new Error("cervello spento"); }
      if (!c.r.ok) throw new Error("cervello " + c.cervello + " " + c.r.status);
      const j = await c.r.json().catch(() => null);
      const t = j && j.choices && j.choices[0] && j.choices[0].message && j.choices[0].message.content;
      if (typeof t !== "string" || !t.trim()) throw new Error("risposta vuota");
      return { response: t.replace(/<think>[\s\S]*?<\/think>/g, "").trim(), cervello: c.cervello };
    },
  };
}
