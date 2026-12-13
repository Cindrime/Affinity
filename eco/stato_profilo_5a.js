import {stato_profilo_5a as base} from './cataloghi_lotti_5a.js';

export async function statiProfilo(st) {
  const c = await st.get('stato-profilo:v1') ?? base;
  return c.attivo === true && base.version === 1 ? base.frasi : null;
}

export function statoVisibile(frasi,u) {
  return frasi && typeof u.statoId === 'string' && Object.hasOwn(frasi,u.statoId)
    ? {statoId:u.statoId} : {};
}
