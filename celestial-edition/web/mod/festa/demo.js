import {enigmi} from './parole.js';
export const norm=t=>String(t||'').trim().toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g,'').replace(/[^a-z ]/g,'').replace(/ +/g,' ');
export const pick=arr=>arr[Math.floor(Math.random()*arr.length)];
export const sample=(used=[],difficulty='normal',exclude=[])=>{
 const all=enigmi.filter(e=>!used.includes(e.id)&&!exclude.includes(norm(e.parola))),filtered=all.filter(e=>e.livello===difficulty);
 return pick(filtered.length?filtered:all.length?all:enigmi);
};
// Rapporti illustrativi del prototipo, separati dal motore di gioco di Mira.
const themes=['mare acqua onde onda spiaggia sole piscina sabbia vacanze vacanza estate caldo','luna stelle notte cielo astro sole stella buio pianeta galassia','fuoco fiamma luce sole candela stoppino calore cera','cucina cibo piatto forchetta coltello cucchiaio mestolo padella bicchiere','ghiaccio neve gelato freddo inverno gelo inverno natale','vento cielo nuvola pioggia nuvole sole acqua','musica pianoforte sinfonia violino note nota suono voce canto','cane gatto animale pesce topo cavallo volpe lupo','rosso giallo blu verde rosa nero bianco colore','telefono cellulare chiavi borsa portafoglio soldi','ferro treno viaggio binario stazione','montagna albero bosco pino neve','teatro scena palco attore sipario pubblico','dolce biscotto torta cioccolato zucchero miele','frutta mela pera pesca fragola banana limone'].map(t=>t.split(' '));
export function vic(a,b){
 a=norm(a);b=norm(b);if(!a||!b)return 0;if(a===b)return 100;
 if(themes.some(t=>t.includes(a)&&t.includes(b)))return 76;
 const sim=(x,y)=>{const a=new Set(x),b=new Set(y);return [...a].filter(l=>b.has(l)).length/Math.max(a.size,b.size)};
 return Math.round(65*sim(a,b)+(a.slice(0,3)===b.slice(0,3)?30:0))
}
export function pct(e,w){
 const t=norm(w);if(!t)return 0;
 if([e.parola,...e.forme].some(v=>norm(v)===t))return 100;
 const tags=e.indizi.map(norm).join(' ').split(' ').filter(a=>a.length>3);
 return Math.max(tags.includes(t)?68:0,vic(t,e.parola));
}
export const servizi={
 async enigma({usati,difficolta}){return sample(usati,({facile:'easy',difficile:'hard'})[difficolta]||'normal')},
 async valuta({enigma,parola}){let n=pct(enigmi.find(e=>e.id===enigma),parola);return {pct:n,esatta:n===100}},
 async vicinanza({a,b}){return vic(a,b)}
};
