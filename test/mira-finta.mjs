// Mira finta per le prove: risponde al gateway /v1/surrexi2/completions come farebbe llama-server.
// risposta(messages) → testo, oppure null per simulare Mira spenta.
export function miraFinta(risposta) {
  const originale = globalThis.fetch, chiamate = [];
  let accesa = true;
  globalThis.fetch = async (url, opz = {}) => {
    const u = String(url);
    if (u.includes("/v1/surrexi2/completions")) {
      const corpo = JSON.parse(opz.body);
      chiamate.push(corpo);
      const t = risposta(corpo.messages);
      return Response.json({ choices: [{ message: { role: "assistant", content: t } }] });
    }
    if (u.startsWith("https://api.runpod.io")) return new Response("{}", { status: 500 });
    if (u.endsWith("/salute")) return new Response("no", { status: 503 });
    return originale(url, opz);
  };
  return {
    chiamate,
    env: { AEHTRA_CHATPOD: { attuale: async () => (accesa ? { provider: "runpod", id: "mirafinta", token: "t" } : null) } },
    spegni() { accesa = false; }, accendi() { accesa = true; },
    ripristina() { globalThis.fetch = originale; },
  };
}
