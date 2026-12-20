(()=>{
'use strict'
const {S,save,go,back,refresh,route,view,btn,row,tile,head,art,ico,esc,pop,closePop,toast,fx,award,bind,onExit,level}=CE;
const $=s=>document.querySelector(s),section=(t,h)=>'<section class="stack"><div class="kicker r-label">'+esc(t)+'</div>'+h+'</section>', stack=h=>'<div class="stack">'+h+'</div>', page=(t,h,o={})=>view(t,stack(h),o), group='Osservatorio', access='Primi passi', settings='Preferenze';
const jump=(id,p)=>()=>go(id,p)
const stars=(count=15)=>'<div aria-hidden="true" class="r-stars">'+Array.from({length:count},(_,i)=>'<i style="left:'+(5+(i*29+12)%92)+'%;top:'+(6+((i*37+5)%81))+'%;animation-delay:-'+(i*.711)+'s"></i>').join('')+'</div>';
const logo='<img class="r-logo" alt="Allusive" src="art/marchio/logo_scritta.png">'
const brand='<div class="r-brand"><img alt="" src="art/marchio/a_allusive.png">'+logo+'</div>'
const caption=s=>'<div class="r-caption kicker"><i></i>'+esc(s)+'<i></i></div>'
const money=()=>'<div class="r-money">'+CE.balance()+'<small>LV '+level()+'　·　'+S.xp.toLocaleString('it-IT')+' XP</small></div>';
const more=(id)=>btn('Opzioni',id,'round','menu');
const root=()=>{S.started=true;save();go('home')};
route('benvenuto','Benvenuto',access,()=>{
 const where=S.started?'Riprendi':'Entra in Allusive'
 view('Benvenuto','<div class="r-welcome">'+stars(18)+'<div class="r-wmark">'+logo+caption('Celestial Edition')+'</div><div class="r-wact">'+
 btn(where,root,'primary','play')+'<div class="spread">'+btn('Prima partita','intro','ghost','star')+btn('Accedi','accesso','ghost','user')+'</div><div class="r-disclaimer">Edizione di prova · Salvataggi locali<br>Acquisti e avversari online simulati</div></div></div>',{bare:true,flush:true,fixed:true,cls:'r-start'})
})
route('intro','Il primo enigma',access,()=>{
 page('La prima luce',head('La tua guida','Sono Surrexi','Ho nascosto una parola tra le stelle. Ti lascio un indizio.','./assets/surrexi.png')+
 '<div class="panel center stack"><div class="kicker">Indizio 1 di 5</div><h2>«'+esc(CE.sfera.hints('spiaggia')[0])+'»</h2><p class="muted small">Prova la prima parola che ti viene in mente. Più la sfera si illumina, più ti avvicini.</p></div>'+
 btn('Provo a indovinare',()=>{S.started=true;save();go('partita',{mode:'solo',word:'spiaggia',returnTo:'home',guided:true})},'primary','play')+btn('Come si gioca','tutorial','soft','book')+btn('Vai alla Home',root,'ghost'),{bg:'sfondi/sfondo_accesso.jpg',cls:'r-intro'})
})
route('home','Home',group,()=>{
 if(!S.started){S.started=true;save()}
 const rated=S.duel==='classificata'&&CE.canPlay('online',{mode:'classificata'}),ranked=rated?'Classificata':'Classica',today=CE.sfera?.today?.()?.played, solo=!CE.canPlay('competizioni')
 const options=['Classica','Classificata'].map((m,i)=>'<button data-duel="'+m.toLowerCase()+'" aria-pressed="'+(rated===!!i)+'">'+(!CE.canPlay('online',{mode:m.toLowerCase()})?ico('lock',13)+' ':'')+m+'</button>').join('')
 const hall='<div class="r-hall">'+stars(S.quality==='Ultra'?27:14)+
 '<div class="r-bar">'+brand+money()+more('menu')+'</div><div class="r-links">'+btn('Storie','storie','mini','book')+btn(S.rank,'profilo','mini','star')+'</div>'+
 '<button class="r-orbit" aria-label="Gioca '+(solo?'in Solo':ranked)+'"><span class="r-inlay"></span><span class="r-comet"></span><span class="r-core">'+ico('play',26)+'</span></button>'+
 '<div class="r-choice">'+caption(solo?'La prima costellazione':'Duello online')+'<button class="r-title">'+(solo?'Gioca in Solo':ranked)+'</button><p>'+(solo?(S.soloWins?.length||0)+' di 10 risolti · Sblocca Classica':'1 contro 1')+'</p><div class="r-switch">'+options+'</div></div>'+
 '<div class="r-today">'+row('Oggi',today?'Hai giocato il Daily · Scopri le sfide':'La sfida del giorno ti aspetta','oggi','sun')+'</div>'+CE.nav()+'</div>'
 view('Home',hall,{bare:true,fixed:true,flush:true,cls:'r-home'+(rated?' r-rated':'')});
 bind('.r-orbit,.r-title','click',()=>{fx('star');if(solo)return go('partita',{mode:'solo'});go('online',{mode:rated?'classificata':'classica'})})
 bind('[data-duel]','click',e=>{if(solo)return pop('La prima costellazione','<p>Completa dieci enigmi in Solo per affrontare gli altri giocatori.</p>'+btn('Gioca in Solo','solo'));const mode=e.currentTarget.dataset.duel;if(!CE.canPlay('online',{mode}))return go('online',{mode});S.duel=mode;save();refresh();fx('star')})
})
function todayList(){
 const day=CE.sfera?.today?.()||{},played=day.played
 const msg=S.lab?.contents?.Avvisi;return (msg?tile(msg.title,msg.body,msg.dst,'arte/lanterne.webp'):'')+tile('Daily',played?'Rivedi la sfida di oggi':'Un enigma per tutti, ogni giorno.','daily','sfondi/sfondo_daily.jpg')+
 (day.notice?row('La tua serie',day.notice,'archivio-daily','fire'):'')+row('Prova di grado','Tre enigmi per salire di grado','prova','trophy')+row('Sfida personale','Una parola scelta per te','personale','star')+row('Ruota astrale','Scopri il premio di oggi','ruota','arte/ruota_astrale.webp')+
 row('Parola della settimana','Una sfida scelta dal catalogo',jump('partita',{mode:'solo',word:['tromba','candela','chiave','ombrello'][Math.floor(Date.now()/604800000)%4]}),'book')+row('Evento in corso','Scopri il calendario','evento','flag')+row('Il diario di Surrexi','I pensieri della tua guida','diario','book')+row('Novità','Le ultime luci nel cielo','novita','fire')
}
route('oggi','Oggi',group,()=>page('Oggi',todayList(),{bg:'sfondi/sfondo_orizzonte.jpg'}))
route('menu','Menu',group,()=>{
 const p='<button id="r-profile" class="panel line"><img alt="" class="r-avatar" src="'+esc(art(S.avatar))+'"><span><h2>'+esc(S.name)+'</h2><span class="muted small">Livello '+level()+' · '+esc(S.rank)+'</span></span>'+ico('next')+'</button>'
 page('Il tuo cielo',p+tile('Surrexi','Parla con la tua guida','surrexi','./assets/surrexi.png')+'<div class="grid">'+btn('Amici','amici','soft','users')+btn('Posta'+(CE.unreadMail?.()?' · '+CE.unreadMail():''),'posta','soft','mail')+btn('Social','attivita','soft','chat')+btn('Classifiche','classifiche','soft','trophy')+'</div>'+
 row('Raccolta','Parole, temi e costellazioni','raccolta','gift')+row('Storico','Le tue partite','storico','clock')+row('Stagione','Ricompense e progressi','stagione','flag')+row('Account','Identità e dati locali','account','user')+row('Impostazioni','Suoni, grafica e accessibilità','impostazioni','settings')+
 section('Celestial Edition',row('Atlante delle schermate','Esplora ogni sezione del prototipo','studio','compass')+row('Laboratorio','Strumenti di amministrazione simulati','admin','shield')+row('Dietro le quinte','Prove, materiali e crediti','regia','eye')),{nav:true,bg:'arte/osservatorio.webp'})
 bind('#r-profile','click',()=>go('profilo'))
})
route('modalita','Modalità',group,()=>{
 const modes=[['Competizioni','competizioni','sfondo_torneo.jpg','trophy'],['Solo Mode','solo','sfondo_aurora.jpg','globe'],['Party Mode','party-hub','sfondo_party.jpg','users']]
 page('Modalità','<div class="r-mainmodes">'+modes.map(([t,r,b,i])=>'<button data-mode="'+r+'"><span style="background-image:url(art/sfondi/'+b+')">'+ico(CE.canPlay(r)?i:'lock',26)+'</span>'+t+'</button>').join('')+'</div>'+
 tile('Daily','La stessa parola per tutti. Ogni giorno.','daily','sfondi/sfondo_daily.jpg')+
 tile('Storie','Casi da risolvere e mondi da esplorare','storie','arte/carta_detective.webp')+
 tile('Minigiochi','Sfide brevi, legami inattesi','minigiochi','arte/carte.webp')+
 tile('La Cittadella','Cinque stelle sulla via del castello','cittadella','arte/cittadella.webp')+
 row('Altri modi di giocare','Lampo, Infinito, allenamento e altro','altre-modalita','cards')+row('Archivio Daily','Recupera le sfide passate','archivio-daily','clock')+
 section('Esplora e colleziona',row('Bacheca','Trofei, medaglie e ticket','bacheca','chat')+row('Album per tema','Raccogli parole e scopri temi','lessico','book')+row('Crea un enigma','Proponi una parola e i tuoi indizi','crea-enigma','edit')+row('Mappa','Mondi e costellazioni','mappa','compass')+row('Le mie parole','Il tuo lessico di gioco','parole','book')+row('Raccolta','Le stelle guadagnate','raccolta','gem')),{nav:true,bg:'arte/osservatorio.webp'})
 bind('[data-mode]','click',e=>go(e.currentTarget.dataset.mode))
})
route('tutorial','Come si gioca',access,p=>{
 const i=p.step||0,trial=p.guess||'',v=trial==='luna'?100:/sole|stelle|notte|stella|cielo/.test(trial)?75:32;
 const explain=['Leggi il primo indizio e prova una parola.','La sfera si illumina quando ti avvicini. Puoi provare ancora o chiedere un indizio.','Una parola esatta porta la sfera al 100%.']
 const step=n=>go('tutorial',{step:n,guess:trial},true);
 function submit(){const w=$('#r-test').value.trim().toLowerCase();if(!w)return toast('Scrivi una parola');go('tutorial',{step:w==='luna'?2:1,guess:w},true);fx(w==='luna'?'win':'star')}
 const good=trial==='luna'
 page('Come si gioca',caption('Surrexi · '+(i+1)+' di 3')+'<div class="r-bubble"><span>'+(i===2?'Luna':trial?esc(trial):'?')+'</span><b>'+(i===2?'100%':trial?v+'%':'')+'</b></div><div class="panel center stack"><h2>'+(i===2?good?'Hai fatto centro!':'La parola era «luna»':i?'Sono il satellite della Terra.':'Cambio forma nel cielo della notte.')+'</h2><p class="muted">'+explain[i]+'</p></div>'+
 (i<2?'<div class="line"><input id="r-test" class="field" placeholder="Scrivi una parola…" aria-label="Scrivi una parola" autocapitalize="off" maxlength="20">'+btn('Invia',submit,'round','send')+'</div>'+btn(i?'Svela la parola':'Indizio',()=>step(i+1),'soft','eye'):btn(S.earned.tutorial?'Vai alla Home':'Inizia a giocare · +20 monete',()=>{award('tutorial',20,0);root()}))+
 btn('Salta',root,'ghost'),{bg:'sfondi/sfondo_nebulosa.jpg'})
 bind('#r-test','keydown',e=>{if(e.key==='Enter')submit()})
})
route('surrexi','Surrexi',group,p=>{
 const turns=S.chat||[], n=turns.length;
 function chat(q){
  q=String(q||'').trim().slice(0,120);if(!q)return toast('Scrivi una domanda')
  const s=q.toLowerCase(),reply=/sfid|enigma|indizio/.test(s)?'Più ne togli, più divento grande. Chi sono?':/buca|buco|fossa/.test(s)?'Esatto, una buca! Sei pronto per la Cittadella?':/consiglio|aiuto|come/.test(s)?'Prova a cambiare punto di vista. Se un indizio parla di luce, pensa anche a ciò che la nasconde.':/nome|chi sei/.test(s)?'Mi chiamo Surrexi. Custodisco le parole che si sono perse tra le stelle.':/stella|luna|cielo/.test(s)?'La luce di certe stelle ha viaggiato per secoli. Quando alzi gli occhi, guardi il passato.':/ciao|buon/.test(s)?'Ciao, '+S.name+'! Vuoi una piccola sfida?':"Nel mio taccuino ho un consiglio e un enigma. Scegli «Sfidami» se vuoi provare."
  S.chat=[...turns,{q,reply}].slice(-20);save();go('surrexi',{latest:true},true);fx('star')
 }
 function info(){pop('Il taccuino di Surrexi','<p>Questa anteprima usa risposte preparate e conserva la conversazione solo in questo browser. Non richiede un account o un abbonamento.</p>'+btn('Esplora il pass',jump('negozio',{tab:3}),'soft','star')+btn('Nuova conversazione',()=>{S.chat=[];save();refresh()},'soft','refresh'))}
 view('Surrexi','<div class="r-sur '+(n?'r-talk':'')+'">'+stars()+'<header class="spread">'+btn('Indietro',back,'round','back')+'<h2>Surrexi</h2>'+btn('Informazioni',info,'round','info')+'</header><div class="r-conv">'+(n?turns.map(m=>'<p class="r-ask">'+esc(m.q)+'</p><p class="r-answer">'+esc(m.reply)+'</p>').join(''):caption('✦')+'<h1>Parliamo di parole</h1><p>«A volte basta guardare una parola da un altro punto di vista. Ne hai una in mente?»</p>')+'</div><div class="r-suggest">'+btn('Mi dai un consiglio?',()=>chat('Mi dai un consiglio?'),'mini')+btn('Sfidami',()=>chat('Sfidami'),'mini')+'</div><div class="line r-type"><input id="r-msg" aria-label="Scrivi a Surrexi" placeholder="Scrivi a Surrexi…" maxlength="120">'+btn('Invia',()=>chat($('#r-msg').value),'round','send')+'</div></div>',{bare:true,flush:true,fixed:true,cls:'r-surrexi'})
 bind('#r-msg','keydown',e=>{if(e.key==='Enter')chat(e.target.value)})
 $('.r-conv').scrollTop=$('.r-conv').scrollHeight
})
const info=t=>'<p class="muted small">'+esc(t)+'</p>'
function enter(name,make=false){
 CE.switchProfile(name||S.name,make)
}
route('accesso','Accedi',access,()=>{
 function demo(provider){pop('Continua con '+provider,'<p>Usa il profilo di prova di '+esc(S.name)+'. Il browser non si collegherà a '+provider+'.</p>'+btn('Usa il profilo di prova',()=>enter(S.name)))}
 page('Benvenuto',head('Profilo di prova','Ritrova le tue stelle','Usa un’identità locale. Non inserire dati reali.','arte/passaporto.webp')+
 '<label class="stack">Nickname di prova<input autocomplete="off" id="r-id" class="field" placeholder="'+esc(S.name)+'"  maxlength="24"></label>'+
 btn('Entra',()=>enter($('#r-id').value.trim()||S.name),'primary','play')+CE.profiles().map(n=>row(n,'Riprendi questo profilo locale',()=>enter(n),'user')).join('')+btn('Password dimenticata?','recupero','ghost')+'<div class="grid">'+btn('Apple',()=>demo('Apple'),'soft')+btn('Google',()=>demo('Google'),'soft')+'</div>'+
 btn('Crea un account di prova','registrazione','soft','plus')+btn('Entra come ospite',()=>{S.session=false;root()},'ghost'))
})
route('registrazione','Crea account',access,()=>{
 page('Crea account',head('Profilo locale','Scegli il tuo nome','I progressi restano in questo browser.','arte/avatar.webp')+
 '<label class="stack">Nickname<input id="r-id" class="field" maxlength="18" autocomplete="off" placeholder="Da 3 a 18 caratteri"></label><label class="stack">Codice amico facoltativo<input class="field" id="r-ref" maxlength="16" placeholder="AFF-…" autocomplete="off"></label><p class="small aqua" id="r-hint" role="status"></p>'+
 btn('Continua',()=>{let n=$('#r-id').value.trim(),r=$('#r-ref').value.trim();if(!/^[\p{L}0-9._-]{3,18}$/u.test(n))return $('#r-hint').textContent='Usa almeno tre lettere o cifre, senza spazi.';if(r&&!/^AFF-[A-Z0-9]{3,12}$/i.test(r))return $('#r-hint').textContent='Il codice deve iniziare con AFF-.';go('conferma',{name:n,ref:r})})+btn('Termini e privacy','privacy','ghost'))
})
for(const [id,title] of [['recupero','Recupero accesso'],['conferma','Conferma account']])route(id,title,access,p=>{
 const code='729314'
 page(title,head('Verifica locale','Controlla la posta','Nella demo il codice è '+code+'. Non verrà inviata alcuna email.','arte/carta_diario.webp')+
 '<input aria-label="Codice di sei cifre" id="r-code" inputmode="numeric" class="field" maxlength="6" placeholder="Codice di 6 cifre">'+btn('Conferma',()=>{if($('#r-code').value!==code)return toast('Codice errato. Riprova.');if(p.name)return CE.switchProfile(p.name,true,p.ref);go('accesso');toast('Verifica riuscita. Puoi usare il profilo locale.')})+
 btn('Mostra di nuovo il codice',()=>toast('Codice di prova · '+code),'soft','refresh'))
})
function download(name,data){
 const a=document.createElement('a');a.href=URL.createObjectURL(new Blob([JSON.stringify(data,null,2)],{type:'application/json'}));a.download=name;a.click();setTimeout(()=>URL.revokeObjectURL(a.href),7000)
}
route('account','Account',settings,()=>{
 page('Account',head(S.session?'Profilo di prova':'Ospite',S.name,'Livello '+level()+' · '+S.xp+' XP','arte/passaporto.webp')+
 info('Le operazioni di questa edizione riguardano il solo profilo locale e non modificano il tuo account Allusive.')+
 row('Modifica profilo','Ritratto e collezione','profilo','user')+row('Scarica i miei dati','Salva una copia JSON di questa prova',()=>download('Celestial-profilo.json',S),'cards')+
 row('Conferma account','Simula la verifica del codice','conferma','mail')+
 (S.session?btn('Esci dal profilo',()=>{S.session=false;save();go('benvenuto')},'soft'):btn('Accedi o crea account','accesso'))+
 btn('Cambia profilo','accesso','soft','users')+btn('Cancella la prova locale',()=>pop('Azzerare i progressi?','<p>Elimina tutti i profili, le partite, la chat e le preferenze di Celestial Edition in questo browser. Questa operazione è irreversibile.</p>'+btn('Annulla',closePop,'soft')+btn('Elimina i dati locali',CE.reset,'danger')),'danger'))
})
const sw=(k,t,d='')=>'<button class="r-toggle panel spread" role="switch" aria-checked="'+!!S[k]+'" data-set="'+k+'"><span><b>'+esc(t)+'</b>'+info(d)+'</span><i></i></button>'
function toggles(){bind('[data-set]','click',e=>{const k=e.currentTarget.dataset.set;S[k]=!S[k];if(k==='vibrations'&&S[k]&&!navigator.vibrate?.([24,60,24]))setTimeout(()=>toast('La vibrazione non è disponibile in questo browser.'),30);save();refresh()})}
function radio(t,key,arr,init){return '<div class="panel stack"><b>'+t+'</b><div class="r-radio">'+arr.map(k=>'<button data-pref="'+key+'" data-opt="'+k+'" aria-pressed="'+((S[key]??init)===k)+'">'+k+'</button>').join('')+'</div></div>'}
route('impostazioni','Impostazioni',settings,()=>{
 page('Impostazioni',
 row(S.name,'Account e salvataggi','account',S.avatar)+row('Lingua',S.language||'Italiano','lingua','globe')+
 section('Suoni e movimento',sw('music','Musica ambient','Una colonna sonora per ogni mondo')+
 '<label class="panel spread"><span>Volume</span><input aria-label="Volume" id="r-gain" type="range" min="0" max="1" step=".02" value="'+S.volume+'"></label>'+
 sw('sound','Effetti sonori','Parole, indizi, premi e comandi')+sw('vibrations','Vibrazioni','Su dispositivi compatibili')+radio('Qualità grafica','quality',['Eco','Standard','Ultra','Cinematic'],'Standard')+
 sw('reduce','Riduci movimento','Ferma le animazioni decorative')+sw('contrast','Contrasto elevato','Riduci la trasparenza dei pannelli')+radio('Modalità notte','night',['Spenta','22 – 7','Sempre'],'Spenta'))+
 section('Preferenze',row('Notifiche','Daily, tornei e amici','notifiche','clock')+row('Età e pubblicità','Preferenze della prova','consenso','shield')+row('Come si gioca','Rivedi il tutorial','tutorial','help'))+
 section('Informazioni',row('Novità','Celestial Edition','novita','star')+row('Invia un parere','Annota le tue impressioni','parere','heart')+row('Segnala un problema','Prepara una segnalazione locale','segnala','flag')+row('Privacy e condizioni','Come sono trattati i dati','privacy','lock')+row('Crediti e licenze','Dati, musica e caratteri','crediti','info')+row('Atlante delle schermate','Indice del prototipo','studio','compass')))
 toggles();bind('#r-gain','input',e=>{S.volume=Number(e.target.value);save();CE.audio()})
 bind('[data-pref]','click',e=>{const {pref,opt}=e.currentTarget.dataset;S[pref]=opt;save();refresh()})
})
route('notifiche','Notifiche',settings,()=>{
 page('Notifiche',head('Promemoria','I tuoi appuntamenti','Nella prova le preferenze sono locali. Nessun avviso parte dal browser.','arte/carta_diario.webp')+sw('nDaily','Daily','Parola del giorno')+sw('nCup','Tornei','Inizio e premiazioni')+sw('nFriends','Amici','Sfide e richieste')+btn('Salva',back));toggles()
})
route('consenso','Età e pubblicità',settings,()=>{
 page('Età e pubblicità',head('Preferenze di esempio','La tua fascia di età','Scegli per il personaggio di prova. Non raccogliamo date di nascita.','arte/atlante.webp')+
 radio('Età del personaggio','age',['Under 18','18+'],'Under 18')+sw('ad','Video con ricompensa','Simulazione senza annunci reali')+
 (S.age==='18+'?sw('adPref','Annunci personalizzati','Solo preferenza locale'):info('Per i minori gli annunci personalizzati sono disattivati.'))+btn('Salva',back));toggles();bind('[data-pref]','click',e=>{S.age=e.currentTarget.dataset.opt;if(S.age!=='18+')S.adPref=false;save();refresh()})
})
route('lingua','Lingua',settings,()=>{
 page('Lingua',head('Testi di gioco','La lingua del cielo','L’edizione completa della prova è in italiano. Le altre lingue traducono i comandi e i testi disponibili nel catalogo originale. Gli enigmi della prova restano in italiano.','arte/carte.webp')+['Italiano','English','Français','Deutsch','Español','Português'].map((l,i)=>row(l,i?'Traduzione parziale':'Lingua originale',()=>{S.language=l;S.lang=['it','en','fr','de','es','pt'][i];save();refresh()},(S.language||'Italiano')===l?'check':'globe')).join(''))
})
for(const [id,t] of [['segnala','Segnala un problema'],['parere','Invia un parere']])route(id,t,settings,()=>{
 page(t,head('Taccuino locale','Cosa hai notato?','Scrivi una nota per la revisione. Puoi salvarla o scaricarla senza inviarla.','arte/carta_diario.webp')+
 (id==='parere'?'<div class="line" id="r-score">'+[1,2,3,4,5].map(i=>btn(i+' stelle',()=>{S.stars=i;save();refresh()},'round','star')).join('')+'</div>':'')+
 '<textarea class="field" maxlength="1200" aria-label="Nota" placeholder="Scrivi qui…" id="r-note" rows="6">'+esc(S[id])+'</textarea>'+
 btn('Salva nel browser',()=>{if(!$('#r-note').value.trim())return toast('Aggiungi una nota.');S[id]=$('#r-note').value;save();toast('Nota salvata nel browser')},'primary','check')+
 btn('Scarica la nota',()=>download(id+'.json',{tipo:t,stelle:S.stars,testo:$('#r-note').value}),'soft','cards'))
 bind('#r-note','input',e=>{S[id]=e.target.value})
 document.querySelectorAll('#r-score button').forEach((b,i)=>b.style.opacity=i<(S.stars||0)?1:.45)
})
route('privacy','Privacy e condizioni',settings,()=>page('Privacy e condizioni',head('Celestial Edition','Una prova privata','Questa versione funziona con dati dimostrativi.','arte/atlante.webp')+
 '<section class="stack panel"><h2>Informativa sulla prova</h2><p>Salviamo nell’archivio locale del browser i progressi, le scelte, i messaggi di prova e le impostazioni. Non inserire informazioni personali. Il server dell’anteprima riceve le richieste dei file necessari al gioco.</p><h2>Condizioni</h2><p>I premi, le classifiche e gli acquisti non hanno valore reale. Nessun dato di questa versione si trasferisce all’app pubblicata.</p></section>'+btn('Gestisci dati locali','account','soft')))
route('crediti','Crediti e licenze',settings,()=>page('Crediti e licenze',head('Allusive','Celestial Edition','Un viaggio tra le parole.','arte/affinity_universo.webp')+
 [['Immagini','Illustrazioni di Allusive e nuovi concept di Surrexi e della città nell’orbe. Alcune immagini sono generate con IA.'],['Colonna sonora','Brani creati con Suno per Allusive e suoni del gioco. Campioni VSCO 2 Community Edition, CC0 1.0.'],['Parole e relazioni','Catalogo di Allusive. Riferimenti del gioco originale in Licenze. I valori mostrati sono dimostrativi.'],['Tipografia','DM Sans e Cormorant Garamond · SIL Open Font License 1.1.']].map(([t,d])=>'<div class="panel stack"><h3>'+t+'</h3>'+info(d)+'</div>').join('')+
 '<a class="ce-btn soft" href="assets/licenze.txt">Licenze e attribuzioni</a>'))
route('novita','Novità',group,()=>page('Novità',head('Celestial Edition','Segui la luce','Tre tappe per scoprire la nuova edizione.','arte/lanterne.webp')+
 tile('La sfera','Prova una parola e osserva le orbite.',jump('partita',{mode:'solo',word:'candela'}),'arte/arena.webp')+tile('La Cittadella','Illumina le cinque tappe.','cittadella','arte/cittadella.webp')+tile('Party Live','Rimonta nell’ultimo round.','party-live','sfondi/sfondo_party.jpg')))
for(const [id,name,msg,button] of [['manutenzione','In manutenzione','Il cielo si sta rinnovando. Puoi continuare con un enigma locale.','Gioca in Solo'],['aggiornamento','Aggiorna Allusive','Una nuova edizione ti aspetta. In questa anteprima puoi esplorare le novità senza installare nulla.','Scopri le novità'],['connessione','Connessione interrotta','La partita è in pausa. Riprova oppure scegli un enigma in Solo.','Riprova']])route(id,name,'Stati di sistema',()=>page(name,head('Allusive',name,msg,'arte/orizzonte.webp')+btn(button,id==='aggiornamento'?'novita':id==='connessione'?'online':'solo')+btn('Home','home','soft','home')))
route('studio','Atlante delle schermate','Dietro le quinte',p=>{
 const groups=new Map()
 for(const r of CE.routes.values()){if(!groups.has(r.group))groups.set(r.group,[]);groups.get(r.group).push(r)}
 const blocks=[...groups].map(([g,list])=>'<details class="r-group panel"><summary>'+esc(g)+' <span class="pill">'+list.length+'</span></summary><div class="stack">'+list.map(x=>'<button class="r-dest spread" data-dest="'+x.id+'"><span>'+esc(x.title)+'</span>'+ico('next',16)+'</button>').join('')+'</div></details>').join('')
 page('Atlante',head('Celestial Edition',CE.routes.size+' destinazioni','Ogni voce apre una scena del prototipo con dati di prova.','arte/atlante.webp')+
 '<input type="search" class="field" aria-label="Cerca" placeholder="Cerca una schermata…" id="r-find">'+blocks+'<p class="small center muted" id="r-empty" hidden>Nessuna corrispondenza.</p>'+btn('Materiali e verifiche','regia','soft','book'))
 bind('[data-dest]','click',e=>{p.groups=Array.from(document.querySelectorAll('.r-group')).map(a=>a.open);p.query=$('#r-find').value;p.y=$('#content').scrollTop;go(e.currentTarget.dataset.dest)})
 bind('#r-find','input',e=>{const v=e.target.value.toLowerCase().trim();let n=0;document.querySelectorAll('.r-group').forEach(a=>{let count=0;a.querySelectorAll('button').forEach(b=>{b.hidden=!(b.textContent+' '+b.dataset.dest+' '+a.querySelector('summary').textContent).toLowerCase().includes(v);if(!b.hidden)count++});a.open=!!v&&count>0;a.hidden=!count;n+=count});$('#r-empty').hidden=!!n})
 if(p.query){$('#r-find').value=p.query;$('#r-find').dispatchEvent(new Event('input'))}
 if(p.groups)document.querySelectorAll('.r-group').forEach((a,i)=>a.open=p.groups[i])
 if(p.y)$('#content').scrollTop=p.y
})
route('regia','Materiali e verifiche','Dietro le quinte',()=>page('Dietro le quinte',head('Allusive','Celestial Edition','Archivio della versione privata','./assets/surrexi.png')+
 '<a class="ce-btn primary" href="studio/">Apri la sala di proiezione</a>'+row('Atlante','Tutte le destinazioni','studio','compass')+row('Sistema visivo','Caratteri, suoni e componenti','stile','gem')+row('Crediti','Dati e risorse','crediti','book')+row('Primo ingresso','Rivedi la copertina','benvenuto','play')))
route('stile','Sistema visivo','Dietro le quinte',()=>page('Sistema visivo',head('Tipografia · Cormorant','Alfabeto celeste','DM Sans per le informazioni e i comandi.','arte/lanterne.webp')+
 '<div class="grid">'+[['Aurora','#a1edf9'],['Miele','#ffdfa0'],['Avorio','#fff3db'],['Notte','#090c21']].map(([t,c])=>'<div class="panel line"><i style="width:28px;height:28px;background:'+c+';border:1px solid var(--line);border-radius:50%"></i>'+t+'</div>').join('')+'</div>'+
 section('Suoni di gioco',btn('Tocco',()=>fx('tap'),'soft','volume')+btn('Nuova stella',()=>fx('star'),'soft','star')+btn('Vittoria',()=>fx('win'),'primary','trophy'))+
 section('Segni', '<div class="r-symbols panel">'+('star moon sun play back next close check lock plus minus book user users shield shop home menu settings heart music search send clock gift help volume info trophy globe eye edit refresh bolt copy gem crown flag chat mail cards compass fire').split(' ').map(k=>ico(k,24)).join('')+'</div>')))
})();
