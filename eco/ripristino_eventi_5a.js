// Per i calendari salvati, "versione" è il campo storico del formato.
function leggibile(c) {
  return c?.versione === 1 && (!Object.hasOwn(c, 'version') || c.version === 1) &&
    typeof c.attivo === 'boolean' && Array.isArray(c.eventi) &&
    c.eventi.every(e => typeof e?.id === 'string' && e.id.trim() && typeof e.attivo === 'boolean');
}

export async function ripristinaEventi(st, chiave, base, avvisa = console.warn) {
  // Prima di riscrivere il calendario controlliamo solo i campi usati dal ripristino.
  if (!leggibile(base)) {
    avvisa('Ripristino sospeso per formato incompatibile di eventi_5a.json');
    return false;
  }
  const ok = await st.transaction(async tx => {
    const c = await tx.get(chiave);
    if (c === undefined) return true;
    if (!leggibile(c)) return false;
    await tx.put(chiave, {...c, attivo:base.attivo, eventi:c.eventi.map(e=>({...e,attivo:false}))});
    return true;
  });
  if (!ok) avvisa('Ripristino sospeso per formato incompatibile del calendario salvato');
  return ok;
}
