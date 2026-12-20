'use strict';
const $=id=>document.getElementById(id),{routes,sourceCount,controls,shots}=edition;
const film=$('film'),watch=$('watch'),msg=$('filmState');
let blob,loading=false;
watch.onclick=async()=>{
 if(loading)return
 loading=true;film.controls=true;watch.classList.add('busy')
 try{
  if(!blob){
   msg.textContent='Caricamento del filmato…';
   const response=await fetch(film.getAttribute('src'))
   if(!response.ok)throw Error('video')
   const data=await response.blob()
   blob=URL.createObjectURL(data);film.src=blob
  }
  msg.textContent='';watch.hidden=true;await film.play()
 }catch{watch.hidden=true;msg.textContent='Avvia il video dai comandi del lettore oppure scaricalo sul dispositivo.'}
 finally{watch.classList.remove('busy');loading=false}
}
film.onplay=()=>{watch.hidden=true;msg.textContent=''}
film.onended=()=>{watch.hidden=false}
const favKey='allusive.celestial.critica';
let favorites=new Set();
try{favorites=new Set(JSON.parse(localStorage.getItem(favKey)||'[]').filter(x=>routes.some(r=>r.id===x)))}catch{}
const shotFile=(id,i)=>'appstore/'+(designed?'vetrina/':'')+String(i+1).padStart(2,'0')+'-'+id+'.jpg';
const h=(tag,cls='',txt='')=>{let n=document.createElement(tag);n.className=cls;n.textContent=txt;return n};
const viewer=$('viewer');
let designed=true,onlyLiked=false,shown=[],limit=20,collection=[],active=0;
function heart(b,id){
 b.classList.toggle('on',favorites.has(id));
 b.textContent=favorites.has(id)?'♥':'♡';
 b.setAttribute('aria-label','Preferita · '+routes.find(x=>x.id===id).title)
 b.setAttribute('aria-pressed',String(favorites.has(id)))
}
function mark(id){
 if(favorites.has(id))favorites.delete(id);else favorites.add(id);
 try{localStorage.setItem(favKey,JSON.stringify([...favorites]))}catch{}
 if(viewer.open)heart($('save'),id)
 if(!onlyLiked){for(const b of document.querySelectorAll('[data-fav="'+id+'"]'))heart(b,id);counter()}
 else populate()
}
function display(list,index){
 film.pause();collection=list;active=(index+list.length)%list.length;
 const r=collection[active];$('frame').src=r.pic;$('frame').alt=r.title;
 $('name').textContent=(active+1)+' / '+list.length+'　'+r.title;
 $('open').href='../#'+r.id;$('full').href=r.pic;heart($('save'),r.id)
 if(!viewer.open)viewer.showModal()
}
$('save').onclick=()=>mark(collection[active].id)
$('prev').onclick=()=>display(collection,active-1)
$('next').onclick=()=>display(collection,active+1)
$('close').onclick=()=>viewer.close();
let pt;
$('frame').ondragstart=e=>e.preventDefault()
$('glass').onpointerdown=e=>pt=[e.clientX,e.clientY];
$('glass').onpointerup=e=>{
 if(!pt)return;
 const x=e.clientX-pt[0],y=e.clientY-pt[1];pt=null;
 if(Math.abs(x)>39&&Math.abs(x)>1.3*Math.abs(y))display(collection,active+(x<0?1:-1))
}
viewer.onkeydown=e=>{
 if(e.key==='ArrowRight')display(collection,active+1)
 if(e.key==='ArrowLeft')display(collection,active-1)
}
function thumb(r,list,i){
 let t=h('button','thumb'),img=h('img');img.loading='lazy';img.decoding='async';img.alt=r.title;img.src=r.pic
 t.append(img);t.onclick=()=>display(list,i);return t
}
function covers(){
 $('design').setAttribute('aria-pressed',String(designed));$('plain').setAttribute('aria-pressed',String(!designed))
 const arr=shots.map(([id],i)=>({...routes.find(x=>x.id===id),pic:shotFile(id,i)}))
 $('covers').replaceChildren(...arr.map((r,i)=>thumb(r,arr,i)))
}
$('design').onclick=()=>{designed=true;covers()}
$('plain').onclick=()=>{designed=false;covers()}
function counter(){
 $('copy').hidden=!favorites.size;$('copy').textContent='Copia la selezione'
 $('liked').textContent='Preferite · '+favorites.size;$('liked').setAttribute('aria-pressed',String(onlyLiked))
}
function populate(){
 const k=$('find').value.trim().toLowerCase(),cat=$('category').value
 shown=routes.filter(r=>(!cat||r.group===cat)&&(!onlyLiked||favorites.has(r.id))&&[r.title,r.id,r.group,...r.sources].join(' ').toLowerCase().includes(k)).map(r=>({...r,pic:'viste/'+r.id+'.jpg'}))
 if(k){const score=r=>r.id===k||r.title.toLowerCase()===k?0:r.title.toLowerCase().startsWith(k)?1:r.title.toLowerCase().includes(k)?2:3;shown.sort((a,b)=>score(a)-score(b))}
 $('catalog').replaceChildren(...shown.slice(0,limit).map((r,i)=>{
  let e=h('div','entry'),bar=h('div','spread'),a=h('a','',r.title),like=h('button')
  a.href='../#'+r.id;like.dataset.fav=r.id;heart(like,r.id);like.onclick=()=>mark(r.id)
  bar.append(a,like);e.append(thumb(r,shown,i),bar,h('small','',r.group));return e
 }))
 counter();$('more').hidden=$('showall').hidden=shown.length<=limit
 $('result').textContent=shown.length?Math.min(limit,shown.length)+' di '+shown.length+' schermate':onlyLiked?'Usa i cuori per salvare le preferite in questo browser.':'Nessuna corrispondenza. Prova con un altro nome.'
}
$('liked').onclick=()=>{onlyLiked=!onlyLiked;$('category').value='';$('find').value='';limit=20;populate()}
$('find').oninput=$('category').onchange=()=>{limit=20;populate()}
$('more').onclick=()=>{limit+=20;populate()};$('showall').onclick=()=>{limit=routes.length;populate()}
$('copy').onclick=async()=>{
 const names=routes.filter(x=>favorites.has(x.id)).map(x=>x.title).join(', ')
 try{await navigator.clipboard.writeText('Allusive · '+names);$('copy').textContent='Selezione copiata'}catch{$('result').textContent=names}
}
for(const cat of [...new Set(routes.map(r=>r.group))].sort())$('category').append(new Option(cat,cat))
$('n').textContent=routes.length+' schermate'
$('stat').textContent='Il registro collega '+sourceCount+' file della cartella schermate alle pagine dell’anteprima. Abbiamo aperto ogni destinazione in due formati e azionato '+controls.toLocaleString('it-IT')+' comandi durante la prova esplorativa.'
covers();populate();
