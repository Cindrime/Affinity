
'use strict'
const $ = id=>document.getElementById(id)
const stage=$('stage'), TAU=Math.PI*2
const poster=new URLSearchParams(location.search).get('poster')==='1'
const reduced=matchMedia('(prefers-reduced-motion: reduce)')
const calm=()=>poster||reduced.matches||new URLSearchParams(location.search).has('quiet')
const players=[
 ['Lina','volpe',310,'#ffb286','#ff6f54'],
 ['Tu','lupo_argento',200,'#ffe39a','#ffbd4f'],
 ['Bea','gatta_astronauta',360,'#ffabe5','#f74fc1'],
 ['Teo','drago',230,'#81f1ff','#22dff9']
]
import {script} from '../quiz.js';
let question=0,mode='guess',start=0,won=false,lead=0,clock=0,stamp=0,frame=0,W,H,mobile=false,choice=0
const tint=['#efaaff','#ffdf9a','#a4f5ff','#fffceb']
const graph=id=>$(id).getContext('2d')
const burst=graph('burst'),sky=graph('stars')
function prng(n){let u=Math.sin(n*70.51+23.31)*54237;return u-Math.floor(u)}
function disk(c,x,y,rx,ry,fill,line,width=1,angle=0){
 c.beginPath();c.ellipse(x,y,rx,ry,angle,0,TAU)
 if(fill){c.fillStyle=fill;c.fill()}
 if(line){c.lineWidth=width;c.strokeStyle=line;c.stroke()}
}
function band(c,x0,y0,x1,y1,stops){
 const g=c.createLinearGradient(x0,y0,x1,y1)
 stops.forEach(([p,col])=>g.addColorStop(p,col))
 return g
}
function shine(c,x,y,r,tint,h=1){
 c.save();c.translate(x,y);c.scale(1,h)
 const g=c.createRadialGradient(0,0,0,0,0,r)
 g.addColorStop(0,tint);g.addColorStop(1,tint.slice(0,7)+'00');c.fillStyle=g;c.fillRect(-r,-r,r*2,r*2);c.restore()
}
function glint(c,x,y,col,r){
 shine(c,x,y,2*r,col+'66')
 c.beginPath();c.moveTo(x,y-r);c.quadraticCurveTo(x,y,x+r*.8,y);c.quadraticCurveTo(x,y,x,y+r);c.quadraticCurveTo(x,y,x-r*.8,y);c.quadraticCurveTo(x,y,x,y-r); c.fillStyle=col;c.fill()
}
function cylinder(c,x,y,r,h,ry,fill,top,edge,stroke=1){
 c.beginPath();c.ellipse(x,y+h,r,ry,0,0,Math.PI);c.lineTo(x-r,y);c.ellipse(x,y,r,ry,0,Math.PI,0,true);c.closePath()
 c.fillStyle=fill;c.fill()
 if(edge){c.lineWidth=stroke;c.strokeStyle=edge;c.stroke()}
 disk(c,x,y,r,ry,top,edge,stroke)
}
function podium(p){
 const c=p.surface.getContext('2d'),x=177,light=p.color,tone=p.tone
 c.setTransform(2,0,0,2,0,0);c.clearRect(0,0,354,478)
 const gold=band(c,36,0,318,0,[[0,'#65310c'],[.11,'#ffd899'],[.18,'#fff0c1'],[.28,'#79441d'],[.4,'#db9241'],[.63,'#fff2c9'],[.7,'#c1823c'],[.89,'#6d3112'],[.96,'#ffda88'],[1,'#88552d']])
 const base=band(c,43,0,311,0,[[0,'#120f26'],[.09,'#444365'],[.17,'#171632'],[.33,'#0e122d'],[.54,'#31385a'],[.76,'#16142f'],[.89,'#341d48'],[1,'#080723']])
 const glass=band(c,55,0,299,0,[[0,'#100d27'],[.03,tone],[.055,'#140f35'],[.11,'#3b3e62'],[.18,'#1f2648'],[.43,'#131429'],[.63,'#17132f'],[.88,'#2c2851'],[.95,'#16102d'],[.977,tone],[1,'#18112d']])
 shine(c,x,333,178,'#040010fa',.33)
 shine(c,x,357,155,tone+'ce',.21)
 cylinder(c,x,321,151,14,30,base,'#14112b','#030520',2)
 cylinder(c,x,321,150,6,28,gold,'#1b213d','#ffe1b8')
 cylinder(c,x,307,142,10,27,base,'#14142e','#79758a')
 cylinder(c,x,305,141,7,26,tone,base,light,2)
 cylinder(c,x,298,137,8,26,gold,base,'#29153a')
 cylinder(c,x,177,122,128,22,glass,'#17152a',gold,2.4)
 for(let s of [-1,1]){
  const g=c.createLinearGradient(0,178,0,333);g.addColorStop(0,light+'bb');g.addColorStop(.51,tone+'55');g.addColorStop(1,light+'bb')
  c.beginPath();c.moveTo(x+s*99,188);c.lineTo(x+s*92,296);c.lineTo(x+s*68,327);c.lineTo(x+s*109,321);c.lineTo(x+s*109,184);c.closePath();c.fillStyle=g;c.fill();c.strokeStyle=gold;c.lineWidth=1.5;c.stroke()
  for(let k=0;k<8;k++){const a=100-k*2;disk(c,x+s*a,214+k*12,1.8,2.3,light)}
  shine(c,x+s*116,244,10,tone+'99',7)
 }
 shine(c,x,200,94,tone+'66',.68)
 disk(c,x,192,87,16,tone+'19')
 glint(c,x,313,light,9)
 cylinder(c,x,166,135,14,23,base,'#191a3a',gold,2)
 cylinder(c,x,166,135,6,23,tone,'#34385b',light,1.6)
 cylinder(c,x,155,140,11,23,gold,'#12162c','#fff0bc',1.8)
 disk(c,x,152,125,18,'#1a1730',tone,2.2)
 disk(c,x,150,86,14,tone+'66',light,1.7)
 shine(c,x,150,119,tone,.25)
 shine(c,x,69,116,tone+'9c',.85)
 const halo=band(c,100,0,212,159,[[0,light],[.25,'#ffffff'],[.47,tone],[.63,'#865820'],[.79,'#fff7dd'],[1,tone]])
 disk(c,x,81,75,75,'#1a1b37',halo,3.8)
 disk(c,x,81,80,80,null,light+'90',1.2)
 c.save()
 disk(c,x,81,72.5,72.5);c.clip()
 if(p.img.naturalWidth)c.drawImage(p.img,x-74,7,148,148)
 c.restore()
 const orbits=band(c,74,134,281,34,[[0,tone+'00'],[.17,light+'ad'],[.47,light+'00'],[.83,light],[1,tone+'00']])
 disk(c,x,81,111,34,null,orbits,1.6,-.38)
 glint(c,x-62,40,'#ffffff',11)
 glint(c,x+88,29,light,9)
 glint(c,x+76,187,'#fff8dd',12)
 shine(c,x-80,177,50,'#fff3d4c0',.045)
 shine(c,x+70,333,48,'#fff3d494',.037)
 // The mirror starts on the floor, fading towards the viewer.
 c.save();c.translate(0,724);c.scale(1,-1);c.globalAlpha=.42
 c.drawImage(p.surface,0,0,708,724,0,0,354,362);c.restore()
 c.save();c.globalCompositeOperation='destination-in'
 c.fillStyle=band(c,0,0,0,478,[[0,'#fff'],[.76,'#fff'],[.83,'#ffffff8e'],[1,'#ffffff00']]);c.fillRect(0,0,354,478);c.restore()
}
const cast=players.map(([name,file,score,color,tone])=>{
 const node=document.createElement('div')
 node.className='podium';node.style.setProperty('--glow',color)
 node.innerHTML='<canvas aria-hidden="true" width="708" height="956"></canvas><div class="pname">'+name+'</div><div class="pts">'+score+'</div><div class="bonus"></div>'
 $('cast').append(node)
 const img=new Image()
 const p={node,img,name,score,color,tone,surface:node.firstElementChild,pts:node.querySelector('.pts'),bonus:node.lastElementChild}
 img.onload=()=>podium(p)
 img.src='avatar_'+file+'.webp'
 podium(p)
 return p
})
const cup=new Image();cup.src='coppa_party_oro.webp';cup.className='cup';cup.alt='Primo posto'
function atmosphere(){
 sky.clearRect(0,0,W,H)
 for(let n=0;n<340;n++){
  let x=prng(n*4)*W,y=prng(n*4+1)*H*.71,r=prng(n*4+2)
  sky.globalAlpha=.17+.83*prng(4*n+3)
  if(r>.925)glint(sky,x,y,tint[n%4],(r-.925)*114+3)
  else disk(sky,x,y,.37+1.5*r,.37+1.5*r,tint[n%4])
 }
 sky.globalAlpha=1
 const x=W/2,y=mobile?523:480
 sky.save()
 sky.translate(x,y); sky.scale(mobile?.76:1.55,1)
 for(const r of [456,473,496]){
  sky.beginPath();sky.ellipse(0,0,r,r*.936,0,Math.PI,TAU)
  sky.lineWidth=1.3;sky.strokeStyle=band(sky,-r,0,r,0,[[0,'#ffeab200'],[.21,'#ffd391a6'],[.35,'#ffd5a021'],[.42,'#ffd5a000'],[.58,'#ffd5a000'],[.65,'#ffd5a021'],[.79,'#ffd391aa'],[1,'#ffe0a300']]);sky.stroke()
 }
 for(let i=0;i<129;i++){
  const a=i/128*Math.PI
  sky.globalAlpha=.69*Math.abs(Math.cos(a))**1.5
  const p=Math.cos(a),q=-Math.sin(a)
  sky.beginPath();sky.moveTo(476*p,446*q);sky.lineTo((i%8===0?492:483)*p,(i%8===0?460:452)*q);sky.strokeStyle='#ffdd91';sky.stroke()
  if(i%8===0){disk(sky,475*p,444*q,5,7,'#fff3bd');shine(sky,475*p,444*q,14,'#ffd396b4')}
 }
 sky.restore()
}
for(const s of [-1,1]){
 for(const [x,a,b,t,d] of [[5,15,32,'#59e4ff',-.3],[14,-3,19,'#ff61d7',-1.6],[23,-16,-31,'#af87ff',-3.1],[30,-17,-30,'#ffe8ab',-.7]]){
  const pos=s===1?x:100-x
  const vars='--x:'+pos+'%;--tone:'+t+';--a:'+(-s*a)+'deg;--b:'+(-s*b)+'deg;--d:'+d+'s'
  $('lamps').insertAdjacentHTML('beforeend','<div class="spot" style="'+vars+'"></div><div class="flood" style="'+vars+'"></div>')
 }
}
function resize(){
 mobile=innerWidth<innerHeight*1.12
 W=mobile?820:1600; H=mobile?Math.max(1440,Math.min(1820,Math.round(W*innerHeight/innerWidth))):900
 stage.style.height=H+'px'
 stage.style.setProperty('--pad',Math.max(0,H-1440)+'px')
 stage.classList.toggle('mobile',mobile)
 stage.style.setProperty('--zoom',Math.min(innerWidth/W,innerHeight/H))
 for(const c of [burst,sky]){c.canvas.width=W;c.canvas.height=H}
 const d=H-1440
 const layouts=mobile?[[224,334+d*.37],[596,334+d*.37],[224,680+d*.58],[596,680+d*.58]]:[[279,244],[624,284],[976,284],[1321,244]]
 cast.forEach((p,i)=>{
  const [x,y]=layouts[i]
  p.x=x;p.y=y
  p.node.style.setProperty('--x',x+'px');p.node.style.setProperty('--y',y+'px')
 })
 atmosphere()
}
resize()
addEventListener('resize',resize)

function title(a,b,tag='Gran finale',sub=''){
 $('tag').textContent=tag
 $('question').replaceChildren(document.createTextNode(a))
 if(b)$('question').append(document.createElement('br'),document.createTextNode(b))
 $('subtitle').textContent=sub
}
function points(i,value){
 const s=String(Math.round(value));if(cast[i].pts.textContent!==s)cast[i].pts.textContent=s
}
function pose(i){
 lead=i
 const face=cast[i]||null
 cast.forEach((p,j)=>{
  p.node.classList.toggle('active',i===j)
  p.node.classList.toggle('mute',!!face&&i!==j)
 })
 const x=face&&!mobile?(i===0?102:49):0
 $('arena').style.transform=face?'translateX('+x*.24+'px) scale(1.09)':''
 $('cast').style.transform=face&&!mobile?'translateX('+x+'px) scale(1.05)':''
}
function begin(){
 mode='guess';choice=0;broadcast()
 stage.classList.remove('win')
 const [a,b,o]=script[question]
 title(a,b)
 $('hint').textContent='Scegli una risposta per tentare il sorpasso'
 $('answers').replaceChildren()
 for(let j=0;j<3;j++){
  const btn=document.createElement('button');btn.type='button'
  btn.innerHTML='<b>'+'ABC'[j]+'</b><span>'+o[j]+'</span>'
  btn.addEventListener('focus',()=>choice=j)
  btn.onclick=()=>guess(j)
  $('answers').append(btn)
 }
 cup.remove()
 for(const [j,p] of cast.entries()){points(j,p.score);p.bonus.textContent=''}
 pose(-1)
 restart()
}
function again(){
 question=(question+1)%script.length
 begin()
}
let revealEnd;
function guess(i){
 if(mode!=='guess'||poster)return
 clearTimeout(revealEnd);revealEnd=setTimeout(()=>{if(mode==='show')reveal(2)},2200);
 mode='show';start=clock;won=i===script[question][3];broadcast()
 for(const [j,btn] of Object.entries($('answers').children)){
  btn.disabled=true;btn.classList.toggle('chosen',+j===i);btn.classList.toggle('right',+j===script[question][3])
 }
 title('Lina passa in testa!',null,'Primo sorpasso')
 $('hint').textContent=won?'Hai indovinato!':'Questa volta ti è sfuggita…'
 pose(0)
 cast[0].bonus.textContent='+100'
 if(calm()||document.hidden)reveal(2)
 else restart()
}
function reveal(sec){
 const t=Math.min(1,sec*1.72)
 const k=Math.max(0,Math.min(1,(sec-.78)*1.27))
 points(0,310+100*t)
 if(won)points(1,200+300*k)
 if(sec>.61&&$('tag').textContent==='Primo sorpasso'){
  const item=script[question]
  title(item[2][item[3]],null,'La risposta esatta',won?'Hai indovinato!':'Lina ha risposto prima degli altri.')
 }
 if(won&&sec>=.78&&lead!==1){
  pose(1);cast[1].bonus.textContent='+300';cast[0].bonus.textContent=''
 }
 if(sec>=1.88){
  mode='end';start=clock;stage.classList.add('win');broadcast();parent.postMessage({festa:won?'win':'end'},location.origin)
  const item=script[question]
  const win=cast[won?1:0]
  win.node.append(cup)
  title(won?'Hai vinto!':'Vince Lina!',null,won?'Sorpasso perfetto':'La classifica finale','Risposta esatta　·　'+item[2][item[3]])
  $('answers').innerHTML='<button class="again" type="button"><svg aria-hidden="true" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M3 11a9 9 0 1 1 2.7 7M3 4v7h7"/></svg>Rivincita</button>'
  const btn=$('answers').firstElementChild
  btn.onclick=again
  $('hint').textContent=won?'Dall’ultimo al primo posto con 500 punti.':'La prossima parola potrebbe essere la tua.'
  if(!calm()&&document.body.matches(':focus-visible'))btn.focus({preventScroll:true})
 }
}
function draw(t){
 burst.clearRect(0,0,W,H)
 if(calm())return
 if(mode==='end'&&t-start<5.5){
  const u=t-start
  for(let n=0;n<169;n++){
   const age=u-.0026*n
   if(age<=0)continue
   const x0=prng(4*n),y0=prng(4*n+1),k=prng(4*n+2),g=prng(4*n+3),sgn=n%2===0?1:-1
   const x=W*(.5-sgn*.48+sgn*.28*(.1+x0)*age)+14*Math.sin(n+age*7)
   const y=H*(.78-age*(.61+.82*y0)+.34*age*age)
   if(x<0||x>W||y<0||y>H)continue
   burst.save();burst.translate(x,y);burst.rotate(age*6+k*17);burst.fillStyle=tint[n%4]
   burst.fillRect(-6,-3,14*Math.cos(age*7+g*1.5),4+6*x0);burst.restore()
  }
  for(const s of [-1,1]){
   for(let b=0;b<3;b++){
    const age=u-b*1.38-.2-(s>0?.25:0)
    if(age<0||age>1.3)continue
    burst.globalAlpha=1-age/1.3
    for(let n=0;n<48;n++){
     const a=n/48*TAU,r=(12+age*(195-age*58))*(1+prng(n*4)*.26)
     const x=W*(.5+s*(.36+.043*Math.sin(13*b)))+Math.cos(a)*r,y=H*(.19+.078*Math.sin(33*b))+Math.sin(a)*r+age*age*68
     glint(burst,x,y,tint[(b+1)%4],5+prng(n)*5)
    }
   }
  }
  burst.globalAlpha=1
 }
 for(let n=0;n<38;n++){
  let age=(t*.18+prng(n*7))%1
  const side=n%2===0?1:-1
  const x=W*(.5+side*(.21+prng(4*n)*.3)) + Math.sin(age*7+n)*16,y=(1-age)*H*.76
  burst.globalAlpha=.6*Math.sin(age*Math.PI)
  glint(burst,x,y,tint[n%4],3+prng(n)*7)
 }
 burst.globalAlpha=1
 const bpm=.5+.5*Math.cos(t*TAU*2)
 for(let j=0;j<4;j++){
  const x=cast[j].x,y=cast[j].y
  if(lead!==-1||mobile)continue
  burst.globalAlpha=.23+.30*bpm
  shine(burst,x,y+340,122,cast[j].tone,.06)
 }
 burst.globalAlpha=1
}
function loop(ms){
 if(document.hidden||calm())return
 if(!stamp||ms-stamp>32){
  clock+=stamp?Math.min(.1,(ms-stamp)/1000):0
  stamp=ms
  if(mode==='show')reveal(clock-start)
  draw(clock)
 }
 frame=requestAnimationFrame(loop)
}
function restart(){
 cancelAnimationFrame(frame);stamp=0
 stage.classList.toggle('frozen',document.hidden||calm())
 if((calm()||document.hidden)&&mode==='show')reveal(2)
 draw(clock)
 if(!document.hidden&&!calm())frame=requestAnimationFrame(loop)
}
document.addEventListener('visibilitychange',restart)
if(reduced.addEventListener)reduced.addEventListener('change',restart)
addEventListener('keydown',e=>{
 if(e.altKey||e.ctrlKey||e.metaKey||e.repeat||poster)return
 const k=e.key.toLowerCase(),enter=['enter',' '].includes(k)
 if(mode==='guess'){
  const n='abc'.indexOf(k),m='123'.indexOf(k)
  if(k.startsWith('arrow')){
   const dir=k==='arrowright'||k==='arrowdown'?1:2
   choice=document.activeElement.tagName==='BUTTON'?(choice+dir)%3:0
   $('answers').children[choice].focus({preventScroll:true})
  }else if(enter)guess(choice)
  else if(n>=0||m>=0)guess(Math.max(n,m))
  else return
 }else if(mode==='end'&&(enter||k==='r'))again()
 else return
 e.preventDefault();e.stopPropagation()
})
const live=typeof BroadcastChannel==='function'?new BroadcastChannel('celestial.party.live'):null;
const id=Math.random().toString(36).slice(2);
function broadcast(){
 if(live)live.postMessage({id,question,mode,won});
}
if(live)live.onmessage=({data})=>{
 if(data.ask)broadcast();
 if(data.id!==id||data.question!==question)return;
 if(mode==='end'&&data.again)again();
 else if(mode==='guess'&&[0,1,2].includes(data.pick))guess(data.pick)
};
window.addEventListener('pagehide',()=>{live?.postMessage({id,bye:true});live?.close()},{once:true});
begin()

