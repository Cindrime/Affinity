// Domini secondari di Allusive da rinviare a cindrime.eu (14/12/2026).
// Solo il dominio nudo e www: cindrime.it, www.cindrime.it, www.cindrime.eu, cindrime.online…
// I sottodomini veri (aehtra.cindrime.eu, mira.cindrime.eu) servono Surrexi/Mira e arrivano
// a questo Worker inoltrati dal Worker aehtra con il loro host: un 301 lì rompe le POST dell'app.
export function dominioSecondario(host) {
  const h = String(host || '').toLowerCase();
  return h !== 'cindrime.eu' && /^(www\.)?cindrime\.(eu|it|online|art|shop)$/.test(h);
}
