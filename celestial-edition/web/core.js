'use strict';
window.CE=(()=>{
const $=s=>document.querySelector(s), app=$('#app'),modal=$('#modal'), box=$('#dialogue'), key='allusive.celestial.2026.1', routes=new Map(), actions=new Map();
const base=()=>({name:'Andrei',coins:1460,xp:932,avatar:'avatar/avatar_lupo_argento.webp',rank:'Stratega',music:true,sound:true,reduce:matchMedia('(prefers-reduced-motion: reduce)').matches,earned:{},volume:.32,soloWins:[],classicWins:[]})
let S=base(),local=true, noti,serial=0,leaving=[],page={},stack=[],restoring=false;
try{Object.assign(S,JSON.parse(localStorage.getItem(key)||'{}'))}catch{local=false}
const esc=s=>String(s??'').replace(/[<>&"']/g,k=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[k]))
function toast(t){clearTimeout(noti);const n=$('#notice');if(modal.open)modal.append(n);else document.body.append(n);n.textContent=t;n.classList.add('visible');noti=setTimeout(()=>n.classList.remove('visible'),2700)}
function level(){return Math.min(99,1+Math.floor(S.xp/400))}
function save(){
 try{const current=JSON.parse(localStorage.getItem(key)||'null');if(!current||!S.uid||current.uid===S.uid){S.uid??='ce-'+Date.now();localStorage.setItem(key,JSON.stringify(S))}}catch{if(local)toast('Memoria locale piena. I progressi restano solo qui.');local=false}
 document.querySelectorAll('[data-balance]').forEach(n=>n.textContent=S.coins.toLocaleString('it-IT'))
 document.body.classList.toggle('still',!!S.reduce);document.body.classList.toggle('clear',!!S.contrast)
}
function award(id,c=0,x=0){if(S.earned[id])return false;S.earned[id]=Date.now();S.coins+=c;S.xp+=x;save();return true}
const art=p=>!p?'':/^(?:\.\.?\/|art\/|assets\/|mod\/|\/|data:|blob:)/.test(p)?p:'art/'+p;
const shapes={
 star:'M12 2Q13 11 22 12Q13 13 12 22Q11 13 2 12Q11 11 12 2Z',moon:'M20 15A9 9 0 0 1 9 3a9 9 0 1 0 11 12Z',sun:'M3 19H21M6 15a6 6 0 1 1 12 0ZM12 3V1M4 7 2 5M20 7 22 5M2 14H1M23 14H22',play:'M6 4Q6 2 8 3L21 11Q22 12 21 13L8 21Q6 22 6 20Z',back:'M20 12H4M11 5 4 12 11 19',next:'M9 5 16 12 9 19',close:'M5 5 19 19M5 19 19 5',check:'M4 12 9 17 20 6',lock:'M5 10H19V21H5ZM8 10V7a4 4 0 1 1 8 0V10M12 15V17',plus:'M4 12H20M12 4V20',minus:'M4 12H20',book:'M12 6Q7 3 2 5V20Q7 18 12 21Q17 18 22 20V5Q17 3 12 6V21',user:'M16 7a4 4 0 1 1-8 0 4 4 0 1 1 8 0ZM4 21a8 7 0 1 1 16 0',users:'M13 8a4 4 0 1 1-8 0 4 4 0 1 1 8 0ZM2 21a7 7 0 1 1 14 0M16 4a4 4 0 0 1 0 8M18 15Q22 16 22 21',shield:'M12 2Q16 5 21 5Q21 17 12 22Q3 17 3 5Q8 5 12 2ZM8 11 11 14 16 9',shop:'M4 8H20L22 21H2ZM8 10V6a4 4 0 1 1 8 0V10',home:'M2 11 12 2 22 11M5 9V21H10V14H14V21H19V9',menu:'M4 6H20M4 12H20M4 18H15',settings:'M3 6H8M13 6H21M3 17H12M17 17H21M13 6a2.5 2.5 0 1 1-5 0 2.5 2.5 0 1 1 5 0ZM17 17a2.5 2.5 0 1 1-5 0 2.5 2.5 0 1 1 5 0Z',heart:'M12 21 4 13C-3 5 7 0 12 7C17 0 27 5 20 13Z',music:'M9 17V5L21 2V15M9 9 21 6M9 17a3.5 3 0 1 1-7 0 3.5 3 0 1 1 7 0ZM21 15a3.5 3 0 1 1-7 0 3.5 3 0 1 1 7 0Z',search:'M17 10a7 7 0 1 1-14 0 7 7 0 1 1 14 0ZM15 15 21 21',send:'M2 10 22 2 14 22 10 14ZM10 14 22 2',clock:'M21 12a9 9 0 1 1-18 0 9 9 0 1 1 18 0ZM12 6V12L16 14',gift:'M3 8H21V12H3ZM5 12V21H19V12M12 8V21M12 8C1 7 9-4 12 8C23 7 15-4 12 8',help:'M21 12a9 9 0 1 1-18 0 9 9 0 1 1 18 0ZM9 9Q9 6 12 6Q15 6 15 9C15 12 12 11 12 14M12 17V17.2',volume:'M3 9H7L12 4V20L7 15H3ZM16 8Q20 12 16 16M19 5Q26 12 19 19',info:'M21 12a9 9 0 1 1-18 0 9 9 0 1 1 18 0ZM12 11V17M12 7V7.2',trophy:'M6 3H18Q18 15 12 15Q6 15 6 3ZM6 5H2Q2 12 8 12M18 5H22Q22 12 16 12M12 15V21M7 21H17',globe:'M21 12a9 9 0 1 1-18 0 9 9 0 1 1 18 0ZM12 3Q4 12 12 21Q20 12 12 3M3 12H21',eye:'M2 12Q12-2 22 12Q12 26 2 12ZM15 12a3 3 0 1 1-6 0 3 3 0 1 1 6 0Z',edit:'M3 21 4 16 17 3 21 7 8 20ZM14 6 18 10',refresh:'M4 11a8 8 0 1 1 2 7M4 5V11H10',bolt:'M14 2 4 14H11L10 22 20 10H13Z',copy:'M9 8H21V21H9ZM15 5V3H3V16H6',gem:'M2 9 7 3H17L22 9 12 21ZM2 9H22M12 21 8 9 12 3 16 9Z',crown:'M3 6 8 11 12 3 16 11 21 6 19 17H5ZM6 21H18',flag:'M5 22V4C9 0 14 8 20 4V15C14 19 9 11 5 15',chat:'M3 4H21V17H10L4 21V17H3ZM7 9H17M7 13H14',mail:'M2 5H22V19H2ZM2 5 12 13 22 5',cards:'M10 5 21 8 17 22 6 19ZM6 16 3 16 4 2 15 3',compass:'M21 12a9 9 0 1 1-18 0 9 9 0 1 1 18 0ZM16 8 14 14 8 16 10 10Z',fire:'M12 22C3 22 2 14 6 7L8 12Q13 7 12 2C21 9 24 22 12 22ZM12 22Q6 20 13 13Q18 19 12 22Z'
}
const ico=(k,n=20)=>'<svg aria-hidden="true" width="'+n+'" height="'+n+'" viewBox="0 0 24 24" fill="'+(['star','play'].includes(k)?'currentColor':'none')+'" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"><path d="'+(shapes[k]||shapes.star)+'"/></svg>';
function act(a){if(a==null)return 'disabled';actions.set(++serial,a);return 'data-action="'+serial+'"'}
const picture=(p,n)=>!p?'':p.includes('/')?'<img alt="" src="'+esc(art(p))+'" width="'+n+'" height="'+n+'">':ico(p,n);
const btn=(t,a,style='primary',icon='')=>'<button type="button" class="ce-btn '+esc(style)+'" '+act(a)+(style==='round'?' aria-label="'+esc(t||icon)+'" title="'+esc(t||icon)+'"':'')+'>'+picture(icon,style==='mini'?16:20)+(style==='round'&&icon?'':esc(t))+'</button>';
const row=(t,d,a,ic='star')=>'<button class="ce-row" '+act(a)+'><span class="ce-icon">'+picture(ic,ic.includes('/')?41:22)+'</span><span><b>'+esc(t)+'</b>'+(d?'<small>'+esc(d)+'</small>':'')+'</span>'+(a==null?'':ico('next',16))+'</button>';
const tile=(t,d,a,img)=>'<button class="ce-tile" '+act(a)+' style="--tile:url(&quot;'+esc(new URL(art(img),document.baseURI).href)+'&quot;)"><span><strong>'+esc(t)+'</strong><small>'+esc(d)+'</small></span>'+ico('next',18)+'</button>';
const head=(k,t,d='',img='')=>'<section class="ce-head'+(img?' illustrated':'')+'" '+(img?'style="--hero:url(&quot;'+esc(new URL(art(img),document.baseURI).href)+'&quot;)"':'')+'><div class="kicker">'+esc(k)+'</div><h1>'+esc(t)+'</h1>'+(d?'<p>'+esc(d)+'</p>':'')+'</section>';
const bind=(sel,name,fn)=>document.querySelectorAll(sel).forEach(n=>n.addEventListener(name,fn));
function pop(t,html){box.innerHTML='<header class="spread"><h2 id="modalname">'+esc(t)+'</h2>'+btn('Chiudi',closePop,'round','close')+'</header><div class="stack">'+html+'</div>';if(!modal.open)modal.showModal();box.scrollTop=0;modal.scrollTop=0}
function closePop(){if(modal.open)modal.close();box.innerHTML=''}
modal.addEventListener('close',()=>{if(!modal.open&&modal.contains($('#notice')))document.body.append($('#notice'))})
modal.addEventListener('click',e=>{if(e.target===modal)closePop()})
const onExit=f=>leaving.push(f)
const route=(id,title,group,render)=>{if(routes.has(id))console.error('Doppia route',id);routes.set(id,{id,title,group,render})};
function nav(){
 return '<nav class="celnav" aria-label="Navigazione">'+[['home','Home',2],['modalita','Modalità',3],['negozio','Shop',5],['club','Club',7]].map(([r,t,i])=>'<button '+(page.id===r?'aria-current="page" ':'')+act(r)+'><img alt="" src="art/icone/I'+i+'.png"><span>'+t+'</span></button>').join('')+'</nav>'
}
function balance(){return '<button class="ce-balance" aria-label="Monete, apri negozio" '+act(()=>go('negozio',{tab:3},page.id==='negozio'))+'><img alt="" src="art/ricompense/moneta.png"><span data-balance>'+S.coins.toLocaleString('it-IT')+'</span></button>'}
function view(title,html,o={}){
 app.className=(o.cls||'')+(o.bare?' ce-bare':'')
 app.style.setProperty('--scene','url("'+new URL(art(o.bg||S.sky||'sfondi/sfondo_nebulosa.jpg'),document.baseURI).href+'")');
 app.dataset.page=page.id
 app.innerHTML=(o.bare?'':'<header class="ce-top">'+btn('Indietro',()=>back(),'round','back')+'<h2>'+esc(title)+'</h2>'+(o.right??balance())+'</header>')+'<main tabindex="-1" id="content" class="'+(o.flush?'ce-flush ':'')+(o.fixed?'ce-fixed':'')+'">'+html+'</main>'+(o.nav?nav():'')
 document.title=(title||routes.get(page.id).title)+' · Allusive Celestial'
 if(restoring)$('#content').scrollTop=page.y||0
 if(!restoring&&!S.reduce)$('#content').animate([{opacity:.55},{opacity:1}],{duration:225})
}
function teardown(){closePop();leaving.splice(0).forEach(f=>{try{f()}catch(e){console.error(e)}});actions.clear();clearTimeout(noti);$('#notice').classList.remove('visible')}
function paint(next,restore=false){
 teardown();page=next;restoring=restore;
 routes.get(page.id).render(page.p);
 restoring=false;atmosphere();audio()
}
function hold(){page.y=$('#content')?.scrollTop||0;return page}
const gated=new Set('competizioni online stanze squadre battaglia round-stanza tornei torneo crea-torneo invito-torneo torneo-serale torneo-weekend evento party-hub party party-tv party-live party-round party-telefono controller testimone-bugiardo podio-battaglia'.split(' '))
function canPlay(id,p={}){
 if(!S.novice)return true
 if((S.soloWins?.length||0)<10&&(gated.has(id)||id==='partita'&&['classica','classificata','torneo','squadre','battaglia'].includes(p.mode)))return false
 return !(['online','partita'].includes(id)&&p.mode==='classificata'&&(S.classicWins?.length||0)<10)
}
function allowed(id,p={}){
 if(!canPlay(id,p)){
  const solo=(S.soloWins?.length||0)<10
  pop(solo?'La prima costellazione':'Verso la Classificata','<p>'+(solo?'Risolvi dieci parole diverse in Solo per aprire Competizioni e Party Mode.':'Vinci in Classica su dieci parole diverse per aprire la Classificata.')+'</p><div class="meter"><i style="width:'+((solo?S.soloWins:S.classicWins)?.length||0)*10+'%"></i></div>'+btn(solo?'Gioca in Solo':'Gioca in Classica',solo?'solo':()=>go('online',{mode:'classica'}),'primary','play'))
  return false
 }
 if(S.lab?.switch?.[id]===false){pop('Modalità sospesa','<p>Questa destinazione è disattivata nel laboratorio della prova.</p>'+btn('Gestisci le modalità','admin-interruttori','soft','settings'));return false}
 return true
}
function go(id,p={},replace=false){
 if(!routes.has(id)){console.error('Destinazione sconosciuta',id);toast('Destinazione non disponibile.');return}
 if(!allowed(id,p))return
 if(!replace&&id!==page.id&&page.id&&id!=='home')stack.push(hold())
 if(id==='home')stack=[];
 if(stack.length>45)stack.shift()
 const item={id,p:p&&!(p instanceof Event)?p:{}};
 const method=replace||id===page.id?'replaceState':'pushState'
 history[method]({id,depth:stack.length},'','#'+id)
 paint(item)
}
function back(){
 if(stack.length&&history.state?.depth===stack.length&&history.state.id===page.id&&history.length>1){
  history.back();return
 }
 const prev=stack.pop()||{id:'home',p:{}}
 if(!canPlay(prev.id,prev.p)||S.lab?.switch?.[prev.id]===false){go('home',{},true);return}
 history.replaceState({id:prev.id,depth:stack.length},'','#'+prev.id);paint(prev,true)
}
function refresh(){paint(hold(),true)}
function fromHash(){
 const id=location.hash.slice(1).split('?')[0]||(S.started?'home':'benvenuto');
 if(!canPlay(id)||S.lab?.switch?.[id]===false){stack=[];history.replaceState(null,'','#home');paint({id:'home',p:{}});allowed(id);return}
 const found=stack.map(x=>x.id).lastIndexOf(id);
 if(found>=0){const prev=stack[found];stack.length=found;if(canPlay(id,prev.p))paint(prev,true);else go('home',{},true)}
 else {stack=[];paint({id:routes.has(id)?id:'home',p:{}})}
}
window.addEventListener('hashchange',fromHash)
const song=new Audio();song.loop=true;
const music={'indagine':'jazz','cittadella':'bosco','mondo':'bosco','costellazioni':'bosco','party':'sala','testimone':'jazz','club':'onda','controller':'sala','battaglia':'battaglia','online':'battaglia','stanze':'battaglia','torneo':'battaglia','partita':'arco','avventura':'bosco','mappa':'bosco','detective':'jazz','minigiochi':'dance','fine':'solo','sblocco':'solo','negozio':'solo','storie':'bosco'};
let theme='',unlocked=false,token=0;const musicFiles=new Map();
const vocab={}
function atmosphere(){
 document.body.classList.toggle('eco',S.quality==='Eco')
 const h=new Date().getHours()
 document.body.classList.toggle('warm',S.night==='Sempre'||S.night==='22 – 7'&&(h>=22||h<7))
 if(S.lang&&S.lang!=='it'&&['en','fr','pt','es','de'].includes(S.lang)){
  const lang=S.lang,here=page.id;
  vocab[lang]??=fetch('lingue/'+lang+'.json').then(r=>r.json()).catch(()=>({}))
  vocab[lang].then(dict=>{
   if(page.id!==here||lang!==S.lang)return
   const walk=document.createTreeWalker(app,NodeFilter.SHOW_TEXT)
   while(walk.nextNode()){
    const n=walk.currentNode,k=n.data.trim()
    if(k&&Object.hasOwn(dict,k)&&!n.parentElement.closest('textarea,input,script,style,[contenteditable]')&&typeof dict[k]==='string')
      n.data=n.data.replace(k,dict[k])
   }
  })
 }
}
function audio(){
 if(!S.music||!unlocked||document.hidden){song.pause();token++;return}
 const name=music[Object.keys(music).find(k=>page.id?.startsWith(k))]||'p00'
 song.volume=Number(S.volume??.32)
 if(theme===name&&song.src){if(song.paused)song.play().catch(()=>{});return}
 const id=++token;theme='';song.pause();
 const src='suoni/'+name+'.mp3'
 if(!musicFiles.has(name))musicFiles.set(name,fetch(src).then(r=>r.blob()).then(b=>URL.createObjectURL(b)).catch(()=>src))
 musicFiles.get(name).then(u=>{if(id===token&&!document.hidden&&S.music){theme=name;song.src=u;song.play().catch(()=>{})}})
}
const sounds={unlockSolo:'nascita_orbe',unlockRank:'orbite_classificata',tap:'tocco',win:'trovata',error:'freddo',star:'costellazione',coin:'moneta',hint:'indizio',close:'vicino',rank:'grado'}
const ringing=new Set();
function fx(s){if(!S.sound||document.hidden||ringing.size>5)return;const a=new Audio('suoni/'+(sounds[s]||'tocco')+'.mp3');a.volume=s==='tap'?.35:.64;ringing.add(a);a.onended=a.onerror=()=>ringing.delete(a);a.play().catch(()=>ringing.delete(a))}
document.addEventListener('visibilitychange',()=>{audio();if(document.hidden){ringing.forEach(a=>a.pause());ringing.clear()}})
window.addEventListener('pagehide',()=>{token++;song.pause()});window.addEventListener('pageshow',audio);
document.addEventListener('click',e=>{
 if(!unlocked||song.paused){unlocked=true;audio()}
 const el=e.target.closest('button,[data-action]');if(!el||el.disabled)return;
 if(el.tagName==='BUTTON'){fx('tap');if(S.vibrations)navigator.vibrate?.(10)}
 const a=actions.get(+el.dataset.action)
 if(typeof a==='string')go(a);else if(typeof a==='function')a(e)
})
window.addEventListener('keydown',e=>{if(e.key==='Escape'&&!modal.open&&!e.defaultPrevented&&page.id!=='home')back()})
function switchProfile(name,make=false,code=""){
 try{
  const k=key+'.profiles',profiles=JSON.parse(localStorage.getItem(k)||'{}')
  const profileName=x=>'local-'+x.toLocaleLowerCase('it-IT')
  const next=profileName(name),here=profileName(S.name)
  if(make&&(Object.hasOwn(profiles,next)||here===next)){toast('Questo nome è già in uso. Scegline un altro.');return}
  if(!make&&here===next){S.session=true;S.started=true;save();go('home');return}
  const dest=profiles[next]||{...base(),name,coins:100,xp:0,rank:'Apprendista',novice:true,music:S.music,sound:S.sound,reduce:S.reduce,friendCode:code}
  profiles[here]=S;delete profiles[next];localStorage.setItem(k,JSON.stringify(profiles))
  localStorage.setItem(key,JSON.stringify({...dest,session:true,started:true}))
  location.replace(location.pathname+'?profile='+Date.now()+(make?'#intro':'#home'))
 }catch{toast('Memoria locale non disponibile. Riprova in una nuova sessione.')}
}
function profiles(){try{return Object.values(JSON.parse(localStorage.getItem(key+'.profiles')||'{}')).map(x=>x.name)}catch{return []}}
function reset(){try{localStorage.removeItem(key);localStorage.removeItem(key+'.profiles')}catch{}location.replace(location.pathname+'?reset='+Date.now())}
window.addEventListener('DOMContentLoaded',()=>{save();if(!location.hash)history.replaceState(null,'',S.started?'#home':'#benvenuto');fromHash()})
return {canPlay,profiles,switchProfile,S,save,go,back,refresh,route,view,btn,row,tile,head,art,ico,esc,pop,closePop,toast,fx,award,bind,onExit,level,reset,nav,balance,audio,unlockAudio:()=>{unlocked=true;audio()},song,routes,get page(){return page},get stack(){return stack},get local(){return local}}
})();
