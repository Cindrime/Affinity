import {reazioni_sfide_5a as base} from './cataloghi_lotti_5a.js';

export async function reazioni(st) {
  const c = await st.get('reazioni-sfide:v1') ?? base;
  return c.attivo === true && base.version === 1 ? base.reazioni : null;
}

export async function reagisci(st,io,b) {
  const no = (status,errore)=>Response.json({errore},{status});
  return st.transaction(async tx=>{
    const elenco = await reazioni(tx);
    if (!elenco) return no(404,'Reazioni non disponibili.');
    if (typeof b.reazione !== 'string' || !Object.hasOwn(elenco,b.reazione))
      return no(400,'Reazione non valida.');
    const sf = typeof b.id === 'string' && await tx.get('sf:'+b.id);
    if (!sf || ![sf.da,sf.a].includes(io)) return no(404,'Sfida non trovata.');
    const altro = sf.da === io ? sf.a : sf.da;
    if (!(await tx.get('am:'+io) || []).includes(altro) ||
        !(await tx.get('am:'+altro) || []).includes(io)) return no(403,'Amicizia non attiva.');
    if (!sf.esiti?.[io] || !sf.esiti?.[altro]) return no(409,'Sfida ancora in corso.');
    if (sf.reazione) return no(409,'Reazione già inviata.');
    sf.reazione = {id:b.reazione,dalCreatore:sf.da === io};
    await tx.put('sf:'+sf.id,sf);
    return Response.json({ok:true});
  });
}

export function vistaReazione(sf,io,elenco) {
  const r = sf.reazione;
  return elenco && r && Object.hasOwn(elenco,r.id)
    ? {reazione:{id:r.id,mia:r.dalCreatore === (sf.da===io)}} : {};
}
