// I punti possono restare in cache, i blocchi e le cancellazioni no. Lo
// stesso filtro determina le posizioni pubbliche e gli aventi diritto ai premi.
// In memoria resta un solo gruppo di profili alla volta, massimo 128 chiavi.
export async function* gruppiVisibili(st, valori, { rivali = new Map(), infinity = false } = {}) {
  const dimensione = infinity ? 64 : 128;
  for (let i = 0; i < valori.length; i += dimensione) {
    const blocco = valori.slice(i, i + dimensione);
    const chiavi = [];
    for (const [id] of blocco) {
      if (rivali.has(id)) continue;
      chiavi.push("u:" + id);
      if (infinity) chiavi.push("gi:" + id);
    }
    const gruppo = chiavi.length ? await st.get(chiavi) : new Map();
    const righe = [];
    for (const [id, valore] of blocco) {
      const utente = gruppo.get("u:" + id);
      if (!rivali.has(id) && (!utente || utente.bloccato || utente.prova)) continue;
      if (infinity && !gruppo.get("gi:" + id)) continue;
      const profilo = rivali.get(id) ?? { nick: utente.nick, lingua: utente.lingua || "" };
      righe.push({ id, profilo, valore });
    }
    yield righe;
  }
}

export async function premiatiMese(st, mese, limite, infinity = false) {
  const prefix = "pm:" + mese + ":";
  const valori = [];
  for (const [k, punti] of await st.list({ prefix })) valori.push([k.slice(prefix.length), punti]);
  valori.sort((a, b) => b[1] - a[1]);
  const premiati = [];
  for await (const gruppo of gruppiVisibili(st, valori, { infinity })) {
    for (const { id } of gruppo) {
      premiati.push(id);
      if (premiati.length === limite) return premiati;
    }
  }
  return premiati;
}
