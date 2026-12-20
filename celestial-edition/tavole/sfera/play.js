'use strict';
const q=id=>document.getElementById(id);
const riddles=[
 {tips:['Nasce da una voce, ma non ha respiro.','Mi senti meglio fra pareti di roccia.','Ripeto le tue parole quando il suono rimbalza.'],words:[['Soffio',12.46],['Eco',100],['Vento',34.26],['Voce',82.36],['Ombra',8.2],['Suono',72.45]],answer:'Eco',end:'La voce ritorna dopo essersi riflessa su una superficie lontana.'},
 {tips:['Viaggio senza gambe e porto il mare in cielo.','Il vento mi cambia la forma.','Se divento pesante, lascio cadere la pioggia.'],words:[['Vela',16.43],['Vapore',63.02],['Neve',28.43],['Fiume',9.17],['Nuvola',100],['Pioggia',83.25]],answer:'Nuvola',end:'Una nuvola è fatta di minuscole gocce d’acqua o cristalli di ghiaccio.'},
 {tips:['Ho un ago, ma non cucio.','Se mi giri, ritrovo la direzione.','Il mio ago punta verso il nord magnetico.'],words:[['Nord',87.35],['Mappa',52.37],['Bussola',100],['Stella',33.7],['Orologio',18.61],['Viaggio',43.05]],answer:'Bussola',end:'L’ago della bussola si allinea con il campo magnetico terrestre.'}
];
let n=0,attempts=[],clue=0,seen=0,total=0,totalTips=0;
const icon=id=>'<svg aria-hidden="true"><use href="#'+id+'"/></svg>';
const percentage=p=>(p===100?'100':p.toFixed(2).replace('.',','));
const ongoing=()=>riddles[n];
function updateHints(){
 q('step').textContent='Indizio '+(clue+1)+' di 3';q('text').textContent=ongoing().tips[clue];
 q('diamonds').innerHTML=[0,1,2].map(i=>'<i class="'+(clue===i?'light':'')+'"></i>').join('');
 q('earlier').hidden=!clue;
 q('extra').innerHTML=clue===2?icon('refresh')+'Primo indizio':clue<seen?icon('right')+'Indizio successivo':icon('hint')+'Altro indizio'
}
function touchHint(newId){
 clue=newId;seen=Math.max(seen,newId);updateHints();q('status').textContent='Indizio '+(clue+1)+'. '+q('text').textContent;
 if(!reduced.matches)q('text').animate([{opacity:0,transform:'translateY(4px)'},{opacity:1,transform:'none'}],{duration:280})
}
function choose(j,burst=true){
 const [word,p]=ongoing().words[j],b=q('choices').children[j];
 if(b.disabled||q('action').hidden)return;
 const old=Math.max(0,...attempts.map(a=>a[1]));
 attempts.push([word,p]);b.disabled=true;b.append(Object.assign(document.createElement('small'),{textContent:percentage(p)+'%'}));
 q('core').classList.remove('start');q('value').innerHTML=percentage(p)+'<small>%</small>';q('selected').textContent=word;q('measure').textContent='Affinità';
 q('choices').querySelectorAll('button').forEach(el=>el.classList.toggle('best',el===b));
 orb.set(p,burst);
 const msg=p>=100?'Parola trovata':p>=80?'Ci sei quasi':p>=60?'Molto vicino':p>=40?'Sulla buona strada':p>=20?'Ancora lontano':'Fuori rotta';

 q('response').querySelector('span').textContent=msg;
 q('status').textContent=word+', '+percentage(p)+'% di affinità. '+msg+'.';
 q('choice-title').textContent=p>=old?'Quale parola proveresti ora?':'Più vicino con '+attempts.find(a=>a[1]===old)[0]+' · '+percentage(old)+'%';
 if(!reduced.matches&&!poster)q('core').animate([{opacity:0,transform:'translate(-50%,-40%)'},{opacity:1,transform:'translate(-50%,-50%)'}],{duration:350});
 if(p===100)finish()
}
function finish(){
 total+=attempts.length;totalTips+=seen+1;
 q('action').hidden=true;q('success').hidden=false;
 const last=n===2;
 q('won').textContent=last?'Tre su tre!':attempts.length===1?'Al primo colpo!':'Hai fatto centro!';
 q('quote').textContent=ongoing().end;
 q('stats').innerHTML=[['Enigmi',n+1+' / 3'],['Tentativi',last?total:attempts.length],['Indizi',last?totalTips:seen+1]].map(([label,v])=>'<div><strong>'+v+'</strong>'+label+(last&&label!=='Enigmi'?' totali':'')+'</div>').join('');
 q('next').innerHTML=last?icon('refresh')+'Rigioca':'Prossimo enigma'+icon('right');
 if(!reduced.matches){
 q('flare').animate([{opacity:0},{opacity:.84,offset:.12},{opacity:0}],{duration:1300});
 q('success').animate([{opacity:0,transform:'translateY(25px)'},{opacity:1,transform:'none'}],{duration:700})
 }
 q('next').focus({preventScroll:true})
}
function change(){
 attempts=[];clue=0;seen=0;
 q('rankText').textContent='Enigma '+(n+1)+' di 3';
 q('success').hidden=true;q('action').hidden=false;
 q('choices').replaceChildren();q('choice-title').textContent='Quale parola proveresti?';
 ongoing().words.forEach(([word],j)=>{const b=document.createElement('button');b.textContent=word;b.onclick=()=>choose(j);q('choices').append(b)});
 q('core').classList.add('start');q('value').innerHTML='?';q('selected').textContent='';q('measure').textContent='Parola nascosta';
 q('response').querySelector('span').textContent='Scegli una parola';updateHints();orb.set(0,false);
 q('status').textContent=q('rankText').textContent+'. '+q('text').textContent
}
q('next').onclick=()=>{n=(n+1)%3;if(!n){total=0;totalTips=0}change()};
q('extra').onclick=()=>touchHint((clue+1)%3);
q('earlier').onclick=()=>touchHint(Math.max(0,clue-1));
const dialog=q('modal');
let caller=null;
function openModal(button,title,html){
 caller=button;
 orb.freeze(true);q('modal-heading').textContent=title;q('info').innerHTML=html;
 dialog.show();for(const el of q('stage').children)if(el!==dialog)el.inert=true;
 q('exit').focus({preventScroll:true})
}
function hideModal(){
 dialog.close();for(const el of q('stage').children)el.inert=false;
 if(caller)caller.focus({preventScroll:true});orb.freeze(false)
}
dialog.addEventListener('keydown',e=>{if(e.key==='Escape'){hideModal();e.preventDefault()}else if(e.key==='Tab'){e.preventDefault();(document.activeElement===q('exit')?q('resume'):q('exit')).focus()}});
dialog.onclick=e=>{if(e.target===dialog)hideModal()};
q('help').onclick=()=>openModal(q('help'),'Come si gioca','<p>Leggi l’indizio e tocca una delle sei parole. Il numero nella sfera misura la vicinanza del tuo ultimo tentativo alla soluzione.</p><p>Se ti serve un aiuto, puoi leggere fino a <strong>tre indizi</strong> per enigma. Trascina la sfera per muovere le stelle.</p><p>I valori di affinità sono dimostrativi. A <strong>100%</strong> la parola è esatta.</p>');
q('history').onclick=()=>openModal(q('history'),'I tuoi tentativi',attempts.length?'<p>Enigma '+(n+1)+' di 3 · in ordine di affinità</p>'+[...attempts].sort((a,b)=>b[1]-a[1]).map(([w,p])=>'<div class="row">'+w+'<strong>'+percentage(p)+'%</strong></div>').join(''):'<p>Non hai ancora provato una parola. Scegline una sotto l’indizio per scoprire quanto è vicina alla soluzione.</p>');
q('resume').onclick=q('exit').onclick=hideModal;
change();if(poster){choose(2,false);choose(5,false);choose(3,false)}

