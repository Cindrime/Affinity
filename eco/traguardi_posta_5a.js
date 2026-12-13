import {traguardi_posta_5a as base} from './cataloghi_lotti_5a.js';

// La conferma di lettura svuota la posta. Il traguardo resta nei contatori del profilo.
export async function traguardiPosta(tx, id, partite, lingua, ora) {
  if (base.version !== 1 || !Number.isSafeInteger(partite) || partite < base.soglie[0]) return;
  const config = await tx.get('traguardi-posta:v1') ?? base;
  if (config.attivo !== true) return;
  const key = 'badge6:'+id;
  const stato = await tx.get(key) || {};
  const soglie = base.soglie.filter(n => n <= partite && n > (stato.postaPartite ?? 0));
  if (!soglie.length) return;
  const posta = await tx.get('r:'+id) || [];
  if (posta.length >= 50) return;
  const codice = lingua === 'pt' ? 'pt-BR' : lingua;
  const testo = Object.hasOwn(base.testi,codice) ? base.testi[codice] : base.testi.it;
  for (const n of soglie) {
    if (posta.length >= 50) break;
    posta.push({id:crypto.randomUUID(), messaggio:testo.replace('{n}',String(n)),
      quando:new Date(ora).toISOString(), monete:0, gettoni:0, scudi:0, oggetto:''});
    stato.postaPartite = n;
  }
  await tx.put('r:'+id,posta);
  await tx.put(key,stato);
}
