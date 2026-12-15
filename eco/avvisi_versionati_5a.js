import manutenzione from './manutenzione.json' with {type:'json'};
import versione from './versione_minima.json' with {type:'json'};

export function iso(s) {
  if(typeof s!=='string'||!/^\d{4}-\d\d-\d\dT\d\d:\d\d$/.test(s)) return null;
  const data=new Date(s+'Z');
  return Number.isFinite(+data) && data.toISOString().slice(0,16)===s?s:null;
}

export const valida=v=>typeof v==='string' && /^(?:0|[1-9]\d{0,8})(?:\.(?:0|[1-9]\d{0,8})){2}$/.test(v);

// Copia v1 indipendente dai file caricati, per mantenere gli avvisi già programmati.
const riserva={
  manutenzione:{
 "version":1,"attivo":false,"inizio":null,"fine":null,
 "testi":{
   "it":"Manutenzione in corso. Riprova più tardi.",
   "en":"Maintenance is underway. Please try again later.",
   "es":"Estamos realizando tareas de mantenimiento. Vuelve a intentarlo más tarde.",
   "fr":"Maintenance en cours. Réessaie plus tard.",
   "de":"Wir führen gerade Wartungsarbeiten durch. Versuch es später noch einmal.",
   "pt-BR":"Estamos em manutenção. Tente de novo mais tarde."
 }
},
  versione_minima:{
  "version":1,"attivo":false,"minima":null,
  "testi":{"it":"Aggiorna l’app","en":"Update the app","es":"Actualiza la aplicación","fr":"Mets l’application à jour","de":"Aktualisiere die App","pt-BR":"Atualize o aplicativo"}
}
};

export function leggiAvviso(nome,d,avvisa=console.warn){
  if(!Object.hasOwn(riserva,nome)) throw Error('Avviso sconosciuto');
  if(d?.version===1 && typeof d.attivo==='boolean' &&
    Object.keys(riserva[nome].testi).every(l=>typeof d.testi?.[l]==='string' && d.testi[l].trim())){
    if(nome==='versione_minima'){
      if(valida(d.minima) || (!d.attivo && d.minima===null)) return d;
    }else if((!d.attivo && d.inizio===null && d.fine===null) ||
             (iso(d.inizio) && iso(d.fine) && d.inizio<d.fine)) return d;
  }
  avvisa(nome+'.json incompatibile');
  return riserva[nome];
}

export const base_manutenzione=leggiAvviso('manutenzione',manutenzione);
export const base_versione_minima=leggiAvviso('versione_minima',versione);
