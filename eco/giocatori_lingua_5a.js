export async function giocatoriPerLingua(st) {
  const conteggi = {it:0,en:0,es:0,fr:0,de:0,'pt-BR':0,sconosciuta:0};
  for (const u of (await st.list({prefix:'u:'})).values()) {
    const lingua = u?.lingua === 'pt' ? 'pt-BR' : u?.lingua;
    const nota = typeof lingua === 'string' && Object.hasOwn(conteggi,lingua);
    conteggi[nota ? lingua : 'sconosciuta']++;
  }
  return conteggi;
}
