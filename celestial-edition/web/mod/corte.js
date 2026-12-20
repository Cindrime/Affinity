(()=>{ 'use strict';
const {S,save,go,back,refresh,route,view,btn,row,tile,head,art,ico,esc,pop,closePop,toast,fx,award,bind,onExit}=CE;
function lens(){
 let out='<div class="cr-lens"><svg viewBox="-150 -150 300 300" fill="none"><g stroke="#ffdfac"><circle r="126" stroke-opacity=".67" stroke-width=".8"/><circle r="120" stroke-opacity=".43" stroke-dasharray="1 4"/><circle r="111" stroke-width=".65" stroke-opacity=".56"/>'
 for(let i=0;i<60;i++)out+='<path d="M0 -126v'+(i%5===0?9:3)+'" transform="rotate('+i*6+')" opacity="'+(i%5===0?.85:.58)+'"/>'
 for(let i=0;i<12;i++){
  out+='<g transform="rotate('+i*30+')"><circle cy="-126" r="3" fill="#171c30"/>'+(i%3===0?'<path fill="#ffe8b3" d="M0-143Q1-128 8-126Q1-124 0-112Q-1-124 -8-126Q-1-128 0-143Z"/>':'')+'</g>'
 }
 out+='</g><ellipse rx="146" ry="51" transform="rotate(-22)" stroke="#bcefff" opacity=".8" stroke-width=".8"/><circle cx="-135" cy="55" r="2.6" fill="#cdf7ff"/><circle cx="124" cy="-69" r="2.8" fill="#cdf7ff"/></svg></div>'
 return out
}
function crest(){
 return '<svg class="cr-shield" viewBox="0 0 220 246"><defs><linearGradient x2=".28" y2="1" id="cr-g"><stop stop-color="#fffad9"/><stop offset=".22" stop-color="#ffdc8a"/><stop offset=".38" stop-color="#a76433"/><stop offset=".49" stop-color="#fce8a4"/><stop offset=".8" stop-color="#bc7e40"/><stop offset="1" stop-color="#ffe2a9"/></linearGradient><radialGradient id="cr-t" cx=".35" cy=".2" r=".92"><stop stop-color="#276394"/><stop offset=".5" stop-color="#153459"/><stop offset="1" stop-color="#111232"/></radialGradient><pattern id="cr-grid" width="13" height="18" patternUnits="userSpaceOnUse"><path d="M0 9L6.5 0 13 9 6.5 18Z" fill="none" stroke="#62d9f4" stroke-width=".55"/></pattern><g id="cr-wing" fill="url(#cr-g)" stroke="#563119" stroke-width=".8"><path d="M57 170C6 141 26 89 1 57Q31 75 36 95L26 83Q58 108 57 170Z"/><path d="M55 175Q19 170 8 123Q33 135 55 175Z"/><path d="M71 192Q34 192 25 163Q44 178 59 176Z"/></g><path id="cr-shield" d="M110 19Q151 50 193 47L186 122Q179 185 110 226Q41 185 34 122L27 47Q69 50 110 19Z"/></defs><use href="#cr-wing"/><use href="#cr-wing" transform="translate(220 0) scale(-1 1)"/><use href="#cr-shield" fill="url(#cr-t)" stroke="url(#cr-g)" stroke-width="7"/><use href="#cr-shield" fill="url(#cr-grid)" opacity=".37"/><use href="#cr-shield" fill="none" stroke="#fff1b7" stroke-width="1.5" transform="translate(11 12) scale(.9)"/><path fill="#86faff" opacity=".13" d="M110 29L110 211Q52 178 41 120L34 54Q78 50 110 29"/><path fill="url(#cr-g)" stroke="#fff1ca" stroke-width="1.3" d="M119 69A52 52 0 10162 142A49 49 0 01119 69Z"/><path d="M136 68Q138 96 161 98Q137 101 136 129Q134 101 111 98Q134 95 136 68" fill="#fff2b0"/><path d="M110 0L118 19 110 40 102 19Z M110 209L122 222 110 239 98 222Z" stroke="#ffefae" fill="url(#cr-g)"/><circle cx="110" cy="222" r="5.5" fill="#9aeafe" stroke="#ffeeae"/><path fill="#ffebbc" d="M110 171L113 182 121 184 113 186 110 198 107 186 99 184 107 182Z"/></svg>'
}

const today=()=>new Date().toLocaleDateString('sv-SE'), num=n=>new Intl.NumberFormat('it-IT').format(n), level=()=>CE.level(), clean=s=>String(s||'').trim().normalize('NFC'), upper=s=>s[0].toUpperCase()+s.slice(1).replaceAll('_',' '), q=id=>document.getElementById('cr-'+id);
const av=id=>'avatar/avatar_'+id+'.webp', frame=id=>'cornici/cornice_'+id+'.png', reward=id=>'ricompense/'+id+'.png', sky=id=>'sfondi/sfondo_'+id+'.jpg', iconPath=id=>'arte/'+id+'.webp';
S.tokens??=S.novice?0:3; S.shields=Math.min(3,S.shields??(S.novice?0:1)); S.orb??=''; S.sky??=''; S.frame??=frame(S.novice?'classica':'aurora'); S.history??=[];
const others=['Astra','Lina','Orfeo','Rugiada','Lunaris','Alchemia','Sole','Mira','Teo','Brina','Bea','Dina','Lira','Nova','Rosa','Luce','Alba','Orsa','Ariel','Iris','Enea'];
const animals='maga_stelle volpe gufo oracolo cavaliere_lunare alchimista fenice astronoma drago sirena gatta_astronauta giardiniera_lunare bibliotecaria cartografo detective pirata_cielo pilota robot monaco bardo viaggiatrice'.split(' ');
const portrait=n=>av(animals[Math.max(0,others.indexOf(n))%animals.length]||'volpe');
const freshClub=(name='Luna d’oro',tag='LUNA',kind='demo')=>({
 name,tag,kind,role:kind==='join'?'Membro':'Capo',motto:'Insieme troviamo la parola che manca.',notice:'',open:true,lvl:kind==='new'?1:8,
 minLv:1,minPts:0,coins:kind==='new'?0:540,tokens:kind==='new'?0:72,points:kind==='new'?0:4320,history:[],requests:kind==='new'?[]:['Orsa','Ariel'],members:kind==='new'?[]:others.slice(0,17),vice:kind==='new'?[]:['Astra'],sent:[],bought:[],log:[],rides:[],questions:kind==='new'?[]:[{nick:'Astra',word:'meridiana',clues:['Guardo il sole','Ho un ago immobile','La mia ombra segna le ore'],tries:0}]});
function init(){
 const fresh=!S.corte;
 S.corte??={status:'',profile:sky('profilo'),title:'',tint:0,owned:[S.avatar,S.frame,av('volpe'),av('drago')],friends:['Lina','Orfeo','Bea','Teo','Astra'],blocked:[],reported:[],gifts:[],trash:[],read:[],mail:[],duels:[{nick:'Lina',type:'Enigma',target:160},{nick:'Orfeo',type:'Enigma',target:120,result:145}],club:freshClub(),join:[],effects:{},invited:[],born:Date.now()};
 if(fresh&&S.novice)Object.assign(S.corte,{friends:[],club:null,duels:[],owned:[S.avatar,S.frame]});
 S.corte.code??=S.novice?'AFF-'+crypto.getRandomValues(new Uint32Array(1))[0].toString(36).toUpperCase().padStart(7,'0'):'AFF-LUNA23';
 return S.corte
}
const c=init();
function finish(txt='',sound='star'){closePop();save();refresh();if(txt){fx(sound);toast(txt)}}
function confirm(title,desc,action,cb,negative=false){
 pop(title,`<div class="stack"><p>${esc(desc)}</p>${btn(action,cb,negative?'danger':'primary')}${btn('Annulla',closePop,'ghost')}</div>`)
}
function edit(title, hint, value, max, cb, action='Salva', allowEmpty=false){
 const submit=()=>{
  const text=clean(q('edit').value)
  if(!allowEmpty&&!text)return error('Inserisci un testo.')
  cb(text)
 };
 pop(title,`<div class="stack"><label for="cr-edit" class="small muted">${esc(hint)}</label><input id="cr-edit" class="field" maxlength="${max}" value="${esc(value||'')}" autocomplete="off" autocapitalize="off"><span id="cr-error" role="alert"></span>${btn(action,submit)}${btn('Annulla',closePop,'ghost')}</div>`)
 q('edit').onkeydown=e=>{if(e.key==='Enter'&&!e.isComposing)submit()}
}
function error(text){if(q('error'))q('error').textContent=text;else toast(text)}
function notify(title,desc,to){c.mail.unshift({id:'m'+Date.now(),title,desc,to})}
const facts=(pairs)=>`<div class="cr-facts">${pairs.map(([value,label])=>`<div><b>${esc(String(value))}</b><span>${esc(label)}</span></div>`).join('')}</div>`;
const words={Cielo:['Luna','Saturno','Giove','Arcobaleno','Nebbia','Alba'],Acqua:['Isola','Oceano','Fiume','Lago','Pioggia'],Tempo:['Orologio','Ombra','Candela'],Musica:['Violino','Sassofono','Violoncello'],Bosco:['Orso','Quercia','Libellula','Serpente','Montagna','Gufo']};
function wonWords(){
 const letter=s=>upper(s.toLocaleLowerCase('it'));
 return [...new Set([...S.history.filter(t=>t.win&&t.word).map(t=>letter(t.word)),...(CE.sfera?.solved?.()||[]).map(letter),...(S.mondi?.cats||[]).map(letter),...Object.keys(S.mondi?.stars||{}).map(letter)])]
}
CE.courtWords=wonWords;
const seed=n=>S.novice?0:n;
const gamesCount=()=>seed(186)+S.history.length;
const winCount=()=>seed(124)+S.history.filter(x=>x.win).length;
const perfect=()=>seed(13)+S.history.filter(t=>t.win&&t.tries===1).length;
const record=()=>Math.max(seed(14),c.streak||0,CE.sfera?.today()?.streak||0);
const canClaim=()=>!S.novice||S.history.some(t=>t.win&&!t.archive&&new Date(t.at).toLocaleDateString('sv-SE')===today());
const referralKey='corte/invito/5';
const referred=()=>S.novice&&S.friendCode&&S.friendCode.toUpperCase()!==c.code;
CE.courtResult=t=>{
 S.history.unshift({...t});
 c.streak=record();
 if(referred()&&S.history.length>=5&&award(referralKey,100,0))notify('Cinque partite','Hai ricevuto 100 monete grazie al codice amico.','inviti');
 const job=c.task;if(job?.ref===t.ref)delete c.task;
 const club=c.club;
 if(job&&job.ref===t.ref&&job.mode===t.mode&&Date.now()-job.start<24*3600000){
  if(job.type==='amicizia'){
   const d=c.duels[job.i];
   if(d&&d.nick===job.nick&&d.result==null){
    d.result=t.win?t.points:0;d.done=true;
    if(d.result>d.target){S.coins+=30;notify('Duello vinto','Hai superato @'+job.nick+' e ricevuto 30 monete.','sfide-amici')}
   }
  }else if(club&&job.club===club.name){
   const pts=Math.max(0,t.win?t.points:0)*(club.boost>Date.now()?2:1);
   if(job.type==='club'&&t.win&&club.played!==today()){
    club.played=today();club.tokens+=3
   }
   if(job.type==='guerra'&&club.war)club.war.results[job.i]=pts;
   club.points+=pts;club.history.unshift({...t,added:pts,date:today()});
   if(t.win){
    club.lit??=[];club.lit.push(upper(t.word));
    if((club.lit.length+clubBase(club)*5)%6===0){S.coins+=20;notify('Figura completata','Le stelle del club ti hanno regalato 20 monete.','club-stelle')}
   }
   missionList(club).forEach(([,n,max],i)=>{
    if(n===max&&(!clubBase(club)||i>0)&&club.missions?.[i]!==today()){
     (club.missions??={})[i]=today();club.coins+=15;club.xp=(club.xp||0)+1;club.tokens+=2;
    }
   })
   if(!club.claimed&&club.points>=5400){club.claimed=true;S.coins+=150;notify('Obiettivo del club','Obiettivo raggiunto. Hai ricevuto 150 monete.','club')}
  }
 }
 save()
};
let actions=[],nKey=1;
document.addEventListener('click',e=>{
 const target=e.target.closest('button[data-cr]');
 if(!target||target.disabled)return;
 const call=actions[target.dataset.cr];if(!call)return;
 if(typeof call==='string')go(call);else call(e)
});
function tap(body,action,cls='',label='',extra=''){
 const index=nKey++;actions[index]=action;
 return `<button type="button" class="cr-touch ${cls}" data-cr="${index}" ${label?'aria-label="'+esc(label)+'"':''} ${!action?'disabled':''} ${extra}>${body}</button>`
}
const tabBar=(labels,i,select)=>`<div class="cr-tabs">${labels.map((t,j)=>tap(esc(t),()=>select(j),i===j?'cr-active':'','','aria-pressed="'+(i===j)+'"')).join('')}</div>`;
const pic=(img,cls='')=>`<img loading="lazy" decoding="async" alt="" class="${cls}" src="${esc(art(img))}">`;
const avi=(img,size=66,border='')=>`<span class="cr-avi" style="--s:${size}px">${pic(img)}${border?pic(border,'cr-frame'):''}</span>`;
const text=(txt,cls='')=>`<p class="${cls}">${esc(String(txt))}</p>`;
const muted=txt=>text(txt,'muted small');
const medal=(id,ext='png')=>'medaglie/medaglia_'+id+'.'+ext;
const line=(title,value='')=>`<div class="spread cr-line">${text(title)}${text(value,'gold')}</div>`;
const sec=(title,link='',action)=>`<div class="cr-sec"><h2>${esc(title)}</h2>${link?tap(esc(link)+ico('next',15),action,'cr-link'):''}</div>`;
const ring=(obj,cls='')=>`<div class="cr-ring ${cls}">${lens()}${obj}</div>`;
const bar=(n,max)=>`<div class="cr-bar"><i style="width:${Math.max(0,Math.min(100,n*100/max))}%"></i></div>`;
const shelf=(items,cls='')=>`<div class="cr-shelf ${cls}">${items.join('')}</div>`;
const specimen=(image,name,price,cback,glow=false)=>tap(`<span class="cr-obj">${pic(image)}</span><b>${esc(name)}</b>${price!==''?`<small>${typeof price==='number'?pic(reward('moneta'))+num(price):esc(price)}</small>`:''}`,cback,'cr-card'+(glow?' cr-chosen':''));
const open=(title,body,bg=sky('profilo'),nav=false)=>view(title,`<div class="cr-page stack">${body}</div>`,{cls:'cr-root',bg,nav});
function add(id,name,group,render){
 route(id,name,group,(p={})=>{actions=[];nKey=1;render(p)})
}
const prizeTable=[
 ['Prima vittoria','Vinci la tua prima partita.',medal('prima_vittoria'),()=>winCount()>0],['Sette giorni','Gioca la sfida giornaliera sette giorni di fila.',medal('serie_7'),()=>record()>=7],['Cento vittorie','Vinci cento partite.',medal('cento_vittorie'),()=>winCount()>=100],
 ['Prima parola','Trova una parola.',medal(1),()=>wonWords().length>0],['Dieci connessioni','Trova dieci parole.',medal(2),()=>wonWords().length>=10],['Cercatore','Trova venticinque parole.',medal(3),()=>wonWords().length>=25],['Cinquanta parole','Risolvi cinquanta enigmi diversi.',medal(4),()=>wonWords().length>=50],['Cento parole','Risolvi cento enigmi diversi.',medal(5),()=>wonWords().length>=100],['Mente cosmica','Completa la serie delle medaglie.',medal(6),()=>wonWords().length>=300],
 ['Giro perfetto','Trova la parola al primo tentativo.',medal('perfetto','webp'),()=>perfect()>0],['Detective','Chiudi il primo caso.',medal('detective','webp'),false],['Amicizia','Aggiungi il tuo primo amico.',medal('amicizia','webp'),()=>c.friends.length>0],['Un mese','Gioca per trenta giorni di fila.',medal('serie_30','webp'),()=>record()>=30]
];
const earned=x=>typeof x[3]==='function'?x[3]():x[3];
function showPrize(x){
 pop(x[0],`<div class="stack center">${ring(pic(x[2],'cr-prize'))}${text(earned(x)?'Premio in bacheca':'Da conquistare','kicker')}${text(x[1])}${btn('Chiudi',closePop,'soft')}</div>`)
}
function prizes(list,mini=false){return shelf(list.map(x=>specimen(x[2],x[0],mini?'':earned(x)?'Ottenuta':'Da vincere',()=>showPrize(x))),mini?'cr-plain':'')}
const xp=()=>`<div class="cr-xp"><div class="spread small"><b class="aqua">${num(S.xp)} XP</b><span>${level()===99?'Livello massimo':num(400-S.xp%400)+' XP al livello '+(level()+1)}</span></div>${bar(level()===99?400:S.xp%400,400)}</div>`;
const basicStats=()=>facts([[gamesCount(),'Partite'],[winCount(),'Vittorie'],[record(),'Serie record']])+(S.novice?'':text('Storico demo · 186 partite　|　Qui · '+S.history.length,'small center muted'));
const summary=()=>S.novice?'':sec('I tuoi progressi')+text('Dati iniziali del profilo dimostrativo','muted small')+facts([[186,'Partite'],[124,'Vittorie'],[19,'Parole']])+text('Partite giocate in questa anteprima','muted small')+facts([[S.history.length,'Partite'],[winCount()-124,'Vittorie'],[Math.max(0,wonWords().length-19),'Parole nuove']]);
const editNick=()=>edit('Il tuo nickname','Da 3 a 18 lettere, numeri, punti, trattini o trattini bassi.',S.name,18,value=>{
 if(!/^[\p{L}0-9._-]{3,18}$/u.test(value)||others.concat(c.friends,CE.profiles()).some(a=>a.toLowerCase()===value.toLowerCase()))return error('Scegli un nickname valido e diverso dagli amici.')
 S.name=value;finish('Nickname aggiornato')
});
function changeStatus(){
 pop('Il tuo stato',`<div class="stack">${['Pronto per un duello','Cerco una squadra','Nel cuore di un enigma','In pausa tra le stelle',''].map(x=>btn(x||'Rimuovi stato',()=>{c.status=x;finish('Stato aggiornato')},x===c.status?'primary':'soft')).join('')}</div>`)
}
const titles=()=>['','Viaggiatore',...(words.Cielo.every(w=>wonWords().includes(w))?['Custode · Cielo']:[]),...(wonWords().length>=10?['Cercatore di parole']:[]),...(c.club?.bought.includes(0)?['Orgoglio di '+c.club.name]:[])];
const rankList=['Recluta','Apprendista','Esploratore','Cercatore','Associatore','Stratega','Maestro','Gran Maestro','Mente cosmica','Leggenda','Infinity'];
const rankId=()=>rankList.includes(S.rank)?S.rank.toLowerCase().replaceAll(' ','_'):'stratega';
const ownHero=()=>ring(tap(avi(S.avatar,134,S.frame)+`<span class="cr-edit">${ico('edit',17)}</span>`,'personalizza','cr-self','Cambia avatar'),'cr-aura-'+(c.effects[0]||0))+`<div class="center cr-person"><h1>@${esc(S.name)}</h1>${c.title?text(c.title,'gold'):''}<div class="cr-id">${pic('emblemi/grado_'+rankId()+'.webp')}${esc(S.rank)}　·　Livello ${level()}</div>${c.status?text(c.status,'muted small'):''}</div>`;
add('profilo','Il mio profilo','Profilo',()=>open('Profilo',ownHero()+xp()+basicStats()+sec('Medaglie','Vedi tutte','medaglie')+(prizeTable.some(earned)?prizes(prizeTable.filter(earned).slice(0,3),true):tile('La prima vittoria','Risolvi un enigma per la tua prima medaglia','solo',iconPath('trofei')))+btn('Personalizza il profilo','personalizza','soft','star')+btn('I miei trofei','bacheca','ghost','trophy')+tile('La tua costellazione',wonWords().length===1?'1 stella accesa':wonWords().length+' stelle accese','raccolta',iconPath('carta_raccolta'))+row('Statistiche','Partite, serie e parole risolte','statistiche','bolt')+row('Storico partite','Le ultime sfide e gli indizi','storico','clock')+row('I miei personaggi','Scopri le guide celesti','personaggi','user')+row('Amici e sfide',c.friends.length===1?'1 amico':c.friends.length+' amici','amici','users')+row('Prova di grado','Metti alla prova le tue abilità','prova','crown')+row('Posta','Avvisi e premi','posta','mail')+row('Impostazioni e account','Preferenze, accesso e privacy','impostazioni','settings')+btn('Menu','menu','ghost','menu'),c.profile));
add('statistiche','Le tue statistiche','Profilo',()=>{
 const games=gamesCount(),wins=winCount();
 open('Statistiche',head('Passaporto',S.name,'Livello '+level()+' · '+S.rank,iconPath('passaporto'))+basicStats()+xp()+`<div class="panel">${[['Parole trovate',wonWords().length],['Vittorie',games?Math.round(100*wins/games)+'%':'—'],['Media tentativi',games?((seed(558)+S.history.reduce((a,x)=>a+(x.tries||0),0))/games).toFixed(1).replace('.',','):'—'],['Al primo colpo',perfect()],['Serie Daily',CE.sfera?.today()?.streak||0],['Gettoni indizio',S.tokens],['Scudi serie',S.shields]].map(x=>line(...x)).join('')}</div>`+summary()+row('Le mie partite','Rivedi i risultati','storico','clock')+row('I tuoi allenamenti','Continua a esercitarti','allenamento','flag')+row('Abilità enigmi','Confronta i risultati','classifiche','trophy'))
});
add('storico','Storico partite','Profilo',()=>open('Storico partite',row('Parole trovate','Rivedi le tue scoperte','parole','book')+(S.history.length?S.history.map(x=>row((x.win?'Vinta':'Sconfitta')+' · '+x.mode,new Date(x.at).toLocaleString('it-IT',{dateStyle:'short',timeStyle:'short'})+' · '+x.points+' punti',()=>pop(x.win?'Parola trovata':'Partita conclusa',`<div class="stack">${text(x.word||'Parola nascosta','gold center')}${facts([[x.points,'Punti'],[x.tries,'Tentativi'],[x.hints,'Indizi']])}${btn('Nuova partita',()=>['filo','lampo','personale'].includes(x.mode)?go(x.mode):go('partita',{mode:x.mode}))}</div>`),x.win?'star':'flag')).join(''):head('Le tue partite','Il tuo viaggio inizia qui','Qui vedrai i risultati delle partite giocate in questa anteprima.',iconPath('carta_diario'))+btn('Gioca ora','partita'))));
add('personaggi','Le guide celesti','Profilo',()=>open('Personaggi',head('Incontri','Le guide celesti','Tocca un ritratto per conoscere la sua storia.',iconPath('osservatorio'))+shelf(['aehtra','atlas','echo','loki','nova','nyx'].map((id,i)=>{
 const name=['Surrexi','Atlas','Echo','Loki','Nova','Nyx'][i];
 return specimen('personaggi/'+id+'_base.png',name,'',()=>pop(name,`<div class="stack center">${pic('personaggi/'+id+'_posa2.png','cr-guide')}${text(['Custodisco le parole che hai ritrovato tra le stelle.','Traccio le rotte che uniscono le isole del cielo.','In ogni parola ascolto ciò che rimane.','Dietro un indizio troppo facile nascondo un secondo significato.','Accendo una nuova stella al termine di ogni viaggio.','Cerco le connessioni che si vedono solo al buio.'][i])}${btn(i?'Scegli il ritratto':'Parla con Surrexi',i?()=>go('negozio',{tab:4,id:'personaggi/'+id+'_base.png'}):'surrexi')}</div>`))
}))));

const library={"badge": [["Prima connessione", "Comune", "risolti", 1], ["Cartografo", "Comune", "risolti", 3], ["Sesto senso", "Comune", "risolti", 5], ["Fulmine", "Comune", "risolti", 10], ["Corona astrale", "Comune", "risolti", 15], ["Signore del tempo", "Non comune", "risolti", 25], ["Cristallo", "Non comune", "risolti", 35], ["Viaggiatore", "Non comune", "risolti", 50], ["Luna segreta", "Non comune", "risolti", 65], ["Eternità", "Non comune", "risolti", 80], ["Archivista", "Rara", "risolti", 100], ["Precisione", "Rara", "risolti", 125], ["Fiamma", "Rara", "risolti", 150], ["Guardiano", "Rara", "risolti", 175], ["Scopritore", "Rara", "risolti", 200], ["Orbitante", "Epica", "risolti", 250], ["Empatia", "Epica", "risolti", 300], ["Ascensione", "Epica", "risolti", 350], ["Portale", "Epica", "risolti", 400], ["Oracolo", "Epica", "risolti", 500], ["Aurora", "Leggendaria", "risolti", 600], ["Marea", "Leggendaria", "risolti", 750], ["Vetta", "Leggendaria", "risolti", 900], ["Titano", "Leggendaria", "risolti", 1000], ["Stratega", "Leggendaria", "risolti", 1250], ["Maschera", "Mitica", "risolti", 1500], ["Caos", "Mitica", "risolti", 2000], ["Diamante", "Infinity", "risolti", 2500], ["Faro", "Infinity", "risolti", 3000], ["Fenice", "Infinity", "risolti", 4000], ["Stella · Eclissi", "Rara", "risolti", 60], ["Connessione · Supernova", "Rara", "risolti", 70], ["Occhio · Zenit", "Rara", "risolti", 80], ["Fulmine · Nebulosa", "Rara", "risolti", 95], ["Corona · Quasar", "Rara", "risolti", 100], ["Clessidra · Alba", "Rara", "risolti", 110], ["Cristallo · Singolarità", "Rara", "risolti", 130], ["Cometa · Prisma", "Rara", "risolti", 140], ["Luna · Pulsar", "Rara", "risolti", 150], ["Infinito · Vortice", "Rara", "risolti", 160], ["Libro · Cometa", "Rara", "risolti", 170], ["Bersaglio · Equinozio", "Rara", "risolti", 180], ["Fiamma · Andromeda", "Rara", "risolti", 190], ["Scudo · Antares", "Epica", "risolti", 220], ["Chiave · Vega", "Epica", "risolti", 240], ["Pianeta · Lyra", "Epica", "risolti", 260], ["Cuore · Pegaso", "Epica", "risolti", 280], ["Ali · Fenice", "Epica", "risolti", 290], ["Portale · Astra", "Epica", "risolti", 310], ["Oracolo · Nadir", "Epica", "risolti", 330], ["Sole · Miraggio", "Epica", "risolti", 350], ["Onda · Oltre", "Epica", "risolti", 370], ["Montagna · Nexus", "Epica", "risolti", 390], ["Clava · Luce", "Epica", "risolti", 410], ["Labirinto · Iride", "Epica", "risolti", 420], ["Maschera · Corona", "Epica", "risolti", 440], ["Spirale · Marea", "Epica", "risolti", 460], ["Diamante · Tempesta", "Epica", "risolti", 480], ["Faro · Nova", "Leggendaria", "risolti", 550], ["Fenice · Aurora", "Leggendaria", "risolti", 620], ["Stella · Eclissi", "Leggendaria", "risolti", 680], ["Connessione · Supernova", "Leggendaria", "risolti", 750], ["Occhio · Zenit", "Leggendaria", "risolti", 810], ["Fulmine · Nebulosa", "Leggendaria", "risolti", 880], ["Corona · Quasar", "Leggendaria", "risolti", 940], ["Clessidra · Alba", "Leggendaria", "risolti", 1000], ["Cristallo · Singolarità", "Leggendaria", "risolti", 1050], ["Cometa · Prisma", "Leggendaria", "risolti", 1150], ["Luna · Pulsar", "Leggendaria", "risolti", 1200], ["Infinito · Vortice", "Leggendaria", "risolti", 1250], ["Libro · Cometa", "Leggendaria", "risolti", 1350], ["Bersaglio · Equinozio", "Leggendaria", "risolti", 1400], ["Fiamma · Andromeda", "Mitica", "risolti", 1600], ["Scudo · Antares", "Mitica", "risolti", 1800], ["Chiave · Vega", "Mitica", "risolti", 2050], ["Pianeta · Lyra", "Mitica", "risolti", 2250], ["Cuore · Pegaso", "Mitica", "risolti", 2500], ["Ali · Fenice", "Mitica", "risolti", 2700], ["Portale · Astra", "Mitica", "risolti", 2950], ["Oracolo · Nadir", "Mitica", "risolti", 3150], ["Sole · Miraggio", "Mitica", "risolti", 3400], ["Onda · Oltre", "Mitica", "risolti", 3600], ["Montagna · Nexus", "Mitica", "risolti", 3850], ["Clava · Luce", "Mitica", "risolti", 4050], ["Labirinto · Iride", "Mitica", "risolti", 4300], ["Maschera · Corona", "Mitica", "risolti", 4500], ["Spirale · Marea", "Infinity", "risolti", 5000], ["Diamante · Tempesta", "Infinity", "risolti", 5400], ["Faro · Nova", "Infinity", "risolti", 5750], ["Fenice · Aurora", "Infinity", "risolti", 6150], ["Stella · Eclissi", "Infinity", "risolti", 6550], ["Connessione · Supernova", "Infinity", "risolti", 6900], ["Occhio · Zenit", "Infinity", "risolti", 7300], ["Fulmine · Nebulosa", "Infinity", "risolti", 7700], ["Corona · Quasar", "Infinity", "risolti", 8100], ["Clessidra · Alba", "Infinity", "risolti", 8450], ["Cristallo · Singolarità", "Infinity", "risolti", 8850], ["Cometa · Prisma", "Infinity", "risolti", 9250], ["Luna · Pulsar", "Infinity", "risolti", 9600], ["Infinito · Vortice", "Infinity", "risolti", 10000]], "medaglie": [["Prima connessione", "Comune", "serie", 1], ["Cartografo", "Comune", "perfetti", 1], ["Sesto senso", "Comune", "serie", 3], ["Fulmine", "Comune", "pochiIndizi", 5], ["Corona astrale", "Comune", "perfetti", 3], ["Signore del tempo", "Non comune", "serie", 5], ["Cristallo", "Non comune", "perfetti", 5], ["Viaggiatore", "Non comune", "pochiIndizi", 15], ["Luna segreta", "Non comune", "serie", 7], ["Eternità", "Non comune", "perfetti", 10], ["Archivista", "Rara", "serie", 10], ["Precisione", "Rara", "pochiIndizi", 30], ["Fiamma", "Rara", "perfetti", 15], ["Guardiano", "Rara", "serie", 14], ["Scopritore", "Rara", "pochiIndizi", 50], ["Orbitante", "Epica", "perfetti", 25], ["Empatia", "Epica", "serie", 21], ["Ascensione", "Epica", "pochiIndizi", 75], ["Portale", "Epica", "perfetti", 35], ["Oracolo", "Epica", "serie", 30], ["Aurora", "Leggendaria", "pochiIndizi", 100], ["Marea", "Leggendaria", "perfetti", 50], ["Vetta", "Leggendaria", "serie", 45], ["Titano", "Leggendaria", "pochiIndizi", 150], ["Stratega", "Leggendaria", "perfetti", 75], ["Maschera", "Mitica", "serie", 60], ["Caos", "Mitica", "pochiIndizi", 250], ["Diamante", "Infinity", "perfetti", 150], ["Faro", "Infinity", "serie", 100], ["Fenice", "Infinity", "pochiIndizi", 500], ["Stella · Eclissi", "Rara", "serie", 8], ["Connessione · Supernova", "Rara", "perfetti", 8], ["Occhio · Zenit", "Rara", "pochiIndizi", 20], ["Fulmine · Nebulosa", "Rara", "serie", 12], ["Corona · Quasar", "Rara", "perfetti", 15], ["Clessidra · Alba", "Rara", "pochiIndizi", 45], ["Cristallo · Singolarità", "Rara", "serie", 17], ["Cometa · Prisma", "Rara", "perfetti", 25], ["Luna · Pulsar", "Rara", "pochiIndizi", 65], ["Infinito · Vortice", "Rara", "serie", 20], ["Libro · Cometa", "Rara", "perfetti", 30], ["Bersaglio · Equinozio", "Rara", "pochiIndizi", 90], ["Fiamma · Andromeda", "Rara", "serie", 25], ["Scudo · Antares", "Epica", "perfetti", 30], ["Chiave · Vega", "Epica", "pochiIndizi", 110], ["Pianeta · Lyra", "Epica", "serie", 30], ["Cuore · Pegaso", "Epica", "perfetti", 40], ["Ali · Fenice", "Epica", "pochiIndizi", 140], ["Portale · Astra", "Epica", "serie", 35], ["Oracolo · Nadir", "Epica", "perfetti", 50], ["Sole · Miraggio", "Epica", "pochiIndizi", 180], ["Onda · Oltre", "Epica", "serie", 40], ["Montagna · Nexus", "Epica", "perfetti", 60], ["Clava · Luce", "Epica", "pochiIndizi", 210], ["Labirinto · Iride", "Epica", "serie", 50], ["Maschera · Corona", "Epica", "perfetti", 70], ["Spirale · Marea", "Epica", "pochiIndizi", 240], ["Diamante · Tempesta", "Epica", "serie", 55], ["Faro · Nova", "Leggendaria", "perfetti", 80], ["Fenice · Aurora", "Leggendaria", "pochiIndizi", 260], ["Stella · Eclissi", "Leggendaria", "serie", 60], ["Connessione · Supernova", "Leggendaria", "perfetti", 100], ["Occhio · Zenit", "Leggendaria", "pochiIndizi", 350], ["Fulmine · Nebulosa", "Leggendaria", "serie", 80], ["Corona · Quasar", "Leggendaria", "perfetti", 120], ["Clessidra · Alba", "Leggendaria", "pochiIndizi", 430], ["Cristallo · Singolarità", "Leggendaria", "serie", 100], ["Cometa · Prisma", "Leggendaria", "perfetti", 140], ["Luna · Pulsar", "Leggendaria", "pochiIndizi", 520], ["Infinito · Vortice", "Leggendaria", "serie", 120], ["Libro · Cometa", "Leggendaria", "perfetti", 160], ["Bersaglio · Equinozio", "Leggendaria", "pochiIndizi", 600], ["Fiamma · Andromeda", "Mitica", "serie", 130], ["Scudo · Antares", "Mitica", "perfetti", 180], ["Chiave · Vega", "Mitica", "pochiIndizi", 650], ["Pianeta · Lyra", "Mitica", "serie", 160], ["Cuore · Pegaso", "Mitica", "perfetti", 220], ["Ali · Fenice", "Mitica", "pochiIndizi", 930], ["Portale · Astra", "Mitica", "serie", 190], ["Oracolo · Nadir", "Mitica", "perfetti", 270], ["Sole · Miraggio", "Mitica", "pochiIndizi", 1200], ["Onda · Oltre", "Mitica", "serie", 220], ["Montagna · Nexus", "Mitica", "perfetti", 310], ["Clava · Luce", "Mitica", "pochiIndizi", 1500], ["Labirinto · Iride", "Mitica", "serie", 250], ["Maschera · Corona", "Mitica", "perfetti", 350], ["Spirale · Marea", "Infinity", "pochiIndizi", 1600], ["Diamante · Tempesta", "Infinity", "serie", 270], ["Faro · Nova", "Infinity", "perfetti", 400], ["Fenice · Aurora", "Infinity", "pochiIndizi", 1950], ["Stella · Eclissi", "Infinity", "serie", 290], ["Connessione · Supernova", "Infinity", "perfetti", 530], ["Occhio · Zenit", "Infinity", "pochiIndizi", 2300], ["Fulmine · Nebulosa", "Infinity", "serie", 320], ["Corona · Quasar", "Infinity", "perfetti", 670], ["Clessidra · Alba", "Infinity", "pochiIndizi", 2650], ["Cristallo · Singolarità", "Infinity", "serie", 340], ["Cometa · Prisma", "Infinity", "perfetti", 800], ["Luna · Pulsar", "Infinity", "pochiIndizi", 3000], ["Infinito · Vortice", "Infinity", "serie", 370]], "trofei": [["Prima connessione", "Comune", "partite", 5], ["Cartografo", "Comune", "partite", 10], ["Sesto senso", "Comune", "grado", 1], ["Fulmine", "Comune", "partite", 25], ["Corona astrale", "Comune", "partite", 50], ["Signore del tempo", "Non comune", "grado", 2], ["Cristallo", "Non comune", "partite", 75], ["Viaggiatore", "Non comune", "partite", 100], ["Luna segreta", "Non comune", "grado", 3], ["Eternità", "Non comune", "partite", 150], ["Archivista", "Rara", "stagioni", 1], ["Precisione", "Rara", "partite", 250], ["Fiamma", "Rara", "grado", 4], ["Guardiano", "Rara", "partite", 350], ["Scopritore", "Rara", "grado", 5], ["Orbitante", "Epica", "partite", 500], ["Empatia", "Epica", "stagioni", 2], ["Ascensione", "Epica", "grado", 6], ["Portale", "Epica", "partite", 750], ["Oracolo", "Epica", "grado", 7], ["Aurora", "Leggendaria", "partite", 1000], ["Marea", "Leggendaria", "stagioni", 3], ["Vetta", "Leggendaria", "grado", 8], ["Titano", "Leggendaria", "partite", 1500], ["Stratega", "Leggendaria", "grado", 9], ["Maschera", "Mitica", "stagioni", 5], ["Caos", "Mitica", "partite", 2500], ["Diamante", "Infinity", "grado", 10], ["Faro", "Infinity", "partite", 4000], ["Fenice", "Infinity", "stagioni", 10], ["Stella · Eclissi", "Epica", "partite", 600], ["Connessione · Supernova", "Epica", "partite", 680], ["Occhio · Zenit", "Epica", "partite", 750], ["Fulmine · Nebulosa", "Epica", "partite", 830], ["Corona · Quasar", "Epica", "partite", 900], ["Clessidra · Alba", "Leggendaria", "partite", 1100], ["Cristallo · Singolarità", "Leggendaria", "partite", 1250], ["Cometa · Prisma", "Leggendaria", "partite", 1400], ["Luna · Pulsar", "Leggendaria", "partite", 1550], ["Infinito · Vortice", "Leggendaria", "partite", 1750], ["Libro · Cometa", "Leggendaria", "partite", 1900], ["Bersaglio · Equinozio", "Leggendaria", "partite", 2050], ["Fiamma · Andromeda", "Leggendaria", "partite", 2200], ["Scudo · Antares", "Mitica", "partite", 2600], ["Chiave · Vega", "Mitica", "partite", 2900], ["Pianeta · Lyra", "Mitica", "partite", 3200], ["Cuore · Pegaso", "Mitica", "partite", 3500], ["Ali · Fenice", "Mitica", "partite", 3800], ["Portale · Astra", "Mitica", "partite", 4100], ["Oracolo · Nadir", "Mitica", "partite", 4400], ["Sole · Miraggio", "Mitica", "partite", 4700], ["Onda · Oltre", "Mitica", "partite", 5000], ["Montagna · Nexus", "Infinity", "partite", 5500], ["Clava · Luce", "Infinity", "partite", 6150], ["Labirinto · Iride", "Infinity", "partite", 6800], ["Maschera · Corona", "Infinity", "partite", 7450], ["Spirale · Marea", "Infinity", "partite", 8050], ["Diamante · Tempesta", "Infinity", "partite", 8700], ["Faro · Nova", "Infinity", "partite", 9350], ["Fenice · Aurora", "Infinity", "partite", 10000]], "cornici": [["Prima connessione", "Comune", "livello", 2], ["Cartografo", "Comune", "livello", 3], ["Sesto senso", "Comune", "livello", 4], ["Fulmine", "Comune", "livello", 5], ["Corona astrale", "Comune", "livello", 6], ["Signore del tempo", "Non comune", "livello", 8], ["Cristallo", "Non comune", "livello", 10], ["Viaggiatore", "Non comune", "livello", 12], ["Luna segreta", "Non comune", "livello", 14], ["Eternità", "Non comune", "livello", 16], ["Archivista", "Rara", "livello", 18], ["Precisione", "Rara", "livello", 20], ["Fiamma", "Rara", "livello", 23], ["Guardiano", "Rara", "livello", 26], ["Scopritore", "Rara", "livello", 29], ["Orbitante", "Epica", "livello", 32], ["Empatia", "Epica", "livello", 35], ["Ascensione", "Epica", "livello", 38], ["Portale", "Epica", "livello", 41], ["Oracolo", "Epica", "livello", 44], ["Aurora", "Leggendaria", "livello", 48], ["Marea", "Leggendaria", "livello", 52], ["Vetta", "Leggendaria", "livello", 56], ["Titano", "Leggendaria", "livello", 60], ["Stratega", "Leggendaria", "livello", 65], ["Maschera", "Mitica", "livello", 70], ["Caos", "Mitica", "livello", 80], ["Diamante", "Infinity", "livello", 90], ["Faro", "Infinity", "livello", 95], ["Fenice", "Infinity", "livello", 99], ["Stella · Eclissi", "Epica", "livello", 40], ["Connessione · Supernova", "Epica", "livello", 45], ["Occhio · Zenit", "Epica", "livello", 45], ["Fulmine · Nebulosa", "Epica", "livello", 50], ["Corona · Quasar", "Epica", "livello", 50], ["Clessidra · Alba", "Leggendaria", "livello", 50], ["Cristallo · Singolarità", "Leggendaria", "livello", 55], ["Cometa · Prisma", "Leggendaria", "livello", 55], ["Luna · Pulsar", "Leggendaria", "livello", 60], ["Infinito · Vortice", "Leggendaria", "livello", 60], ["Libro · Cometa", "Leggendaria", "livello", 60], ["Bersaglio · Equinozio", "Leggendaria", "livello", 65], ["Fiamma · Andromeda", "Leggendaria", "livello", 65], ["Scudo · Antares", "Mitica", "livello", 70], ["Chiave · Vega", "Mitica", "livello", 70], ["Pianeta · Lyra", "Mitica", "livello", 70], ["Cuore · Pegaso", "Mitica", "livello", 75], ["Ali · Fenice", "Mitica", "livello", 75], ["Portale · Astra", "Mitica", "livello", 80], ["Oracolo · Nadir", "Mitica", "livello", 80], ["Sole · Miraggio", "Mitica", "livello", 80], ["Onda · Oltre", "Mitica", "livello", 85], ["Montagna · Nexus", "Infinity", "livello", 85], ["Clava · Luce", "Infinity", "livello", 90], ["Labirinto · Iride", "Infinity", "livello", 90], ["Maschera · Corona", "Infinity", "livello", 90], ["Spirale · Marea", "Infinity", "livello", 95], ["Diamante · Tempesta", "Infinity", "livello", 95], ["Faro · Nova", "Infinity", "livello", 95], ["Fenice · Aurora", "Infinity", "livello", 100]], "avatar": [["SURREXI · Origine", "Comune", "livello", 2], ["NYX · Origine", "Comune", "livello", 3], ["ATLAS · Origine", "Comune", "livello", 4], ["NOVA · Origine", "Comune", "livello", 5], ["ECHO · Origine", "Comune", "livello", 6], ["LOKI · Origine", "Non comune", "livello", 8], ["SURREXI · Astrale", "Non comune", "livello", 10], ["NYX · Astrale", "Non comune", "livello", 12], ["ATLAS · Astrale", "Non comune", "livello", 14], ["NOVA · Astrale", "Non comune", "livello", 16], ["ECHO · Astrale", "Rara", "livello", 18], ["LOKI · Astrale", "Rara", "livello", 20], ["SURREXI · Eclisse", "Rara", "livello", 23], ["NYX · Eclisse", "Rara", "livello", 26], ["ATLAS · Eclisse", "Rara", "livello", 29], ["NOVA · Eclisse", "Epica", "livello", 32], ["ECHO · Eclisse", "Epica", "livello", 35], ["LOKI · Eclisse", "Epica", "livello", 38], ["SURREXI · Nebulosa", "Epica", "livello", 41], ["NYX · Nebulosa", "Epica", "livello", 44], ["ATLAS · Nebulosa", "Leggendaria", "livello", 48], ["NOVA · Nebulosa", "Leggendaria", "livello", 52], ["ECHO · Nebulosa", "Leggendaria", "livello", 56], ["LOKI · Nebulosa", "Leggendaria", "livello", 60], ["SURREXI · Ascensione", "Leggendaria", "livello", 65], ["NYX · Ascensione", "Mitica", "livello", 70], ["ATLAS · Ascensione", "Mitica", "livello", 80], ["NOVA · Ascensione", "Infinity", "livello", 90], ["ECHO · Ascensione", "Infinity", "livello", 95], ["LOKI · Ascensione", "Infinity", "livello", 99], ["SURREXI · Nebulosa", "Rara", "livello", 10], ["NYX · Nebulosa", "Rara", "livello", 12], ["ATLAS · Nebulosa", "Rara", "livello", 13], ["NOVA · Nebulosa", "Rara", "livello", 15], ["ECHO · Nebulosa", "Rara", "livello", 17], ["LOKI · Quasar", "Rara", "livello", 18], ["SURREXI · Quasar", "Rara", "livello", 20], ["NYX · Quasar", "Rara", "livello", 20], ["ATLAS · Quasar", "Rara", "livello", 25], ["NOVA · Quasar", "Rara", "livello", 25], ["ECHO · Quasar", "Rara", "livello", 25], ["LOKI · Orione", "Rara", "livello", 30], ["SURREXI · Orione", "Rara", "livello", 30], ["NYX · Orione", "Epica", "livello", 30], ["ATLAS · Orione", "Epica", "livello", 35], ["NOVA · Orione", "Epica", "livello", 35], ["ECHO · Orione", "Epica", "livello", 35], ["LOKI · Alba", "Epica", "livello", 35], ["SURREXI · Alba", "Epica", "livello", 40], ["NYX · Alba", "Epica", "livello", 40], ["ATLAS · Alba", "Epica", "livello", 40], ["NOVA · Alba", "Epica", "livello", 40], ["ECHO · Alba", "Epica", "livello", 45], ["LOKI · Singolarità", "Epica", "livello", 45], ["SURREXI · Singolarità", "Epica", "livello", 45], ["NYX · Singolarità", "Epica", "livello", 45], ["ATLAS · Singolarità", "Epica", "livello", 50], ["NOVA · Singolarità", "Epica", "livello", 50], ["ECHO · Singolarità", "Leggendaria", "livello", 50], ["LOKI · Prisma", "Leggendaria", "livello", 55], ["SURREXI · Prisma", "Leggendaria", "livello", 55], ["NYX · Prisma", "Leggendaria", "livello", 55], ["ATLAS · Prisma", "Leggendaria", "livello", 55], ["NOVA · Prisma", "Leggendaria", "livello", 60], ["ECHO · Prisma", "Leggendaria", "livello", 60], ["LOKI · Infinity", "Leggendaria", "livello", 60], ["SURREXI · Infinity", "Leggendaria", "livello", 60], ["NYX · Infinity", "Leggendaria", "livello", 65], ["ATLAS · Infinity", "Leggendaria", "livello", 65], ["NOVA · Infinity", "Leggendaria", "livello", 65], ["ECHO · Infinity", "Leggendaria", "livello", 65], ["LOKI · Pulsar", "Leggendaria", "livello", 70], ["SURREXI · Pulsar", "Mitica", "livello", 70], ["NYX · Pulsar", "Mitica", "livello", 70], ["ATLAS · Pulsar", "Mitica", "livello", 70], ["NOVA · Pulsar", "Mitica", "livello", 75], ["ECHO · Pulsar", "Mitica", "livello", 75], ["LOKI · Vortice", "Mitica", "livello", 75], ["SURREXI · Vortice", "Mitica", "livello", 75], ["NYX · Vortice", "Mitica", "livello", 80], ["ATLAS · Vortice", "Mitica", "livello", 80], ["NOVA · Vortice", "Mitica", "livello", 80], ["ECHO · Vortice", "Mitica", "livello", 80], ["LOKI · Cometa", "Mitica", "livello", 85], ["SURREXI · Cometa", "Mitica", "livello", 85], ["NYX · Cometa", "Mitica", "livello", 85], ["ATLAS · Cometa", "Infinity", "livello", 90], ["NOVA · Cometa", "Infinity", "livello", 90], ["ECHO · Cometa", "Infinity", "livello", 90], ["LOKI · Solstizio", "Infinity", "livello", 90], ["SURREXI · Solstizio", "Infinity", "livello", 90], ["NYX · Solstizio", "Infinity", "livello", 90], ["ATLAS · Solstizio", "Infinity", "livello", 95], ["NOVA · Solstizio", "Infinity", "livello", 95], ["ECHO · Solstizio", "Infinity", "livello", 95], ["LOKI · Equinozio", "Infinity", "livello", 95], ["SURREXI · Equinozio", "Infinity", "livello", 95], ["NYX · Equinozio", "Infinity", "livello", 95], ["ATLAS · Equinozio", "Infinity", "livello", 100], ["NOVA · Equinozio", "Infinity", "livello", 100]]};
const frames=[["Classica", "cornici/cornice_classica.png", 0], ["Aurora", "cornici/cornice_aurora.png", 300], ["Brace", "cornici/cornice_brace.png", 300], ["Nebulosa", "cornici/cornice_nebulosa.png", 600], ["Smeraldo", "cornici/cornice_smeraldo.png", 600], ["Cristallo", "cornici/cornice_ghiaccio.png", 600], ["Sakura", "cornici/cornice_sakura.png", 600], ["Magma", "cornici/cornice_lava.png", 900], ["Zaffiro", "cornici/cornice_zaffiro.png", 900], ["Tempesta", "cornici/cornice_tempesta.png", 900], ["Stella d’oro", "cornici/cornice_stella.png", 900], ["Prisma", "cornici/cornice_prisma.png", 900], ["Eclissi", "cornici/cornice_eclissi.png", 1500], ["Galassia", "cornici/cornice_galassia.png", 1600], ["Mente cosmica", "cornici/cornice_cosmo.png", 1800], ["Corona reale", "cornici/cornice_corona.png", 2000], ["Bronzo stellare", "cornici/cornice_bronzo.png", 600, 10], ["Argento lunare", "cornici/cornice_argento.png", 900, 25], ["Oro champagne", "cornici/cornice_oro.png", null, 50], ["Cornice leggendaria", "cornici/cornice_leggendaria.png", null, 80], ["Celeste", "cornici/cornice_celeste.png", 450, 15], ["Fiorita", "cornici/cornice_fiorita.png", 450, 20], ["Costellazione", "cornici/cornice_costellazione.png", 600, 30], ["Alata", "cornici/cornice_alata.png", 600, 35], ["Falce di luna", "cornici/cornice_luna.png", 900, 40], ["Cristallo", "cornici/cornice_cristallo.png", 900, 60]];
const portraits=[["Viaggiatrice del tempo", "avatar/avatar_viaggiatrice.webp", 200], ["Volpe stellare", "avatar/avatar_volpe.webp", 200], ["Gufo saggio", "avatar/avatar_gufo.webp", 250], ["Astronoma", "avatar/avatar_astronoma.webp", 250], ["Bibliotecaria", "avatar/avatar_bibliotecaria.webp", 250], ["Cartografo", "avatar/avatar_cartografo.webp", 300], ["Alchimista", "avatar/avatar_alchimista.webp", 300], ["Monaco cosmico", "avatar/avatar_monaco.webp", 300], ["Pilota", "avatar/avatar_pilota.webp", 350], ["Robot", "avatar/avatar_robot.webp", 350], ["Sirena delle stelle", "avatar/avatar_sirena.webp", 400], ["Draghetto", "avatar/avatar_drago.webp", 450], ["Gatta astronauta", "avatar/avatar_gatta_astronauta.webp", 300], ["Lupo d’argento", "avatar/avatar_lupo_argento.webp", 300], ["Bardo", "avatar/avatar_bardo.webp", 350], ["Giardiniera lunare", "avatar/avatar_giardiniera_lunare.webp", 350], ["Detective", "avatar/avatar_detective.webp", 400], ["Pirata del cielo", "avatar/avatar_pirata_cielo.webp", 400], ["Maga delle stelle", "avatar/avatar_maga_stelle.webp", 450], ["Cavaliere lunare", "avatar/avatar_cavaliere_lunare.webp", 450], ["Oracolo", "avatar/avatar_oracolo.webp", 500], ["Fenice", "avatar/avatar_fenice.webp", 600]];

const studioImage=(k,i)=>(k==='avatar'?'./mod/corte/':'studio/')+k+'/'+String(i+1).padStart(i<30?2:3,'0')+'.webp';
function studioGoods(k){
 return library[k].map(([n,r,,lv],i)=>[n,studioImage(k,i),({'Comune':300,'Non comune':450,'Rara':600,'Epica':900})[r]??null,lv,r])
}
function studioPrizes(k){
 const amount={risolti:wonWords().length,serie:record(),perfetti:perfect(),pochiIndizi:seed(30)+S.history.filter(t=>t.win&&t.hints<=1).length,partite:gamesCount(),grado:Math.max(rankList.indexOf(S.rank)-(S.novice?1:0),0),stagioni:0};
 return library[k].map(([n,r,m,v],i)=>[n,r+' · '+({risolti:'Parole trovate',serie:'Giorni di fila',perfetti:'Al primo colpo',pochiIndizi:'Con un solo indizio',partite:'Partite giocate',grado:'Grado raggiunto',stagioni:'Stagioni completate'})[m]+' · '+num(amount[m])+' / '+num(v),studioImage(k,i),amount[m]>=v])
}
const selector=(p,choices,fn)=>tabBar(choices,p.tab||0,idx=>{p.tab=idx;p.more=0;refresh();if(fn)fn()});
function trophyPage(p){
 const tab=p.tab||0;
 const list=tab===0?[...prizeTable,...studioPrizes('medaglie')]:tab===1?studioPrizes('trofei'):tab===2?studioPrizes('badge'):[];
 const shown=list.filter(x=>!p.mine||earned(x)),n=12+(p.more||0);
 open('Bacheca',head('Riconoscimenti',tab===3?'Finale del circuito':list.filter(earned).length+' di '+list.length,tab===3?'I tuoi biglietti per il Mondiale.':'Tocca un premio per leggere il traguardo.',iconPath('trofei'))+selector(p,['Medaglie','Trofei','Badge','Ticket'])+(tab===3?ring(pic(reward('ticket_torneo'),'cr-prize'))+facts([[S.sfide?.tickets??(S.novice?0:3),'Settimanali'],[S.sfide?.world??0,'Mondiali']])+text(S.sfide?.world?'Il ticket mondiale vale per l’ingresso al Mondiale.':'Servono quattro ticket settimanali per partecipare alla finale del circuito.','muted center')+btn('Scopri i tornei','tornei'):btn(p.mine?'Mostra tutti':'Solo ottenuti',()=>{p.mine=!p.mine;refresh()},'mini',p.mine?'eye':'check')+prizes(shown.slice(0,n))+(shown.length>n?btn('Mostra altri premi',()=>{p.more=(p.more||0)+12;refresh()},'soft'):'')+(!shown.length?text('Non hai ancora ottenuto premi in questa sezione.','muted'):'')),iconPath('trofei'))
}
add('medaglie','Medaglie','Profilo',trophyPage);add('bacheca','Bacheca e ticket','Profilo',p=>{p.tab??=1;trophyPage(p)});
function starField(names,fn){
 const pts=[[16,21],[42,12],[56,28],[78,19],[91,35],[74,47],[51,51],[36,41],[15,53],[9,73],[27,88],[43,73],[63,81],[83,73],[89,91],[67,61],[28,26],[35,58],[11,39],[50,92]];
 return `<div class="cr-sky"><svg viewBox="0 0 100 100" aria-hidden="true"><polyline points="${pts.slice(0,names.length).map(x=>x.join(',')).join(' ')}" fill="none" stroke="#abeaff99" stroke-width=".34"/></svg>${names.slice(0,20).map((w,j)=>tap(ico('star',j%3===0?23:16),()=>fn(w,j),'cr-spark',w,`style="left:${pts[j][0]}%;top:${pts[j][1]}%"`)).join('')}</div>`
}
function revealWord(w){
 const h=S.history.find(x=>x.win&&String(x.word).toLowerCase()===w.toLowerCase());
 pop('Una parola, una stella',`<div class="stack center">${ring(`<h2 class="cr-starword">${esc(w)}</h2>`)}${text(Object.keys(words).find(k=>words[k].includes(w))||'Le tue scoperte','kicker')}${h?facts([[h.points,'Punti'],[h.tries,'Tentativi'],[h.hints,'Indizi']]):muted('Scoperta archiviata')}${btn('Torna alle stelle',closePop,'soft')}</div>`)
}
function collection(p){
 const found=wonWords(),pos=(p.part||0)*20;
 const area=selector(p,['Le tue stelle','Per tema','Parole']);
 let body='';
 if(!p.tab&&!found.length)body=head('Il tuo cielo','Accendi la prima stella','Ogni parola che trovi prende posto nel cielo.','arte/atlante.webp')+btn('Gioca in Solo','solo');
 else if(!p.tab){
  body=`<div class="center stack"><h2>${found.length===1?'1 stella':found.length+' stelle'} nel tuo cielo</h2>${muted('Tocca una stella per ritrovare la parola.')}${starField(found.slice(pos,pos+20),revealWord)}${found.length>20?btn('Costellazione '+(1+(p.part||0))+' di '+Math.ceil(found.length/20)+' · Avanti',()=>{p.part=(1+(p.part||0))%Math.ceil(found.length/20);refresh()},'ghost','next'):''}${btn('Trova altre parole','solo')}</div>`
 }else if(p.tab===1){
  body=Object.entries(words).map(([k,a])=>{
   const n=a.filter(x=>found.includes(x)).length;
   return row(k,n+'/'+a.length+(n===a.length?' · Completa':''),()=>pop(k,`<div class="stack">${bar(n,a.length)}${a.map(w=>found.includes(w)?row(w,'Scoperta',()=>revealWord(w),'star'):row('Parola nascosta','Da trovare','solo','lock')).join('')}</div>`),n===a.length?'crown':'star')
  }).join('')
 }else if(!found.length)body=head('Le tue parole','Ancora nessuna parola','Qui troverai le tue scoperte.','arte/carta_raccolta.webp')+btn('Gioca in Solo','solo');else body=btn('Album per tema','lessico','soft','book')+`<input id="cr-search" class="field" placeholder="Cerca tra le parole" aria-label="Cerca tra le parole"><p id="cr-none" hidden>Nessun risultato. Prova con un’altra parola.</p>${found.map(w=>row(w,'Apri il ricordo',()=>revealWord(w),'star')).join('')}`;
 open('Raccolta',area+body,sky('nebulosa'));
 if(p.tab===2)bind('#cr-search','input',e=>{
  let count=0;document.querySelectorAll('.cr-page .ce-row').forEach((a,i)=>{a.hidden=!found[i].toLowerCase().includes(clean(e.target.value).toLowerCase());if(!a.hidden)count++});q('none').hidden=!!count
 })
}
add('raccolta','Raccolta','Profilo',collection);add('costellazione','Costellazione personale','Profilo',collection);
add('parole','Le mie parole','Profilo',p=>{p.tab??=2;collection(p)});
const labels=['Orbi','Cornici','Sfondi','Monete','Ritratti','Aiuti','Studio'];
const fields=['orb','frame','sky','', 'avatar'];
const galleries=[
 [['Fenice',600,'Due ali di fuoco si rincorrono tra le stelle. Una nuova luce per la tua sfera.'],['Oceano',400,'Una corrente blu porta il chiarore degli abissi.'],['Aurora',300,'Il cielo del nord si accende a ogni tentativo.'],['Infinito',700,'Un universo racchiuso in una goccia di vetro.'],['Nebulosa',250],['Galassia',400],['Cristallo',450,'','ghiaccio'],['Buco nero',550],['Sole d’oro',650,'','sole'],['Lucciole',350],['Cristallo rosa',450],['Tempesta',500],['Orizzonte',0]].map(([n,v,d,id])=>[n,v?'skin/orbe_'+(id||n.toLowerCase().replace(' ','_'))+'.webp':'',v,0,d]),
 [...frames,...studioGoods('cornici')],
 [['Orizzonte',sky('orizzonte'),300],['Aurora',sky('aurora'),400],['Nebulosa',sky('nebulosa'),500],['Cosmo','',0]],[],
 [...portraits,...['nova','atlas','loki','nyx','echo'].map((n,i)=>[upper(n),'personaggi/'+n+'_base.png',[300,300,350,450,450][i]]),...studioGoods('avatar')]
];
const own=item=>item[2]===0||c.owned.includes(item[1])||item[3]>0&&level()>=item[3], wearing=(tab,item)=>S[fields[tab]]===item[1], display=(tab,item)=>item[1]||(tab===0?'skin/orbe_nebulosa.webp':iconPath('affinity_universo'));
function stage(tab,item){
 const img=display(tab,item);
 return tab===0?pic(img,'cr-orb'):tab===1?avi(S.avatar,134,img):tab===2?pic(img,'cr-backdrop'):avi(img,142,S.frame)
}
function spend(title,price,cb,body=''){
 const short=S.coins<price;
 pop(title,`<div class="stack center">${body}${short?text('Ti mancano '+num(price-S.coins)+' monete.'):facts([[num(S.coins),'Saldo'],[num(price),'Costo'],[num(S.coins-price),'Residuo']])}${btn(short?'Trova monete':'Conferma · '+num(price),()=>{
  if(short||S.coins<price)return go('negozio',{tab:3});
  S.coins-=price;cb();finish('Acquisto completato','coin')
 },'primary',reward('moneta'))}${muted('Solo monete di prova. Nessun addebito reale.')}${btn('Annulla',closePop,'ghost')}</div>`)
}
function tryItem(tab,item,price=item[2]){
 if(wearing(tab,item))return toast('Questo aspetto è già in uso.');
 const apply=()=>{S[fields[tab]]=item[1];if(!c.owned.includes(item[1]))c.owned.push(item[1])};
 if(own(item)){apply();return finish('Aspetto aggiornato')}
 if(price===null)return toast('Si sblocca al livello '+item[3]+'.');
 spend('Sblocca '+item[0],price,apply,ring(stage(tab,item),'cr-sm')+muted('L’aspetto verrà applicato subito.'))
}
function shopShelf(tab,items){
 return shelf(items.map(item=>specimen(display(tab,item),item[0],wearing(tab,item)?'In uso':own(item)?'Posseduto':item[2]??'Liv. '+item[3],()=>go('negozio',{tab,id:item[1]}),wearing(tab,item))))
}
function paidOffer(){
 const active=c.plus>Date.now();
 const packs=[1000,3300,6000,13000];
 return head('Monete e Plus','La tua riserva',num(S.coins)+' monete · '+S.tokens+' gettoni indizio',iconPath('emporio'))+tile('Ruota delle stelle',c.spinDate===today()?'Gira con 50 monete':'Hai un giro gratuito','ruota',iconPath('ruota_astrale'))+row('Forziere del giorno',c.chestDate===today()?'Già riscosso':canClaim()?'Apri il tuo premio':'Vinci una partita per aprirlo','forziere',reward('scrigno_chiuso'))+sec('Pacchetti di prova')+muted('Le monete sono simulate e restano in questo browser.')+shelf(packs.map((n,i)=>specimen(reward('monete_pacchetto_'+(i+1)),num(n),'Simula',()=>confirm('Pacchetto di prova','Aggiungere '+num(n)+' monete al saldo di questa anteprima?','Simula acquisto',()=>{S.coins+=n;(c.packs??=[]).push(n);finish('Monete di prova aggiunte','coin')}))),'cr-duo')+sec('Allusive Plus')+`<div class="panel stack">${text(active?'Attivo fino al '+new Date(c.plus).toLocaleDateString('it-IT'):'30 giorni · nessun rinnovo automatico','gold')}${muted('Anteprima di Plus. Le risposte di Surrexi restano dimostrative.')}${active?btn('Visita Surrexi','surrexi'):btn('Attiva · 10.000 monete',()=>spend('Allusive Plus',10000,()=>c.plus=Date.now()+2592000000))}${btn('Ripristina acquisti',()=>pop('Acquisti locali',text(c.packs?.length?'Hai già ricevuto '+num(c.packs.reduce((t,v)=>t+v,0))+' monete nei pacchetti di prova.':'Nessun acquisto di prova su questo dispositivo.')+muted('Il ripristino App Store è disponibile solo nell’app.')),'ghost')}</div>`
}
function helps(){
 const items=[['3 gettoni indizio',75,3,0,'gettone'],['10 gettoni indizio',200,10,0,'gettoni_pacco'],['Scudo serie',120,0,1,'scudo_serie'],['Pacchetto Esploratore',250,5,1,'regalo']];
 return head('Aiuti','La tua scorta',S.tokens+' gettoni indizio · '+S.shields+'/3 scudi serie',iconPath('emporio'))+items.map(([name,v,t,s,im],i)=>row(name,i===3&&c.pack?'Già riscattato':num(v)+' monete · '+['Un indizio extra per gettone','Risparmi 50 monete','Protegge la serie Daily','5 gettoni, uno scudo e la cornice Aurora'][i],()=>{
  if(i===2&&S.shields>=3)return toast('Hai già 3 scudi serie.');
  if(i===3&&c.pack)return toast('Pacchetto già acquistato.');
  spend(name,v,()=>{S.tokens+=t;S.shields=Math.min(3,S.shields+s);if(i===3){c.pack=true;c.owned.push(frame('aurora'))}},s&&S.shields>=3?muted('Hai già il massimo di scudi. Riceverai gli altri oggetti.'):'')
 },reward(im))).join('')+btn(canClaim()&&c.chestDate!==today()?'Apri il forziere':'Forziere del giorno','forziere','soft','gift')
}
function collectionGoods(p){
 const tab=Number(p.tab)||0, list=galleries[tab].filter(x=>!p.mine||own(x)),n=(p.more||0)+15;
 open(p.mine?'Collezione':'Catalogo',tabBar(['Orbi','Cornici','Sfondi','Ritratti'],[0,1,2,4].indexOf(tab),i=>go('guardaroba',{tab:[0,1,2,4][i],mine:p.mine}))+sec(labels[tab]+' · '+list.length,p.mine?'Tutti':'I miei',()=>go('guardaroba',{tab,mine:!p.mine}))+shopShelf(tab,list.slice(0,n))+(n<list.length?btn('Mostra altri',()=>{p.more=n;refresh()},'soft'):'')+btn('Personalizza il profilo','personalizza','ghost'),sky('nebulosa'))
}
add('guardaroba','Catalogo e collezione','Shop',collectionGoods);
add('negozio','Shop','Shop',p=>{
 const t=Number(p.tab)||0;
 const select=j=>go('negozio',{tab:j});
 let body=tabBar(labels.slice(0,4),t,select);
 if(t===3)body+=paidOffer();
 else if(t===5)body+=helps();
 else{
  const list=galleries[t],idx=Math.max(0,list.findIndex(x=>x[1]===p.id)),it=list[idx];
  const move=d=>go('negozio',{tab:t,id:list[(idx+d+list.length)%list.length][1]});
  const price=wearing(t,it)?'In uso':own(it)?'Indossa':it[2]===null?'Si sblocca al livello '+it[3]:'Acquista　·　'+num(it[2]);
  body+=ring(stage(t,it)+tap(ico('back'),()=>move(-1),'cr-swap cr-prev','Precedente')+tap(ico('next'),()=>move(1),'cr-swap cr-next','Successivo'),'cr-shop')+`<div class="cr-caption center stack"><div class="kicker">${['Aspetto dell’orbe','Cornice','Sfondo','','Ritratto'][t]}</div><h1>${esc(it[0])}</h1>${text(it[4]||(t===0?'Scegli una nuova luce per la tua sfera.':t===1?'Una nuova cornice per il tuo ritratto.':t===2?'Porta questo cielo in partita.':'Una nuova identità per le tue sfide.'),'muted')}</div>`+btn(price,wearing(t,it)?null:()=>tryItem(t,it),'primary',own(it)?'check':it[2]===null?'lock':reward('moneta'))+sec(labels[t],'Vedi tutti',()=>go('guardaroba',{tab:t}))+shopShelf(t,list.slice(idx+1).concat(list).slice(0,3))+btn('La mia collezione',()=>go('guardaroba',{tab:t,mine:true}),'ghost','cards')
 }
 const special=frames.filter(x=>x[2]>0&&!own(x)),deal=special[Math.floor(Date.now()/86400000)%special.length];
 body+=sec('Reparti')+(deal?row('Offerta del giorno · −40%',deal[0]+' · '+Math.round(deal[2]*.6)+' monete',()=>tryItem(1,deal,Math.round(deal[2]*.6)),deal[1]):'')+row('Ritratti','Personaggi e volti Studio',()=>select(4),av('volpe'))+row('Aiuti e pacchetti','Gettoni indizio e scudi serie',()=>select(5),reward('gettoni_pacco'))+row('Monete e Plus','Forziere, ruota e pacchetti',()=>select(3),reward('monete_pacchetto_1'));
 open('Shop',body,iconPath('emporio'),true)
});
add('personalizza','Personalizza il profilo','Profilo',p=>{
 const t=p.tab||0;const look=[0,1,2,4];
 const selects=tabBar(['Identità','Aspetto','Effetti'],t,i=>go('personalizza',{tab:i}));
 let body=selects;
 if(!t)body+=ownHero()+row('Nickname',S.name,editNick,'edit')+row('Stato pubblico',c.status||'Scegli uno stato',changeStatus,'chat')+row('Titolo',c.title||'Nessun titolo',()=>pop('Titoli meritati',`<div class="stack">${titles().map(x=>btn(x||'Nessuno',()=>{c.title=x;finish('Titolo aggiornato')},x===c.title?'primary':'soft')).join('')}</div>`),'crown')+row('Account','Accesso e preferenze','account','user');
 if(t===1)body+=look.map(i=>sec(labels[i],'Vedi tutti',()=>go('guardaroba',{tab:i}))+shopShelf(i,galleries[i].filter(own).slice(0,3))).join('')+sec('Sfondo del profilo')+shelf([sky('profilo'),...Array.from({length:30},(_,i)=>'studio/profilo/sp'+String(i+1).padStart(2,'0')+'.jpg')].map((image,i)=>specimen(image,i?'Cielo '+i:'Origine',c.profile===image?'In uso':i>level()?'Liv. '+i:'Usa',()=>pop('Sfondo del profilo',`<div class="stack">${pic(image,'cr-scenery')}${btn(i>level()?'Si sblocca al livello '+i:'Usa',i>level()?null:()=>{c.profile=image;finish('Sfondo aggiornato')})}</div>`),c.profile===image)));
 if(t===2)body+=sec('Effetti del profilo')+muted('Tocca una categoria per provare il suo effetto.')+['Aura dell’avatar','Scritta di vittoria','Ingresso in partita','Scia del dito','Colore dell’orbe','Tema del cosmo'].map((label,i)=>{
   const sets=['Classico','Aurora','Fuoco','Ametista'];
   const change=n=>{c.effects[i]=n;save();refresh();preview(n)};
   const preview=n=>{
    const colors=['#ffe2a1','#89f5ec','#ff8854','#d4a0ff'];
    pop(label,`<div class="stack center">${tabBar(sets,n,change)}<div class="cr-effect" id="cr-effect" style="--hue:${colors[n]}">${i===0?avi(S.avatar,115,S.frame):i===1?'Vittoria':i===2?esc(S.name):i===3?'Trascina il dito':i===4?pic(S.orb||'skin/orbe_aurora.webp','cr-prize'):ico('star',59)}</div>${btn('Fine',closePop)}</div>`)
    if(i===3)q('effect').onpointermove=e=>{const el=e.currentTarget,dot=document.createElement('i');dot.style.left=e.offsetX+'px';dot.style.top=e.offsetY+'px';el.append(dot);dot.animate([{opacity:1},{opacity:0}],{duration:S.reduce?100:440}).onfinish=()=>dot.remove()}
   };
   return row(label,sets[c.effects[i]||0],()=>preview(c.effects[i]||0),'star')
 }).join('');
 open('Personalizza',body,c.profile)
})


const wheel=[['20 monete',30,'moneta'],['1 gettone',18,'gettone'],['50 monete',18,'moneta'],['1 scudo',12,'scudo_serie'],['100 monete',10,'moneta'],['3 gettoni',7,'gettoni_pacco'],['300 monete',4,'moneta'],['Galassia',1,'']];
add('ruota','Ruota delle stelle','Premi',()=>{
 const free=c.spinDate!==today(),deg=c.wheel?.deg||0;let busy=false;
 function spin(cost){
  if(busy||!cost&&c.spinDate===today()||cost>S.coins)return;
  busy=true;
  const x=Math.random()*100;let sum=0;
  const j=wheel.findIndex(([,v])=>(sum+=v)>x);
  let name=wheel[j][0];
  S.coins-=cost;if(!cost)c.spinDate=today();
  if(j===1||j===5)S.tokens+=j===1?1:3;
  else if(j===3){if(S.shields<3)S.shields++;else{name='1 gettone · scudi al massimo';S.tokens++}}
  else if(j===7){if(c.owned.includes(frame('galassia'))){name='500 monete · Galassia già tua';S.coins+=500}else c.owned.push(frame('galassia'))}
  else S.coins+=parseInt(name);
  c.wheel={deg:-j*45,name};save();
  q('roll').textContent='La ruota gira…';
  document.querySelectorAll('.cr-wheel-area button').forEach(el=>el.disabled=true);
  const a=q('disc').animate([{transform:'rotate('+deg+'deg)'},{transform:'rotate('+(1440-j*45)+'deg)'}],{duration:S.reduce?100:2550,easing:'cubic-bezier(.15,.55,.12,1)',fill:'forwards'});
  a.onfinish=()=>{refresh();fx(j>=6?'win':'coin');pop(j>=6?'Premio raro!':'Hai vinto',`<div class="stack center">${ring(pic(j===7?frame('galassia'):reward(wheel[j][2]),'cr-prize'))}${text(name,'gold')}${btn('Continua',closePop)}</div>`)};
  onExit(()=>{a.onfinish=null;a.cancel()})
 }
 open('Ruota delle stelle',`<div class="cr-wheel-area stack center"><div class="cr-wheel"><div id="cr-disc" style="transform:rotate(${deg}deg)">${wheel.map(([title,,im],i)=>`<div style="transform:translateX(-50%) rotate(${i*45}deg)">${pic(im?reward(im):frame('galassia'))}<b>${esc(parseInt(title)||'★')}</b></div>`).join('')}</div>${pic(frame('galassia'),'cr-wheel-frame')}<div class="cr-center">${ico('star',36)}</div></div><h2 id="cr-roll">${c.wheel?'Ultimo premio · '+esc(c.wheel.name):'Tenta la fortuna'}</h2>${muted(free?'Un giro gratuito al giorno.':'Prossimo giro gratuito domani.')}${btn(free?'Giro gratuito':'Gira ancora · 50 monete',free||S.coins>=50?()=>spin(free?0:50):null,'primary','refresh')}${!free&&S.coins<50?btn('Trova monete',()=>go('negozio',{tab:3}),'soft'):''}${btn('Probabilità dei premi',()=>pop('Probabilità',wheel.map(([n,v])=>line(n,v+'%')).join('')+muted('Se hai già la cornice Galassia, ricevi 500 monete. Con tre scudi, lo scudo viene sostituito da un gettone nella prova.')),'ghost','info')}</div>`,iconPath('ruota_astrale'))
});
function accessPrize(){
 const prev=new Date();prev.setDate(prev.getDate()-1);
 const collected=c.access===today();
 const day=collected?c.day:c.access===prev.toLocaleDateString('sv-SE')?c.day%7+1:1;
 const money=[10,15,20,25,30,40,50][day-1];
 function take(){
  if(c.access===today())return;
  c.access=today();c.day=day;S.coins+=money;let extra='';
  if(day===7){
   const f=frames.find(m=>m[2]&&m[2]<=500&&!own(m));
   if(f){c.owned.push(f[1]);extra=' e cornice '+f[0]}else{S.tokens+=3;extra=' e 3 gettoni'}
  }
  finish('+'+money+' monete'+extra,'coin')
 }
 return `<div class="panel stack"><div class="spread"><h2>Premio del giorno</h2>${pic(reward(day===7?'scrigno_chiuso':'regalo'),'cr-stamp')}</div><div class="cr-days">${[10,15,20,25,30,40,50].map((v,i)=>`<span class="${day===i+1?'now':''}">${i+1<day||day===i+1&&collected?ico('check',16):pic(reward('moneta'))}${v}</span>`).join('')}</div>${muted('Giorno '+day+' di 7 · '+(collected?'Torna domani.':'Al settimo giorno ti aspetta anche un oggetto.'))}${collected?'':btn('Ritira '+money+' monete',take,'soft','gift')}</div>`
}
add('forziere','Il forziere astrale','Premi',()=>{
 const used=c.chestDate===today(),locked=!used&&!canClaim();
 function claim(){
  if(c.chestDate===today()||!canClaim())return refresh();
  c.chestDate=today();S.coins+=150;finish('150 monete aggiunte','win')
 }
 open('Forziere',`<div class="center stack"><div class="kicker">Prima vittoria del giorno</div>${ring(pic(reward(used?'scrigno_aperto':'scrigno_chiuso'),'cr-chest'),'cr-shop')}<h1>${used?'Tesoro riscosso':'Il forziere astrale'}</h1>${text(used?'Hai ricevuto 150 monete. Torna domani per un nuovo premio.':locked?'Vinci una partita oggi per ricevere 150 monete.':'La tua prima vittoria ha acceso il sigillo. Aprilo per scoprire il premio.','muted')}${btn(used?'Visita lo Shop':locked?'Gioca in Solo':'Apri il forziere',used?'negozio':locked?'solo':claim,'primary',used?'shop':locked?'play':'gift')}${btn('Ruota delle stelle','ruota','ghost','star')}</div>`+accessPrize(),sky('vittoria'))
});
const letters=()=>[...c.mail,...(S.novice?[]:[{id:'challenge',title:'La sfida di Lina',desc:'Lina ti ha lasciato un enigma. Riuscirai a battere il suo punteggio?',to:'sfide-amici'}]),{id:'stars',title:'Un cielo da completare',desc:'Scopri le parole che sono diventate stelle.',to:'raccolta'},{id:'gift',title:'Un regalo di benvenuto',desc:canClaim()?'Nello scrigno ti aspettano 150 monete per la tua prima vittoria.':'Vinci una partita e apri il tuo primo forziere.',to:'forziere'}].filter(x=>!c.trash.includes(x.id));
CE.unreadMail=()=>letters().filter(x=>!c.read.includes(x.id)).length;
add('posta','Posta e premi di accesso','Amici',()=>{
 function show(x){
  if(!c.read.includes(x.id)){c.read.push(x.id);save();refresh()}
  pop(x.title,`<div class="stack">${text(x.desc)}${x.to?btn('Apri',x.to):''}${btn('Elimina messaggio',()=>confirm('Eliminare il messaggio?','Il messaggio verrà eliminato da questa anteprima.','Elimina',()=>{c.trash.push(x.id);finish('Messaggio eliminato')},true),'ghost','close')}</div>`)
 }
 const list=letters();
 open('Posta',head('La tua casella',CE.unreadMail()?CE.unreadMail()+' da leggere':'Tutto letto','Inviti, regali e avvisi',iconPath('lanterne'))+accessPrize()+sec('Messaggi')+(list.length?list.map(x=>row(x.title,(c.read.includes(x.id)?'':'Nuovo · ')+x.desc,()=>show(x),c.read.includes(x.id)?'mail':'star')).join(''):muted('Non hai messaggi.')))
});
function dispatch(type,ref,i,word,returnTo,mode='solo'){
 const key='corte-'+Date.now();
 c.task={type,i,mode,start:Date.now(),club:c.club?.name,nick:ref,ref:key};save();
 go('partita',{mode,word,ref:key,returnTo,opponent:ref})
}
function makeFriend(value){
 const n=value.trim().replace(/^@/,'');
 if(n.toLowerCase()===S.name.toLowerCase()||n.toUpperCase()===c.code)return 'Non puoi aggiungere il tuo stesso profilo.';
 const name=/^AFF-[a-z\d]{4,10}$/i.test(n)?'Viandante'+n.slice(-4):n;
 if(!/^[a-z0-9._]{3,16}$/i.test(name))return 'Usa un codice AFF-… o un nickname valido.';
 if(c.blocked.some(x=>x.toLowerCase()===name.toLowerCase()))return 'Sblocca prima questo giocatore.';
 if(c.friends.some(x=>x.toLowerCase()===name.toLowerCase()))return 'È già tra i tuoi amici.';
 c.friends.push(name);finish('Amico aggiunto')
}
function challenge(n){
 if(c.blocked.includes(n))return toast('Profilo bloccato.');
 const start=()=>{const d=c.duels.find(x=>x.nick===n&&x.result==null);if(!d)c.duels.unshift({nick:n,type:'Enigma',target:140});delete c.task;save();go('sfide-amici')};
 pop('Sfida @'+n,`<div class="stack">${row('Duello dal vivo','Simula un incontro amichevole',()=>go('partita',{mode:'classica',opponent:n,rivalAvatar:portrait(n),returnTo:'amici'}),'bolt')}${row('Enigma condiviso','Confronta i punteggi sullo stesso enigma',start,'star')}${row('Filo condiviso','Gioca i cinque enigmi a tema','filo','book')}${muted('I profili e le sfide sono simulati in questo browser.')}</div>`)
}
function manageFriend(n){
 const isFriend=c.friends.includes(n);
 const del=()=>{c.friends=c.friends.filter(a=>a!==n);c.duels=c.duels.filter(a=>a.nick!==n);delete c.task};
 const report=()=>edit('Segnala @'+n,'Descrivi il problema. La prova rimane in questo browser.','',160,()=>{c.reported.push(n);finish('Segnalazione di prova salvata')},'Salva prova',true);
 pop('@'+n,`<div class="stack">${isFriend?btn('Rimuovi dagli amici',()=>confirm('Rimuovere @'+n+'?','Le sfide con questo amico saranno rimosse.','Rimuovi',()=>{del();finish('Amico rimosso')},true),'soft'):''}${btn('Segnala',report,'soft','flag')}${btn('Blocca',()=>confirm('Bloccare @'+n+'?','Il profilo non potrà più sfidarti.','Blocca',()=>{del();c.blocked.push(n);finish('Profilo bloccato')},true),'danger','lock')}</div>`)
}
const gift=n=>{
 const remaining=300-c.gifts.filter(x=>x.date===today()).reduce((a,x)=>a+x.value,0);
 pop('Un regalo per @'+n,`<div class="stack center">${pic(reward('regalo'),'cr-prize')}${text('Puoi regalare ancora '+remaining+' monete oggi.')}${muted('Disponibili '+num(S.coins)+' · Massimo 300 al giorno.')}${[20,50,100].map(v=>btn(v+' monete',Math.min(remaining,S.coins)>=v?()=>confirm('Conferma regalo','Regalare '+v+' monete di prova a @'+n+'?','Regala',()=>{if(S.coins<v)return toast('Saldo insufficiente.');S.coins-=v;c.gifts.push({nick:n,value:v,date:today()});finish('Regalo di prova consegnato','coin')}):null,'soft',reward('moneta'))).join('')}</div>`)
};
add('sociale','Profilo pubblico','Amici',p=>{
 const n=clean(p.nick||p.name||'Lina');if(n===S.name)return open('Il tuo profilo',ownHero()+btn('Apri il profilo','profilo'));
 if(c.blocked.includes(n))return open('Profilo bloccato',head('Privacy','@'+n,'Non ricevi più inviti da questo giocatore.',iconPath('osservatorio'))+btn('Sblocca',()=>{c.blocked=c.blocked.filter(x=>x!==n);finish('Profilo sbloccato')}));
 const i=Math.max(0,others.indexOf(n)),known=c.friends.includes(n);
 open('Profilo pubblico',ring(avi(p.avatar||portrait(n),135,frame('celeste')))+`<div class="stack center"><h1>@${esc(n)}</h1>${text((i%3?'Pronto per un duello':'In cerca di una squadra')+' · Livello '+(12+i),'gold')}${muted(c.club?.members.includes(n)?c.club.name:'Viaggiatore indipendente')}</div>`+facts([[2168-i*8,'Elo duelli'],[134-i,'Vittorie'],[9+i,'Pareggi']])+btn(known?'Sfida @'+n:'Aggiungi agli amici',()=>{if(known)return challenge(n);const e=makeFriend(n);if(e)toast(e)},'primary',known?'bolt':'plus')+btn('Regala monete',()=>gift(n),'soft','gift')+`<div class="panel">${line('Duelli nel circuito',140+i)}${line('Duelli con giocatori',87+i)}${line('Punti circuito',3045-i*8)}${line('Partite',284+i*7)}${line('Serie record',17+i)}${line('Punti settimana',930-i*12)}${line('Punti stagione',1460-i*13)}${line('Ultima partita','Oggi')}</div>`+btn('Gestisci profilo',()=>manageFriend(n),'ghost','settings')+muted('Profilo dimostrativo.'))
});
const friendRow=n=>row('@'+n,'Apri il profilo · Livello '+(12+Math.max(0,others.indexOf(n))),()=>go('sociale',{nick:n}),portrait(n));
const qr=()=>{pop('Il tuo codice amico',`<div class="stack center"><div id="cr-qr"></div><h2>${esc(c.code)}</h2>${muted('Il QR contiene il codice di prova, senza link esterni.')}${btn('Copia codice',()=>copy(c.code),'soft','copy')}</div>`);
 const box=q('qr');
 import('./corte/qr-local.js').then(lib=>{if(box.isConnected)box.innerHTML=lib.make(c.code)}).catch(()=>{if(box.isConnected)box.textContent='QR non disponibile. Copia il codice qui sotto.'});
}
async function copy(value){
 try{await navigator.clipboard.writeText(value);toast('Copiato')}catch{pop('Copia manualmente',`<p style="user-select:text">${esc(value)}</p>`)}
}
function duels(){
 const list=c.duels.map((d,i)=>{
  const done=d.result!=null;
  const outcome=!done?'Da giocare':d.result>d.target?'Vinta':d.result===d.target?'Pareggio':'Persa';
  return `<div class="panel stack"><div class="spread"><div class="line">${avi(portrait(d.nick),40)}<b>@${esc(d.nick)}</b></div><span class="pill">${outcome}</span></div>${done?facts([[d.result,'Tu'],[d.target,'@'+d.nick]])+(d.reaction?text('Reazione · '+d.reaction,'gold center'):btn('Invia una reazione',()=>pop('Una reazione',`<div class="stack">${['Che sfida!','Ottima mossa','Rivincita?'].map(x=>btn(x,()=>{d.reaction=x;finish('Reazione salvata')},'soft','heart')).join('')}</div>`),'soft','heart')):muted('Batti '+d.target+' punti per ricevere 30 monete.')+btn('Gioca la sfida',()=>dispatch('amicizia',d.nick,i,['candela','bussola','nuvola'][i%3],'sfide-amici'),'primary','play')}</div>`
 });
 return list.join('')||head('Duelli','Nessuna sfida','Scegli un amico e lancia una sfida.',iconPath('arena'))+btn('Scegli un amico','amici')
}
function invite(){
 return head('Il tuo codice amico',c.code,'Inizia un’amicizia tra le stelle.',iconPath('osservatorio'))+`<div class="grid">${btn('Mostra QR',qr,'soft','eye')}${btn('Copia codice',()=>copy(c.code),'soft','copy')}</div>`+btn('Copia invito',()=>copy('Gioca con me ad Allusive! Il mio codice amico è '+c.code+'.'),'ghost','send')+sec('I tuoi inviti')+muted('Dopo le prime cinque partite dell’amico, ricevete 100 monete a testa. Inviti simulati.')+(referred()?line('Le tue partite con codice',S.earned[referralKey]?'Premio ricevuto':Math.min(5,S.history.length)+'/5'):'')+(S.novice?[]:[['Bea',5],['Teo',3]]).map(([n,k])=>`<div class="panel">${line('@'+n,k===5?'Premio ricevuto':k+'/5 partite')}${bar(k,5)}</div>`).join('')
}
function friends(p){
 const tab=p.tab||0;
 let body=tabBar(['Amici','Sfide','Invita'],tab,i=>go('amici',{tab:i}));
 if(!tab)body+=head('Codice amico',c.code,'Scopri chi sta giocando con te.',iconPath('cittadella'))+`<div class="grid">${btn('Mostra QR',qr,'soft','eye')}${btn('Aggiungi',()=>edit('Aggiungi un amico','Usa un codice AFF-… o @nickname. Prova con @Sole.','',22,n=>{const err=makeFriend(n);if(err)error(err)},'Aggiungi'),'soft','plus')}</div>`+row('Gioca un enigma condiviso','Inserisci un codice di prova',()=>edit('Enigma condiviso','Prova AFF-LUCE o AFF-CIELO.','',18,v=>{const word={'AFF-LUCE':'faro','AFF-CIELO':'nuvola'}[v.toUpperCase()];if(!word)return error('Codice non riconosciuto.');go('partita',{word,mode:'solo',returnTo:'amici'})},'Gioca'),'play')+sec('Amici · '+c.friends.length,'Attività','attivita')+(c.friends.map(friendRow).join('')||muted('Aggiungi il tuo primo amico con il codice.'))+row('Club','Incontra il gruppo','club','shield')+row('Profili bloccati',c.blocked.length+' profili',()=>pop('Profili bloccati',c.blocked.map(friendRow).join('')||muted('Nessun profilo bloccato.')),'lock');
 else body+=tab===1?duels():invite();
 open('Amici e sfide',body)
}
add('amici','Amici e sfide','Amici',friends);add('sfide-amici','Sfide ricevute','Amici',p=>{p.tab??=1;friends(p)});add('inviti','Inviti e codice','Amici',p=>{p.tab??=2;friends(p)});
add('attivita','Attività degli amici','Amici',()=>open('Attività',head('Amici','Tra amici','Le ultime imprese dei tuoi compagni.',iconPath('lanterne'))+(c.friends.map((n,i)=>row('@'+n,['Ha vinto un duello','Ha completato il Daily','È salito di grado','Ha trovato la parola al primo colpo'][i%4]+' · '+(i*7+1)+' min fa',()=>go('sociale',{nick:n}),portrait(n))).join('')||muted('Qui compariranno le attività dei tuoi amici.'))+btn('Torna agli amici','amici','ghost')))


const clubs=[['Orsa maggiore','ORSA',8,26,true,6750],['I custodi','LUCE',11,30,true,6420],['Orizzonte','ORIZ',9,23,false,5900],['Luna d’oro','LUNA',8,18,true,4320],['Lupi del nord','NORD',4,15,true,3890],['Sole nascente','SOL',3,6,true,3100],['I poeti','RIMA',6,11,false,2800]];
const staff=b=>b?.role==='Capo'||b?.role==='Vice';
const chief=b=>b?.role==='Capo';
const clubRoute=(id,title,render)=>add(id,title,'Club',p=>{
 if(!c.club)return directory(p);
 render(c.club,p)
});
function clubPage(title,html,nav=false){open(title,html,iconPath('cittadella'),nav)}
function clubLog(b,msg){b.log.unshift(msg);finish(msg)}
const emblem=(b,opt=b.appearance||{})=>`<div class="cr-mark ${b.bought.includes(3)?'cr-shine':''}" style="--h:${opt.tone||0}deg;--g:${opt.gold||0}deg;--r:${opt.shape||0}%">${crest()}${opt.symbol?`<span>${ico(opt.symbol,56)}</span>`:''}</div>`;
const guildHeading=b=>head('['+b.tag+'] · '+b.role,b.name,b.motto,iconPath('cittadella'));
const rosterNames=b=>[S.name,...b.members];
const clubBase=b=>b.kind==='new'?0:1;
const symbols=['','star','sun','crown','shield','bolt','heart','fire','eye'];
const dailyPlays=b=>b.history.filter(x=>x.date===today());
const missionList=b=>[['Membri in gioco',5*clubBase(b)+(dailyPlays(b).length?1:0),5],['Parole trovate',48*clubBase(b)+dailyPlays(b).filter(x=>x.win).length,60],['Partite giocate',82*clubBase(b)+dailyPlays(b).length,100]];
function clubLobby(b){
 const done=b.played===today(),week=b.points;
 let body=ring(tap(emblem(b),staff(b)?'club-stemma':'club-membri','cr-seal',staff(b)?'Modifica stemma':'Guarda i membri'),'cr-house')+`<div class="center stack"><h1>${esc(b.name)}</h1>${b.bought.includes(2)?text('['+b.tag+']','gold'):''}${text((b.lvl>5?'Lega Oro':'Lega Bronzo')+'　·　Livello '+b.lvl+'　·　'+rosterNames(b).length+'/30 membri','gold small')}</div>`;
 body+=tap(`<span class="cr-avatars">${rosterNames(b).slice(0,5).map((n,i)=>avi(!i?S.avatar:portrait(n),35)).join('')}</span><span class="cr-link">Tutti i membri ${ico('next',16)}</span>`,'club-membri','spread cr-members');
 if(b.notice)body+=text(b.notice,'panel gold');
 body+=`<div class="panel cr-objective"><div class="spread"><h2>Obiettivo settimanale</h2><strong class="aqua small">${num(week)} / 5400</strong></div>${bar(week,5400)}<div class="line">${pic(reward('moneta'))}${text(b.claimed?'Obiettivo raggiunto · 150 monete ricevute':'150 monete a testa al traguardo','small')}</div>${b.boost>Date.now()?text('Punti doppi attivi','aqua small'):''}</div>`;
 body+=sec('Missioni di oggi','Premi',()=>pop('Missioni del club',text('Completa una missione per ottenere 1 XP per il club, 15 monete nella cassa e 2 gettoni club per ogni membro.')+facts([[b.tokens,'Gettoni club'],[b.coins,'Cassa'],[b.xp||0,'XP guadagnati']])))+`<div>${missionList(b).map(([label,n,max])=>`<div class="spread cr-line"><div class="line"><span class="cr-dot ${n>=max?'done':''}" style="--q:${Math.min(n/max*100,100)}%">${n>=max?ico('check',15):''}</span>${text(label)}</div>${text(Math.min(n,max)+' / '+max,n>=max?'aqua':'gold')}</div>`).join('')}</div>`;
 body+=btn(done?'Enigma risolto · '+b.tokens+' gettoni club':'Gioca l’enigma del club',done?'club-stelle':()=>dispatch('club',null,0,'bussola','club'),'primary',done?'check':'star')+btn('Costellazione del club','club-stelle','ghost','star');
 body+=row('Attività','Guerra, Battaglia, rivale e tornei','club-attivita','trophy')+row('Insieme','Donazioni, indovinelli e diario','club-insieme','heart')+row('Emporio del club',b.tokens+' gettoni club','club-negozio','shop')+row('Classifica dei club','Trova le altre squadre','cerca-club','globe')+row('Gestione','Stemma, inviti e impostazioni','club-gestione','settings');
 clubPage('Club',body,true)
}
clubRoute('club','Sala delle alleanze',clubLobby);
clubRoute('club-stelle','Costellazione del club',b=>{
 const names=b.lit||[],need=6;
 const stars=(b.kind==='new'?[]:['Aurora','Cigno','Stella','Mezzanotte','Cometa']).concat(names);
 const chapter=Math.floor(stars.length/need),now=stars.slice(Math.max(0,Math.floor((stars.length-1)/need))*need);
 const who=(w,i)=>pop(w,text('Stella accesa da @'+(names.includes(w)?S.name:b.members[i%b.members.length]||S.name))+btn('Chiudi',closePop,'ghost'));
 const map=now.length?starField(now,who):head('Costellazione','Accendi la prima stella','Vinci l’enigma del club per iniziare.',iconPath('atlante'));
 clubPage('Costellazione',text('Atlante settimanale','kicker center')+text(now.length===need?'Figura completata':(need-now.length)+' stelle da accendere','center gold')+map+facts([[stars.length,'Stelle'],[chapter,'Figure'],[names.length,'Contributi']])+muted('Ogni sei stelle, 20 monete a tutti. Le vittorie del club illuminano il cielo.')+btn('Gioca insieme','club-attivita')+sec('Contributi')+stars.map((w,i)=>row(w,'Tocca per conoscere l’autore',()=>who(w,i),'star')).join(''))
});
function memberActions(b,n){
 if(n===S.name)return go('profilo');
 const vice=b.vice.includes(n);
 const options=chief(b)?btn(vice?'Togli ruolo di vice':'Nomina vice',()=>{b.vice=vice?b.vice.filter(v=>v!==n):[...b.vice,n];clubLog(b,'Ruolo aggiornato')},'soft')+btn('Cedi il ruolo di capo',()=>confirm('Passaggio di consegne','@'+n+' guiderà il club. Diventerai vice.','Conferma',()=>{b.role='Vice';b.boss=n;clubLog(b,'@'+n+' è il nuovo capo')}),'soft'):'';
 const remove=staff(b)&&n!==b.boss&&(!vice||chief(b))?btn('Togli dal club',()=>confirm('Rimuovere @'+n+'?','Il giocatore uscirà dal gruppo.','Rimuovi',()=>{b.members=b.members.filter(k=>k!==n);b.vice=b.vice.filter(k=>k!==n);clubLog(b,'@'+n+' ha lasciato il club')},true),'danger'):'';
 pop('@'+n,`<div class="stack">${btn('Profilo',()=>go('sociale',{nick:n}),'soft','user')}${btn('Duello amichevole',()=>challenge(n),'soft','bolt')}${options+remove}</div>`)
}
function recruit(b){
 edit('Invita nel club','Inserisci il nickname di un giocatore di prova.','',16,v=>{
  const n=v.replace(/^@/,'');
  if(!/^[a-z0-9_.]{3,16}$/i.test(n))return error('Nickname non valido.')
  if([...rosterNames(b),...b.sent].some(x=>x.toLowerCase()===n.toLowerCase()))return error('Giocatore già presente o invitato.')
  b.sent.push(n);clubLog(b,'Invito di prova per @'+n)
 },'Invita')
}
clubRoute('club-membri','Membri e reclutamento',(b,p)=>{
 const members=rosterNames(b).map((name,i)=>({name,role:i===0?b.role:b.vice.includes(name)?'Vice':b.boss===name?'Capo':'Membro',points:i===0?Math.max(0,b.points-clubBase(b)*4100)+(p.tab?1040:0):Math.max(0,422-i*18)+(p.tab?i%5*431:0)})).sort((x,y)=>y.points-x.points);
 let top=guildHeading(b)+sec('Classifica interna',staff(b)?'Invita':'',()=>recruit(b))+selector(p,['Settimana','Sempre']);
 const resolve=(nick,yes)=>{
  if(yes&&b.members.length>=29)return toast('Club al completo.');
  b.requests=b.requests.filter(v=>v!==nick);if(yes)b.members.push(nick);
  clubLog(b,yes?'@'+nick+' è entrato nel club':'Richiesta rifiutata')
 };
 if(staff(b)&&b.requests.length)top+=row('Richieste di ingresso',b.requests.length+' richieste',()=>pop('Richieste',`<div class="stack">${b.requests.map(n=>`<div class="panel stack">${text('@'+n)}<div class="grid">${btn('Accetta',()=>resolve(n,true),'soft')}${btn('Rifiuta',()=>resolve(n,false),'ghost')}</div></div>`).join('')}</div>`),'users');
 top+=members.map(({name:n,role,points:v},i)=>row((i+1)+'°　@'+n,role+' · '+num(v)+' punti',()=>memberActions(b,n),n===S.name?S.avatar:portrait(n))).join('');
 clubPage('Membri',top+btn('Gestione del club','club-gestione','soft'))
});
const otherClubs=b=>clubs.filter(x=>x[0]!==b?.name);
clubRoute('club-attivita','Attività e rivalità',b=>{
 let body=guildHeading(b)+tile('Guerra tra club',b.war?'Contro '+b.war.enemy:'24 ore · tre enigmi uguali per tutti','club-guerra',iconPath('arena'))+row('Stanza del club','Apri una Battaglia tra membri','battaglia','users');
 body+=row('Club rivale',b.rival||'Scegli una squadra da sfidare',()=>pop('Scegli il rivale',`<div class="stack">${otherClubs(b).map(([n,,,,,v])=>row(n,num(v)+' punti',()=>{b.rival=n;clubLog(b,'Nuovo rivale · '+n)},'shield')).join('')}${btn('Nessun rivale',()=>{delete b.rival;finish()},'ghost')}</div>`),'shield')+(b.rival?facts([[b.points,'Noi'],[clubs.find(x=>x[0]===b.rival)[5],b.rival]]):'');
 body+=sec('Torneo del weekend')+row('Classifica dei club','Segui le posizioni della settimana','cerca-club','trophy')+row('Evento','La sfida in corso','evento','star')+row('Tornei','Accedi al circuito','tornei','crown')+sec('Il commento di Surrexi')+text(b.points>=5400?'Avete acceso tutte le luci. Che settimana!':'A volte la parola che ti manca è il primo pensiero di un compagno.','panel aqua')+sec('Onori della settimana')+prizes([['Lega Oro','Il club ha raggiunto la Lega Oro.','coppe/coppa_lega_oro.webp',b.lvl>=8],['Costellazione','Completa una figura stellare.','trofei/trofeo_costellazione.png',!!b.lit?.length],['Torneo','Vinci il torneo del weekend.','trofei/trofeo_torneo.png',false]]);
 clubPage('Attività del club',body)
});
clubRoute('club-guerra','Guerra tra club',b=>{
 const w=b.war,done=w&&(w.results.every(x=>x!==null)||Date.now()>w.end);
 const sum=w?w.results.reduce((n,x)=>n+(x||0),0):0;
 let body=head('Guerra tra club',w?w.enemy:'Un duello tra alleanze','Tre enigmi da risolvere entro 24 ore.',iconPath('arena'));
 if(w){
  body+=facts([[sum,b.name],[w.score,w.enemy]])+text(done?(sum>w.score?'Guerra vinta':sum===w.score?'Pareggio':'Guerra persa'):'Termina '+new Date(w.end).toLocaleString('it-IT',{dateStyle:'short',timeStyle:'short'}),'gold center');
  body+=w.results.map((points,i)=>row('Enigma '+(i+1),points==null?(done?'Non giocato':'Gioca ora'):points+' punti',done||points!=null?null:()=>dispatch('guerra',null,i,['specchio','pioggia','limone'][i],'club-guerra'),'star')).join('')
 }
 if((!w||done)&&staff(b))body+=btn('Cerca un avversario',()=>{
  b.war={enemy:b.rival||otherClubs(b)[0][0],score:270,end:Date.now()+86400000,results:[null,null,null]};clubLog(b,'Avversario trovato')
 },'primary','search');
 if((!w||done)&&!staff(b))body+=muted('Il capo o un vice può cercare un avversario.');
 clubPage('Guerra',body+muted('I punteggi degli altri club sono simulati.'))
});
function invent(b){
 pop('Nuovo indovinello',`<div class="stack">${['Parola segreta','Indizio 1','Indizio 2','Indizio 3'].map((title,i)=>`<input class="field" placeholder="${title}" aria-label="${title}" id="cr-r${i}" maxlength="${i?100:24}">`).join('')}<span role="alert" id="cr-error"></span>${btn('Aggiungi al club',()=>{
  const [word,...clues]=[0,1,2,3].map(i=>clean(q('r'+i).value));
  if(!/^[\p{L}]{2,24}$/u.test(word)||new Set(clues.map(v=>v.toLowerCase())).size!==3||clues.some(v=>!v))return error('Inserisci una parola e tre indizi diversi.');
  if(clues.some(v=>v.toLowerCase().includes(word.toLowerCase())))return error('Non inserire la soluzione negli indizi.');
  b.questions.unshift({word:word.toLowerCase(),nick:S.name,own:true,clues,tries:0});clubLog(b,'Indovinello aggiunto al gruppo di prova')
 })}${muted('Visibile soltanto in questa anteprima.')}</div>`)
}
function tryRiddle(b,d){
 if(d.own)return pop('Il tuo indovinello',text(d.word,'gold')+muted(d.clues.join(' · '))+btn('Rimuovi',()=>{b.questions=b.questions.filter(v=>v!==d);finish('Indovinello rimosso')},'danger'));
 if(d.solved||d.tries>=5)return toast('La parola era «'+d.word+'».');
 edit('Prova la tua risposta',d.clues.join(' · ')+' · '+d.word.length+' lettere · '+(5-d.tries)+' tentativi.','',24,v=>{
  d.tries++;
  if(v.toLowerCase()===d.word){d.solved=true;b.tokens+=3;clubLog(b,'Esatto! +3 gettoni club')}
  else if(d.tries>=5)finish('Tentativi finiti. La parola era «'+d.word+'».','error');
  else{save();tryRiddle(b,d);error('Non è quella. Riprova.')}
 },'Verifica')
}
clubRoute('club-insieme','Donazioni e indovinelli',b=>{
 const canDonate=b.members.length&&b.donated!==today();
 let body=head('Insieme','Un aiuto tra amici','Hai '+S.tokens+' gettoni indizio.',iconPath('lanterne'))+row('Chiedi un gettone',b.request===today()?'Richiesta già inviata':'Hai bisogno di un aiuto?',b.request===today()?null:()=>{b.request=today();if(b.members.length){S.tokens++;clubLog(b,'Hai ricevuto un gettone da @'+b.members[0])}else clubLog(b,'Richiesta salvata')},'gift');
 if(b.members.length)body+=row('@'+b.members[0]+' chiede aiuto',canDonate?'Dona un gettone · ricevi 2 gettoni club':'Hai già donato',canDonate?()=>{if(S.tokens<1)return toast('Nessun gettone disponibile');S.tokens--;b.donated=today();b.tokens+=2;b.points+=5;clubLog(b,'Gettone donato · +2 gettoni club')}:null,reward('gettone'));
 body+=sec('Indovinelli','Crea',()=>invent(b))+(b.questions.map(d=>row('@'+d.nick+' · '+(d.own?'Tuo':d.solved?'Risolto':d.tries===5?'Tentativi finiti':'Prova'),d.clues.join(' · '),()=>tryRiddle(b,d),'help')).join('')||muted('Nessun indovinello. Creane uno per i compagni.'))+sec('La settimana');
 const day=(new Date().getDay()+6)%7,progress=[48,66,33,96,55,68,72];
 body+=`<div class="cr-week">${[...'LMMGVSD'].map((l,i)=>`<div><i style="height:${i>day?0:Math.min(96,progress[i]*clubBase(b)+(i===day?b.history.length*6:0))}px"></i>${l}</div>`).join('')}</div>`+sec('Diario del club')+(b.log.length?b.log.slice(0,25).map(x=>text(x,'panel small')).join(''):muted('Qui compariranno i nuovi eventi del club.'));
 clubPage('Insieme',body)
});
clubRoute('club-negozio','Emporio del club',b=>{
 const wares=[['Titolo del club','Orgoglio di '+b.name,30,'crown'],['Cornice con stemma','Una cornice riservata ai membri',60,'shield'],['Sigla d’oro','Le lettere ['+b.tag+'] in oro',40,'gem'],['Stemma luminoso','Una luce per lo stemma',90,'star']];
 clubPage('Emporio del club',head('La tua riserva',b.tokens+' gettoni club','Gioca e dona aiuti per ottenere gettoni.',iconPath('emporio'))+wares.map(([n,d,price,key],i)=>row(n,d+' · '+(b.bought.includes(i)?'Acquistato':price+' gettoni'),()=>{
  if(b.bought.includes(i))return i<2?go('personalizza'):toast('Effetto già attivo');
  if(b.tokens<price)return toast('Ti mancano '+(price-b.tokens)+' gettoni club.');
  confirm(n,'Vuoi usare '+price+' gettoni club?','Sblocca',()=>{b.bought.push(i);b.tokens-=price;if(!i)c.title=d;if(i===1){S.frame=frame('alata');c.owned.push(S.frame)}clubLog(b,n+' · sbloccato')})
 },key)).join('')+btn('Ottieni gettoni','club-insieme','ghost','heart'))
});


clubRoute('club-stemma','Disegna lo stemma',(b,p)=>{
 if(!staff(b))return clubPage('Stemma',ring(emblem(b))+muted('Solo capo e vice possono modificare lo stemma.'));
 const draft=p.draft??={...(b.appearance||{})};
 const options=(label,key,items)=>sec(label)+`<div class="cr-palette">${items.map(([name,value],i)=>tap(key==='symbol'?value?ico(value,25):ico('moon',25):key==='shape'?`<span class="cr-shape" style="border-radius:${value}%"></span>`:`<span class="cr-paint" style="--v:${value}deg;background:${key==='tone'?'#3273c5':'#ffd584'}"></span>`,()=>{draft[key]=value;refresh()},(draft[key]??items[0][1])===value?'selected':'',label+' · '+name,`aria-pressed="${(draft[key]??items[0][1])===value}"`)).join('')}</div>`;
 clubPage('Stemma',ring(emblem(b,draft),'cr-house')+text(b.name,'center gold')+options('Forma','shape',[['Scudo',0],['Stendardo',10],['Medaglione',50]])+options('Simbolo','symbol',symbols.map((v,i)=>[['Luna','Stella','Sole','Corona','Scudo','Fulmine','Cuore','Fiamma','Occhio'][i],v]))+['tone','gold'].map((key,i)=>options(i?'Bordo e simbolo':'Colore di fondo',key,[0,45,105,155,220,280].map((v,j)=>[j+1,v]))).join('')+btn('Salva lo stemma',()=>{b.appearance={...draft};save();go('club',{},true);toast('Stemma aggiornato')},'primary','check'))
});
clubRoute('club-gestione','Gestione del club',b=>{
 const option=(title,key,hint,len,empty=false)=>()=>edit(title,hint,b[key],len,v=>{
  if(key==='tag'&&!/^[a-z]{2,4}$/i.test(v))return error('Usa da due a quattro lettere.')
  if(key==='minLv'||key==='minPts'){
   if(!/^\d+$/.test(v)||+v<(key==='minLv'?1:0)||+v>(key==='minLv'?99:9999))return error(hint);
   v=+v;
  }
  b[key]=key==='tag'?v.toUpperCase():v;clubLog(b,title+' · aggiornato')
 },'Salva',empty);
 const buy=(title,price,key)=>{
  if(price>b.coins)return toast('La cassa non contiene abbastanza monete.');
  confirm(title,'Usare '+price+' monete della cassa comune?','Conferma',()=>{
   b.coins-=price;
   if(key==='boost')b.boost=Date.now()+86400000;
   else S.coins+=10;
   clubLog(b,title+' · attivato')
  })
 };
 let body=guildHeading(b)+row('Membri',rosterNames(b).length+'/30 membri','club-membri','users');
 if(staff(b))body+=sec('Aspetto')+row('Stemma del club','Forma, simbolo e colori','club-stemma','shield')+row('Sigla',b.tag,option('Sigla','tag','Da 2 a 4 lettere.',4),'edit')+row('Motto',b.motto||'Aggiungi un motto',option('Motto','motto','Visibile ai membri.',70,true),'edit')+row('Annuncio',b.notice||'Scrivi un annuncio',option('Annuncio','notice','Appare nella sala del club.',160,true),'chat')+sec('Reclutamento')+row('Ingresso',b.open?'Aperto · tocca per richiedere approvazione':'Su richiesta · tocca per aprire',()=>{b.open=!b.open;finish('Ingresso aggiornato')},b.open?'globe':'lock')+row('Livello minimo',String(b.minLv),option('Livello minimo','minLv','Un numero tra 1 e 99.',2),'star')+row('Punti duello minimi',String(b.minPts),option('Punti duello','minPts','Un numero fra 0 e 9999.',4),'bolt')+btn('Invita un giocatore',()=>recruit(b),'soft','plus')+sec('Cassa del club')+text(num(b.coins)+' monete','gold')+row('Punti doppi per 24 ore',b.boost>Date.now()?'Attivo':'300 monete',b.boost>Date.now()?null:()=>buy('Punti doppi',300,'boost'),'bolt')+row('10 monete a ogni membro',10*rosterNames(b).length+' monete',()=>buy('Forziere',10*rosterNames(b).length,'give'),'gift');
 if(chief(b))body+=sec('Fusione')+row('Proponi una fusione',b.proposal?'Proposta aperta · '+b.proposal:'Invita un altro club a unirsi',()=>pop('Fusione',`<div class="stack">${otherClubs(b).map(([name,,lvl,count])=>row(name,'Livello '+lvl+' · '+count+' membri',()=>confirm('Proposta di fusione','Inviare una proposta di prova a '+name+'?','Proponi',()=>{b.proposal=name;clubLog(b,'Proposta registrata') }),'shield')).join('')}</div>`),'users');
 body+=btn('Esci dal club',()=>confirm('Lasciare '+b.name+'?','Uscirai dal gruppo di prova e perderai i progressi del club. Le tue monete personali restano disponibili.','Esci',()=>{c.club=null;delete c.task;if(c.title.startsWith('Orgoglio di '))c.title='';save();go('club',{},true)},true),'danger','back');
 clubPage('Gestione',body)
});
function enterClub(b){
 if(c.club)return toast('Lascia prima il tuo club.');
 const stored=c.join.findIndex(n=>n===b.name);if(stored>=0)c.join.splice(stored,1);
 c.club=b;save();go('club',{},true);toast('Benvenuto in '+b.name)
}
function inspect(x){
 const [name,tag,lvl,count,free,v]=x,b=c.club,sent=c.join.includes(name);
 const join=()=>{
  if(free){
   const b=freshClub(name,tag,'join');b.lvl=lvl;b.points=v;b.open=free;b.claimed=v>=5400;
   b.members=[...others,'Eli','Antea','Rita','Paolo','Rino','Viola','Giada','Sera','Rosa2'].filter(n=>n!==S.name).slice(0,count);
   b.boss=b.members[0];b.vice=b.members.slice(1,2);b.requests=[];
   enterClub(b)
  }else{c.join.push(name);finish('Richiesta di prova registrata')}
 };
 pop(name,`<div class="stack center">${ring(emblem({bought:[],appearance:{tone:lvl*23,symbol:symbols[lvl%symbols.length]}}),'cr-house')}${facts([[lvl,'Livello'],[count+'/30','Membri'],[num(v),'Punti']])}${text(free?'Ingresso aperto':'Ingresso su richiesta','gold')}${b?b.name===name?btn('Visita il club','club'):btn('Scegli come rivale',()=>{b.rival=name;save();go('club-attivita')}):btn(count>=30?'Al completo':sent?'Richiesta inviata':free?'Entra':'Richiedi accesso',count>=30||sent?null:join)}</div>`)
}
function directory(p){
 const b=c.club;
 const list=b?otherClubs(b).concat([[b.name,b.tag,b.lvl,b.members.length+1,b.open,b.points]]).sort((a,d)=>d[5]-a[5]):clubs;
 const find=`<input id="cr-query" class="field" placeholder="Nome o sigla del club" aria-label="Cerca club" value="${esc(p.query||'')}"><div class="cr-filter">${['Aperti','Posti liberi','Livello 5+'].map((title,i)=>tap(title,()=>{p[i]=!p[i];refresh()},p[i]?'selected':'',title,'aria-pressed="'+!!p[i]+'"')).join('')}</div>`;
 const entries=list.map((x,i)=>row((i+1)+'° · '+x[0],x[1]+' · Liv. '+x[2]+' · '+x[3]+'/30 · '+num(x[5])+' pt',()=>inspect(x),'shield')).join('');
 clubPage('Cerca club',head('La sala delle alleanze',b?'Classifica dei club':'Trova la tua squadra',b?'Scegli un rivale per la settimana.':'Entra in un gruppo o fondane uno tuo.',iconPath('cittadella'))+(!b?btn('Fonda il tuo club','fonda-club','primary','plus'):'')+find+`<div id="cr-directory" class="stack">${entries}</div><p id="cr-none" hidden>Nessun club corrisponde alla ricerca.</p>`);
 const apply=()=>{
  let found=0;
  document.querySelectorAll('#cr-directory button').forEach((el,i)=>{
   const [name,tag,lv,n,access]=list[i];
   el.hidden=(p[0]&&!access)||(p[1]&&n>=30)||(p[2]&&lv<5)||!(name+' '+tag).toLowerCase().includes(clean(p.query).toLowerCase());
   if(!el.hidden)found++
  });
  q('none').hidden=found>0
 };
 bind('#cr-query','input',e=>{p.query=e.target.value;apply()});apply()
}
add('cerca-club','Classifica e ricerca club','Club',directory);
add('fonda-club','Fonda il tuo club','Club',()=>{
 const create=()=>{
  const n=clean(q('name').value),tag=clean(q('tag').value).toUpperCase()||'AST';
  if(n.length<3||!/[A-Za-zÀ-ÿ]/.test(n)||!/^[A-Z]{2,4}$/.test(tag))return error('Usa almeno tre caratteri per il nome e da due a quattro lettere per la sigla.');
  if(clubs.some(x=>x[0].toLowerCase()===n.toLowerCase()||x[1]===tag))return error('Nome o sigla già presenti.');
  enterClub(freshClub(n,tag,'new'))
 };
 clubPage('Fonda un club',ring(emblem({bought:[]}),'cr-house')+(c.club?text('Sei già un membro di '+c.club.name+'. Per fondare un club, lascia prima quello attuale.')+btn('Gestione','club-gestione','soft'):`<div class="panel stack"><label for="cr-name">Nome del club</label><input id="cr-name" class="field" maxlength="24" placeholder="Le stelle alpine"><label for="cr-tag">Sigla facoltativa</label><input id="cr-tag" class="field" maxlength="4" placeholder="AST"><span id="cr-error" role="alert"></span>${btn('Fonda il club',create)}</div>`))
})

})();
