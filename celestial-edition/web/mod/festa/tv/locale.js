import * as M from './party_motore.js';
import {segna} from './party_missioni.js';
import {servizi} from '../demo.js';
import {formati} from './formati.js';

const $=id=>document.getElementById(id);
const args=new URLSearchParams(location.search);
const uid=args.get('p'), phone=args.has('c'), codice=phone?args.get('c'):String(Math.floor(10000+Math.random()*90000));
const palette=['lupo_argento','volpe','gatta_astronauta','drago','astronoma','bardo','fenice','maga_stelle','alchimista','robot','gufo'];
const randomId=()=>Math.random().toString(36).slice(2,12);
const channel=typeof BroadcastChannel==='function'?new BroadcastChannel('celestial.party.tv.'+codice):null;
const notifyParent=type=>parent.postMessage({festa:type},location.origin);

let alertTime;
function avviso(t){clearTimeout(alertTime);$('avviso').hidden=false;$('avviso').textContent=t;alertTime=setTimeout(()=>$('avviso').hidden=true,3600)}
function terminaTelefono(){notifyParent('chiudi')}
const text=t=>String(t||'').replace(/[<>"&']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const routeId=randomId(), requests=new Map();
class Collegamento{
 constructor(code,who,paint){this.chi=who;this.disegna=paint}
 parti(){this.manda({t:'ciao'}).then(r=>{if(r.errore)this.disegna(null,r.errore)})}
 ora(){return Date.now()}
 manda(azione){
   return new Promise(ok=>{
    const ref=randomId(),to=setTimeout(()=>{requests.delete(ref);ok({errore:'Apri il tabellone in un’altra scheda di questo browser e verifica il codice.'})},3000);
    requests.set(ref,result=>{clearTimeout(to);ok(result)});
    const richiesta={ref,routeId,id:this.chi().id,azione};
    if(uid&&parent.festaTavolo)parent.festaTavolo(richiesta,window);
    else channel?.postMessage(richiesta);
   })
 }
}
function ricevi({data}){
 if(data.routeId!==routeId)return;
 if(data.stato)colleg.disegna(data.stato);
 if(data.ref&&requests.has(data.ref)){requests.get(data.ref)(data.r||{});requests.delete(data.ref)}
 if(data.stop)colleg.disegna(null,'Il tabellone è stato chiuso.');
}
Object.assign(window,{uid,Collegamento,terminaTelefono,invitoSchermo:()=>'',schermoIntero:()=>{},sala,sistemaVoci});
window.addEventListener('pagehide',()=>{if(phone){channel?.postMessage({fine:routeId});channel?.close()}},{once:true});
if(phone){
 document.body.classList.add('telefono');
 if(channel)channel.onmessage=ricevi;
 window.festaRicevi=ricevi;
 telefono(codice);
 window.addEventListener('keydown',e=>{if(e.key==='Escape'&&uid){e.preventDefault();notifyParent('chiudi')}});
 const aggiorna=()=>document.querySelectorAll('.avatari img').forEach(el=>{
  el.setAttribute('role','button');el.tabIndex=el.classList.contains('preso')?-1:0;el.setAttribute('aria-pressed',el.classList.contains('su'));
  el.onkeydown=e=>{if([' ','Enter'].includes(e.key)){e.preventDefault();el.click()}}
 });
 new MutationObserver(aggiorna).observe($('app'),{childList:true});
}else avvia();

function avvia(){
 document.body.classList.add('tv-body');
 if(parent.CE?.S?.reduce)document.body.classList.add('quiet');
 for(const name of ['pointerdown','keydown'])document.addEventListener(name,e=>{if(!e.target.closest?.('#regia'))window.regiaParty.attiva()},{once:true});
 let stanza=M.nuovaStanza({codice,ora:Date.now(),formati});
 const canali=new Map(),locals=new Set();
 const chiudi=()=>{$('segreto').close();$('posto').replaceChildren();for(const [k,v] of canali)if(v.source)canali.delete(k)};
 const invia=(v,data)=>{if(v.source)v.source.festaRicevi?.({data});else channel?.postMessage(data)};
 const board=()=>M.vista(stanza,null,formati,Date.now());
 const accendi=()=>{
   disegnaTv(board());
   for(const [routeId,v] of canali){
     const g=stanza.giocatori.find(g=>g.id===v.id&&!g.uscito);
     invia(v,{routeId,stato:M.vista(stanza,g||null,formati,Date.now())})
   }
 };
 let serial=Promise.resolve();
 const fare=(f)=>serial=serial.then(f).catch(e=>{console.error(e);avviso('Riprova il turno.')});
 const contesto=()=>({formati,ora:Date.now(),rnd:Math.random,servizi});
 async function cmd({id,azione:a},isTv=false){
   const s=stanza,ctx=contesto(),g=s.giocatori.find(x=>x.id===id&&!x.uscito);
   if(a.t==='entra'){
     const key=randomId();
     const r=M.entra(s,{id:key,chiave:key,nome:a.nome,avatar:a.avatar,ora:ctx.ora});
     return r.errore?r:{ok:true,id:key,chiave:key};
   }
   if(a.t==='ciao')return {ok:true};
   if(a.t==='esci'&&g){M.esci(s,id);return {ok:true}}
   if(a.t==='missione'&&g)return segna(s,id,a.fatta);
   if(['risposta','voto','scelta'].includes(a.t)&&g)return M.azione(s,id,a,ctx);
   if(!isTv&&!g?.capo)return {errore:'Solo il capo può farlo.'};
   if(a.t==='serata'&&s.fase==='attesa'&&formati.serate.some(x=>x.id===a.id)){s.serata=a.id;return {ok:true}}
   if(a.t==='opzione'&&s.fase==='attesa'&&formati.opzioni.some(x=>x.id===a.id)){s.opzioni[a.id]=!!a.acceso;return {ok:true}}
   if(a.t==='espelli'&&s.fase==='attesa'){M.esci(s,a.id);locals.delete(a.id);return {ok:true}}
   if(a.t==='rivincita'&&s.fase==='fine'){
     if(s.squadreAsta)s.rivinciteAsta=(s.rivinciteAsta||0)+1;
     s.giocatori=s.giocatori.filter(x=>!x.uscito).map(x=>({...x,punti:0,ultimiPunti:0,stat:{}}));
     Object.assign(s,{fase:'attesa',indice:-1,scadenza:null,round:null,storia:[],squadreAsta:null,missioni:null,traditore:null,iniziata:null,finita:null});
     return {ok:true}
   }
   if(['avanti','avvia'].includes(a.t)){
    if(a.t==='avvia'&&s.fase!=='attesa')return {ok:true};
    if(s.round?.tipo==='asta'&&['scelta','gioco','ultima'].includes(s.fase))return {errore:'L’asta segue il suo tempo.'};
    if(s.fase==='attesa'&&s.giocatori.length<(M.definizioneSerata(s,formati).minimo||2))return {errore:'Aggiungi altri giocatori per questa serata.'};
    return M.avanti(s,ctx)
   }
   return {errore:'Comando non disponibile.'}
 }
 function richiesta(d,source){
  if(d.fine){canali.delete(d.fine);return}
  if(!d.azione?.t||!d.routeId)return;
  fare(async()=>{
   const r=await cmd(d);
   const v={id:r.id||d.id,source};
   canali.set(d.routeId,v);accendi();invia(v,{routeId:d.routeId,ref:d.ref,r});
  });
 }
 if(channel)channel.onmessage=e=>richiesta(e.data);
 window.festaTavolo=richiesta;
 window.addEventListener('pagehide',()=>{for(const [routeId,v] of canali)if(!v.source)invia(v,{routeId,stop:true});channel?.close()},{once:true});
 function aggiungi(nome,av){
   const id=randomId(),r=M.entra(stanza,{id,chiave:id,nome,avatar:av,ora:Date.now()});
   if(!r.errore)locals.add(id);else avviso(r.errore);
 }
 function opzioni(){
   for(const [k,v] of canali)if(v.source)canali.delete(k);
   const form=$('posto');
   $('persone').hidden=true;
   form.innerHTML='<div class="scelta-lista"><h2 class="s">A chi tocca?</h2><p class="smo">Passa il dispositivo e apri il tuo controller in privato.</p><div id="pulsanti"></div></div>';
   const attivi=stanza.giocatori.filter(x=>!x.uscito);
   for(const g of attivi){
     const b=document.createElement('button');b.className='pan scelta';
     b.innerHTML='<img class="av" alt="" src="'+imgAv(g.avatar)+'"><b>'+text(g.nome)+'</b><span>›</span>';
     b.onclick=()=>apri(g.id);
     $('pulsanti').append(b)
   }
   if(!attivi.length)form.innerHTML='<p>Registratevi prima di aprire il controller.</p>';
   if(!$('segreto').open)$('segreto').showModal()
 }
 function apri(id){
   const iframe=document.createElement('iframe');iframe.title='Controller personale';iframe.src='index.html?c='+codice+'&p='+id;
   $('persone').hidden=false;$('posto').replaceChildren(iframe);
   if(!$('segreto').open)$('segreto').showModal()
 }
 $('chiudi').onclick=chiudi;$('persone').onclick=opzioni;
 $('segreto').addEventListener('cancel',e=>{e.preventDefault();chiudi()});
 window.addEventListener('message',e=>{if(e.origin===location.origin&&e.source===$('posto').querySelector('iframe')?.contentWindow&&e.data.festa==='chiudi')chiudi()});
 colleg={ora:()=>Date.now(),manda:a=>fare(async()=>{const r=await cmd({azione:a},true);if(r?.errore)avviso(r.errore);accendi()})};
 document.addEventListener('click',e=>{
   const b=e.target.closest('[data-az]');if(!b)return;
   const {az,id,acceso}=b.dataset;
   if(az==='pagina'){clearTimeout(timerFinale);paginaFinale=1-paginaFinale;disegnaTv(ultimaTv);return}
   if(az==='nuova'){location.reload();return}
   if(az==='controller'){opzioni();return}
   if(az==='profilo'){apri(id);return}
   if(az==='tavolo'){
     for(const [n,nome] of ['Andrei','Lina','Bea','Teo'].entries())if(stanza.giocatori.length<10)aggiungi(nome,palette.find(av=>!stanza.giocatori.some(g=>g.avatar===av)));
     accendi();return
   }
   if(az==='aggiungi'){
     const p=$('nominativo'),v=p.value.trim();
     if(!v){p.focus();return avviso('Scegli un nome.')}
     aggiungi(v,window.ritratto);p.value='';window.ritratto=null;accendi();return
   }
   if(az==='avatar'){window.ritratto=id;$('app').querySelectorAll('[data-az=avatar]').forEach(x=>x.setAttribute('aria-pressed',x===b));return}
   colleg.manda({t:az,id,acceso:acceso==='1'})
 });
 document.addEventListener('keydown',e=>{if(e.key==='Enter'&&e.target.id==='nominativo')document.querySelector('[data-az=aggiungi]')?.click()});
 const tick=()=>fare(async()=>{if(stanza.scadenza&&stanza.scadenza<=Date.now()){await M.scaduto(stanza,contesto());accendi()}else if(stanza.fase==='gioco'&&stanza.round?.tipo==='indovina')disegnaTv(board())});
 setInterval(tick,500);
 accendi();
}
function sala(st){
 const attivi=st.giocatori;
 const liberi=AVATAR.filter(x=>!attivi.some(g=>g.avatar===x));
 if(!liberi.includes(window.ritratto))window.ritratto=palette.find(x=>liberi.includes(x))||liberi[0];
 const pos=attivi.map((g,i)=>'<div class="ospite"><button data-az="profilo" data-id="'+g.id+'"><img class="av" alt="" src="'+imgAv(g.avatar)+'"><span><strong>'+text(g.nome)+'</strong><small>'+(st.serata.id==='asta'?['Sole','Luna'][i%2]:g.capo?'Caposala':'Pronto')+'</small></span></button><button data-az="espelli" data-id="'+g.id+'" aria-label="Rimuovi '+text(g.nome)+'">×</button></div>').join('');
 const av=liberi.slice(0,7);if(!av.includes(window.ritratto))av[0]=window.ritratto;
 const add='<div class="mini-av">'+av.map(x=>'<button data-az="avatar" data-id="'+x+'" aria-pressed="'+(x===window.ritratto)+'" aria-label="'+x.replaceAll('_',' ')+'"><img class="av" alt="" src="'+imgAv(x)+'"></button>').join('')+'</div><div class="nuovo"><input class="campo" id="nominativo" placeholder="Nome al tavolo" maxlength="16" aria-label="Nome al tavolo"><button class="btn" data-az="aggiungi" aria-label="Aggiungi giocatore">+</button></div>';
 const messaggio=channel?'In un’altra scheda di questo browser, apri Controller e inserisci il codice.':'Usa i controller sul tabellone.';
 return '<div class="corpo sala"><section class="biglietto pan"><div class="tag">Grande Teatro</div><h1 class="s">Chi gioca?</h1>'+(attivi.length<10?add:'<p>La sala è piena.</p>')+(!attivi.length?'<button class="btn chiaro" data-az="tavolo">Prova con 4 posti</button>':'')+'<hr><div class="codice">'+st.codice+'</div><p>'+messaggio+'</p></section><section class="programma"><div class="posizioni">'+(pos||'<p class="invito-sala">Aggiungi i giocatori. Durante i round, aprite a turno il vostro controller.</p>')+'</div><div class="pan selezione">'+catalogo(st)+'</div><details><summary>Scaletta della serata</summary>'+st.serata.round.map((t,i)=>'<div>'+(i+1)+' · '+text(t)+'</div>').join('')+'</details></section></div>'
}
function sistemaVoci(st){
 const c=document.querySelector('.tv .comandi');
 if(st.fase!=='attesa'&&!c.querySelector('[data-az=controller]'))c.insertAdjacentHTML('afterbegin','<button class="btn chiaro" data-az="controller">Controller</button>');
 if(st.fase==='attesa'){
  const minimo=st.serate.find(v=>v.id===st.serata.id).minimo||2;
  const avvia=c.querySelector('[data-az=avvia]');
  avvia.disabled=st.giocatori.length<minimo;avvia.textContent=avvia.disabled?'Da '+minimo+' giocatori':'Inizia';
 }
}
