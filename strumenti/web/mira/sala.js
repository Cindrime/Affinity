'use strict';
const el=id=>document.getElementById(id);
const tv=el('tv').firstElementChild.contentWindow,tel=el('tel').firstElementChild.contentWindow;
const clock=ms=>Math.floor(ms/60000)+':'+String(Math.floor(ms/1000)%60).padStart(2,'0');
let tic,dati=[],inizio=[],durata=0,i=-1,ora=0,base=0,inCorso=false,richiesta=0;
function scala(){
  for(const id of ['tv','tel']){
    const box=el(id);
    const scalaBox=document.fullscreenElement===box?Math.min(innerWidth/1280,innerHeight/720)
        :box.getBoundingClientRect().width/(id==='tv'?1280:390);
    box.firstElementChild.style.transform='scale('+scalaBox+')';
  }
}
new ResizeObserver(scala).observe(el('schermi'));window.addEventListener('resize',scala);scala();
function proietta(n){
  const f=dati[n];if(!f)return;
  if(n!==i+1)tv.regiaParty.azzera();
  i=n;
  // Le scadenze della partita simulata rimangono relative al fotogramma.
  function tempo(){
    const t=f.tv;
    return t.ora+Math.min(Math.max(0,ora-inizio[n]),t.scadenza?Math.max(0,t.scadenza-t.ora-900):Infinity);
  }
  tv.fotogramma(f.tv,f.etichetta,tempo);
  tel.fotogramma(f.tel,f.etichetta,tempo);
  tel.scrollTo(0,0);
  el('chi').textContent=f.tel.io?'Telefono di '+f.tel.io.nome:'Ingresso';
  el('titolo').textContent=f.etichetta;
  el('scene').value=n;
  el('indietro').disabled=n===0;
  el('avanti').disabled=n===dati.length-1;
}
function posizione(t){
  ora=Math.max(0,Math.min(t,durata));
  let n=inizio.findIndex(m=>m>ora)-1;
  if(n<0)n=inizio.length-1;
  if(i!==n)proietta(n);
  el('linea').value=ora;
  el('tempo').textContent=clock(ora)+' / '+clock(durata);
  if(ora>=durata)pausa();
}
function vai(n){
  if(!dati[n])return;
  base=performance.now()-inizio[n];posizione(inizio[n]);
}
function pausa(){
  clearInterval(tic);inCorso=false;
  tv.regiaParty?.sospendi(true);
  el('play').textContent=ora>=durata?'Rivedi':'Riprendi';
}
function riproduci(){
  if(!dati.length)return;
  if(inCorso)return pausa();
  if(ora>=durata)vai(0);
  inCorso=true;
  tic=setInterval(()=>posizione(performance.now()-base),70);
  base=performance.now()-ora;
  tv.regiaParty.attiva();
  tv.regiaParty.sospendi(false);
  el('play').textContent='Pausa';
}

async function apri(){
  const numero=++richiesta;
  pausa();el('play').disabled=true;
  const r=await fetch(el('serata').value+'.json');
  if(!r.ok)throw Error('Dati non disponibili');
  const scene=await r.json();
  if(numero!==richiesta)return;
  dati=scene;inizio=[];durata=0;i=-1;
  const elenco=el('scene');elenco.replaceChildren();
  dati.forEach((f,n)=>{
    inizio.push(durata);durata+=f.ms;
    elenco.add(new Option((f.tv.numeroRound?'R'+f.tv.numeroRound+' · ':'')+f.etichetta,n));
  });
  tv.regiaParty.azzera();
  el('linea').max=durata;
  vai(0);el('play').disabled=false;el('play').textContent='▶ Inizia';
}
window.addEventListener('load',()=>{
  const opzioni=new URLSearchParams(location.search);
  const serata=opzioni.get('serata');
  if([...el('serata').options].some(o=>o.value===serata))el('serata').value=serata;
  apri().then(()=>{
    const scena=Number(opzioni.get('scena'));
    if(Number.isInteger(scena)&&scena>1&&scena<=dati.length)vai(scena-1);
    if(opzioni.get('tv')==='1'){
      el('solo').click();
      el('play').focus({preventScroll:true});
    }
  }).catch(()=>{el('titolo').textContent='Ricarica la pagina per avviare Mira.'});
  el('serata').onchange=apri;
  el('scene').onchange=()=>vai(Number(el('scene').value));
  el('indietro').onclick=()=>vai(i-1);el('avanti').onclick=()=>vai(i+1);
  el('play').onclick=riproduci;
  el('linea').oninput=e=>{const t=Number(e.target.value);base=performance.now()-t;posizione(t)};
  el('solo').onclick=()=>{
    el('solo').textContent=document.body.classList.toggle('solo')?'TV + telefono':'Solo TV';scala();
  };
  if(!document.fullscreenEnabled)el('max').hidden=true;
  el('max').onclick=()=>{
    if(document.fullscreenElement)return document.exitFullscreen();
    // In Solo TV il tabellone occupa l'intero pannello, come in salotto.
    const palco=document.body.classList.contains('solo');
    if(palco&&!inCorso)riproduci();
    (palco?el('tv'):document.documentElement).requestFullscreen().then(scala).catch(()=>{});
  };
  document.onfullscreenchange=()=>{scala();if(!document.fullscreenElement)el('max').focus({preventScroll:true})};
  el('tv').addEventListener('click',()=>{if(document.fullscreenElement===el('tv'))riproduci()});
  document.onvisibilitychange=()=>{if(document.hidden&&inCorso)pausa()};
  document.onkeydown=e=>{
    if(el('catalogo').open||e.target.matches('select,input'))return;
    if(document.fullscreenElement===el('tv')&&(e.key==='Enter'||e.key===' ')){e.preventDefault();riproduci();return}
    if(e.target.matches('button,a')&&e.key===' ')return;
    if(e.key===' '){e.preventDefault();riproduci()}
    if(e.key==='ArrowRight'){e.preventDefault();vai(i+1)}
    if(e.key==='ArrowLeft'){e.preventDefault();vai(i-1)}
  };
  fetch('flutter/index.html',{method:'HEAD'}).then(r=>{el('flutter').hidden=!r.ok}).catch(()=>{});
});
let programmi;
const scelte=el('quanti');
for(let n=2;n<=10;n++)scelte.add(new Option(n+' giocatori',n,false,n===4));
function aggiornaCatalogo(){
  const k=scelte.value+'-'+Number(el('missioni').checked)+Number(el('sfide').checked);
  const lista=el('programmi');
  lista.replaceChildren();
  for(const v of programmi[k]){
    const voce=document.createElement('details');
    const titolo=document.createElement('summary');
    titolo.textContent=v.nome;
    const dato=document.createElement('small');
    dato.textContent=v.minimo>+scelte.value?'Da '+v.minimo+' giocatori':v.round.length+' round · '+v.durata;
    titolo.append(dato);voce.append(titolo);
    const testo=document.createElement('p');testo.textContent=v.descrizione;voce.append(testo);
    const round=document.createElement('ol');
    for(const t of v.round){
      const li=document.createElement('li');li.textContent=t;round.append(li);
    }
    voce.append(round);
    if([...el('serata').options].some(o=>o.value===v.id)){
      const az=document.createElement('button');az.textContent='Guarda la partita a quattro';
      az.onclick=async()=>{el('catalogo').close();el('serata').value=v.id;await apri();riproduci()};
      voce.append(az);
    }
    lista.append(voce);
  }
}
el('apri').onclick=async()=>{
  if(inCorso)pausa();
  programmi??=await (await fetch('catalogo.json')).json();
  aggiornaCatalogo();el('catalogo').showModal();el('catalogo').scrollTop=0;
};
for(const id of ['quanti','missioni','sfide'])el(id).onchange=aggiornaCatalogo;
