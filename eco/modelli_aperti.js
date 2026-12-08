// Modelli di testo di Cloudflare Workers AI ammessi dalla regola licenze di Andrei (7/12/2026):
// solo licenze il cui unico obbligo è la citazione (Apache 2.0, MIT). Niente Llama (Meta) né Gemma (Google).
//   - Mistral Small 3.1 24B (Mistral AI): Apache 2.0, legge anche le immagini
//   - Qwen3 30B A3B (Alibaba Cloud): Apache 2.0
// Se cambi questo elenco aggiorna anche i Crediti (apps/gioco/lib/schermate/crediti.dart).
export const MODELLI_TESTO_APERTI = ["@cf/mistralai/mistral-small-3.1-24b-instruct", "@cf/qwen/qwen3-30b-a3b-fp8"];
// Per le domande su un'immagine (es. «ci sono scritte?») serve un modello che veda: solo Mistral Small 3.1.
export const MODELLI_VISTA_APERTI = ["@cf/mistralai/mistral-small-3.1-24b-instruct"];

/** Il testo di una risposta di Workers AI, qualunque sia la forma («response» o stile chat), senza il ragionamento <think>. */
export function testoRisposta(r) {
  let t = "";
  if (typeof r === "string") t = r;
  else if (r && typeof r.response === "string") t = r.response;
  else if (r && r.response && typeof r.response === "object") t = JSON.stringify(r.response);
  else if (r && r.choices && r.choices[0] && r.choices[0].message) t = String(r.choices[0].message.content || "");
  else if (r && typeof r.result === "string") t = r.result;
  return t.replace(/<think>[\s\S]*?<\/think>/g, "").replace(/^[\s\S]*<\/think>/, "").trim();
}
