// La guida del gioco si chiama Mira (dal 26/12/2026; prima Surrexi). I testi già salvati nel database
// (pagine del diario, titoli delle espansioni, messaggi dell'admin) restano com'erano: il nome si aggiorna
// solo mentre si mostrano. I nickname «@…» non si toccano.
const NOME_PRIMA = /(?<![@\p{L}\p{N}_])(Surrexi|SURREXI)(?=s?(?![\p{L}\p{N}_]))/gu;

export const conNomeMira = (testo) => typeof testo === "string"
  ? testo.replace(NOME_PRIMA, (n) => (n === "SURREXI" ? "MIRA" : "Mira")) : testo;
