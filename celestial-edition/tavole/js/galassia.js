'use strict';
const $=id=>document.getElementById(id);
const boards=[
 ['Home','La città nell’orbe e le due modalità online.'],
 ['Surrexi','Una pausa con la custode delle parole.'],
 ['La sfera','Trascina la sfera e prova le parole.'],
 ['Duello','Le orbite ricordano i tentativi del duello.'],
 ['2 contro 2','Due squadre, un codice e tre enigmi.'],
 ['Battaglia','Il podio e il punteggio di ogni enigma.'],
 ['Vittoria','Dal primo tentativo alla soluzione, stella dopo stella.'],
 ['Promozione','Il passaggio al grado di Stratega.'],
 ['Daily','La meridiana scandisce la sfida del giorno.'],
 ['Avventura','Accendi le cinque stelle della Cittadella.'],
 ['Detective','Gli indizi che restano nel fascicolo.'],
 ['Storie','Una biblioteca tra le stelle.'],
 ['Ponte','Una parola deve unire le due rive.'],
 ['Profilo','Medaglie e progressi di Andrei.'],
 ['Club','Lo stemma e gli obiettivi di Luna d’oro.'],
 ['Classifiche','Il podio e la tua posizione in Classificata.'],
 ['Shop','Fenice, una sfera da collezione.'],
 ['Forziere','Il premio della prima vittoria del giorno.'],
 ['Controller','La scelta sul telefono prima della conferma.'],
 ['Party Live','Quattro podi e un ultimo sorpasso.']
].map(([title,desc],i)=>({id:i+1,title,desc}));
const games=[
 {id:3,slug:'sfera',title:'La sfera',label:'Tre enigmi',music:'arco',song:'La terza parola',hint:'Scegli una parola e osserva come cambia la galassia al tuo tocco.'},
 {id:10,slug:'atlante',title:'La Cittadella',label:'Cinque tappe',music:'bosco',song:'Il sentiero di vetro',hint:'Parti dal Ponte dell’eco. Risolvi gli enigmi per accendere il sentiero.'},
 {id:20,slug:'party',title:'Party Live',label:'Sei finali',music:'sala',song:'Luci in sala',hint:'Sei sul secondo podio. Trova la risposta e supera i tre rivali virtuali.'}
];
const pad=n=>String(n).padStart(2,'0'),path=n=>'screen/'+pad(n)+'.jpg',icon=id=>'<svg aria-hidden="true"><use href="#'+id+'"/></svg>';
const gameFor=n=>games.find(g=>g.id===n),boardFor=n=>boards[n-1];
const filters=['Tutte','Gioco','Mondi','Community','Party','Preferite'];
const storageKey='celestial.preferite.v1';
let saved=new Set(),persist=true;
try{saved=new Set(JSON.parse(localStorage.getItem(storageKey)||'[]').filter(i=>Number.isInteger(i)&&i>=1&&i<=20))}catch(e){persist=false}
let filter=0,mode='',now=1,backTo='',opener=null,startPoint=null,cache=new Map(),silent=false,theme='',epoch=0;
const sound=$('sound'),viewer=$('viewer'),slide=$('sheet'),pic=$('picture');
sound.volume=.42;
const gamePath=g=>'#gioca/'+g.slug,boardPath=n=>'#tavola/'+pad(n);
const el=(tag,cls,txt)=>{const a=document.createElement(tag);if(cls)a.className=cls;if(txt)a.textContent=txt;return a}
function showBoard(b){
 const cell=el('div','cell'+(b.id===20?' wide':'')),frame=el('a','card');
 cell.dataset.id=b.id;
 frame.href=boardPath(b.id);frame.setAttribute('aria-label','Ingrandisci '+b.title)
 const img=el('img');img.src=path(b.id);img.loading='lazy';img.decoding='async';img.alt=b.title;
 frame.append(img);
 const row=el('div','cellbar'),num=el('span','n',pad(b.id)),name=el('a','',b.title),like=el('button','like');
 like.innerHTML=icon('heart');like.setAttribute('aria-label','Preferita · '+b.title);
 like.onclick=()=>toggleSave(b.id);
 name.href=frame.href;row.append(num,name,like);cell.append(frame,row);$('gallery').append(cell)
}
for(const g of games){
 const card=el('a','demo');card.href=gamePath(g);
 card.innerHTML='<div class="preview"><img src="'+path(g.id)+'" alt=""></div><div class="gameText"><span class="kicker">'+g.label+'</span><div><h3>'+g.title+'</h3><span class="ico">'+icon('play')+'</span></div><p>'+g.hint+'</p></div>';
 $('trio').append(card)
}
boards.forEach(showBoard);
filters.forEach((f,i)=>{
 const b=el('button','',f);b.onclick=()=>filterBy(i);$('filter').append(b)
});
function filterBy(id){
 filter=id;
 $('gallery').classList.toggle('subset',id!==0);
 $('gallery').classList.toggle('party',id===4);
 let count=0;
 [...$('filter').children].forEach((b,j)=>b.setAttribute('aria-pressed',String(j===filter)));
 [...$('gallery').children].forEach((c,j)=>{
  let n=j+1,visible=[true,n<=8,n>=9&&n<=13,n>=14&&n<=18,n>18,saved.has(n)][filter]
  c.hidden=!visible;if(visible)count++;
  c.querySelector('.like').setAttribute('aria-pressed',String(saved.has(n)))
 });
 $('boardTitle').textContent=filter===0?'Le venti tavole':filters[filter]+' · '+count;
 $('empty').hidden=count>0;$('savedNote').hidden=filter!==5||!count;
 $('savedNote').querySelector('p').textContent=persist?'Le preferite restano in questo browser.':'Le preferite restano fino alla chiusura della pagina.';
 $('amount').textContent=saved.size;$('openFav').classList.toggle('on',saved.size>0);
 $('copyText').textContent=''
}
function toggleSave(id){
 if(saved.has(id))saved.delete(id);else saved.add(id);
 try{localStorage.setItem(storageKey,JSON.stringify([...saved]))}catch(e){persist=false}
 $('love').setAttribute('aria-pressed',String(saved.has(now)));filterBy(filter)
}
$('love').onclick=()=>toggleSave(now);
$('openFav').onclick=()=>{filterBy(5);$('raccolta').scrollIntoView()};
$('allAgain').onclick=()=>filterBy(0)
$('copy').onclick=async()=>{
 const txt='Le mie preferite di Allusive Celestial Edition sono '+[...saved].sort((a,b)=>a-b).map(n=>pad(n)+' '+boardFor(n).title).join(', ')+'.';
 try{await navigator.clipboard.writeText(txt);$('copyText').textContent='Selezione copiata.'}catch(e){$('copyText').textContent=txt}
}
filterBy(0)
function audioURL(g){
 if(cache.has(g.music))return cache.get(g.music);
 const src='audio/'+g.music+'.mp3'
 const task=fetch(src).then(r=>{if(!r.ok||r.headers.get('content-type')?.includes('text'))throw Error('audio');return r.blob()}).then(b=>URL.createObjectURL(b)).catch(()=>src)
 cache.set(g.music,task);return task
}
function musicButton(){
 const on=!sound.paused;
 $('tune').innerHTML=icon(on?'music':'off');$('tune').setAttribute('aria-pressed',String(on))
 const title=(on?'Disattiva':'Ascolta')+' · '+(gameFor(now)?.song||'Allusive')
 $('tune').setAttribute('aria-label',title);$('tune').title=title
}
function pauseMusic(){epoch++;sound.pause();musicButton()}
async function sing(g){
 if(!g||mode!=='gioca'||silent||document.hidden)return;
 const token=++epoch;
 if(theme!==g.music){
  sound.pause()
  const src=await audioURL(g);if(token!==epoch)return;
  sound.src=src;theme=g.music
 }
 try{await sound.play()}catch(e){}
 musicButton()
}
sound.onpause=sound.onplaying=musicButton;
$('tune').onclick=()=>{silent=!sound.paused;if(silent)pauseMusic();else sing(gameFor(now))}
document.addEventListener('visibilitychange',()=>document.hidden?pauseMusic():sing(gameFor(now)))
document.querySelectorAll('a[href^="#gioca/"]').forEach(a=>{
 const warm=()=>audioURL(games.find(g=>gamePath(g)===a.hash));
 a.addEventListener('pointerenter',warm,{once:true});a.addEventListener('pointerdown',warm,{once:true});
})
function zoom(value){
 slide.classList.toggle('large',value);$('enlarge').setAttribute('aria-label',value?'Riduci':'Ingrandisci');
 $('enlarge').setAttribute('aria-pressed',String(value));$('enlarge').title=value?'Riduci':'Ingrandisci';
 if(value){slide.scrollLeft=(slide.scrollWidth-slide.clientWidth)/2;slide.scrollTop=(slide.scrollHeight-slide.clientHeight)/2}
 else slide.scrollLeft=slide.scrollTop=0
}
function navigate(id){history.replaceState(null,'',id);route()}
function change(dir){
 let n=now;
 for(let i=0;i<20;i++){
  n=(n+dir-1+20)%20+1;
  if(!$('gallery').children[n-1].hidden){navigate(boardPath(n));return}
 }
 closeView()
}
function dismiss(){
 if(!viewer.open)return;
 pauseMusic();sound.removeAttribute('src');theme='';
 $('game').replaceChildren();mode='';
 if(document.fullscreenElement)document.exitFullscreen().catch(()=>{});
 viewer.close();document.body.classList.remove('locked');
 if(opener&&opener.isConnected)opener.focus({preventScroll:true});
 opener=null;
}
function closeView(){
 if(backTo){const link=backTo;backTo='';navigate(link);return}
 history.replaceState(null,'',location.pathname+location.search);dismiss()
}
function route(){
 const [kind,key]=location.hash.slice(1).split('/');
 let g=kind==='gioca'?games.find(x=>x.slug===key):null;
 if(!g&&(kind!=='tavola'||!/^([0-9]{1,2})$/.test(key)||!boardFor(+key))){backTo='';dismiss();return}
 if(!g&&$('gallery').children[+key-1].hidden)filterBy(0)
 if(!viewer.open){opener=document.activeElement;document.body.classList.add('locked');viewer.showModal()}
 pauseMusic();$('game').replaceChildren();zoom(false)
 now=g?g.id:+key;
 mode=kind;
 const b=boardFor(now);
 viewer.classList.toggle('inGame',!!g);
 $('tune').hidden=!g;$('counter').textContent=pad(now)+' / 20';
 $('name').textContent=g?g.title:b.title;
 $('love').setAttribute('aria-pressed',String(saved.has(now)));
 $('fullscreen').hidden=!$('viewport').requestFullscreen||!document.fullscreenEnabled;
 if(g){
  const iframe=el('iframe');iframe.title='Allusive · '+g.title;iframe.allow='autoplay; fullscreen';
  iframe.src=g.slug+'/index.html';
  iframe.onload=()=>{
   if(!iframe.isConnected)return;
   iframe.contentWindow.addEventListener('keydown',e=>{
    if(!e.defaultPrevented&&e.key==='Escape'&&!iframe.contentDocument.querySelector('dialog[open]')){e.preventDefault();closeView()}
   })
   iframe.contentWindow.addEventListener('pointermove',ev=>{if(ev.clientY<54)showTools()})
   iframe.contentWindow.addEventListener('pointerdown',ev=>{if(ev.clientY<54||ev.pointerType==='touch')showTools()})
   iframe.contentWindow.focus()
  }
  $('game').append(iframe);sing(g)
 }else{
  backTo='';pic.src=path(now);pic.alt=b.title+' · '+b.desc;
  slide.classList.toggle('landscape',now===20)
  $('caption').textContent=b.desc;$('go').hidden=!gameFor(now);
  if(gameFor(now))$('go').href=gamePath(gameFor(now));
 }
}
$('go').onclick=e=>{e.preventDefault();backTo=boardPath(now);navigate(gamePath(gameFor(now)))};
$('exit').onclick=closeView;viewer.addEventListener('cancel',e=>{e.preventDefault();closeView()});
$('prev').onclick=()=>change(-1);$('following').onclick=()=>change(1)
$('fullscreen').onclick=async()=>{
 try{if(document.fullscreenElement)await document.exitFullscreen();else await $('viewport').requestFullscreen()}catch(e){}
};
let hideTools;
function showTools(){
 if(!document.fullscreenElement)return;
 $('viewport').classList.add('reveal');clearTimeout(hideTools);
 hideTools=setTimeout(()=>$('viewport').classList.remove('reveal'),2000)
}
$('tools').addEventListener('pointermove',showTools);
document.addEventListener('fullscreenchange',()=>{
 if(document.fullscreenElement){
  const fr=$('game').querySelector('iframe');if(fr){fr.focus();fr.contentWindow.focus()}showTools()
 }
 $('fullscreen').setAttribute('aria-pressed',String(!!document.fullscreenElement))});
function toggleZoom(){zoom(!slide.classList.contains('large'))}
$('enlarge').onclick=toggleZoom;
let moved=0;pic.onclick=()=>{if(performance.now()-moved>350)toggleZoom()}
slide.addEventListener('pointerdown',e=>{startPoint=slide.classList.contains('large')?null:[e.clientX,e.clientY]});
slide.addEventListener('pointerup',e=>{
 if(!startPoint)return;
 const dx=e.clientX-startPoint[0],dy=e.clientY-startPoint[1];startPoint=null;
 if(Math.abs(dx)>48&&Math.abs(dx)>1.4*Math.abs(dy)){moved=performance.now();change(dx<0?1:-1)}
});
window.addEventListener('keydown',e=>{
 if(e.ctrlKey||e.altKey||e.metaKey||!viewer.open)return;
 if(mode==='tavola'&&['ArrowLeft','ArrowRight'].includes(e.key)){e.preventDefault();change(e.key==='ArrowRight'?1:-1)}
});
document.addEventListener('click',e=>{
 const a=e.target.closest('a[href^="#gioca/"],a[href^="#tavola/"]');
 if(!a||e.defaultPrevented||e.metaKey||e.ctrlKey||e.shiftKey||e.altKey)return;
 e.preventDefault();history.pushState(null,'',a.hash);route();
});
window.addEventListener('hashchange',route);
window.addEventListener('pagehide',pauseMusic)
route()

