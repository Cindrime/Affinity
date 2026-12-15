import fileNomi from './nomi6.json' with {type:'json'};
import {leggiNomi} from './regole_profilo_5a.js';
const dati=leggiNomi(fileNomi);
const vietate=new Set(Object.values(dati.vietate).flat());
export function valido(nome,eccezioni=[]){
  if(typeof nome!=='string'||nome.length>512) return false;
  const s=nome.trim().normalize('NFC');
  if(!/[\p{L}\p{N}\p{Extended_Pictographic}]/u.test(s) || /[<>\p{Cc}\p{Cs}]/u.test(nome)) return false;
  const testo=s.replace(/(?<=\p{Extended_Pictographic}\uFE0F?)\u200D(?=\p{Extended_Pictographic})/gu,'')
    .replace(/(?<=\p{Extended_Pictographic})\uFE0F/gu,'');
  if(/\p{Default_Ignorable_Code_Point}/u.test(testo)) return false;
  const parole=testo.toLowerCase().replaceAll('ß','ss').normalize('NFD').replace(/\p{M}/gu,'').split(/[^\p{L}]+/u);
  return [...new Intl.Segmenter('it',{granularity:'grapheme'}).segment(s)].length<=dati.massimo &&
    (eccezioni.includes(s.toLowerCase()) || (!parole.some(x=>vietate.has(x)) && !vietate.has(parole.join(''))));
}

const chiave='config:eccezioni-nomi';
export async function nomeAmmesso(st,nome) {
  if (valido(nome)) return true;
  return valido(nome,(await st.get(chiave))?.nomi ?? []);
}

export async function gestisciEccezioni(st,req,b,token) {
  if (!token || req.headers.get('x-admin')!==token) return new Response(null,{status:403});
  if (req.method==='POST') {
    if (!Array.isArray(b?.nomi) || b.nomi.length>100 || b.nomi.some(n=>
      typeof n!=='string' || n.length>100 || !/^\p{L}+[ ’'-]\p{L}+[\p{L} ’'-]*$/u.test(n.trim().normalize('NFC')) ||
      !valido(n,[n.trim().normalize('NFC').toLowerCase()]))) {
      return Response.json({errore:'nomi'},{status:400});
    }
    const nomi=[...new Set(b.nomi.map(n=>n.trim().normalize('NFC').toLowerCase()))];
    await st.put(chiave,{version:1,nomi});
  }
  return Response.json(await st.get(chiave) ?? {version:1,nomi:[]},{headers:{'cache-control':'no-store'}});
}
