// Categorie fisse. Né il testo libero né il nome di chi scrive diventano chiavi della risposta.
function categoria(r) {
  if (r.dove !== 'segnalazione-giocatore') return 'problemaApp';
  const testo = String(r.motivo ?? String(r.testo ?? '').replace(/^Segnalazione giocatore @[^:]+:?/,'')).trim();
  if (!testo) return 'senzaMotivo';
  if (/\b(spam|advertising)\b|pubblicità/iu.test(testo)) return 'spam';
  if (/\b(nick(name)?|nome|username|pseudo|nombre|apelido|benutzername)\b/i.test(testo)) return 'nome';
  if (/insult|offes|molesti|harass|acoso|harcèlement|beleidig|assédio/iu.test(testo)) return 'offese';
  return 'altro';
}

export async function riepilogoMotivi(st,ora) {
  const da = ora - 7*86400000;
  const motivi = {problemaApp:0,senzaMotivo:0,spam:0,nome:0,offese:0,altro:0};
  const righe = await st.list({prefix:'bug:',start:'bug:'+new Date(da).toISOString()});
  for (const r of righe.values()) {
    const t = Date.parse(r?.quando);
    if (t >= da && t <= ora) motivi[categoria(r)]++;
  }
  return {motivi};
}
