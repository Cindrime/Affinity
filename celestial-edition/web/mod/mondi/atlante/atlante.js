(()=>{
'use strict';
const $=id=>document.getElementById(id),stage=$('stage'),world=$('world'),detail=$('detail'),paper=$('paper'),trail=$('trail'),nodes=$('places'),can=$('stars'),ctx=can.getContext('2d',{alpha:true});
const reduced=matchMedia('(prefers-reduced-motion: reduce)'),poster=new URLSearchParams(location.search).has('poster');
const bridge=window.parent===window?null:window.parent.CE?.cittadella;
const staticView=()=>poster||reduced.matches||Boolean(bridge?.reduce);
ctx.setTransform(1.8,0,0,1.8,0,0);
function resize(){stage.style.transform='translate(-50%,-50%) scale('+Math.min(innerWidth/430,innerHeight/932)+')'}
resize();window.addEventListener('resize',resize);
const stops=[
 {title:'Il lume del porto',icon:'lantern',where:'il lume del porto',pos:[88,667],art:'lanterne',cta:'Accendi il sentiero sul lago.',tease:'Ogni viaggiatore accende una luce sull’acqua.',riddle:'Mi accendono e mi lasciano andare. Sono una piccola casa di carta che vola di notte.',choices:['Una lucciola','Una lanterna','Una stella'],yes:1,hint:'Dentro di me l’aria calda sale.',why:'Il calore porta in cielo l’involucro di carta.'},
 {title:'Lo specchio del lago',icon:'pool',where:'lo specchio del lago',pos:[276,608],art:'cittadella',cta:'Cerca la strada fra i riflessi.',tease:'Dove l’acqua tace, il cielo si specchia.',riddle:'Nel cielo cambio forma senza mai spezzarmi. Stanotte sul lago siamo in due. Chi sono?',choices:['La luna','La nebbia','La pioggia'],yes:0,hint:'A volte mi chiamano falce.',why:'La luna si raddoppia nel riflesso del lago.'},
 {title:'Il ponte dell’eco',icon:'bridge',where:'il ponte dell’eco',pos:[128,492],art:'cittadella',cta:'Una parola ti separa dall’altra sponda.',tease:'Sotto questo ponte ogni risposta torna indietro.',riddle:'Esco dalla tua bocca, passo sotto il ponte e torno alle tue orecchie. Che cosa sono?',choices:['Il silenzio','L’ombra','La voce'],yes:2,hint:'La usi per chiamare qualcuno.',why:'È la tua voce che ritorna come un’eco.'},
 {title:'Il salto d’argento',icon:'falls',where:'il salto d’argento',pos:[322,438],art:'portale',cta:'Scopri cosa si cela dietro la cascata.',tease:'Dietro il velo d’acqua brilla una soglia.',riddle:'Nasce sulle rocce dove l’acqua si spezza. È bianca, ma svanisce prima di sciogliersi.',choices:['La neve','La schiuma','La rugiada'],yes:1,hint:'È fatta di tante piccole bolle.',why:'L’acqua intrappola l’aria formando schiuma.'},
 {title:'La torre celeste',icon:'castle',where:'la torre celeste',pos:[237,308],art:'castello',cta:'Svela il segreto della torre più alta.',tease:'Una voce di bronzo veglia sulla Cittadella.',riddle:'Ho una lingua di metallo. Non so parlare, ma da quassù dico a tutta la città che ora è.',choices:['La campana','La meridiana','La bussola'],yes:0,hint:'Ogni mio rintocco corre fra i tetti.',why:'La lingua della campana si chiama batacchio.'}
];
const routes=['M88 667 C 133 628,171 689,223 671 S 243 626,276 608','M276 608 C 320 578,242 551,217 557 S 123 578,128 492','M128 492 C 170 454,217 494,262 486 S 326 476,322 438','M322 438 C 327 405,266 421,216 398 S 201 358,237 308'];
const glyph=(id,cls='')=>'<svg aria-hidden="true" class="'+cls+'"><use href="#'+id+'"/></svg>';
const plate=n=>'<div class="seal">'+glyph(n)+'</div>';
const eyebrow=s=>'<div class="eyebrow"><i></i>'+s+'<i></i></div>';
const ord=i=>String(i+1).padStart(2,'0');
let progress=bridge?.step??0,focusEl=null,busy=false,animating=null,timeoutId,scenic=[];
const use=(b,fn)=>b.addEventListener('click',e=>{window.parent.CE?.fx('tap');fn(e)});
const act=$('quest');
function notify(str,time=2400){
 clearTimeout(timeoutId);$('notice').textContent=str;
 timeoutId=setTimeout(()=>$('notice').textContent='',time);
}
function splash(pos){
 if(staticView())return;
 const [x,y]=pos;
 const el=$('light');
 el.style.setProperty('--x',x+'px');el.style.setProperty('--y',y+'px');
 el.classList.remove('flash');void el.offsetWidth;el.classList.add('flash');
 for(let i=0;i<80;i++){
  const a=i*2.399963, v=35+Math.random()*133;
  burst.push({x,y,vx:Math.cos(a)*v,vy:Math.sin(a)*v-43,ttl:1+Math.random()*.7,t:0,r:1+Math.random()*3});
 }
}
function drawMap(){
 const done=progress===5,cur=stops[Math.min(progress,4)];world.classList.toggle('allDone',done);
 nodes.replaceChildren();
 stops.forEach((s,i)=>{
  const b=document.createElement('button'),passed=i<progress,active=i===progress;
  b.className='place '+(active?'active':passed?'done':'locked');
  b.id='place'+i;
  b.style.cssText='left:'+s.pos[0]+'px;top:'+s.pos[1]+'px';
  b.innerHTML=glyph(s.icon,'glyph')+(active?'<span class="halo">'+('<i>'+glyph('star')+'</i>').repeat(4)+'</span>':'<span class="token">'+glyph(passed?'check':'lock')+'</span>')+(passed?'<span class="sparks" aria-hidden="true"><span>•</span>✦<span>•</span></span>':'');
  b.setAttribute('aria-label',(i+1)+' · '+s.title+(active?' · Gioca':passed?' · Risolta, rigioca':' · Da sbloccare'));
  if(active)b.setAttribute('aria-current','step');
  use(b,()=>openPlace(i));nodes.appendChild(b);
 });
 trail.innerHTML=routes.map((d,i)=>'<path d="'+d+'" class="path shade"/><path id="shine'+i+'" d="'+d+'" class="path haze" opacity="0" style="visibility:'+(i<progress?'visible':'hidden')+'"/><path id="dash'+i+'" d="'+d+'" class="path '+(i<progress?'core':'dash')+'"/>').join('');
 scenic=routes.map((_,n)=>{
  const path=$('dash'+n),len=path.getTotalLength();
  return Array.from({length:200},(_,i)=>path.getPointAtLength(i*len/199));
 });
 $('relics').textContent=progress+'/5';
 $('step').textContent=done?'5 stelle su 5':'Tappa '+ord(progress)+' di 05';
 $('landmark').textContent=done?'La via delle stelle':cur.title;
 $('caption').textContent=done?'Hai raggiunto la torre della Cittadella.':cur.cta;
 act.innerHTML=glyph(done?'reset':'star')+(done?'Ricomincia il viaggio':'Risolvi l’enigma');
}
function modal(mark,art,tag,title,markup){
 cancelAnimationFrame(frameId);ctx.clearRect(0,0,430,932);noticeClear();focusEl=document.activeElement;
 world.inert=true;detail.hidden=false;
 $('vista').style.backgroundImage='url('+art+'.webp)';
 paper.innerHTML=plate(mark)+eyebrow(tag)+'<h3 id="modalName">'+title+'</h3>'+markup;
 $('exit').focus({preventScroll:true});
}
function noticeClear(){clearTimeout(timeoutId);$('notice').textContent=''}
function close(){
 if(detail.hidden)return;
 detail.hidden=true;world.inert=false;$('lights').replaceChildren();burst.length=0;
 pauseChanged();
 if(focusEl&&focusEl.isConnected)focusEl.focus({preventScroll:true});
 else act.focus({preventScroll:true});
}
function openPlace(i){
 if(busy)return;
 const s=stops[i];
 if(i>progress){
  modal('lock',s.art,'Tappa '+ord(i)+' · Bloccata',s.title,'<p>'+s.tease+'</p><p>Per proseguire, supera '+stops[progress].where+'.</p><button class="cta" id="go">Vai alla tappa '+ord(progress)+'</button>');
  use($('go'),()=>{close();openPlace(progress)});return;
 }
 modal(s.icon,s.art,'Tappa '+ord(i)+(i<progress?' · Rigioca':''),s.title,'<p class="riddle">'+s.riddle+'</p><div class="answers">'+s.choices.map((name,n)=>'<button><span>'+'ABC'[n]+'</span>'+name+'</button>').join('')+'</div><p id="feedback" aria-live="polite" class="feedback">Scegli una risposta.</p>');
 const choices=Array.from(paper.querySelectorAll('.answers button'));
 choices.forEach((b,n)=>use(b,()=>{
  if(n!==s.yes){
   const keyboard=b.matches(':focus-visible');
   b.classList.add('wrong');b.disabled=true;b.insertAdjacentHTML('beforeend',glyph('close'));
   if(keyboard)choices.find(item=>!item.disabled).focus({preventScroll:true});
   $('feedback').textContent='Riprova. '+s.hint;
   return;
  }
  choices.forEach(btn=>btn.disabled=true);b.classList.add('good');b.insertAdjacentHTML('beforeend',glyph('check'));
  $('feedback').textContent=s.why;
  const btn=document.createElement('button');btn.className='cta';
  btn.textContent=i<progress?'Torna alla mappa':i===4?'Illumina la Cittadella':'Accendi la stella';
  paper.appendChild(btn);btn.focus({preventScroll:true});
  use(btn,()=>{close(); if(i===progress)unlock(i)});
 }));
}
function confirmReset(){
 if(busy)return;
 modal('reset','lanterne','Avventura','Dal primo lume','<p>Vuoi tornare alla prima tappa e rigiocare tutti e cinque gli enigmi?</p><button id="go" class="cta">Ricomincia</button>');
 use($('go'),()=>{close();progress=0;bridge?.update(0);drawMap();if(staticView())frame(performance.now());splash(stops[0].pos);notify('Il viaggio ricomincia')});
}
function makeLights(){
 const data=[[52,170,11,13],[332,267,9,16],[243,149,10,20],[351,484,21,24],[134,396,17,14],[97,250,10,11],[62,476,25,19],[192,218,8,17],[279,467,14,25],[31,358,13,16],[223,518,19,19],[174,454,9,12],[383,341,12,16],[283,86,8,15],[183,90,6,14]];
 $('lights').innerHTML=data.map(([x,y,w,t],i)=>'<i style="left:'+x+'px;top:'+y+'px;width:'+w+'px;height:'+w*1.35+'px;--time:'+t+'s;--delay:-'+((530-y)/605*t).toFixed(2)+'s;--sway:'+(i%2===0?-14:15)+'px"></i>').join('');
}
function finish(){
 modal('star','castello','Capitolo completato','Cinque stelle accese','<p>La torre si illumina. Da ogni finestra della Cittadella risponde una lanterna.</p><button id="go" class="cta">Guarda il sentiero</button>');
 makeLights();
 use($('go'),()=>{close();splash(stops[4].pos)});
}
function unlock(i){
 if(busy)return;
 busy=true;world.inert=true;
 if(staticView()){commit(i);frame(performance.now());return}
 splash(stops[i].pos);
 const path=$('dash'+i),glow=$('shine'+i);
 if(path){
  const len=path.getTotalLength();glow.style.visibility='visible';
  const fill=path.cloneNode();fill.removeAttribute('id');fill.setAttribute('class','path core');trail.appendChild(fill);
  for(const item of [glow,fill]){item.style.strokeDasharray=len;item.style.strokeDashoffset=len}
  animating={i,path,len,glow,fill,start:performance.now()};
 }else{
  setTimeout(()=>commit(i),720);
 }
}
function commit(i){
 progress=i+1;bridge?.update(progress);animating=null;drawMap();world.inert=false;busy=false;
 if(i===4){finish();return}
 act.focus({preventScroll:true});splash(stops[progress].pos);notify('Tappa sbloccata · '+stops[progress].title,2600);
}
use($('restart'),confirmReset);use($('exit'),close);
use(act,()=>progress===5?confirmReset():openPlace(progress));
document.addEventListener('keydown',e=>{
 if(detail.hidden&&!busy&&e.key.startsWith('Arrow')){
  const entry=Number(document.activeElement.id.replace('place',''));
  const current=document.activeElement.classList.contains('place')?entry:Math.min(4,progress);
  const target=(current+(['ArrowLeft','ArrowDown'].includes(e.key)?-1:1)+5)%5;
  e.preventDefault();$('place'+target).focus({preventScroll:true});
 }
 if(e.key==='Escape'&&!detail.hidden){e.preventDefault();e.stopPropagation();close()}
 if(e.key==='Tab'&&!detail.hidden){
  const items=Array.from(detail.querySelectorAll('button:not(:disabled)'));
  if(e.shiftKey&&document.activeElement===items[0]){e.preventDefault();items[items.length-1].focus()}
  if(!e.shiftKey&&document.activeElement===items[items.length-1]){e.preventDefault();items[0].focus()}
 }
});
const particles=[],burst=[];
let seed=1723;
const random=()=>{seed=seed*16807%2147483647;return seed};
for(let n=0;n<62;n++)particles.push({x:random()*430,y:70+random()*639,r:.5+random()*1.5,ph:random()*7,up:2.7+random()*6.6});
function glint(x,y,r,alpha,cyan=false){
 ctx.globalAlpha=alpha;ctx.fillStyle=cyan?'#b4f8ff':'#ffe19b';
 ctx.beginPath();ctx.arc(x,y,r*2.5,0,Math.PI*2);ctx.globalAlpha=alpha*.12;ctx.fill();
 ctx.globalAlpha=alpha;ctx.beginPath();
 ctx.moveTo(x,y-r*2.2);ctx.lineTo(x+r*.36,y-r*.33);ctx.lineTo(x+r*1.65,y);ctx.lineTo(x+r*.39,y+r*.39);ctx.lineTo(x,y+r*2);ctx.lineTo(x-r*.35,y+r*.42);ctx.lineTo(x-r*1.65,y);ctx.lineTo(x-r*.35,y-r*.37);ctx.closePath();ctx.fill();
}
let frameId=0,last=0;
function frame(stamp){
 if(document.hidden||!detail.hidden)return;
 const still=staticView(),t=still?1.7:stamp*.001;
 if(!still)frameId=requestAnimationFrame(frame);
 if(!still&&stamp-last<(burst.length||animating?30:48))return;
 const dt=Math.min(.09,(stamp-last)*.001);last=stamp;
 ctx.clearRect(0,0,430,932);
 ctx.globalCompositeOperation='lighter';
 for(const [i,p]of particles.entries()){
  let y=66+(p.y-66+660-((p.up*t)%660))%660;
  let a=.57+.43*Math.cos(t*1.5+p.ph);
  glint(p.x+8*Math.sin(t*.32+p.ph),y,p.r,a*.7,i%3===0);
 }
 const drift=(t+2.7)%9.5;
 if(drift<1.6){
  const u=drift/1.6;
  const x=394-382*u,y=94+161*u;
  const a=Math.sin(u*Math.PI)**1.65;
  const grad=ctx.createLinearGradient(x,y,x+64,y-27);
  grad.addColorStop(0,'#ffdea4');grad.addColorStop(1,'#eed5ff00');
  ctx.globalAlpha=a;ctx.strokeStyle=grad;ctx.lineWidth=1.5;ctx.beginPath();
  ctx.moveTo(x,y);ctx.lineTo(x+64,y-27);ctx.stroke();glint(x,y,2.1,a);
 }
 for(let i=0;i<16;i++){
  const f=(t*.32+i*.177)%1;
  const x=312+(i%5)*10-15*f;
  ctx.globalAlpha=Math.sin(f*Math.PI)*.17;ctx.strokeStyle='#c2fbff';ctx.lineWidth=1.1;
  ctx.beginPath();ctx.moveTo(x,470+114*f);ctx.lineTo(x-1.6,479+114*f);ctx.stroke();
 }
 for(let i=0;i<Math.min(4,progress);i++){
  const samples=scenic[i];
  for(let n=0;n<4;n++){
   const k=(t*.165+n*.25+i*.12)%1;if(k<.17||k>.81)continue;
   const q=samples[Math.floor(k*199)];glint(q.x,q.y,(n===0?3.5:2.1),.98);
  }
 }
 if(animating){
  const a=animating,v=Math.min(1,Math.max(0,(stamp-a.start-160)/1140)),k=v*v*(3-2*v);
  a.glow.style.strokeDashoffset=a.fill.style.strokeDashoffset=a.len*(1-k);
  const p=a.path.getPointAtLength(k*a.len);
  glint(p.x,p.y,9,1);
  if(k===1||still)commit(a.i);
 }
 for(let i=burst.length-1;i>=0;i--){
  const p=burst[i];p.t+=dt;
  if(p.t>=p.ttl){burst.splice(i,1);continue}
  glint(p.x+p.vx*p.t,p.y+p.vy*p.t+37*p.t*p.t,p.r*(1-p.t/p.ttl*.7),1-p.t/p.ttl,i%2);
 }
}
function pauseChanged(){
 cancelAnimationFrame(frameId);
 stage.toggleAttribute('data-static',staticView());stage.toggleAttribute('data-paused',document.hidden);
 if(!document.hidden)frame(performance.now());
}
document.addEventListener('visibilitychange',pauseChanged);
if(reduced.addEventListener)reduced.addEventListener('change',pauseChanged);
drawMap();pauseChanged();
})();
