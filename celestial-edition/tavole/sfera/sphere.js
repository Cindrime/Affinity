'use strict';
const poster = new URLSearchParams(location.search).has('poster');
const reduced = matchMedia('(prefers-reduced-motion: reduce)');
const orb = (()=>{
 const screen=document.querySelector('#sky'),scene=screen.getContext('2d',{alpha:true});
 const pi=Math.PI,tau=2*pi,sin=Math.sin,cos=Math.cos,rad=131;
 const ratio=poster?2:Math.min(devicePixelRatio,1.8);
 screen.width=Math.round(430*ratio);screen.height=Math.round(376*ratio);
 scene.setTransform(ratio,0,0,ratio,215*ratio,188*ratio);
 let inFrame=true,actionAt=performance.now();
 let seed=420;function rand(){seed=(1664525*seed+1013904223)>>>0;return seed/4294967296}
 function buffer(size){const c=document.createElement('canvas');c.width=c.height=size;return c.getContext('2d')}
 function grad(g,colors){colors.forEach((v,i)=>g.addColorStop(i/(colors.length-1),v));return g}
 function disc(ctx,x,y,r,col){ctx.beginPath();ctx.arc(x,y,r,0,tau);ctx.fillStyle=col;ctx.fill()}
 function flare(ctx,x,y,size,color){
  ctx.fillStyle=color;ctx.beginPath();ctx.moveTo(x,y-size);const k=size*.14;
  ctx.quadraticCurveTo(x+k,y-k,x+size*.7,y);ctx.quadraticCurveTo(x+k,y+k,x,y+size);
  ctx.quadraticCurveTo(x-k,y+k,x-size*.7,y);ctx.quadraticCurveTo(x-k,y-k,x,y-size);ctx.fill()
 }
 function line(ctx,rx,ry,angle,start,end,color,width=1){
  ctx.beginPath();ctx.ellipse(0,0,rx,ry,angle,start,end);ctx.lineWidth=width;ctx.strokeStyle=color;ctx.stroke()
 }
 function sprite(c){const t=buffer(96);let g=t.createRadialGradient(48,48,0,48,48,48);g.addColorStop(0,'#ffffff');g.addColorStop(.075,c+'c8');g.addColorStop(.24,c+'55');g.addColorStop(1,c+'00');disc(t,48,48,48,g);return t.canvas}
 const gold=sprite('#ffad45'),blue=sprite('#50ceff'),orchid=sprite('#ab68ff');
 function dot(ctx,s,x,y,r){ctx.drawImage(s,x-r,y-r,r*2,r*2)}
 const palettes=[
  ['#7ce4ff','#2e75e3','#4737ad'],['#9bfbe6','#148dd2','#654fc4'],
  ['#dbc0ff','#8658f0','#6045ad'],['#ffb1d5','#e850a4','#6644b2'],
  ['#ffe19a','#ff931c','#974276'],['#fff5b4','#ffc650','#fc883b']];
 let theme=0,win=false,start=0,pulse=0,t=0,last=0,raf=0,spin=0,held=false,azimuth=0,tilt=0,turn=0,live=true;
 let glow=sprite(palettes[0][0]);
 const amethyst=buffer(540),specular=buffer(540),layer=buffer(540);
 let reflection=false;
 function refract(){
  const env=buffer(768), img=document.getElementById('arena');
  if(!img.naturalWidth)return;
  env.drawImage(img,0,0,768,768);
  const texture=env.getImageData(0,0,768,768).data, pix=amethyst.createImageData(540,540);
  // Ray-sphere intersection, Snell refraction and sky reflection baked only once.
  for(let y=0;y<540;y++)for(let x=0;x<540;x++){
   const a=(x-269.5)/269.5,b=(y-269.5)/269.5,r=a*a+b*b;
   if(r>1)continue;
   const z=Math.sqrt(1-r),eta=.72,m=eta*z-Math.sqrt(1-eta*eta*r),fres=.035+.965*(1-z)**4;
   const u=384+a*(318+m*172),v=274+b*(314+m*166);
   const p=((v|0)*768+(u|0))*4,q=((Math.floor(383+378*b*z*2))*768+Math.floor(384+a*z*754))*4;
   const j=(x+y*540)*4;
   for(let k=0;k<3;k++){
    const c=texture[p+k],s=texture[q+k]||0;
    pix.data[j+k]=Math.min(255,(12+k*7)+c*(.20+r*.32)+s*(fres*1.1+r*.22)+fres*44)
   }
   pix.data[j+3]=255
  }
  amethyst.putImageData(pix,0,0);reflection=true;render()
 }
 function shell(){
  const h=specular,c=palettes[theme];
  h.setTransform(1,0,0,1,0,0);h.clearRect(0,0,540,540);h.setTransform(2,0,0,2,270,270);
  let edge=h.createRadialGradient(0,0,0,0,0,rad);
  [[0,'#071032cc'],[.32,'#09092685'],[.54,'#11103320'],[.72,'#09092807'],[.868,'#10123377'],[.93,c[0]+'34'],[.957,'#13102d9f'],[.98,'#a1f3ff68'],[1,'#ffffffc0']].forEach(([a,b])=>edge.addColorStop(a,b));disc(h,0,0,rad,edge);
  h.save();h.beginPath();h.arc(0,0,rad,0,tau);h.clip();h.globalCompositeOperation='screen';
  h.translate(-46,-89);h.rotate(-.43);h.scale(1,.34);
  let g=grad(h.createRadialGradient(0,0,0,0,0,81),['#ffffffaa','#edf5ff54','#c7e4ff00']);disc(h,0,0,81,g);h.restore();
  h.save();h.rotate(-.39);h.translate(0,-98);h.scale(1,.43);
  const band=grad(h.createLinearGradient(-68,-8,68,8),['#fff0','#fdfbff32','#fff1','#fff0']);
  disc(h,0,0,69,band);h.restore();
  const rim=grad(h.createLinearGradient(-110,-90,105,98),['#f5f9ffff',c[0]+'dd','#fff3','#fdf9db','#ffbc7bcc']);
  line(h,rad-.7,rad-.7,0,0,tau,rim,1.3);line(h,rad-4,rad-4,0,0,tau,rim,.4);
  function glint(r,z0,z1,a,width){
   const f=h.createLinearGradient(r*cos(z0),r*sin(z0),r*cos(z1),r*sin(z1));
   grad(f,['#fff0',a,'#fff0']);line(h,r,r,0,z0,z1,f,width)
  }
  glint(125,3.54,4.78,'#fffcedee',3.3);glint(119,3.76,4.44,'#ffffffbf',1.8);
  glint(115,3.94,4.61,'#fffefe96',.9);glint(122,.15,1.32,'#ffecb7ee',3.1);glint(118,.3,1.44,'#ffda78bc',1.1);
  glint(127,1.75,3.31,c[0]+'ed',2.2);glint(126,5.25,6.27,'#b5e3ffe2',2);
  h.globalCompositeOperation='lighter';dot(h,blue,-79,-99,36);dot(h,gold,87,94,29);
  dot(h,glow,113,-57,16);flare(h,-79,-99,12,'#fffbdd');flare(h,87,94,5,'#fffcef');
  glow=sprite(c[0]);
  const b=layer;b.setTransform(1,0,0,1,0,0);b.clearRect(0,0,540,540);b.setTransform(2,0,0,2,270,270);
  const bg=b.createRadialGradient(0,7,0,0,0,rad);[[0,'#000123b0'],[.44,'#1d14406b'],[.73,c[2]+'82'],[.96,c[1]+'55'],[1,'#080e28a8']].forEach(([a,v])=>bg.addColorStop(a,v));disc(b,0,0,rad,bg)
 }
 const pts=Array.from({length:1050},(_,i)=>{
  const radius=18+108*Math.sqrt(rand()),rot=i%3*tau/3+radius*.036+rand()**1.5*.62;
  return {x:cos(rot)*radius,y:sin(rot)*radius,z:(rand()-.5)*(28+radius*.063),r:.15+rand()**4*.99,seed:rand()*8,s:rand(),alpha:.4+rand()*.6}
 });
 const field=Array.from({length:116},(_,i)=>({x:rand()*426-213,y:rand()*351-176,a:rand()*tau,s:rand(),r:rand()}));
 const rings=[[198,81,-.356,.86,0,1],[176,86,.378,.42,.3,-1],[160,103,-.8,.24,.31,1]];
 const ink=scene.createLinearGradient(-198,2,198,30);
 grad(ink,['#77e7ff','#bde8ff75','#ffe097','#fff3be8c','#ffda82']);
 function paths(front){
   rings.forEach(([rx,ry,ang,opacity,offset,sign],j)=>{
    scene.globalAlpha=opacity;line(scene,rx,ry,ang,front?0:pi,front?pi:tau,ink,1-j*.15);
    if(!j){scene.globalAlpha=.38;line(scene,rx+2.6,ry+3.1,ang,front?.12:3.37,front?2.45:5.82,ink,.5)}
    for(let i=0;i<4;i++){
     let a=t*.22*sign+offset+spin+i*pi*.5-.25;
     if((sin(a)>0)!==front) continue;
     const x=cos(ang)*rx*cos(a)-sin(ang)*ry*sin(a),y=sin(ang)*rx*cos(a)+cos(ang)*ry*sin(a);
     scene.globalAlpha=Math.min(1,opacity*1.61);
     const z=i===0?1.12:.52;
     dot(scene,j===1?blue:gold,x,y,z*19);
     disc(scene,x,y,z*2.7,j===1?'#deffff':'#fff8d5');
     if(i===0)flare(scene,x,y,8,'#fffbe5')
    }
   });scene.globalAlpha=1
 }
 function galaxy(){
   const c=palettes[theme],a=t*.067+spin,rot=-.48+.12*sin(t*.4)+tilt*.3,pitch=.5+.12*sin(t*.43)+tilt*.28;
   const ca=cos(a),sa=sin(a),cx=cos(pitch),sx=sin(pitch);
   scene.save();scene.beginPath();scene.arc(0,0,rad-2,0,tau);scene.clip();scene.rotate(rot);
   scene.globalCompositeOperation='lighter';
   for(let i=0;i<pts.length;i++){
    const p=pts[i],x=p.x*ca-p.y*sa,b=p.y*ca+p.x*sa,y=b*sx+p.z*cx,z=b*cx-p.z*sx;
    const persp=(1+.09*(x*x+y*y)/(rad*rad))*355/(366-z),ox=x*persp,oy=y*persp;
    const h=i%5?glow:i%3===0?gold:orchid;
    const w=1+.8*sin(p.seed+t*1.7);
    if(i%7===0){scene.globalAlpha=.11;dot(scene,h,ox,oy,p.s*26+10)}
    scene.globalAlpha=Math.min(1,p.alpha*(.72+.35*w)*(.91+z/325));
    const r=p.r*persp;
    if(r>.72){dot(scene,h,ox,oy,5.75*r);if(r>1.16)flare(scene,ox,oy,4*r,'#fffbe4')}
    else{scene.fillStyle=i%4?c[0]:'#fff9dd';scene.fillRect(ox,oy,r*1.74,r*1.74)}
   }
   scene.globalAlpha=.44;dot(scene,glow,27+68*cos(a),10+63*sin(a+.45),112);
   scene.globalAlpha=.46;dot(scene,theme>=3?gold:orchid,-71,-44,93);
   scene.restore();
 }
 const bursts=Array.from({length:112},()=>[rand()*tau,rand(),rand()]);
 function render(){
  scene.clearRect(-215,-188,430,376);const c=palettes[theme];
  for(const p of field){
   scene.globalAlpha=.4+p.s*(.32+.25*sin(p.a+t*1.2));
   let y=p.y+sin(t*.72+p.a)*4;
   if(p.r>.96){dot(scene,gold,p.x,y,14);flare(scene,p.x,y,7,'#fff3c2')}
   else disc(scene,p.x,y,.4+p.r*.6,p.r>.5?'#ffe9b7':'#aff2ff')
  }
  scene.globalAlpha=1;
  scene.save();scene.globalCompositeOperation='lighter';
  let halo=scene.createRadialGradient(0,0,105,0,0,184);
  grad(halo,[c[0]+'a2',c[1]+'42',c[1]+'00']);disc(scene,0,0,184,halo);
  scene.restore();
  paths(false);
  line(scene,138,138,0,0,tau,'#ffe2a190',.74);line(scene,142,142,0,0,tau,'#fff0ae49',.7);
  for(let j=0;j<100;j++){
    const angle=j*tau/100+t*.018;
    const major=j%5===0;
    const len=major?5:2;
    scene.strokeStyle=major?'#ffe3a2aa':'#ffe3a280';scene.lineWidth=major?.9:.6;scene.beginPath();scene.moveTo(143*cos(angle),143*sin(angle));scene.lineTo((143+len)*cos(angle),(143+len)*sin(angle));scene.stroke()
  }
  if(reflection)scene.drawImage(amethyst.canvas,-131,-131,262,262);else disc(scene,0,0,131,'#191536');
  scene.drawImage(layer.canvas,-135,-135,270,270);galaxy();
  scene.drawImage(specular.canvas,-135,-135,270,270);paths(true);
  for(let j=0;j<4;j++){
   const a=pi*.5*j;
   const x=cos(a)*140,y=sin(a)*140;
   dot(scene,gold,x,y,18);
   flare(scene,x,y,j%2?10:7,'#fff4c3');
  }
  if(pulse>0){
   const v=1-pulse;
   scene.save();scene.globalCompositeOperation='lighter';
   scene.globalAlpha=.68*pulse;line(scene,110+85*v,110+85*v,0,0,tau,c[0],1.3);
   for(let i=0;i<(win?112:38);i++){
    const [a,k,l]=bursts[i],r=66+(1-pulse**2)*(40+k*114);
    const x=r*cos(a),y=r*sin(a)+(win?43*v*v:4*v*v);
    dot(scene,win?gold:glow,x,y,7+12*l);flare(scene,x,y,1+6*l,'#fffecc');
   }scene.restore()
  }
 }
 function update(stamp){
  raf=0;if(!live||!inFrame||document.hidden||poster||reduced.matches)return;
  const period=held||stamp-actionAt<3000?33:stamp-actionAt<15000?48:80;
  if(stamp-last>=period){
   const dt=Math.min(.09,(stamp-last)/1000);last=stamp;t+=dt;
   if(!held){turn*=.96;spin+=turn;tilt*=.935}
   pulse=Math.max(0,pulse-dt/(win?2.3:1));render()
  }
  raf=requestAnimationFrame(update)
 }
 function resume(){if(!raf&&live&&inFrame&&!poster&&!reduced.matches&&!document.hidden)raf=requestAnimationFrame(update)}
 screen.onpointerdown=e=>{actionAt=performance.now();held=true;azimuth=e.clientX;screen.setPointerCapture(e.pointerId)};
 screen.onpointermove=e=>{if(held){turn=Math.max(-.12,Math.min(.12,(e.clientX-azimuth)*.009));spin+=turn*2;azimuth=e.clientX;const b=screen.getBoundingClientRect();tilt=(e.clientY-b.top)/b.height-.5;if(reduced.matches)render()}};
 screen.onlostpointercapture=()=>{held=false};screen.onpointercancel=()=>{held=false};
 document.addEventListener('visibilitychange',resume);
 if('IntersectionObserver' in window){
  const observer=new IntersectionObserver(entries=>{inFrame=entries[0].isIntersecting;resume()});
  observer.observe(screen)
 }
 const motion=()=>{pulse=0;render();resume()};
 if(reduced.addEventListener)reduced.addEventListener('change',motion);else reduced.addListener(motion);
 if(document.getElementById('arena').complete)refract();else document.getElementById('arena').addEventListener('load',refract);
 return {set(p,burst=true){
   actionAt=performance.now();theme=p<20?0:p<40?1:p<60?2:p<80?3:p<100?4:5;win=p===100;document.documentElement.style.setProperty('--accent',palettes[theme][0]);
   pulse=burst&&!poster&&!reduced.matches?1:0;turn=pulse*.044;glow=sprite(palettes[theme][0]);shell();render();resume();
  },freeze(v){live=!v;resume()}
 }
})();

