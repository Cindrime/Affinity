(()=>{
'use strict';
const {S,save,go,back,refresh,route,view,btn,row,tile,head,art,ico,esc,pop,closePop,toast,fx,award,bind,onExit}=CE;
const G='Party Mode', $=sel=>document.querySelector(sel);
const bg='sfondi/sfondo_party.jpg',scene=k=>'arte/'+k+'.webp',stack=html=>'<div class="stack">'+html+'</div>';
const absolute=p=>new URL(art(p),document.baseURI).href;
const photo=(name,alt='')=>`<img alt="${esc(alt)}" src="${art(name)}">`;
const heroes=['lupo_argento','volpe','gatta_astronauta','drago','astronoma','bardo','fenice','maga_stelle','alchimista','robot','gufo','bibliotecaria','detective','cartografo','cavaliere_lunare','giardiniera_lunare','monaco','oracolo','pilota','pirata_cielo','sirena','viaggiatrice'];
const avatar=n=>'avatar/avatar_'+heroes[n%heroes.length]+'.webp';
const musicButton=()=>`<button class="ce-btn round f-music" aria-pressed="${S.music}" aria-label="Musica">${ico('music')}</button>`;
const musica=()=>bind('.f-music','click',e=>{S.music=!S.music;save();CE.audio();e.currentTarget.setAttribute('aria-pressed',String(S.music));toast(S.music?'Musica attiva':'Musica disattivata')});
function draw(title,html,options={}){
 view(title,html,{bg,cls:'f-party',right:musicButton(),...options});musica()
}
let text,quiz,game;
const resources=()=>Promise.all([import('./festa/testi.js'),import('./festa/quiz.js'),import('./festa/demo.js')]);
function register(id,label,fn,group=G){
 route(id,label,group,p=>{
  if(text){fn(p);return}
  draw(label,'<div class="f-transit"><span></span>Apro il sipario…</div>');
  let live=true;onExit(()=>{live=false});
  resources().then(([x,y,z])=>{text=x;quiz=y.script;game=z;if(live)fn(p)}).catch(e=>{console.error(e);if(live)draw(label,stack(head('Sala','Riapri il sipario','Verifica la connessione.')+btn('Riprova',()=>location.reload())))})
 })
}
const title=(t,n='')=>`<div class="spread f-title"><h2>${esc(t)}</h2><span class="kicker">${esc(n)}</span></div>`;
const big=(a,b,c,fn,img='arena')=>`<section class="f-hero" style="--f-bg:url(${absolute(scene(img))})"><div class="kicker">${esc(a)}</div><h1>${esc(b)}</h1><p>${esc(c)}</p>${fn}</section>`;
route('party-hub','Party Mode',G,()=>{
 const x=big('Sul palco  ·  4 giocatori','Gran finale','Tre rivali virtuali. Una risposta per conquistare il primo posto.',btn('Gioca il finale','party-live','mini','play'));
 draw('Party Mode',stack(x+
  `<div class="f-duo">${tile('Party TV','22 serate · 2–10 posti','party-tv',absolute(scene('anfiteatro')).replace(location.origin,''))}${tile('Al tavolo','Un telefono · 2–6 posti','party',absolute(scene('lanterne')).replace(location.origin,''))}</div>`+
  row('Controller','Codice TV o finale in un’altra scheda','controller','cards')+
  title('Con gli amici')+
  tile('Ognuno dal suo telefono','2 contro 2 e Battaglia · simulazione','stanze',scene('carte'))+
  row('Sfida tra amici','Duelli amichevoli','sfide-amici','users')+
  row('Torneo privato','Crea o entra con un codice','invito-torneo','trophy')+
  '<div class="grid">'+btn('Amici e inviti','amici','soft','users')+btn('Il tuo club','club','soft','shield')+'</div>'));
});
function palco(live,code){
 const label=live?'Party Live':code?'Controller':'Party TV';
 const src=live?'live/index.html'+(S.reduce?'?quiet=1':''):'tv/index.html'+(code?'?c='+encodeURIComponent(code):'');
 const full=document.fullscreenEnabled?`<button class="ce-btn round" aria-label="Schermo intero" id="f-full"><svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M3 9V3h6m6 0h6v6m0 6v6h-6m-6 0H3v-6"/></svg></button>`:'';
 const exit=()=>{if(live||code){back();return}pop('Chiudere la sala?',`<p>La serata termina anche per i controller collegati. I punteggi di questa sala non verranno conservati.</p>${btn('Resta al tavolo',closePop)}${btn('Chiudi la serata',()=>{closePop();back()},'danger')}`)};
 draw(label,`<div id="f-theatre"><div class="f-tools">${btn('Chiudi',exit,'round','close')}<h3>${label}</h3>${btn('Come si gioca',()=>pop(label,live?'<p>Sei il lupo sul podio d’oro. Scegli una risposta per tentare il sorpasso. Usa A, B o C, i numeri o le frecce e premi Invio. Ogni rivincita cambia l’enigma.</p><p>Per provare il controller, apri la stessa anteprima in un’altra scheda di questo browser e scegli Party Mode, poi Controller. Gli altri giocatori sono simulati.</p>':'<p>Aggiungi i nomi dal tabellone e apri il controller a turno. Usa il tasto Cambia per passare il dispositivo. Le risposte private compaiono solo sul controller scelto.</p><p>Puoi anche aprire il controller in un’altra scheda dello stesso browser sullo stesso dispositivo e digitare il codice della sala. La stanza dura finché resta aperto il tabellone. Giochi e affinità sono dimostrativi.</p>'),'round','help')}${musicButton()}${full}</div><iframe title="${label}" allow="fullscreen" src="mod/festa/${src}"></iframe></div>`,{bare:true,fixed:true,flush:true,cls:code?'f-party':'f-party f-palco'});
 const wrap=$('#f-theatre'),frame=wrap.querySelector('iframe');
 let timer;
 const leave=()=>{if(document.fullscreenElement)document.exitFullscreen().catch(()=>{})};
 function reveal(){
  if(!document.fullscreenElement)return;
  wrap.classList.add('reveal');clearTimeout(timer);timer=setTimeout(()=>wrap.classList.remove('reveal'),2200)
 }
 function request(){
  if(document.fullscreenElement){leave();return}
  wrap.requestFullscreen().then(()=>{frame.focus();reveal()}).catch(()=>toast('Schermo intero non disponibile.'))
 }
 bind('#f-full','click',request);bind('.f-tools','pointermove',reveal);
 frame.onload=()=>{
   if(!frame.isConnected)return;
   const w=frame.contentWindow;
   const unlock=()=>CE.unlockAudio?.();w.addEventListener('pointerdown',unlock,{once:true});w.addEventListener('keydown',unlock,{once:true});
   w.addEventListener('keydown',e=>{if(e.defaultPrevented||w.document.querySelector('dialog[open]'))return;if(e.key==='Escape'){e.preventDefault();if(document.fullscreenElement)leave();else exit()}if(e.key==='f'&&e.target.tagName!=='INPUT'&&full)request()});
   w.addEventListener('pointermove',e=>{if(e.clientY<45)reveal()});
   w.addEventListener('pointerdown',e=>{if(e.pointerType==='touch'||e.clientY<45)reveal()});
   frame.focus()
 };
 const listener=e=>{if(e.origin!==location.origin||e.source!==frame.contentWindow)return;
  if(e.data?.festa==='chiudi')back();if(e.data?.festa==='win')fx('win');if(e.data?.festa==='end')fx('close')
 };
 window.addEventListener('message',listener);
 onExit(()=>{clearTimeout(timer);leave();window.removeEventListener('message',listener)})
}
route('party-live','Party Live',G,()=>palco(true));
route('party-tv','Party TV · Grande Teatro',G,()=>palco(false));
route('party-telefono','Telefono della sala',G,p=>p.code?palco(false,p.code):draw('Telefono della sala',stack(big('Party TV','Collega un controller','Apri il tabellone in un’altra scheda di questo browser.',btn('Inserisci codice',ingresso))+row('Prova il finale','Gioca da qui','controller','play'))));
function ingresso(){
 pop('Entra in sala',`<p>Digita il codice a cinque cifre del tabellone aperto in un’altra scheda di questo browser.</p><input class="field" placeholder="Codice TV" inputmode="numeric" id="f-code" aria-label="Codice TV" maxlength="5">${btn('Entra',()=>{const v=$('#f-code').value.trim();if(!/^\d{5}$/.test(v)){ $('#f-code').setCustomValidity('Servono cinque cifre.');$('#f-code').reportValidity();return}closePop();go('party-telefono',{code:v})})}`);
 bind('#f-code','input',e=>e.target.setCustomValidity(''));bind('#f-code','keydown',e=>{if(e.key==='Enter')$('#dialogue .primary').click()})
}
register('controller','Controller',()=>{
 const ch=typeof BroadcastChannel==='function'?new BroadcastChannel('celestial.party.live'):null;
 let q=0,mode='guess',won=false,index=-1,remote='';
 function render(){
  const [a,b,opts,answer]=quiz[q];
  const choices=opts.map((t,i)=>`<button class="f-choice ${mode==='end'&&i===answer?'f-correct':''}" data-choice="${i}" aria-pressed="${index===i}" ${mode!=='guess'?'disabled':''}><b>${'ABC'[i]}</b><span>${t}</span>${index===i?ico('check'):''}</button>`).join('');
  const send=()=>{
   if(remote){ch.postMessage({id:remote,question:q,pick:index,again:mode==='end'});return}
   if(mode==='end'){q=(q+1)%quiz.length;index=-1;mode='guess';render();return}
   if(index===-1)return;
   won=index===answer;mode='end';fx(won?'win':'error');render()
  };
  draw('Controller',stack(`<div class="f-handset"><div class="spread"><div class="line"><div class="f-av">${photo(avatar(0))}</div><div><h3>${esc(S.name)}</h3><span class="small gold">${won&&mode==='end'?500:200} punti</span></div></div>${btn('Codice TV',ingresso,'mini','cards')}</div><div class="f-banner"><div class="kicker">${remote?'In diretta · Party Live':'Finale di prova'} · +300</div><h1>${a}<br>${b}</h1></div><div class="stack">${choices}</div><p class="center small ${mode==='end'?'gold':'muted'}" aria-live="polite">${mode==='end'?(won?'Sorpasso perfetto!':'La risposta era '+opts[answer]+'.'):mode==='show'?'Guarda il palco…':index>=0?'Puoi cambiare scelta prima di inviare.':'Scegli una risposta.'}</p>${btn(mode==='end'?'Rivincita':mode==='show'?'Risposta inviata':'Conferma scelta',mode==='show'||(mode==='guess'&&index<0)?null:send,'primary',mode==='end'?'refresh':'send')}</div>`+
   (remote?'':`<p class="small muted center">Per guidare il palco, apri Party Live in un’altra scheda dello stesso browser.</p>`)),{bg:scene('arena')});
  bind('[data-choice]','click',e=>{index=Number(e.currentTarget.dataset.choice);render();$('[data-choice="'+index+'"]').focus({preventScroll:true})})
 }
 render();
 if(ch){
  ch.onmessage=({data:d})=>{
   if(d.bye&&d.id===remote){remote='';render();return}
   if(!d.mode||!quiz[d.question]||remote&&remote!==d.id)return;
   if(d.question!==q||!remote||d.mode==='guess'&&mode!=='guess')index=-1;
   remote=d.id;q=d.question;mode=d.mode;won=d.won;render()
  };ch.postMessage({ask:true});onExit(()=>ch.close())
 }
});


const rounds={
 classic:['Classica','Gioca a turno. Ogni giro aggiunge un indizio. La soluzione vale 100 punti extra.','star','osservatorio'],
 telepatia:['Telepatia','Scrivete la prima parola che vi viene in mente. Ogni risposta identica dà altri 50 punti.','users','ruota_astrale'],
 bomba:['Bomba','Supera la soglia per passare la bomba e guadagnare 20 punti. Se esplode perdi 50 punti. Tre micce, tempo nascosto.','fire','arena'],
 impostore:['Impostore','Tutti conoscono la parola segreta tranne una persona. Fate un’associazione a testa, poi votate.','eye','carte'],
 caos:['Caos totale','Un evento a sorpresa cambia le regole di ogni turno. Attenzione al giro invertito!','bolt','anfiteatro'],
 finale:['Gran finale','Punti doppi. Il primo a raggiungere il 75% prende 200 punti extra. La soluzione ne vale altri 300.','trophy','castello']
};
const types=Object.keys(rounds);
const preset=(k,n)=>[['classic','telepatia','finale'],types.filter(x=>x!=='impostore'||n>2),['bomba','caos','finale']][k];
const table=()=>S.festa?.setup||{names:[S.name,S.name==='Lina'?'Bea':'Lina'],avatars:[Math.max(0,heroes.findIndex((v,i)=>avatar(i)===S.avatar)),S.avatar===avatar(1)?2:1],types:preset(1,2),time:20,diff:1,teams:false};
const remember=c=>{S.festa??={};S.festa.setup=c;save()};
const teams=['Sole','Luna'];
function drawConfig(p){
 const c=table(),n=c.names.length;
 function redraw(){remember(c);refresh()}
 const team=n===4||n===6;
 const players=c.names.map((name,i)=>`<div class="f-name"><button class="f-av" aria-label="Ritratto ${i+1}" data-player="${i}">${photo(avatar(c.avatars[i]))}</button><input autocomplete="off" class="field" data-name="${i}" maxlength="14" value="${esc(name)}" aria-label="Nome giocatore ${i+1}" placeholder="Giocatore ${i+1}">${c.teams?`<span class="${i%2?'aqua':'gold'}">${ico(i%2?'moon':'sun',18)}</span>`:''}${btn('Rimuovi '+name,n>2?()=>{c.names.splice(i,1);c.avatars.splice(i,1);c.teams=false;if(n===3)c.types=c.types.filter(k=>k!=='impostore');redraw()}:null,'round','minus')}</div>`).join('');
 const rhythms=['Rapido','Cosmico','Caos'].map((t,i)=>{
  const selected=preset(i,n),time=i?20:15;
  return `<button class="f-rhythm" aria-pressed="${c.time===time&&c.types.length===selected.length&&selected.every(k=>c.types.includes(k))}" data-rhythm="${i}" style="--f-bg:url(${absolute(scene(['arena','osservatorio','carte'][i]))})"><b>${t}</b><small>${selected.length} round</small></button>`
 }).join('');
 const list=types.map(k=>`<button class="f-tag" data-type="${k}" aria-pressed="${c.types.includes(k)}" ${k==='impostore'&&n===2?'disabled':''}>${ico(k==='impostore'&&n===2?'lock':rounds[k][2],16)}${rounds[k][0]}</button>`).join('');
 const names=()=>{const out=[];for(const [i,x] of c.names.entries()){const v=x.trim()||'Giocatore '+(i+1);if(out.some(t=>t.toLocaleLowerCase('it')===v.toLocaleLowerCase('it')))return null;out.push(v)}return out};
 const start=()=>{if(!names())return toast('Scegli un nome diverso per ciascun giocatore.');remember(c);startTable({...c,names:names()})};
 const add=()=>{const a=heroes.findIndex((x,i)=>!c.avatars.includes(i)); c.names.push(['Andrei','Lina','Bea','Teo','Ada','Nora'].find(v=>!c.names.includes(v))||'Giocatore '+(n+1));c.avatars.push(a);c.teams=false;redraw()};
 draw('Al tavolo',stack(`<div class="f-cinema"><div class="kicker">Un telefono sul tavolo</div><h1>La vostra serata</h1></div><div class="panel stack"><div class="spread"><h2>Giocatori</h2>${btn('Aggiungi',n>=6?null:add,'mini','plus')}</div>${players}${team?`<button aria-pressed="${c.teams}" class="f-tag" id="f-team">${ico(c.teams?'check':'users',16)} Squadre Sole e Luna</button>`:`<p class="small muted">Le squadre si attivano con 4 o 6 giocatori.</p>`}</div>
   <div class="spread"><h2>Ritmo</h2>${btn('Leggi le regole',()=>pop('I sei round',types.map(t=>`<h3 class="gold">${rounds[t][0]}</h3><p>${rounds[t][1]}</p>`).join('')),'round','help')}</div>
   <div class="f-times">${rhythms}</div><div class="panel stack"><div class="spread"><h3>Round</h3><span class="kicker">${c.types.length} / 6</span></div><div class="f-rounds">${list}</div>
   ${n===2?'<small class="muted">Impostore richiede almeno 3 giocatori.</small>':''}
   <div class="spread"><h3>Tempo</h3><div class="line">${btn('Riduci tempo',c.time===10?null:()=>{c.time-=5;redraw()},'round','minus')}<b class="gold">${c.time} s</b>${btn('Aumenta tempo',c.time===40?null:()=>{c.time+=5;redraw()},'round','plus')}</div></div>
   <h3>Difficoltà</h3><div class="f-times">${['Facile','Normale','Difficile'].map((t,i)=>`<button class="f-tag" aria-pressed="${i===c.diff}" data-diff="${i}">${t}</button>`).join('')}</div>
   <p class="small muted">Affinità dimostrative. Le risposte restano sul dispositivo.</p></div>
   <div class="f-sticky">${btn(c.types.length?'Inizia · '+c.types.length+' round':'Scegli un round',c.types.length?start:null,'primary','play')}</div>`));
 bind('[data-name]','input',e=>{c.names[+e.currentTarget.dataset.name]=e.currentTarget.value;remember(c)});
 bind('[data-player]','click',e=>{const i=+e.currentTarget.dataset.player;
  pop('Scegli il ritratto',`<div class="f-portraits">${heroes.map((t,a)=>`<button class="f-av" aria-label="${t.replaceAll('_',' ')}" aria-pressed="${c.avatars[i]===a}" data-fav="${a}" ${c.avatars.includes(a)&&c.avatars[i]!==a?'disabled':''}>${photo(avatar(a))}</button>`).join('')}</div>`);
  bind('[data-fav]','click',ev=>{c.avatars[i]=+ev.currentTarget.dataset.fav;closePop();redraw()})
 });
 bind('[data-rhythm]','click',e=>{const k=+e.currentTarget.dataset.rhythm;c.types=preset(k,n);c.time=k?20:15;redraw()});
 bind('#f-team','click',()=>{c.teams=!c.teams;redraw()});
 bind('[data-diff]','click',e=>{c.diff=+e.currentTarget.dataset.diff;redraw()});
 bind('[data-type]','click',e=>{const t=e.currentTarget.dataset.type;c.types=types.filter(k=>k===t?!c.types.includes(k):c.types.includes(k));redraw()})
}
register('party','Al tavolo',drawConfig);
const layout=[['qwertyuiop','asdfghjkl','zxcvbnm'],['àèéìòùç','äëïöüáíóú','âêîôûñß']];
function keys(alt=false){
 const key=(k,t,cls,label=k)=>`<button type="button" aria-label="${esc(label)}" data-fkey="${esc(k)}" class="sg-key ${cls||''}">${t}</button>`;
 return layout[+alt].map((s,i)=>'<div class="sg-line">'+(i===2?key('Alt',alt?'abc':'è','sg-spec','Cambia lettere'):'')+[...s].map(k=>key(k,k)).join('')+(i===2?key('Backspace','<svg width="23" height="21" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linejoin="round"><path d="M2 12 9 4h13v16H9ZM12 9l6 6M18 9l-6 6"/></svg>','sg-spec','Cancella'):'')+'</div>').join('')+
 '<div class="sg-line">'+key("'","’",'sg-apost','Apostrofo')+key(' ','spazio','sg-space','Spazio')+key('Enter','Invia','sg-submit')+'</div>'
}
function tastiera(){
 const input=$('#f-input'),board=$('#f-reply .sg-board');
 if(!input||!board)return;
 let alt=false;
 board.addEventListener('pointerdown',e=>{if(e.target.closest('[data-fkey]'))e.preventDefault()});
 board.addEventListener('click',e=>{
  const target=e.target.closest('[data-fkey]');
  if(!target)return;
  const k=target.dataset.fkey;
  if(k==='Alt'){alt=!alt;board.innerHTML=keys(alt);return}
  if(k==='Enter'){input.form.requestSubmit();return}
  const a=input.selectionStart,b=input.selectionEnd;
  if(k==='Backspace')input.setRangeText('',a===b?Math.max(0,a-1):a,b,'end');
  else if(input.value.length-(b-a)<input.maxLength)input.setRangeText(k,a,b,'end');
  input.focus({preventScroll:true})
 });
} 
let serata;
const player=(name,idx)=>({name,idx,points:0,turns:0,sum:0,best:0,guess:'',solved:0,shield:false,tele:0,boom:0});
function newTable(c){
 return {config:c,players:c.names.map((v,i)=>player(v,c.avatars[i])),round:0,used:[],paid:[],phase:'intro'}
}
function startTable(c){serata=newTable(c);go('party-round',{},true)}
function rendi(p){
 if(!serata)serata=newTable({...table(),types:table().types.length?table().types:['classic']});
 const s=serata,c=s.config,pl=s.players,n=pl.length,type=c.types[s.round]||'classic',info=rounds[type],person=pl[s.active||0],idx=s.active||0;
 const roundTitle=`<div class="spread f-compact"><span class="kicker">Round ${s.round+1} / ${c.types.length}</span><div class="line">${ico(info[2],17)}${info[0]}</div></div>`;
 const sort=()=>[...pl].sort((a,b)=>b.points-a.points);
 const avatarOne=a=>photo(avatar(a.idx));
 const card=(a,b)=>`<div class="f-person"><div class="f-av">${avatarOne(a)}</div><div><h3>${esc(a.name)}</h3><p class="small muted">${esc(b)}</p></div><b class="gold">${a.points}</b></div>`;
 const all=()=>pl.map(a=>a.points);
 const teamPoints=i=>pl.reduce((sum,g,j)=>sum+(i===j%2?g.points:0),0);
 const leave=()=>pop('Lasciare la serata?',btn('Continua',closePop)+btn('Torna al tavolo',()=>{serata=null;go('party',{},true)},'danger'));
 const rerender=()=>go('party-round',{},true);
 const phase=v=>{s.phase=v;rerender()};
 const pickWord=()=>{s.word=game.sample(s.used,['easy','normal','hard'][c.diff],s.paid);s.used.push(s.word.id)};
 const changeTurn=()=>{s.event='nessuno';if(type==='caos'){
   s.event=game.pick(Object.keys(text.caos));
   if(s.event==='cambioEnigma'){pickWord();s.history=[];s.giro=0}
   if(s.event==='scudo')pl[s.active].shield=true;
   if(s.event==='invertito')s.dir=-s.dir
  }
  phase('pass')
 };
 const begin=()=>{
  Object.assign(s,{active:0,giro:0,dir:1,bonus:false,history:[],esito:'',sums:all(),fuse:0,passes:0,bombs:0,paid:[],secret:Math.floor(Math.random()*n),stage:'ruolo',votes:[],deadline:null,topic:game.pick(text.temi),word:null});
  if(type!=='telepatia')pickWord();if(type==='bomba')s.active=Math.floor(Math.random()*n);changeTurn()
 };
 const nextTurn=()=>{s.active=(idx+s.dir+n)%n;if(s.active===0)s.giro++;if(s.giro>=(type==='finale'?6:5))return phase('score');changeTurn()};
 const proceed=()=>{if(s.round+1===c.types.length){fx('win');return phase('podium')}s.round++;phase('intro')};
 const notes=()=>s.history.slice().reverse().map(v=>`<div class="f-note"><span>${esc(pl[v.i].name)}</span><b>${esc(v.w)}</b>${v.p!=null?`<span class="aqua">${v.p}%</span>`:''}</div>`).join('');
 const field=prompt=>`<form id="f-reply" class="stack"><input class="field" id="f-input" inputmode="none" maxlength="28" placeholder="${esc(prompt)}" aria-label="${esc(prompt)}" autocomplete="off" spellcheck="false" required><div class="sg-board" aria-label="Tastiera">${keys()}</div></form>`;
 function wordScore(w){
  const pct=game.pct(s.word,w);
  if(w){person.turns++;person.sum+=pct;if(pct>person.best&&pct<100){person.best=pct;person.guess=w}}
  if(pct===100)person.solved++;
  return pct
 }
 function classic(w){
  const pct=wordScore(w),first=sort()[0];let bonus=Math.round(pct/10);
  if(w)s.history.push({i:idx,w,p:pct});
  if(s.event==='doppio')bonus*=2;
  if(s.event==='jackpot'&&pct>=70)bonus+=150;
  if(s.event==='soglia'&&pct<50)bonus=0;
  if(s.event==='ruba'&&pct>=60&&first!==person){first.points-=30;bonus+=30}
  if(s.event==='rimonta'&&pl.every(a=>a.points>=person.points))bonus*=3;
  if(s.event==='sfida'&&first!==person&&w){if(pct>=first.best)bonus+=50;else first.points+=50}
  if(type==='finale'){bonus*=2;if(pct>=75&&!s.bonus){s.bonus=true;bonus+=200}}
  if(pct===100)bonus+=type==='finale'?300:100;
  person.points+=bonus;s.esito=(w?'«'+w+'» · '+pct+'%':'Tempo scaduto')+' · +'+bonus;
  fx(pct===100?'win':pct>60?'star':'tap');phase(pct===100?'score':'result')
 }
 function tele(w){
  s.history.push({i:idx,w});if(idx<n-1){s.active++;return phase('pass')}
  for(const a of s.history){
   let total=0,matches=0;
   for(const b of s.history){if(a===b)continue;const sim=game.vic(a.w,b.w);if(sim===100)matches++;total+=sim}
   const score=Math.round(total/(n-1))+matches*50;
   pl[a.i].points+=score;pl[a.i].tele+=score
  }
  fx('win');phase('score')
 }
 function imp(w=''){
  if(s.stage==='salva'){
   const success=game.pct(s.word,w)===100;if(success)person.points+=100;
   s.esito=success?person.name+' si salva! +100':person.name+' non ha trovato la parola.';fx(success?'win':'error');return phase('score')
  }
  if(s.stage==='associa'){
   if(game.pct(s.word,w)===100)return toast('Scrivi un’associazione, senza svelare la parola.');
   s.history.push({i:idx,w})
  }
  if(s.stage==='voto')s.votes.push(w);
  s.active=(idx+1)%n;
  if(s.active===0){
   if(s.stage==='ruolo')s.stage='associa';
   else if(s.stage==='associa')s.stage='voto';
   else{
    const tally=pl.map((a,i)=>s.votes.filter(v=>v===i).length),max=Math.max(...tally);
    const caught=tally[s.secret]===max&&tally.filter(v=>v===max).length===1;
    pl.forEach((a,i)=>{if(caught&&s.secret!==i)a.points+=50;if(!caught&&s.secret===i)a.points+=100});
    s.esito=pl[s.secret].name+(caught?' è stato scoperto. Ultima possibilità per salvarsi!':' è l’impostore. Nessuno lo ha smascherato! +100');
    if(caught){s.active=s.secret;s.stage='salva';return phase('accusa')}
    return phase('score')
   }
  }
  phase('pass')
 }
 function explode(){
  const p=pl[s.active];p.boom++;if(!p.shield)p.points-=50;s.esito=p.name+(p.shield?' usa lo scudo.':' perde 50 punti.');p.shield=false;s.fuse=0;s.bombs++;fx('error');phase('boom')
 }
 function bomb(w){
  if(s.paid.includes(game.norm(w)))return toast('Questa parola ha già dato punti.');
  const pct=wordScore(w);
  if(pct>=threshold){
   s.paid.push(game.norm(w));person.points+=20;s.passes++;s.active=(idx+1)%n;s.esito=person.name+' · +20 punti';if(pct===100){pickWord();s.esito+=' · Nuovo enigma'}fx('star');phase('pass')
  }else{toast('«'+w+'» · '+pct+'%. Riprova.');$('#f-input').value=''}
 }
 const threshold=[40,50,65,75,85,90][Math.min(5,s.passes||0)];
 const tag=type==='impostore'?({ruolo:'Il tuo ruolo',associa:'Associazione',voto:'Voto segreto',salva:'Ultima possibilità'}[s.stage]):type==='bomba'?'Bomba '+(s.bombs+1)+' di 3':type==='telepatia'?'Risposta segreta':'Giro '+(1+s.giro);
 const banner=(a,b,d)=>big(a,b,d||'','',info[3]);
 const nextBtn=()=>btn('Avanti',()=>phase('score'),'primary','next');
 let html='',send,timeout;
 if(s.phase==='intro'){
  html=big('Round '+(s.round+1)+' di '+c.types.length,info[0],info[1],btn('Inizia il round',begin,'primary','play'),info[3])+stack(pl.map(a=>card(a,'punti serata')).join(''));
 }else if(s.phase==='pass'){
  const ready=()=>{if(type==='bomba'&&!s.fuse)s.fuse=Date.now()+(25+Math.floor(Math.random()*30))*1000;
   s.deadline=Date.now()+c.time*(s.event==='tempoDimezzato'?500:1000);phase('turn')};
  html=`<section class="f-pass"><div class="kicker">${tag}</div><div class="f-medal">${avatarOne(person)}</div><p class="muted">Passa il telefono a</p><h1>${esc(person.name)}</h1>${c.teams?`<span class="gold">Squadra ${teams[idx%2]}</span>`:''}
   ${type==='bomba'?`<p>${esc(s.esito)}</p>${s.fuse?'<div class="f-fuse">La miccia continua</div>':''}`:''}
   ${['telepatia','impostore'].includes(type)?'<p class="small muted">Non mostrare lo schermo agli altri.</p>':''}${btn('Sono pronto',ready,'primary','play')}</section>`
 }else if(s.phase==='turn'){
  html=card(person,tag);
  if(type==='impostore'){
   if(s.stage==='ruolo')html+=banner('Solo per te',idx===s.secret?'Sei l’impostore':s.word.parola,idx===s.secret?'Ascolta e prova a confonderli.':'Tieni a mente la parola.')+btn('Ho capito',()=>imp());
   if(s.stage==='associa'){html+=banner('Solo per te','Un’associazione','Scrivi una parola collegata alla soluzione.')+field('La tua parola');send=imp}
   if(s.stage==='voto')html+=title('Chi finge?')+s.history.map(({i,w})=>i===idx?'':row(pl[i].name,w,()=>imp(i),avatar(pl[i].idx))).join('');
   if(s.stage==='salva'){html+=title('Trova la parola')+notes()+field('Ultima possibilità');send=imp}
  }else if(type==='telepatia'){
   html+=banner('Telepatia',s.topic)+field('La prima parola che ti viene in mente');send=tele
  }else{
   if(type==='caos')html+=`<div class="panel"><h3 class="gold">${esc(text.caos[s.event][0])}</h3><p>${esc(text.caos[s.event][1])}</p></div>`;
   html+=`<div class="f-clues panel stack"><div class="spread"><span class="kicker">Indizi</span>${type==='bomba'?`<b class="f-fuse">Soglia ${threshold}%</b>`:'<span class="gold" id="f-clock"></span>'}</div>${s.word.indizi.slice(0,type==='bomba'?3:1+s.giro).map((w,i)=>`<p><b>0${i+1}</b>${esc(w)}</p>`).join('')}</div>`+notes()+field('La tua risposta','Invia');
   if(type==='bomba')send=bomb;else{send=classic;timeout=()=>classic('')}
  }
 }else if(s.phase==='result'){
  html=banner('Esito del turno',person.name,s.esito)+btn('Passa il telefono',nextTurn)+notes()
 }else if(s.phase==='accusa'){
  html=banner('Verdetto','Impostore trovato',s.esito)+btn('Ultimo tentativo',()=>phase('pass'))
 }else if(s.phase==='boom'){
  html=banner('Bomba '+s.bombs+' di 3','Tempo scaduto',s.esito+' La parola era «'+s.word.parola+'».')+
   (s.bombs<3?btn('Prossima bomba',()=>{pickWord();s.passes=0;s.esito='';phase('pass')}):nextBtn())
 }else if(s.phase==='score'){
  const delta=a=>a.points-s.sums[pl.indexOf(a)];
  html=banner('Fine round',s.word?'La parola era «'+s.word.parola+'»':'Telepatia',type==='telepatia'?s.topic:s.esito)+
    sort().map(a=>card(a,(delta(a)>=0?'+':'')+delta(a)+' punti')).join('')+btn(s.round+1===c.types.length?'Guarda il podio':'Round successivo',proceed,'primary','next')+notes()
 }else{
  const ordered=sort(),high=ordered[0].points;
  const winners=c.teams?[teamPoints(0)===teamPoints(1)?'Pareggio':teamPoints(0)>teamPoints(1)?'Sole':'Luna']:ordered.filter(a=>a.points===high).map(a=>a.name);
  html=big('Fine serata',winners.length>1?'Parità in vetta':winners[0]==='Pareggio'?'Pareggio':'Vince '+winners[0]+'!',c.teams?'Sole '+teamPoints(0)+' · Luna '+teamPoints(1):winners.length>1?winners.join(' · '):high+' punti','','anfiteatro')+
   `<div class="f-podium">${ordered.slice(0,3).map((a,i)=>`<div class="f-pedestal"><div class="f-av">${avatarOne(a)}</div><b>${esc(a.name)}</b><span>${a.points}</span></div>`).join('')}</div>`+
   btn('Rivincita',()=>startTable(c),'primary','refresh')+btn('Cambia la serata',()=>{serata=null;go('party',{},true)},'soft','settings')+
   title('Pagelle')+pagelle(pl).map(({a,t})=>card(a,t)).join('')+btn('Torna al Party','party-hub','ghost','back')
 }
 draw('Serata',stack(`<div class="spread f-topline">${btn('Lascia la serata',leave,'round','close')}${roundTitle}${musicButton()}</div>`+html),{bare:true,bg:scene(s.phase==='podium'?'anfiteatro':info[3])});
 if(send){
  tastiera();
  const content=$('#content');
  if(content){content.classList.add('f-turning');if(content.scrollHeight>content.clientHeight)content.scrollTop=content.scrollHeight}
 }
 if(send)bind('#f-reply','submit',e=>{e.preventDefault();const w=$('#f-input').value.trim();if(!game.norm(w))return toast('Scrivi una parola.');if(type==='bomba'&&Date.now()>=s.fuse)return explode();if(timeout&&Date.now()>=s.deadline)return timeout();send(w)});
 if(timeout||type==='bomba'&&s.fuse&&['turn','pass'].includes(s.phase)){
  const tick=()=>{if(s.phase==='turn'&&timeout){
   const t=Math.max(0,Math.ceil((s.deadline-Date.now())/1000));$('#f-clock').textContent=t+' s';if(!t)timeout()
  }else if(Date.now()>=s.fuse)explode()};
  const timer=setInterval(tick,250);onExit(()=>clearInterval(timer));tick()
 }
}
function pagelle(people){
 const available=[...people],list=[];
 for(const [name,key,description] of [
  ['Il Poeta',p=>p.best,p=>'«'+p.guess+'» al '+p.best+'%'],
  ['Il Detective',p=>p.solved,p=>p.solved+' soluzioni'],
  ['Il Costante',p=>p.turns?p.sum/p.turns:0,p=>'media '+Math.round(p.sum/p.turns)+'%'],
  ['La Mente Telepatica',p=>p.tele,p=>p.tele+' punti'],
  ['Il Chiacchierone',p=>p.turns,p=>p.turns+' tentativi'],
  ['La Calamita per bombe',p=>p.boom,p=>p.boom+' esplosioni']
 ]){
  const a=available.sort((x,y)=>key(y)-key(x))[0];if(a&&key(a)>0){available.shift();list.push({a,t:name+' · '+description(a)})}
 }
 return list.concat(available.map(a=>({a,t:'Lo Spirito Libero'})))
}
register('party-round','Serata · Turni e podio',rendi);


const cases=()=>text.fascicoli;
const stats=()=>S.festa?.cases||{};
const state=k=>stats()[k]||0;
const caseArt=['osservatorio','arena','lanterne','carte','cittadella'];
const names=['Da indagare','Prova aperta','Risolto'];
register('verbali-testimone','Fascicoli del testimone',()=>{
 const done=cases().filter(a=>state(a.id)===2).length;
 draw('Fascicoli',stack(big('Archivio · '+done+' / '+cases().length,'Il testimone bugiardo','Una parola da trovare. Cinque deposizioni, una sola menzogna.',btn('Apri il fascicolo','testimone-bugiardo','mini','search'),'carta_detective')+
  cases().map((a,i)=>row(a.titolo,'0'+(i+1)+' · '+names[state(a.id)],()=>go('testimone-bugiardo',{id:a.id}),scene(caseArt[i]))).join('')),{bg:scene('castello')})
},'Storie');
register('testimone-bugiardo','Il testimone bugiardo',p=>{
 const current=cases().find(a=>a.id===p.id)||cases().find(a=>state(a.id)!==2)||cases()[0],index=cases().indexOf(current);
 p.id=current.id;
 const d=p.d??={stage:p.replay?0:state(current.id),wrong:0,clear:[],err:'',picked:''};
 const status=d.stage;
 const saveStage=level=>{d.stage=level;d.err='';S.festa??={};S.festa.cases??={};S.festa.cases[current.id]=Math.max(level,state(current.id));save();go('testimone-bugiardo',p,true)};
 const docs=`<div class="f-paper"><div class="kicker">Documento d’archivio</div><h2>${esc(current.documento)}</h2><p>${esc(current.prova)}</p></div>`;
 const message=d.err?`<p class="f-error" role="status">${esc(d.err)}</p>`:'';
 const pic=`<div class="f-case" style="--f-bg:url(${absolute(scene(caseArt[index]))})"><div class="kicker">Fascicolo 0${index+1} · ${status===2?'Risolto':status===1?'Il verdetto':'Le deposizioni'}</div><h1>${esc(current.titolo)}</h1><p>${esc(current.scena)}</p></div>`;
 const testimonies=current.voci.map(([a,b],i)=>{
  const cleared=d.clear.includes(a),picked=status===2?current.mente===a:a===d.picked;
  const tag=status===1&&!cleared?'button':'div';
  return `<${tag} class="f-witness ${picked?'selected':''} ${cleared?'cleared':''}" ${tag==='button'?'data-accuse="'+i+'" aria-pressed="'+picked+'"':''}><span>${esc(a.slice(0,1))}</span><div><b>${esc(a)}${cleared?' · Scagionato':picked&&status===2?' · Mente':''}</b><p>${esc(b)}</p></div>${status===1&&!cleared?ico(picked?'check':'next',15):''}</${tag}>`
 }).join('');
 const accuse=()=>{if(!d.picked)return;if(d.picked===current.mente){fx('win');return saveStage(2)}d.clear.push(d.picked);d.err=d.picked+' dice la verità. Rileggi la prova.';d.picked='';fx('error');go('testimone-bugiardo',p,true)};
 const next=cases().find(a=>state(a.id)!==2&&a.id!==current.id);
 const end=`<div class="panel stack"><div class="kicker">La soluzione · ${esc(current.parola)}</div><h2>${esc(current.mente)} ha mentito</h2><p>${esc(current.spiegazione)}</p>${next?btn('Prossimo caso',()=>go('testimone-bugiardo',{id:next.id},true),'primary','next'):btn('Tutti i fascicoli','verbali-testimone','primary','book')}${btn('Rigioca il caso',()=>go('testimone-bugiardo',{id:current.id,replay:true},true),'soft','refresh')}</div>`;
 const input=`<div class="panel stack"><div class="spread"><h3>Qual è la parola?</h3><span class="small gold">${current.parola.length} lettere</span></div>${message}<form id="f-solve" class="line"><input class="field" placeholder="La tua ipotesi" aria-label="La tua ipotesi" autocomplete="off" maxlength="24" required><button class="ce-btn round" aria-label="Verifica" type="submit">${ico('send')}</button></form></div>`;
 draw('Il testimone bugiardo',stack(pic+(status===2?end:'')+(status?docs:'')+(status===1?title('Chi ha mentito?')+message:'')+`<div class="f-witnesses">${testimonies}</div>`+(!status?input:status===1?`<div class="f-sticky">${btn(d.picked?'Accusa '+d.picked:'Scegli una deposizione',d.picked?accuse:null,'primary','search')}</div>`:'')+btn('Archivio dei casi','verbali-testimone','ghost','book')),{bg:scene('carta_detective'),right:btn('Fascicoli','verbali-testimone','round','book')});
 bind('#f-solve','submit',e=>{e.preventDefault();const w=game.norm(e.currentTarget.querySelector('input').value);if(!w)return;if(w===game.norm(current.parola)){fx('star');return saveStage(1)}
 d.wrong++;d.err=d.wrong>1?'Inizia con '+current.parola[0].toUpperCase()+'.':'Riprova.';fx('error');refresh();$('#f-solve input').focus({preventScroll:true})});
 bind('[data-accuse]','click',e=>{d.picked=current.voci[+e.currentTarget.dataset.accuse][0];d.err='';refresh()})
},'Storie');
})();
