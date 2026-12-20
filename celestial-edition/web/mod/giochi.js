/* Laboratorio di Allusive · raccolta italiana, solo per la dimostrazione privata. */
(() => {
'use strict';
const memo = new Map(), tiny = new Map();
const norm = t=>(''+t).trim().toLowerCase().replace(/’/g,"'").normalize('NFC');
const strip = t=>norm(t).normalize('NFD').replace(/[\u0300-\u036f]/g,'');
function data(id) {
  if (!memo.has(id)) memo.set(id, fetch('mod/giochi/'+encodeURIComponent(id)+'.json')
    .then(r=>{if(!r.ok) throw Error('Catalogo non disponibile');return r.json()})
    .catch(e=>{memo.delete(id);throw e}));
  return memo.get(id);
}
let lex, rows, stems = new Map();
async function vocab() {
  if (lex) return;
  const [words,index] = await Promise.all([data('voc'),data('indice')]);
  lex = new Set(words); rows = new Set(index);
  for (const w of words) if(/[àèìòùé]/.test(w))stems.set(strip(w),w);
}
const canonical = x=>lex?.has(norm(x))?norm(x):stems.get(strip(x))||norm(x);
window.MiniLex = Object.freeze({
  async row(word) {
    await vocab(); const w=canonical(word);
    if(!rows.has(w)) return Object.create(null);
    if(!tiny.has(w)){
      if(tiny.size>=12){const oldest=tiny.keys().next().value;memo.delete(oldest);tiny.delete(oldest)}
      tiny.set(w, data(w).then(obj=>Object.freeze(Object.assign(Object.create(null),obj))).catch(err=>{tiny.delete(w);throw err}));
    }
    return tiny.get(w)
  },
  has: w=>!!lex?.has(canonical(w)),
  ready: vocab,
  canonical
});
/** Allusive · Il laboratorio delle stelle. Tutto lo stato resta sul dispositivo. */
'use strict';
const {S,save,go,back,refresh,route,view,btn,row,tile,head,art,ico,esc,pop,closePop,toast,fx,award,bind,onExit}=CE;
const db=()=>S.giochi??={history:[],proposte:[],records:{},found:[],count:0};
function defaults(){
 const d=db();
 d.history??=[];d.proposte??=[];d.records??={};d.found??=[];d.count??=0;
 return d;
}
function log(x){
 const d=defaults();
 d.history.unshift({at:Date.now(),...x});
 d.history.length=Math.min(150,d.history.length);
 if(x.win&&x.word&&!d.found.includes(norm(x.word)))d.found.push(norm(x.word));
 save();
}
window.MiniLog=log;
const localDay=()=>new Intl.DateTimeFormat('sv-SE').format(new Date());
const defs={
 filo:['Filo','Scopri il tema di cinque enigmi.','Risolvi cinque parole con un tema in comune. Dalla seconda alla quarta puoi indicare il tema una sola volta. Se indovini guadagni 40, 25 o 15 monete. Trova tutte le parole per riceverne altre 20.','star'],
 catena:['Catena','Lega le parole in 60 secondi.','Partiamo tutti dalla stessa parola del giorno. Scrivine una legata all’ultima per almeno il 25%. Ogni anello aggiunge 3 secondi, fino a 60. Non ripetere una parola già usata.','clock'],
 intruso:['Intruso','Smaschera la parola fuori posto.','Quattro parole su cinque hanno qualcosa in comune. Trova quella diversa in dieci manche. I primi dieci secondi di ogni manche offrono un bonus di velocità.','search'],
 ponte:['Ponte','Una parola per unire le due rive.','Hai tre tentativi per trovare un legame con entrambe le parole. Conta la percentuale più bassa. A ogni manche ricevi la migliore fra le tue prove moltiplicata per 1,5. Raggiungi o supera il ponte di Surrexi per ottenere altri 10 punti.','globe'],
 ordina:['Ordina','Dalla più vicina alla più distante.','Trascina le parole o premi le frecce. Metti in alto la parola con l’affinità maggiore e poi controlla l’ordine. Guadagni 50 punti extra se indovini tutte e cinque le posizioni.','cards'],
 svela:['Svela','Un’immagine dietro 36 tessere.','Indovina l’immagine nascosta usando i quattro versi. Hai dodici tentativi. Più la parola è vicina, più tessere si scoprono. Prima indovini, più punti guadagni.','eye'],
 bivio:['Il bivio','Tre risposte, una scelta.','Apri una pista, poi scegli la parola che rispetta entrambi gli indizi. Puoi scoprire altre piste rinunciando a una stella per ognuna. Tre enigmi per un massimo di nove stelle.','compass'],
 contrario:['Al contrario','Dai gli indizi a Surrexi.','Scrivi un indizio di una sola parola alla volta. Hai cinque tentativi per far indovinare la parola a Surrexi. Dal terzo indizio può proporre tre risposte insieme.','moon'],
 lampo:['Lampo','Cinque enigmi contro il tempo.','Risolvi cinque parole con 90 secondi a disposizione per ciascuna. Ogni parola vale dieci punti e un bonus per i secondi rimasti e le risposte corrette consecutive. Il bonus ti viene assegnato anche in monete.','bolt'],
 personale:['Il tuo enigma','Un enigma al giorno solo per te.','Risolvi il tuo enigma giornaliero per ottenere 40 monete. Il tema segue i tuoi progressi. Un solo premio al giorno.','sun']
};
const bg=id=>id==='lampo'?'arte/arena.webp':id==='bivio'?'arte/osservatorio.webp':id==='personale'?'sfondi/sfondo_daily.jpg':'arte/carta_'+id+'.webp';
const regular=Object.keys(defs).slice(0,6);
const day=()=>new Intl.DateTimeFormat('sv-SE',{timeZone:'Europe/Rome'}).format(new Date());
const indexDate=(n,date=day())=>((Date.parse(date+'T00:00:00Z')-Date.UTC(2026,0,1))/86400000%n+n)%n;
const today=()=>regular[indexDate(6,localDay())];
const pick=a=>a[Math.floor(Math.random()*a.length)];
function shuffle(list){
 const a=Array.from(list);for(let i=a.length-1;i>0;i--){const j=Math.floor(Math.random()*(i+1));[a[i],a[j]]=[a[j],a[i]]}
 return a;
}
const fmt=n=>n.toFixed(2).replace('.',',')+'%';
const up=s=>s[0].toUpperCase()+s.slice(1);
const pts=n=>n===1?'1 punto':n+' punti';
const coins=n=>n===1?'1 moneta':n+' monete';
const ring=(num,index)=>'<div aria-hidden="true" class="mg-diamonds">'+Array.from({length:num},(_,i)=>'<i class="'+(i===index?'here':i<index?'done':'')+'"></i>').join('')+'</div>';
const center=(title,sub='')=>'<div class="mg-center"><h2>'+esc(title)+'</h2>'+(sub?'<p>'+esc(sub)+'</p>':'')+'</div>';
const stripBar=(i,n,points,label='Manche')=>'<div class="mg-top"><span>'+label+' '+(i+1)+' di '+n+'</span>'+ring(n,i)+'<b>'+pts(points)+'</b></div>';
const scene=(id,inside='',cls='')=>'<div class="mg-scene '+cls+'" style="--art:url('+new URL(art(bg(id)),document.baseURI).href+')">'+inside+'</div>';

function credits(id,score,amount) {
 const d=defaults(),old=d.records[id]||0;
 d.count++;
 d.records[id]=Math.max(old,score);
 if(amount>0)award('mg-'+id+'-'+d.count,amount);
 else save();
 return score>old
}
const ceremony=(icon,title,sub,details)=>'<div class="mg-box-hero"><div class="mg-result-symbol">'+ico(icon,33)+'</div>'+center(title,sub)+separator+'<div class="mg-breakdown">'+details.map(([a,b])=>'<span><strong>'+esc(a)+'</strong><small>'+esc(b)+'</small></span>').join('')+'</div></div>';
const section=(title,html)=>'<div class="mg-title">'+ico('star',15)+esc(title)+'</div>'+html;
const msg=(txt,css='')=>'<div class="mg-note '+css+'" role="status">'+esc(txt)+'</div>';
const artIcon=im=>'<img alt="" src="'+art(im)+'" loading="lazy">';
function dial(){
 const d=new Date();
 const marks=Array.from({length:48},(_,i)=>'<path d="M0 -47v'+(i%4?2:5)+'" transform="rotate('+i*7.5+')" opacity="'+(i%4?.45:.9)+'"/>').join('');
 const orbits='<svg viewBox="-75 -60 150 120" aria-hidden="true" fill="none" stroke="#ffe0a2" stroke-width=".58"><circle r="49.5"/><circle r="40" stroke-opacity=".42"/>'+marks+'<g transform="rotate(-16)"><ellipse rx="73" ry="15" stroke="#a9eeff"/><circle cx="-73" r="1.8" fill="#adf4ff"/><circle cx="73" r="1.8" fill="#adf4ff"/></g><path fill="#ffe2a8" d="M0 -58Q1 -50 7 -50Q1 -49 0 -41Q-1 -49 -7 -50Q-1 -50 0 -58Z"/></svg>';
 return '<div class="mg-dial">'+orbits+'<div><small>'+esc(d.toLocaleDateString('it-IT',{weekday:'long'}))+'</small><b>'+d.getDate()+'</b><small>'+esc(d.toLocaleDateString('it-IT',{month:'long'}))+'</small></div></div>';
}
function badge(id){
 const d=defaults();
 const rec=d.records[id];
 return (id===today()?'<small class="mg-double">Oggi ×2</small>':'')+(rec?'<small>'+ico('trophy',13)+' '+rec+(id==='bivio'?'/9':'')+'</small>':'')
}
function browse(id,featured=false){
 const [title,desc]=defs[id];
 return '<button class="mg-card'+(featured?' mg-feature':'')+'" style="--art:url('+new URL(art(bg(id)),document.baseURI).href+')" data-mgid="'+id+'"><span class="mg-cover"></span><span class="mg-meta"><strong>'+title+'</strong><span>'+desc+'</span><span class="mg-badges">'+badge(id)+'</span></span>'+(featured?'<b>'+ico('play',16)+'</b>':'')+'</button>'
}
route('minigiochi','Minigiochi','Minigiochi',()=>{
 const f=today(),all=[...regular,'bivio'].filter(x=>x!==f);
 view('Minigiochi','<div class="mg-lab">'+section('Minigioco del giorno',browse(f,true))+section('Il laboratorio', '<div class="mg-gallery">'+all.map(k=>browse(k)).join('')+'</div>')+section('Con Surrexi',row('Al contrario','Scrivi tu gli indizi','contrario','moon'))+'</div>',{bg:'arte/lanterne.webp'});
 bind('[data-mgid]','click',e=>go(e.currentTarget.dataset.mgid));
});
route('altre-modalita','Altre modalità','Minigiochi',()=>{
 view('Modalità','<div class="stack"><div class="mg-entry">'+[['competizioni','Competizioni','trophy'],['solo','Solo','globe'],['party-hub','Party','users']].map(([id,t,icon])=>'<button data-mghub="'+id+'"><span>'+ico(icon,28)+'</span>'+t+'</button>').join('')+'</div>'+
 tile('Daily','La parola di oggi per tutta la community','daily','sfondi/sfondo_daily.jpg')+
 tile('Storie','Detective, Avventura ed espansioni','storie','arte/cittadella.webp')+
 tile('Minigiochi','Oggi monete doppie con '+defs[today()][0],'minigiochi','arte/lanterne.webp')+
 row('Il tuo enigma',S.sfera?.personal===localDay()?'Risolto oggi':'In palio 40 monete','personale','sun')+
 row('Lampo','Cinque enigmi in velocità','lampo','bolt')+
 row('Al contrario','Tocca a Surrexi indovinare','contrario','moon')+
 row('Crea un enigma','Una parola e cinque indizi','crea-enigma','edit')+'</div>',{bg:'arte/atlante.webp',nav:true});
 bind('[data-mghub]','click',e=>go(e.currentTarget.dataset.mghub))
});
let catalog,network,cards,themes,matrix,axis;
async function pairs(){
 if(matrix)return;
 const [names,raw]=await Promise.all([data('indice'),fetch('mod/giochi/coppie.bin').then(r=>r.arrayBuffer())]);
 if(raw.byteLength!==names.length*names.length*2)throw Error('Coppie non disponibili');
 axis=new Map(names.map((w,i)=>[w,i]));matrix=new DataView(raw)
}
const loaded=async packs=>{
 await Promise.all(packs.map(async id=>{
  if(id==='voc') return vocab();
  const x=await data(id);
  if(id==='catalogo'){
   catalog=x;themes={};for(const [w,[t]] of Object.entries(x))(themes[t]??=[]).push(w)
  }
  if(id==='rete'){network=x;await pairs()}
  if(id==='carte')cards=x;
 }))
};
function score(a,b){
 if(a===b)return 100;
 if(axis?.has(a)&&axis.has(b))return matrix.getUint16(2*(axis.get(a)*axis.size+axis.get(b)),true)/100;
 return network[a]?.[b]??(axis?.has(b)?network[b]?.[a]:0)??0
}

const nearby=(a,threshold=25)=>Object.keys(network[a]||{}).filter(w=>a!==w&&score(a,w)>=threshold);
const dailyInfo='Le affinità usano un campione del catalogo e i vettori locali. I valori sono indicativi e possono differire dal gioco pubblicato.';
function run(id,packs,startGame) {
 route(id,defs[id][0],'Minigiochi',params=>{
  defaults();
  const [title,,desc]=defs[id];
  const multi=today()===id?2:1, left={done:false};
  const help=()=>pop(title,'<p>'+desc+'</p>'+(multi===2?'<p class="gold">Oggi le monete di questa prova valgono il doppio.</p>':'')+(['catena','ponte','svela','ordina','contrario','filo','personale'].includes(id)?'<p class="small muted">'+dailyInfo+'</p>':'')+btn('Continua',closePop));
  view(title,'<div class="mg-stage" data-mode="'+id+'"><div class="mg-loading" role="status">'+ico('star',28)+'<span>Preparo la prova…</span></div></div>',{bg:id==='contrario'||id==='filo'||id==='bivio'?'arte/osservatorio.webp':'sfondi/sfondo_nebulosa.jpg',flush:true,cls:'mg-page',right:btn('Come si gioca',help,'round','help')});
  const el=document.querySelector('.mg-stage');
  const q=s=>el.querySelector(s);
  function paint(html,cls=''){
   if(left.done)return;
   const restoreFocus=el.contains(document.activeElement)&&document.activeElement.matches('button:focus-visible');
   el.className='mg-stage '+cls;
   el.innerHTML=html;
   if(restoreFocus) el.querySelector('button:not(:disabled),input')?.focus({preventScroll:true});
  }
  const done=(points,message,{amount=null,unit='punti',extra='',retry=null}={})=>{
   if(left.done||q('.mg-won'))return;
   const val=amount??(Math.floor(Math.min(600,points)/10)*multi);
   const record=credits(id,points,val);
   fx(points?'win':'star');
   const label=unit==='punti'?pts(points):points+' '+unit;
   paint('<div class="mg-won">'+scene(id,'<b class="mg-result-symbol">'+ico(record?'trophy':defs[id][3],37)+'</b>')+
    '<div class="mg-cardbox mg-finish"><div class="kicker">'+(record?'Nuovo record':'Prova conclusa')+'</div><h2>'+esc(label)+'</h2><p>'+esc(message)+'</p>'+
    (id!=='bivio'?'<div class="mg-reward">'+artIcon('ricompense/moneta.png')+'+'+coins(val)+(multi===2?' · ×2 oggi':'')+'</div>':'')+
    '</div>'+extra+'<div class="stack">'+btn('Gioca ancora',()=>go(id,retry||{},true),'primary','refresh')+(id==='lampo'?btn('Solo Mode',()=>CE.stack.at(-1)?.id==='solo'?back():go('solo',{},true),'soft','globe'):btn('Minigiochi',()=>CE.stack.at(-1)?.id==='minigiochi'?back():go('minigiochi',{},true),'soft','cards'))+'</div></div>');
   document.querySelector('#content').scrollTop=0;
  };
  const ctx={el,q,id,multi,paint,params,done,left};
  onExit(()=>{left.done=true});
  loaded(packs).then(()=>{if(!left.done)startGame(ctx)}).catch(e=>{
   if(left.done)return;
   console.warn('Minigiochi',id,e);
   paint('<div class="mg-cardbox stack">'+center('Catalogo non disponibile','Controlla la connessione e riprova.')+btn('Riprova',refresh,'soft','refresh')+'</div>');
  })
 })
}
function keyboard(prompt) {
 return '<div class="mg-keyboard"><div class="mg-text"><input aria-label="'+esc(prompt)+'" class="mg-input" placeholder="'+esc(prompt)+'" enterkeyhint="send" autocomplete="off" autocapitalize="off" autocorrect="off" spellcheck="false" maxlength="24" inputmode="none"><button class="mg-erase" aria-label="Cancella tutto" data-letter="clear">'+ico('close',17)+'</button></div><div class="sg-board">'+CE.sfera.keys()+'</div></div>'
}
function wire(ctx,submit) {
 const {q,el}=ctx;
 const field=q('.mg-input'), kb=q('.mg-keyboard');
 if(!field)return;
 const entered=()=>{const v=canonical(field.value);if(!v){toast('Scrivi una parola');return}field.value='';submit(v)};
 let alt=false;
 const type=t=>{
  if(t==='Alt'){alt=!alt;q('.sg-board').innerHTML=CE.sfera.keys(alt);return}
  if(t==='Enter'){entered();return}
  if(t==='clear'){field.value='';return}
  const a=field.selectionStart,b=field.selectionEnd;
  if(t!=='Backspace'&&field.value.length-(b-a)>=24)return;
  field.setRangeText(t==='Backspace'?'':t,t==='Backspace'&&a===b?Math.max(0,a-1):a,b,'end');
  field.scrollLeft=field.scrollWidth;
 };
 kb.addEventListener('pointerdown',e=>{if(e.target.closest('button'))e.preventDefault()});
 kb.addEventListener('click',e=>{const target=e.target.closest('button');if(target)type(target.dataset.sfkey||target.dataset.letter)});
 el.onkeydown=e=>{
  if(e.target===field&&e.key==='Enter'){e.preventDefault();entered()}
 };
}
function physical({el,left}){
 const send=e=>{
  if(left.done||e.defaultPrevented||e.metaKey||e.ctrlKey||e.altKey||document.querySelector('dialog[open]'))return;
  const input=el.querySelector('.mg-input');
  if(!input||e.target===input||['INPUT','TEXTAREA'].includes(e.target?.tagName))return;
  if(e.key==='Enter'&&e.target?.tagName!=='BUTTON'){e.preventDefault();el.querySelector('[data-sfkey="Enter"]')?.click();return}
  if(e.key==='Backspace'){e.preventDefault();el.querySelector('[data-sfkey="Backspace"]')?.click();return}
  if(/^[a-zA-Zàèéìòù’' ]$/.test(e.key)){
   if(e.key===' '&&e.target?.tagName==='BUTTON')return;
   e.preventDefault();input.value=(input.value+e.key).slice(0,24);
   input.focus({preventScroll:true});input.setSelectionRange(input.value.length,input.value.length)
  }
 };
 document.addEventListener('keydown',send);onExit(()=>document.removeEventListener('keydown',send))
}
const upcoming=(n,max,fn)=>btn(n+1===max?'Vedi il risultato':'Prossima manche',fn,'primary','next');
const separator='<div class="mg-separator">'+ico('star',13)+'</div>';
function check(w,used=[]) {
 if(!lex.has(w)&&!rows.has(w)){toast('«'+w+'» manca dal vocabolario della prova.');return false}
 if(used.includes(w)){toast('Hai già provato «'+w+'».');return false}
 return true;
}
run('ponte',['voc','rete'],ctx=>{
 const {q,el,done,paint,params}=ctx;
 const others=[['pane','torta'],['chitarra','violino'],['cane','gatto'],['nuvola','neve'],['automobile','bicicletta'],['limone','fragola'],['latte','biscotto']];
 let deck=[['pioggia','lago'],...shuffle(others)].slice(0,5);
 if(params.mix)deck=shuffle(others).slice(0,5);
 let n=0,total=0,trials=[],closed=false,bonus=0,adv=0,opponent;
 const newPair=()=>{
  trials=[];closed=false;bonus=0;
  let [a,b]=deck[n];
  const options=nearby(a).filter(w=>score(b,w)>=25&&w!==b);
  opponent=options.sort((x,y)=>Math.min(score(a,y),score(b,y))-Math.min(score(a,x),score(b,x)))[0];
  adv=Math.min(score(a,opponent),score(b,opponent));
  display()
 };
 const best=()=>trials.slice().sort((x,y)=>y.v-x.v)[0];
 const next=()=>{if(++n===5)return done(total,'Hai unito cinque coppie di parole.',{retry:{mix:true}});newPair()};
 const finish=()=>{
  if(closed||!trials.length)return;
  closed=true;
  const m=best().v;
  bonus=Math.round(m*1.5)+(m>=adv?10:0);
  total+=bonus;
  fx(m>=adv?'win':'star');display()
 };
 function enter(w){
  if(closed)return;
  const [a,b]=deck[n];
  if(a===w||b===w){toast('Serve una terza parola.');return}
  if(!check(w,trials.map(t=>t.w)))return;
  const v1=score(a,w),v2=score(b,w);trials.push({w,v1,v2,v:Math.min(v1,v2)});
  if(trials.length===3)return finish();
  fx('star');display()
 }
 function display(){
  const [a,b]=deck[n],m=best();
  const result=m?'<div class="spread"><h3>Il tuo ponte migliore</h3><b class="gold">'+fmt(m.v)+'</b></div>':'<div class="spread"><h3>Il tuo ponte</h3><b class="gold">—</b></div>';
  const trails=trials.length?trials.map(t=>'<div class="mg-line'+(t===m?' selected':'')+'"><span>'+fmt(t.v1)+'</span><i></i><b>'+esc(up(t.w))+'</b><i></i><span>'+fmt(t.v2)+'</span></div>').join(''):'<p class="small muted">Scrivi la parola che collega le due rive.</p>';
  const report=closed?'<div class="mg-cardbox mg-sur"><img src="'+art('personaggi/aehtra_base.png')+'" alt=""><div><div class="kicker">Surrexi</div><h3>'+esc(up(opponent))+' · '+fmt(adv)+'</h3><p class="small">'+(m.v===adv?'In parità · +10 di bonus':m.v>adv?'Hai superato Surrexi · +10 di bonus':'Ti mancava il '+fmt(adv-m.v))+'</p></div></div>'+msg('Manche conclusa · +'+pts(bonus),'gold')+upcoming(n,5,next):
    '<div class="mg-caption"><b>Tentativo '+(trials.length+1)+' di 3</b>'+(trials.length?btn('Mi basta questo ponte',finish,'ghost'):'')+'</div>'+keyboard('La parola ponte…');
  const etch=t=>'<svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.55" stroke-linecap="round" stroke-linejoin="round"><path d="'+(t==='pioggia'?'M6 14a4 4 0 0 1-1-8 7 7 0 0 1 13 1 3.5 3.5 0 0 1 0 7Z M7 17l-2 4M12 17l-2 4M17 17l-2 4':'M2 14q2.5 3 5 0 2.5 3 5 0 2.5 3 5 0 2.5 3 5 0 M2 19q2.5 3 5 0 2.5 3 5 0 2.5 3 5 0 2.5 3 5 0 M3 11l6-8 4 5 3-4 5 7 M10 11l3-3')+'"/></svg>';
  const shore=(t,side)=>'<span class="mg-shore '+side+'">'+(['pioggia','lago'].includes(t)?etch(t):ico(side==='east'?'star':'gem',16))+esc(up(t))+'</span>';
  paint(stripBar(n,5,total,'Ponte')+center('Unisci le due parole','Conta l’affinità più bassa delle due.')+scene('ponte','<div class="mg-ends">'+shore(a,'west')+shore(b,'east')+'</div>','mg-bridge')+
    '<div class="mg-board">'+separator+'<div class="mg-cardbox mg-score" aria-live="polite">'+result+trails+'</div>'+report+'</div>',(closed?'mg-open ':'')+'mg-board-stage');
  wire(ctx,enter)
 }
 physical(ctx);newPair()
});
run('catena',['voc','rete','carte'],ctx=>{
 const {paint,q,params,done,left}=ctx;
 const daily=!params.free,date=day();
 const first=daily?cards.catena[indexDate(cards.catena.length,date)]:pick(cards.catena);
 const chain=[{w:first,v:100}];let total=0,time=60,stopped=false,started=false,timer,deadline=0,pauseStart=0;
 const build=()=>{
  paint('<div class="mg-top"><span id="mg-time">'+ico('clock',18)+' '+time+' s</span><span class="mg-kicker">'+(daily?'Del giorno':'Libera')+'</span><b id="mg-total">'+pts(total)+'</b></div><div class="mg-clock"><i id="mg-meter"></i></div>'+
   center('Allunga la catena','Dal 25% di affinità in su aggiungi 3 secondi.')+
   scene('catena','','mg-chain')+
   '<div class="mg-board"><div id="mg-links" class="mg-links"></div><div class="mg-caption"><span class="small" role="status" id="mg-state"></span><button class="mg-quit gold">Concludi</button></div>'+keyboard('Una parola legata…')+'</div>','mg-board-stage');
  showLinks();
  q('.mg-quit').onclick=()=>pop('Chiudere la catena?',msg('Conserverai il punteggio attuale di '+pts(total)+'.')+btn('Salva il risultato',()=>{closePop();stop()})+btn('Continua',closePop,'soft'));
  wire(ctx,submit)
 };
 function showLinks(){
  q('#mg-links').innerHTML=chain.map(({w,v},i)=>'<div class="mg-link">'+ico('star',i===chain.length-1?17:12)+'<strong>'+esc(up(w))+'</strong><span>'+(i?fmt(v):'Partenza')+'</span></div>').join('');
  q('#mg-links').scrollTop=q('#mg-links').scrollHeight;
  q('#mg-total').textContent=pts(total);
  if(!started)q('#mg-state').textContent='Il tempo parte al primo invio.';
 }
 function tick(){
  if(!started||stopped||left.done||document.hidden)return;
  time=Math.max(0,Math.ceil((deadline-Date.now())/1000));
  q('#mg-time').innerHTML=ico('clock',18)+' '+time+' s';
  q('#mg-time').classList.toggle('mg-late',time<=10);
  q('#mg-meter').style.width=time/60*100+'%';
  if(time<=0)stop()
 }
 function stop(){
  if(stopped||left.done)return;
  stopped=true;clearInterval(timer);closePop();
  let extra='';
  if(daily){
   const d=db();
   d.catena={date,best:Math.max(total,d.catena?.date===date?d.catena.best:0)};
   const rank=[['Tu',d.catena.best],['Lina',78],['Teo',35],['Bea',62]].sort((a,b)=>b[1]-a[1]);
   extra='<div class="mg-cardbox"><h3>Amici · classifica dimostrativa</h3>'+rank.map(([name,t],i)=>'<div class="spread small '+(name==='Tu'?'gold':'')+'"><span>'+(i+1)+' · '+name+'</span><b>'+pts(t)+'</b></div>').join('')+'</div>'+btn('Riprova la catena del giorno',()=>go('catena',{},true),'soft','clock')
  }
  done(total,chain.map(c=>c.w).join(' → '),{extra,retry:{free:true}})
 }
 function submit(w){
  if(!started){deadline=Date.now()+60000;started=true;timer=setInterval(tick,250)}
  tick();if(stopped)return;
  if(!check(w,chain.map(x=>x.w)))return;
  const prev=chain.at(-1).w,v=score(prev,w);
  const state=q('#mg-state');
  if(v<25){state.textContent=up(w)+' · '+fmt(v)+' su 25%';state.classList.add('mg-late');fx('error');return}
  chain.push({w,v});const gain=10+Math.floor(v/10)+chain.length;
  const oldDeadline=deadline;total+=gain;deadline=Math.min(Date.now()+60000,deadline+3000);tick();
  showLinks();state.classList.remove('mg-late');state.textContent='+'+pts(gain)+' · +3 secondi';fx('star');
  const used=new Set(chain.map(x=>x.w));
  const available=[...new Set([...Object.keys(network[w]||{}),...axis.keys()])].filter(x=>!used.has(x)&&score(w,x)>=25);
  if(!available.length){
   state.textContent='+'+pts(gain)+' · Ultimo anello disponibile';
   const previous=chain.at(-2);
   const more=previous&&[...new Set([...Object.keys(network[previous.w]||{}),...axis.keys()])].some(x=>!used.has(x)&&score(previous.w,x)>=25);
   if(more){
    const fix=document.createElement('button');fix.className='mg-undo';fix.textContent='Riparti da «'+previous.w+'»';
    fix.onclick=()=>{chain.pop();total-=gain;deadline-=Math.min(3000,Math.max(0,deadline-oldDeadline));fix.remove();showLinks();tick();state.textContent='Prova un’altra direzione.'};
    state.after(fix)
   }else stop()
  }
 }
 function visibility(){
  if(!started||stopped)return;
  if(document.hidden)pauseStart=Date.now();
  else if(pauseStart){deadline+=Date.now()-pauseStart;pauseStart=0;tick()}
 }
 document.addEventListener('visibilitychange',visibility);
 onExit(()=>{clearInterval(timer);document.removeEventListener('visibilitychange',visibility)});
 physical(ctx);build()
});
run('intruso',['catalogo','rete'],ctx=>{
 const {paint,done,el}=ctx;
 const groups=shuffle(Object.keys(themes).filter(k=>themes[k].length>=6)).slice(0,10);
 let n=0,good=0,total=0,selected='',out,words,start,delta=0;
 function prepare(){
  const topic=groups[n];
  const choices=shuffle(themes[topic]).filter(w=>!w.includes(' ')).slice(0,8);
  const closeness=(a,targets)=>targets.reduce((s,x)=>x===a?s:s+score(x,a),0);
  const inside=choices.sort((a,b)=>closeness(b,choices)-closeness(a,choices)).slice(0,4);
  const far=shuffle(Object.keys(catalog)).filter(w=>catalog[w][0]!==topic&&w.length<15&&w!==out);
  const others=far.slice(0,24).sort((a,b)=>closeness(a,inside)-closeness(b,inside));
  const options=others.filter(w=>closeness(w,inside)<Math.min(72,Math.max(14,Math.min(...inside.map(a=>closeness(a,inside))))));
  out=options.length?options[Math.round((options.length-1)*n/9)]:others[0];
  words=shuffle([...inside,out]);selected='';display();start=performance.now()
 }
 function choose(w){
  if(selected)return;
  selected=w;delta=0;
  if(w===out){good++;delta=20+Math.max(0,Math.round(30-(performance.now()-start)*.003))+n*2;total+=delta}
  fx(delta?'win':'error');display()
 }
 function display(){
  const info=selected?'<div class="mg-cardbox" role="status"><h3 class="'+(delta?'aqua':'gold')+'">'+esc(up(out))+(delta?' · +'+pts(delta):' era l’intruso')+'</h3><p class="small">Le altre quattro appartengono al tema «'+esc(groups[n])+'».</p></div>'+upcoming(n,10,()=>{if(++n===10)done(total,good+' intrusi trovati su 10.');else prepare()}):
    '<div class="mg-note muted">'+ico('bolt',16)+' Bonus velocità nei primi 10 secondi</div>';
  paint(stripBar(n,10,total)+scene('intruso')+center('Scopri l’intruso','Quale parola non c’entra con le altre?')+
   '<div class="mg-picks">'+words.map((w,i)=>'<button data-out="'+i+'" class="mg-option '+(selected&&w===out?'correct':selected===w?'wrong':'')+'" '+(selected?'disabled':'')+'><span class="mg-index">'+'ABCDE'[i]+'</span><b>'+esc(up(w))+'</b>'+(selected&&w===out?ico('check'):selected===w?ico('close'):'')+'</button>').join('')+'</div>'+info,'mg-choose');
  el.querySelectorAll('[data-out]').forEach(b=>b.onclick=()=>choose(words[+b.dataset.out]))
 }
 prepare()
});
run('ordina',['catalogo','rete'],ctx=>{
 const {el,q,paint,done}=ctx;
 let n=0,total=0,seen=new Set(),words,correct,centerWord,checked,exact,delta,drag;
 function prepare(){
  const gap=Math.max(4,13-2.5*n);
  for(const threshold of [gap,Math.max(4,gap-2),4])for(const a of shuffle(Object.keys(catalog))){
   if(seen.has(a))continue;
   const opts=Object.entries(network[a]).filter(([w,p])=>w!==a&&p<99&&w in catalog&&w.length<16).sort((a,b)=>b[1]-a[1]);
   const selected=[];
   for(const [w,p] of opts)if(!selected.length||selected.at(-1)[1]-p>=threshold)selected.push([w,p]);
   if(selected.length>=5){
    centerWord=a;seen.add(a);
    correct=selected.slice(0,5);
    words=shuffle(correct);
    if(correct.every((p,i)=>p===words[i]))words.reverse();
    checked=false;draw();return
   }
  }
  throw Error('Nessuna sequenza completa disponibile')
 }
 function checkHere(){
  if(checked){if(++n===5)done(total,'Hai riordinato venticinque parole.');else prepare();return}
  checked=true;exact=words.map((x,i)=>Math.abs(x[1]-correct[i][1])<2);const hits=exact.filter(Boolean).length;
  delta=hits*(20+2*n)+(hits===5?50:0);total+=delta;fx(hits?'win':'error');draw()
 }
 function shift(from,to,focus=''){
  if(checked||from===to||to<0||to>4)return;
  const [item]=words.splice(from,1);words.splice(to,0,item);
  paintOrder();const now=q('[data-order="'+to+'"]');
  now.classList.add('mg-shift');
  if(focus)now.querySelector('button:not(:disabled)')?.focus({preventScroll:true});
  q('#mg-a11y').textContent=up(item[0])+' in posizione '+(to+1)
 }
 function paintOrder(){
  q('.mg-order').innerHTML=words.map(([w,s],i)=>'<div class="mg-option '+(checked?exact[i]?'correct':'wrong':'')+'" data-order="'+i+'"><span class="mg-index">'+(i+1)+'</span>'+
   '<b class="mg-grab">'+esc(up(w))+'</b>'+
   (checked?'<span class="small">'+fmt(s)+'</span>'+ico(exact[i]?'check':'close',17):[-1,1].map(delta=>'<button class="mg-arrow" data-step="'+delta+'" aria-label="'+(delta===-1?'Sposta in alto ':'Sposta in basso ')+esc(w)+'" '+(i+delta<0||i+delta>4?'disabled':'')+'>'+ico('next',20)+'</button>').join(''))+'</div>').join('');
  if(checked)return;
  el.querySelectorAll('[data-step]').forEach(b=>b.onclick=()=>{const i=+b.parentElement.dataset.order;shift(i,i+Number(b.dataset.step),b.matches(':focus-visible'))});
  el.querySelectorAll('[data-order]').forEach(node=>{
   node.onkeydown=e=>{
    if(e.key==='ArrowUp'||e.key==='ArrowDown'){e.preventDefault();const i=+node.dataset.order;shift(i,i+(e.key==='ArrowUp'?-1:1),true)}
   };
   node.onpointerdown=e=>{
    if(e.target.closest('button')||e.button!==0)return;
    const rect=node.getBoundingClientRect();
    drag={id:e.pointerId,from:+node.dataset.order,y:e.clientY,h:rect.height+8,to:+node.dataset.order};
    node.setPointerCapture(e.pointerId);node.classList.add('mg-moving')
   };
   node.onpointermove=e=>{
    if(drag?.id!==e.pointerId)return;
    const diff=e.clientY-drag.y;drag.to=Math.max(0,Math.min(4,drag.from+Math.round(diff/drag.h)));
    node.style.transform='translateY('+Math.max(-drag.from*drag.h,Math.min((4-drag.from)*drag.h,diff))+'px)';
    el.querySelectorAll('[data-order]').forEach(x=>x.classList.toggle('mg-target',+x.dataset.order===drag.to&&x!==node))
   };
   node.onpointerup=e=>{
    if(drag?.id!==e.pointerId)return;
    const {from,to}=drag;drag=null;node.style.transform='';node.classList.remove('mg-moving');shift(from,to)
   };
   node.onpointercancel=()=>{drag=null;paintOrder()}
  })
 }
 function draw(){
  paint(stripBar(n,5,total)+scene('ordina')+center('In ordine di affinità','In alto la più vicina a «'+up(centerWord)+'».')+
   '<div class="mg-order"></div><div id="mg-a11y" aria-live="polite" class="mg-sr"></div>'+
   (checked?'<div class="mg-cardbox" role="status"><b class="gold">'+exact.filter(Boolean).length+'/5 · +'+pts(delta)+'</b><p class="small">'+correct.map(([w])=>esc(up(w))).join(' › ')+'</p></div>':msg('Trascina le parole o usa le frecce.','muted'))+
   btn(checked?n===4?'Vedi il risultato':'Prossima manche':'Controlla',checkHere,'primary',checked?'next':'check'),'mg-choose');
  paintOrder()
 }
 prepare()
});
run('bivio',['carte'],ctx=>{
 const {paint,el,done}=ctx;
 const hands=shuffle(cards.bivio).slice(0,3);
 let n=0,total=0,item,opts,secret,opened,selected;
 const tracks=[['Dove si trova?','compass'],['Che aspetto ha?','eye'],['Come si usa?','help']];
 function play(){
  item=hands[n];opts=shuffle(item.slice(1));secret=pick(opts);opened=new Set();selected=null;draw()
 }
 function draw(){
  const price=opened.size===0?3:4-opened.size;
  const clues=tracks.map(([label,icon],i)=>'<button data-track="'+i+'" class="mg-track'+(opened.has(i)?' open':'')+'" '+(selected||opened.has(i)?'disabled':'')+'><span>'+ico(icon,22)+'</span><b>'+esc(opened.has(i)?secret[i+1]:label)+'</b>'+(!opened.has(i)?ico('plus',16):ico('check',16))+'</button>').join('');
  const uncertain=opened.size===1&&opts.filter(o=>o[[...opened][0]+1]===secret[[...opened][0]+1]).length>1;
  paint('<div class="mg-top"><span>Bivio '+(n+1)+' di 3</span>'+ring(3,n)+'<b>'+total+'/9 '+ico('star',17)+'</b></div>'+
   '<div class="mg-bivio"><div class="kicker">In comune</div><h2>'+esc(item[0])+'</h2><div class="mg-stars" aria-label="'+price+' stelle">'+[1,2,3].map(n=>'<i class="'+(n<=price?'lit':'')+'">'+ico('star',n===2?28:20)+'</i>').join('')+'</div></div>'+
   '<div class="mg-picks">'+clues+'</div>'+
   msg(selected?(selected===secret?'Esatto! +'+price+(price===1?' stella':' stelle'):'La risposta era «'+secret[0]+'».'):!opened.size?'Apri una pista per poter rispondere.':uncertain?'Restano due possibilità. Un’altra pista costa una stella.':'Scegli una parola. Hai una sola risposta.',selected===secret?'aqua':'')+
   '<div class="mg-answers">'+opts.map((a,i)=>'<button data-answer="'+i+'" class="mg-word '+(selected&&a===secret?'correct':selected===a?'wrong':'')+'" '+(selected||!opened.size?'disabled':'')+'>'+esc(a[0])+'</button>').join('')+'</div>'+
   (selected?upcoming(n,3,()=>{if(++n===3)done(total,'Hai raggiunto '+total+' stelle su 9.',{unit:total===1?'stella':'stelle'});else play()}):'<div class="mg-note muted">Ogni pista in più costa una stella.</div>'),'mg-choose');
  el.querySelectorAll('[data-track]').forEach(b=>b.onclick=()=>{opened.add(+b.dataset.track);fx('star');draw()});
  el.querySelectorAll('[data-answer]').forEach(b=>b.onclick=()=>{if(selected||!opened.size)return;selected=opts[+b.dataset.answer];if(selected===secret)total+=price;fx(selected===secret?'win':'error');draw()})
 }
 play()
});
run('svela',['voc','carte','rete','catalogo'],ctx=>{
 const {paint,done}=ctx;
 let deck=shuffle(Object.keys(cards.svela)).slice(0,5),n=0,total=0,trials=[],peek=3,order,closed=false,delta;
 function play(){
  order=shuffle(Array.from({length:36},(_,i)=>i));trials=[];peek=3;closed=false;delta=0;draw()
 }
 function submit(w){
  if(closed)return;
  const key=deck[n];
  const ok=strip(w)===strip(key)||catalog[key]?.[2].some(t=>strip(t)===strip(w));
  if(!ok&&!check(w,trials.map(t=>t.w)))return;
  const v=ok?100:score(key,w);trials.push({w,v});
  if(ok){
   delta=20+(36-peek)*3+(trials.length<=3?20:trials.length<=6?10:0);
   total+=delta;fx('win')
  }else fx(v>=15?'star':'error');
  closed=ok||trials.length>=12;
  const old=peek;peek=closed?36:Math.min(36,peek+1+Math.floor(v/15));
  draw(old)
 }
 function draw(old=peek){
  const key=deck[n], [image,poem]=cards.svela[key],last=trials.at(-1);
  const grid=order.map((rank,i)=>'<i class="'+(rank<old?'shown':rank<peek?'lifting':'')+'" style="--lift:'+Math.min(480,Math.max(0,rank-old)*32)+'ms">'+(i%7===0?ico('star',11):'')+'</i>').join('');
  paint(stripBar(n,5,total,'Immagine')+
   '<div class="mg-mosaic" aria-label="Scoperte '+peek+' tessere su 36" role="img"><img src="'+art(image)+'" alt="">'+grid+'</div>'+
   '<div class="mg-board">'+(closed?center(up(key),delta?'Hai indovinato! +'+pts(delta):'Hai usato tutti i tentativi.'):'')+
   '<div class="mg-cardbox mg-verses">'+poem.map(esc).join('<br>')+'</div>'+
   (trials.length?'<div class="mg-caption">'+msg((closed?'Tentativi '+trials.length:'Prova '+trials.length+'/12')+' · '+up(last.w)+' · '+fmt(last.v),'aqua')+
    btn('Cronologia',()=>pop('Tentativi',trials.slice().reverse().map(({w,v})=>'<div class="spread small"><b>'+esc(up(w))+'</b><span>'+fmt(v)+'</span></div>').join('')),'round','clock')+'</div>':'<div class="mg-caption"><b>12 tentativi</b><span>3 tessere su 36</span></div>')+
   (closed?upcoming(n,5,()=>{if(++n===5)return done(total,'Hai scoperto le cinque immagini.');play()}):keyboard('Che cosa vedi?'))+'</div>','mg-board-stage');
  wire(ctx,submit)
 }
 physical(ctx);play()
});
function riddle(ctx,word,number,complete,skip=true){
 const {paint,q,id}=ctx,[,clues,forms]=catalog[word];
 let clue=0,seen=0,trials=[],won=false,finished=false,start=Date.now(),clock,elapsed=0;
 const flash=id==='lampo';
 function tick(){
  if(!flash||finished||ctx.left.done)return;
  elapsed=seconds();
  const timer=q('.mg-timer');if(q('.mg-fuse'))q('.mg-fuse').style.width=Math.max(0,90-elapsed)/.9+'%';
  if(timer){timer.textContent=Math.max(0,90-elapsed)+' s';timer.classList.toggle('mg-late',elapsed>=80)}
  if(elapsed>=90){closePop();finish(false)}
 }
 const seconds=()=>Math.floor((Date.now()-start)/1000);
 const leave=()=>{complete(won)};
 function finish(correct){
  if(finished)return;
  won=correct;finished=true;clearInterval(clock);
  const best=Math.max(0,...trials.map(t=>t.v));
  const points=won?flash?Math.floor(Math.max(0,90-seconds())/3)+2*ctx.streak+10:10:0;
  if(flash){ctx.points+=points;ctx.money+=Math.max(0,points-10);ctx.streak=won?ctx.streak+1:0;ctx.good+=Number(won)}
  const entry={word,mode:id,win:won,tries:trials.length,hints:seen+1,seconds:seconds(),best,points,at:Date.now()};
  CE.courtResult?.(entry);log(entry);
  fx(won?'win':'error');draw();
 }
 function submit(w){
  if(flash)tick();if(finished)return;
  const ok=strip(w)===strip(word)||forms.some(t=>strip(t)===strip(w));
  if(!ok&&!check(w,trials.map(t=>t.w)))return;
  const v=ok?100:score(word,w);trials.unshift({w,v});
  if(ok)return finish(true);
  fx(v>=25?'star':'error');draw()
 }
 function draw(){
  const active=trials[0],draft=q('.mg-input')?.value||'';
  const top=number.replace('90 s',Math.max(0,90-elapsed)+' s').replace('class="mg-fuse"','class="mg-fuse" style="width:'+Math.max(0,90-elapsed)/.9+'%"');
  const intro=(flash&&finished?'<div class="mg-top"><span>Esito della manche</span><b>'+pts(ctx.points)+'</b></div>':top)+scene(id,'','mg-puzzle-art')+center(finished?up(word):'Indizio '+(clue+1)+' di 5',finished?(won?'Parola trovata!':elapsed>=90?'Tempo scaduto':'La parola nascosta'):null);
  const past=trials.length?'<div class="mg-caption">'+msg(up(active.w)+' · '+fmt(active.v),'aqua')+btn('Tentativi',()=>pop('Le tue parole',trials.map(({w,v})=>'<div class="spread small"><b>'+esc(up(w))+'</b><span class="aqua">'+fmt(v)+'</span></div>').join('')),'round','clock')+'</div>':'';
  const actions=finished?'<div class="mg-cardbox">'+msg(trials.length+(trials.length===1?' tentativo':' tentativi')+' · '+(seen===0?'1 indizio':(seen+1)+' indizi'))+'</div>'+btn(id==='filo'?'Continua il filo':flash&&ctx.turn<4?'Prossimo enigma':'Vedi il risultato',leave,'primary','next'):
   '<div class="spread mg-hints">'+btn('Indizio precedente',clue>0?()=>{clue--;draw()}:null,'round','back')+btn('Altro indizio',clue+1<clues.length?()=>{clue++;seen=Math.max(seen,clue);fx('hint');draw()}:null,'mini','star')+
   (skip?btn('Passa',()=>pop('Passare alla prossima?',msg('La parola sarà rivelata e resterà tra quelle non risolte.')+btn('Rivela la parola',()=>{closePop();finish(false)},'soft')+btn('Continua',closePop)),'mini'):'')+'</div>'+keyboard('Prova una parola…');
  paint(intro+'<div class="mg-board"><div class="mg-cardbox mg-clue">'+esc(clues[clue])+'</div>'+past+actions+'</div>','mg-board-stage');
  wire(ctx,submit);if(draft&&q('.mg-input'))q('.mg-input').value=draft
 }
 draw();
 if(flash){clock=setInterval(tick,250);onExit(()=>clearInterval(clock))}
}
run('lampo',['voc','catalogo','rete'],ctx=>{
 const deck=shuffle(Object.keys(catalog).filter(w=>['normal','easy'].includes(catalog[w][3]))).slice(0,5);
 Object.assign(ctx,{points:0,money:0,turn:0,streak:0,good:0});
 function next(){
  const number='<div class="mg-top"><span>Enigma '+(ctx.turn+1)+' di 5</span><strong class="mg-timer">90 s</strong><b>'+pts(ctx.points)+'</b></div><div class="mg-clock"><i class="mg-fuse"></i></div>';
  riddle(ctx,deck[ctx.turn],number,()=>{
   if(++ctx.turn<5)return next();
   const ranking=[['Tu',Math.max(ctx.points,db().records.lampo||0)],['Lina',144],['Teo',82],['Bea',115]].sort((a,b)=>b[1]-a[1]);
   ctx.done(ctx.points,ctx.good+' parole trovate su 5.',{amount:ctx.money,extra:'<div class="mg-cardbox"><h3>Record degli amici · demo</h3>'+ranking.map(([name,t],i)=>'<div class="spread small '+(name==='Tu'?'gold':'')+'"><span>'+(i+1)+' · '+name+'</span><b>'+pts(t)+'</b></div>').join('')+'</div>'})
  })
 }
 physical(ctx);
 ctx.paint(scene('lampo')+ceremony('bolt','Cinque lampi di luce','Ogni tre secondi risparmiati guadagni un punto e una moneta. Le serie corrette aumentano il bonus.',[['5','enigmi'],['90 s','a parola'],[db().records.lampo||'—','record']])+btn('Parti',next,'primary','bolt'),'mg-opening')
});
run('filo',['catalogo','rete','voc'],ctx=>{
 const {paint,done,multi,params}=ctx;
 const eligible=Object.keys(themes).filter(k=>themes[k].length>=5),found=new Set(db().found);
 const unseen=t=>themes[t].filter(w=>!found.has(w)).length;
 const topic=eligible.includes(params.tema)?params.tema:pick(shuffle(eligible).sort((a,b)=>unseen(b)-unseen(a)).slice(0,12));
 const deck=shuffle(themes[topic]).sort((a,b)=>Number(found.has(a))-Number(found.has(b))).slice(0,5);
 const opts=shuffle([topic,...shuffle(eligible.filter(k=>k!==topic)).slice(0,3)]);
 const bonus=[0,0,40,25,15,0],outcomes=[];
 let n=0,guessed='',prize=0;
 function choose(){
  pop('Qual è il filo?',msg('Una sola possibilità · '+coins(bonus[n]*multi)+' in palio')+opts.map(t=>btn(t,()=>{if(guessed)return;guessed=t;closePop();if(t===topic){prize=bonus[n];fx('win')}else fx('error');display()},'soft')).join('')+btn('Annulla',closePop,'ghost'))
 }
 function next(){
  riddle(ctx,deck[n],stripBar(n,5,outcomes.filter(Boolean).length,'Parola').replace(/\d+ punt[io]/,outcomes.filter(Boolean).length+(outcomes.filter(Boolean).length===1?' risolta':' risolte')),ok=>{outcomes.push(ok);n++;display()})
 }
 function display(){
  const visible=n===5||guessed===topic;
  const list=deck.map((w,i)=>'<div class="mg-pearl '+(i<n?outcomes[i]?'mg-found':'mg-missed':i===n?'current':'')+'"><i>'+ico(i<n?outcomes[i]?'check':'close':i===n?'star':'lock',16)+'</i><b>'+esc(i<n?up(w):i===n?'La prossima parola':'Parola '+(i+1))+'</b><span>0'+(i+1)+'</span></div>').join('');
  const message=guessed?msg(guessed===topic?'Hai trovato il tema · +'+coins(prize*multi):'«'+guessed+'» non era il tema.',guessed===topic?'aqua':''):'';
  if(n===5){
   const links=deck.flatMap((w,i)=>deck.slice(i+1).map(z=>[w,z,score(w,z)])).sort((a,b)=>b[2]-a[2]);
   const [a,b,v]=links[0],solved=outcomes.filter(Boolean).length;
   const amount=(prize+(solved===5?20:0))*multi;
   return done(solved,'Il filo era «'+topic+'».',{amount,unit:solved===1?'parola trovata':'parole trovate',extra:'<div class="mg-cardbox">'+list+'</div>'+message+(v>0?msg(up(a)+' e '+b+' · '+fmt(v)+' di affinità','aqua'):'')})
  }
  paint(scene('filo')+center(visible?topic:'Un filo nascosto',n<2?'Risolvi due parole per tentare di indovinare il tema.':'Cinque parole, un unico tema.')+
   '<div class="mg-cardbox">'+list+'</div>'+message+
   (n>=2&&!guessed?btn('Indovina il tema · +'+coins(bonus[n]*multi),choose,'soft','star'):'')+
   btn('Gioca la parola '+(n+1),next,'primary','play'),'mg-choose')
 }
 physical(ctx);display()
});
run('personale',['catalogo'],ctx=>{
 const {paint}=ctx;
 const d=db(),date=localDay();
 if(S.sfera?.personal===date){paint(scene('personale')+center('Sfida già risolta','Il prossimo enigma personale arriva domani.')+btn('Allenamento','allenamento-temi')+btn('Daily','daily','soft'));return}
 const found=new Set([...d.found,...(CE.courtWords?.()||[]).map(norm),...(CE.sfera?.solved?.()||[])]),topics=Object.keys(themes);
 const ratio=t=>themes[t].filter(w=>found.has(w)).length/themes[t].length;
 const weakest=shuffle(topics).sort((a,b)=>ratio(a)-ratio(b))[0];
 if(d.personal?.date!==date){d.personal={date,word:pick(themes[weakest].filter(w=>!found.has(w)))||pick(themes[weakest])};save()}
 const word=d.personal.word,theme=catalog[word][0];
 paint(scene('personale',dial())+ceremony('sun','Una sfida per te','Il tema di oggi è «'+theme+'». Risolvi la parola per riscattare la tua ricompensa.',[['1','enigma'],['5','indizi'],['+40','monete']])+btn('Inizia',()=>go('allenamento',{word,theme,personal:true}),'primary','play'),'mg-opening')
});
run('contrario',['voc','catalogo','rete'],ctx=>{
 const {paint,q,el}=ctx;
 let hard=false,word,rounds=[],ended=false,won=false,reward=0;
 const known=Object.keys(catalog).filter(w=>nearby(w,15).length>=4&&!w.includes(' '));
 function fresh(){
  word=pick(known.filter(w=>w!==word&&(hard?['hard','expert','legendary'].includes(catalog[w][3]):['easy','normal'].includes(catalog[w][3]))));
  rounds=[];won=false;ended=false;reward=0;draw()
 }
 function submit(w){
  if(ended)return;
  if(w.includes(' ')){toast('Scrivi una sola parola.');return}
  if(!check(w,rounds.map(x=>x.w)))return;
  const root=t=>t.length>4?t.slice(0,-2):t;
  if(strip(w).startsWith(strip(root(word)))||strip(word).startsWith(strip(root(w)))||catalog[word][2].includes(w)){toast('L’indizio rivela la parola. Prova con un’altra idea.');return}
  const keys=[...rounds.map(x=>x.w),w];
  const options=known.filter(x=>!keys.includes(x)).map(x=>[x,keys.reduce((sum,z)=>sum+score(x,z),0)]);
  const guesses=options.filter(([,v])=>v>0).sort((a,b)=>b[1]-a[1]).slice(0,keys.length>=3?3:1).map(([v])=>v);
  rounds.push({w,guesses});won=guesses.includes(word);ended=won||rounds.length===5;
  if(ended){
   reward=won?(hard?60-8*(rounds.length-1):40-6*(rounds.length-1)):0;
   credits('contrario',reward,reward);fx(won?'win':'error');
   const entry={word,mode:'contrario',tries:rounds.length,hints:rounds.length,win:won,best:won?100:0,points:reward,at:Date.now()};CE.courtResult?.(entry);log(entry)
  }
  draw()
 }
 function draw(){
  const start='<div class="mg-secret"><img alt="" src="'+art('personaggi/aehtra_parla.png')+'"><span class="kicker">La tua parola</span><h2>'+esc(up(word))+'</h2><div class="mg-switch">'+['Facile','Difficile'].map((l,i)=>'<button data-hard="'+i+'" aria-pressed="'+(!!i===hard)+'" '+(rounds.length&&!ended?'disabled':'')+'>'+l+'</button>').join('')+'</div></div>';
  const list=rounds.map(({w,guesses},i)=>'<div class="mg-cardbox"><b class="gold">'+(i+1)+' · '+esc(up(w))+'</b><p class="small">'+(guesses.length?'Surrexi pensa a '+esc(guesses.join(', '))+'.':'Surrexi non ha ancora un’idea.')+'</p></div>').join('');
  paint(start+msg('Un solo indizio alla volta · fino a '+coins(hard?60:40))+(!rounds.length?center('Tocca a Surrexi','Dalle fino a cinque indizi di una parola.'):('<div class="mg-guesses">'+list+'</div>'))+
   '<div class="mg-board">'+(ended?center(won?'Surrexi ha indovinato!':'La parola resta un mistero',won?'+'+coins(reward):'Prova con nuovi indizi.')+btn('Un’altra parola',fresh,'primary','refresh'):keyboard('Indizio '+(rounds.length+1)+' di 5…'))+'</div>','mg-board-stage');
  if(q('.mg-guesses'))q('.mg-guesses').scrollTop=q('.mg-guesses').scrollHeight;
  if(ended){
   const possibilities=nearby(word,15).filter(t=>t!==word&&!rounds.some(r=>r.w===t)&&!catalog[word][2].includes(t)&&!t.includes(' ')).sort((a,b)=>score(word,b)-score(word,a)).slice(0,3);
   if(possibilities.length)q('.mg-guesses').insertAdjacentHTML('afterend','<div class="mg-cardbox mg-ideas"><div class="kicker">Altri legami</div><div class="mg-chips">'+possibilities.map(x=>'<span class="pill">'+esc(up(x))+'</span>').join('')+'</div></div>');
  }
  el.querySelectorAll('[data-hard]').forEach(b=>b.onclick=()=>{hard=!!+b.dataset.hard;fresh()});wire(ctx,submit)
 }
 physical(ctx);fresh()
});
const languages={it:'Italiano',en:'English',es:'Español',pt:'Português',fr:'Français',de:'Deutsch'};
const labels={in_attesa_admin:'In attesa di revisione',da_rivedere:'Da rivedere',approvato:'Approvata',approvata:'Approvata',rifiutato:'Non approvata',rifiutata:'Non approvata',in_revisione_aethra:'Surrexi sta verificando gli indizi',in_attesa_admin_dopo_aethra:'Verificata da Surrexi',cancellata:'Ritirata'};
const accountCard=()=>'<div class="stack panel"><h3>Il tuo profilo di prova</h3><p class="small">Accedi al profilo locale per raccogliere e rivedere i tuoi enigmi.</p>'+btn('Accedi','accesso','soft','user')+'</div>';
route('crea-enigma','Crea un enigma','Community',p=>{
 defaults();
 const initial=p.draft||db().draft||{word:'',lang:'it',hints:[]};
 const q=s=>document.querySelector(s);
 const form='<form class="stack mg-compose" id="mg-compose"><div class="grid"><label><span>Lingua</span><select id="mg-language" class="field">'+Object.entries(languages).map(([v,s])=>'<option value="'+v+'" '+(v===initial.lang?'selected':'')+'>'+s+'</option>').join('')+'</select></label><label><span>Parola segreta</span><input id="mg-word" class="field" placeholder="La tua parola" maxlength="40" autocapitalize="off" autocomplete="off" value="'+esc(initial.word)+'"></label></div>'+
  [0,1,2,3,4].map(i=>'<label class="mg-clue-field"><span>Indizio '+(i+1)+(i===0?' · il più difficile':i===4?' · il più facile':'')+'</span><textarea rows="2" class="field" maxlength="200" data-hint="'+i+'" placeholder="'+(i===0?'Comincia con un dettaglio inatteso…':i===4?'Finisci quasi con una definizione…':'Scrivi un indizio…')+'">'+esc(initial.hints[i]||'')+'</textarea></label>').join('')+
  '<p id="mg-error" role="alert" hidden></p><p class="small muted">La bozza resta in questo browser. L’invio simula una proposta all’amministratore locale. Una proposta approvata vale 50 monete di prova.</p>'+
  btn('Anteprima',preview,'soft','eye')+btn('Invia per revisione',send,'primary','send')+btn('Cancella la bozza',clearDraft,'ghost')+'</form>';
 view('Crea un enigma','<div class="stack">'+head('Atelier delle parole','Cinque indizi','Scegli una parola e rendila sempre più facile da riconoscere senza mai scriverla.','arte/carta_diario.webp')+
   row('Le mie proposte',db().proposte.length?'Controlla lo stato di revisione':'Le proposte che hai salvato','mie-proposte','mail')+(S.session===false?accountCard():form)+'</div>',{bg:'arte/osservatorio.webp'});
 if(S.session===false)return;
 const hints=[...document.querySelectorAll('[data-hint]')];
 function read(){
  const d={word:norm(q('#mg-word').value),lang:q('#mg-language').value,hints:hints.map(e=>e.value.trim())};
  db().draft=d;p.draft=d;save();return d
 }
 q('#mg-compose').onsubmit=e=>{e.preventDefault();preview()};
 q('#mg-compose').oninput=e=>{q('#mg-error').hidden=true;e.target.removeAttribute('aria-invalid');read()};
 let busy=false;
 function fail(t,field){
  const node=q('#mg-error');node.hidden=false;node.textContent=t;
  if(field){field.focus();field.setAttribute('aria-invalid','true')}
  toast(t);return null
 }
 async function validate(){
  if(busy)return null;busy=true;
  const form=q('#mg-compose');
  try{
   const d=read(),w=q('#mg-word');
   if(!d.word||!/[\p{L}]/u.test(d.word))return fail('Scrivi la parola segreta.',w);
   if(d.lang==='it'){
    await vocab();if(!form.isConnected)return null;
    if(!MiniLex.has(d.word)&&!rows.has(d.word))return fail('Parola non disponibile nel vocabolario della prova.',w);
   }
   for(const [i,t] of d.hints.entries()){
    if(!t)return fail('Manca l’indizio '+(i+1)+'.',hints[i]);
    if(d.hints.slice(0,i).map(strip).includes(strip(t)))return fail('Questo indizio è già presente.',hints[i]);
    const exact=s=>' '+strip(s).replace(/[^\p{L}]+/gu,' ').trim()+' ';
    if(exact(t).includes(exact(d.word)))return fail('L’indizio contiene la soluzione.',hints[i]);
   }
   if(db().proposte.some(a=>a.word===d.word&&a.lang===d.lang&&['in_attesa_admin','approvato','approvata'].includes(a.stato)))return fail('Hai già proposto questa parola.',w);
   return d
  }catch{if(form.isConnected)return fail('Il dizionario non è disponibile. La bozza è salvata.');return null}
  finally{busy=false}
 }
 async function preview(){
  const d=await validate();if(!d)return;
  pop('Anteprima locale','<div class="kicker">'+esc(languages[d.lang])+'</div><h2>'+esc(up(d.word))+'</h2>'+d.hints.map((t,i)=>'<div class="panel small">'+(i+1)+' · '+esc(t)+'</div>').join('')+btn('Invia per revisione',send,'primary','send')+btn('Torna alla bozza',closePop,'soft'))
 }
 async function send(){
  const d=await validate();if(!d)return;
  const at=Date.now();
  db().proposte.unshift({...d,id:'mg-user-'+at,at,stato:'in_attesa_admin'});
  delete db().draft;delete p.draft;save();go('mie-proposte',{},true);toast('Proposta salvata nella revisione locale.')
 }
 function clearDraft(){
  pop('Eliminare la bozza?',msg('Le proposte già consegnate restano disponibili.')+btn('Elimina',()=>{delete db().draft;delete p.draft;save();refresh()},'danger')+btn('Annulla',closePop,'soft'))
 }
});
route('mie-proposte','Le mie proposte','Community',()=>{
 const list=defaults().proposte;
 for(const d of list)if(['approvato','approvata'].includes(d.stato))award('mg-proposta-'+d.id,50);
 function card(d){
  const approved=['approvato','approvata'].includes(d.stato);
  const retry=['rifiutato','rifiutata','da_rivedere','cancellata'].includes(d.stato);
  const date=new Date(d.at).toLocaleDateString('it-IT',{month:'short',day:'numeric'});
  const info='<div class="spread small"><span>'+esc(languages[d.lang])+'</span><span class="muted">'+esc(date)+'</span></div><h2>'+esc(up(d.word))+'</h2><p class="'+(approved?'gold':'aqua')+'">'+esc(labels[d.stato]||'In revisione')+(approved?' · +50 monete':'')+'</p>'+
   '<details><summary>Leggi gli indizi</summary>'+d.hints.map((v,i)=>'<p class="small">'+(i+1)+' · '+esc(v)+'</p>').join('')+'</details>';
  function withdraw(){pop('Ritirare «'+d.word+'»?',msg('La proposta resterà nello storico con la dicitura “Ritirata”.')+btn('Ritira',()=>{d.stato='cancellata';save();refresh();toast('Proposta ritirata.')},'danger')+btn('Annulla',closePop,'soft'))}
  return '<div class="panel stack mg-proposal">'+info+(d.stato==='in_attesa_admin'?btn('Ritira proposta',withdraw,'soft'):retry?btn('Rielabora',()=>go('crea-enigma',{draft:d}),'soft','edit'):'')+'</div>'
 }
 view('Le mie proposte','<div class="stack">'+head('Atelier delle parole',list.length===1?'Una proposta':list.length+' proposte','La revisione si svolge in questa anteprima privata.','arte/carta_bacheca.webp')+
  (S.session===false?accountCard():(list.length?list.map(card).join(''):'<div class="panel">'+center('Una pagina bianca','Proponi il primo enigma.')+'</div>')+btn('Crea un enigma','crea-enigma','primary','plus'))+'</div>',{bg:'arte/atlante.webp'})
});
route('lessico','Album per tema','Profilo',()=>{
 defaults();
 const live={active:true};
 onExit(()=>live.active=false);
 view('Album per tema','<div class="mg-loading" role="status">'+ico('star')+' Apro il catalogo…</div>');
 loaded(['catalogo']).then(()=>{
  if(!live.active)return;
  const list=Object.keys(catalog),found=new Set([...db().found,...(CE.courtWords?.()||[]).map(norm),...(CE.sfera?.solved?.()||[]),...(S.history||[]).filter(x=>x.win).map(x=>norm(x.word))]);
  const rare=w=>['expert','legendary'].includes(catalog[w][3]);
  const sets=Object.entries(themes).map(([name,names])=>{
   const words=names.filter(w=>found.has(w)).sort((a,b)=>a.localeCompare(b,'it'));
   const total=names.length;
   const f=words.length/total;
   return {name,total,words,f,grade:f===1?3:f>=.6?2:f>=.25?1:0}
  }).sort((a,b)=>b.f-a.f||a.name.localeCompare(b.name,'it'));
  const all=list.filter(w=>found.has(w));
  const grades=['','Bronzo','Argento','Oro'];
  function group({name,total,words,f,grade}){
   return '<details class="mg-topic panel"><summary><div class="spread"><b>'+esc(name)+'</b><span>'+words.length+'/'+total+'</span></div><div class="meter"><i style="width:'+Math.round(f*100)+'%"></i></div></summary>'+
    (grade?'<div class="gold small">'+ico('trophy',15)+' '+grades[grade]+'</div>':'')+
    (words.length?'<div class="mg-chips">'+words.map(w=>'<span class="pill'+(rare(w)?' mg-rare':'')+'">'+(rare(w)?ico('gem',15):'')+esc(up(w))+'</span>').join('')+'</div>':msg('Ancora nessuna parola scoperta.'))+btn('Allenati in questo tema',()=>go('allenamento-temi',{theme:name}),'soft','play')+'</details>';
  }
  view('Album per tema','<div class="stack">'+head('Le tue scoperte',all.length+' parole su '+list.length,'Parole rare raccolte · '+all.filter(rare).length+' di '+list.filter(rare).length,'arte/atlante.webp')+
   '<div class="panel stack"><div class="spread">'+[1,2,3].map(i=>'<div class="center"><b class="gold">'+ico('trophy',16)+' '+sets.filter(x=>x.grade===i).length+'</b><p class="small">'+grades[i]+'</p></div>').join('')+'</div><p class="small muted">Bronzo al 25% del tema, argento al 60%, oro al 100%. Le parole rare brillano in viola.</p></div>'+
   '<input class="field" id="mg-find" aria-label="Cerca tema o parola trovata" placeholder="Cerca tema o parola trovata"><p id="mg-none" class="muted" hidden>Nessun risultato in questo album.</p>'+
   sets.map(group).join('')+'</div>',{bg:'arte/osservatorio.webp'});
  bind('#mg-find','input',e=>{
   const k=strip(e.target.value);let n=0;
   document.querySelectorAll('.mg-topic').forEach((el,i)=>{
    const included=sets[i].words.some(w=>strip(w).includes(k));
    el.hidden=!(included||strip(sets[i].name).includes(k));
    el.open=!!k&&included;
    if(!el.hidden)n++
   });
   document.querySelector('#mg-none').hidden=n!==0
  })
 }).catch(()=>{if(live.active)view('Album per tema',msg('Il catalogo non è disponibile.')+btn('Riprova',refresh))})
});
})();
