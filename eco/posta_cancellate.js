// Lettere della Posta cancellate dal giocatore, salvate sull'ACCOUNT (non solo sul telefono).
// Bug 14/12/2026 (build 692): «Un messaggio da Allusive» e «La tua settimana» cancellati tornavano come NUOVA
// con l'ora del momento, perché l'elenco delle cancellate stava solo nella memoria del telefono: quando quella
// memoria ripartiva da zero (app reinstallata, altro telefono, dati del telefono rimessi da parte) il telefono
// non sapeva più cosa era stato cancellato. Ora l'elenco sta anche sul server e torna al telefono con «io» e «regali».
const MAX = 1000, MAX_PER_VOLTA = 200;
const chiave = id => 'pcanc:' + id;

export const valido = x => typeof x === 'string' && x.length > 0 && x.length <= 120 && /^[\w:.\-]+$/.test(x);

export async function leggi(st, id) {
  const l = await st.get(chiave(id));
  return Array.isArray(l) ? l : [];
}

/** Aggiunge [ids] all'elenco dell'account e toglie dalla posta del server i regali corrispondenti. */
export async function aggiungi(st, id, ids) {
  const nuovi = [...new Set((Array.isArray(ids) ? ids : []).filter(valido))].slice(0, MAX_PER_VOLTA);
  return st.transaction(async tx => {
    const prima = await tx.get(chiave(id));
    const l = Array.isArray(prima) ? prima : [];
    const visti = new Set(l);
    for (const x of nuovi) if (!visti.has(x)) { l.push(x); visti.add(x); }
    const tenute = l.length > MAX ? l.slice(l.length - MAX) : l;
    if (nuovi.length) await tx.put(chiave(id), tenute);
    // un regalo ancora in attesa sul server e già cancellato sul telefono non deve più partire
    const r = await tx.get('r:' + id);
    if (Array.isArray(r) && r.length) {
      const resto = r.filter(x => !visti.has('regalo-' + x.id));
      if (resto.length !== r.length) { if (resto.length) await tx.put('r:' + id, resto); else await tx.delete('r:' + id); }
    }
    return tenute;
  });
}

/** I regali in attesa senza quelli già cancellati dal giocatore. */
export function senzaCancellate(regali, cancellate) {
  const via = new Set(cancellate);
  return regali.filter(x => !via.has('regalo-' + x.id));
}
