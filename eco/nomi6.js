import dati from './nomi6.json' with {type:'json'};
const vietate=new Set(Object.values(dati.vietate).flat());
export function valido(nome){
  if(typeof nome!=='string'||nome.length>512) return false;
  const s=nome.trim().normalize('NFC');
  if(!/[\p{L}\p{N}\p{Extended_Pictographic}]/u.test(s) || /[<>\p{Cc}\p{Cs}]/u.test(nome)) return false;
  const testo=s.replace(/(?<=\p{Extended_Pictographic}\uFE0F?)\u200D(?=\p{Extended_Pictographic})/gu,'')
    .replace(/(?<=\p{Extended_Pictographic})\uFE0F/gu,'');
  if(/\p{Default_Ignorable_Code_Point}/u.test(testo)) return false;
  const parole=testo.toLowerCase().replaceAll('ß','ss').normalize('NFD').replace(/\p{M}/gu,'').split(/[^\p{L}]+/u);
  return [...new Intl.Segmenter('it',{granularity:'grapheme'}).segment(s)].length<=dati.massimo &&
    !parole.some(x=>vietate.has(x)) && !vietate.has(parole.join(''));
}
