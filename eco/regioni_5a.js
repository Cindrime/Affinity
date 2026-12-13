// Il fuso dei tornei arriva nella richiesta e non fa parte del profilo.
// Mantieni solo la fascia in memoria finché l'istanza è attiva.
export function fascia(fuso) {
  if(typeof fuso!=='string' || !/^(America|Europe|Asia|Pacific|Australia)\/[A-Za-z_/-]{1,60}$/.test(fuso)) return null;
  try {
    const zona=new Intl.DateTimeFormat('en',{timeZone:fuso}).resolvedOptions().timeZone;
    if(zona.startsWith('America/')) return 'americhe';
    if(zona.startsWith('Europe/')) return 'europa';
    if(/^(Asia|Pacific|Australia)\//.test(zona)) return 'asia-pacifico';
  } catch {}
  return null;
}

export class FasceGiocatori {
  #fasce=new Map();
  dichiara(id,fuso) {
    if(!fuso) return;
    const area=fascia(fuso);
    this.#fasce.delete(id);
    if(!area) return;
    if(this.#fasce.size>=50000) this.#fasce.delete(this.#fasce.keys().next().value);
    this.#fasce.set(id,area);
  }
  seleziona(id,tutti) {
    const regione=this.#fasce.get(id);
    if(!regione) return {valori:tutti};
    return {regione,valori:tutti.filter(([chi])=>this.#fasce.get(chi)===regione)};
  }
}
