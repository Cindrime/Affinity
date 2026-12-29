// Articoli e particelle davanti a una parola sola (29/12/2026, Andrei: «sussurrare» in inglese è «to whisper»): «to whisper»
// vale «whisper», «il mare» vale «mare», «se laver» vale «laver». Stesso elenco nell'app: packages/motore_gioco/lib/src/testo.dart.
const PARTICELLE = {
  it: /^(?:(?:il|lo|la|i|gli|le|un|uno|una) |(?:l|un)' ?)/,
  en: /^(?:to|the|a|an) /,
  es: /^(?:el|la|los|las|un|una|se) /,
  pt: /^(?:o|a|os|as|um|uma|se) /,
  fr: /^(?:(?:le|la|les|un|une|des|se) |(?:l|s)' ?)/,
  de: /^(?:der|die|das|ein|eine|zu|sich) /,
};
/** [t] già in minuscolo, con apostrofi dritti e spazi singoli. Senza particella (o se non resta una parola) torna uguale. */
export function senzaParticella(t, lingua = "it") {
  let r = t.replace(PARTICELLE[lingua] || PARTICELLE.it, "");
  if (lingua === "pt") r = r.replace(/[ -]se$/, ""); // «lavar-se» = «lavar»
  return r.length >= 2 ? r : t;
}

// Verbo e particella dietro: «give up», «woke up», «andare via», «steh auf». Sono troppi per un elenco: valgono come il
// verbo, se il gioco lo conosce. Solo particelle: due parole qualsiasi restano due parole.
const DIETRO = {
  en: /^(\p{L}{2,}) (?:up|off|out|down|on|in|away|back|over|along|around|after|through|for|into|together|apart|ahead|by|about|across|forward|aside|upon|at|with|to)$/u,
  it: /^(\p{L}{2,}) (?:via|su|giù|giu|fuori|dentro|avanti|indietro|dietro|sopra|sotto|addosso|insieme)$/u,
  de: /^(\p{L}{2,}) (?:auf|ab|an|aus|ein|mit|vor|zu|weg|zurück|zuruck|los|hin|her|nach|um|durch|fest|vorbei|zusammen)$/u,
};
/** Il verbo di «give up» → «give»; null se la forma non è questa. */
export const verboConParticella = (t, lingua = "it") => DIETRO[lingua]?.exec(t)?.[1] ?? null;
