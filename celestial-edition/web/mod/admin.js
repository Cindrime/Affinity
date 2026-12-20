(()=>{
const {S,save,go,back,refresh,route,view,btn,row,tile,head,art,ico,esc,pop,closePop,toast,fx,award,bind,onExit}=CE;
const G='Laboratorio', $=s=>document.querySelector(s), A=S.lab??={log:[],switch:{},items:{},backup:null,results:{},edits:{},topics:[],presents:[],flags:{}};
const pages=[
 ['enigmi','Enigmi','Revisione e approvazione','book'],
 ['catalogo','Catalogo','Cerca, verifica o importa un enigma','search'],
 ['segnalati','Segnalati','Prendi in carico i problemi','flag'],
 ['categorie','Categorie','Proposte di nuovi temi','cards'],
 ['pagella','Pagella','Difficoltà delle parole','star'],
 ['numeri','Numeri','Partite, vincite e fasce di età','globe'],
 ['diagnostica','Diagnostica','Disponibilità e test locali','settings'],
 ['regali','Giocatori e regali','Invia un premio di prova','gift'],
 ['espansioni','Espansioni','Revisione delle avventure','compass'],
 ['parole','Parole','Proposte per il dizionario','edit'],
 ['surrexi','Surrexi','Messaggi e crediti virtuali','chat'],
 ['casi','Casi Detective','Fascicoli e copertine','eye'],
 ['rivali','Rivali di Allusive','Partite simulate','users'],
 ['aspetto','Aspetto, premi e negozio','Scritte, scene e ricompense','gem'],
 ['registro','Registro azioni','Attività in questa edizione','clock'],
 ['backup','Backup','Istantanea del laboratorio','refresh'],
 ['ricavi','Guadagni e pubblicità','Scenario dimostrativo','shop'],
 ['pareri','Pareri dei giocatori','Consulta le note locali','heart'],
 ['interruttori','Interruttori','Disponibilità delle modalità','settings'],
 ['contenuti','Home e avvisi','Avvisi, pagine e ordine','home'],
 ['studio','Studio','Bozze grafiche e oggetti','crown']
]
const add=(id,t,fn)=>route(id,t,G,fn), stack=h=>'<div class="stack">'+h+'</div>', box=h=>'<div class="panel stack">'+h+'</div>', sub=t=>'<p class="muted small">'+esc(t)+'</p>'
function render(name,h){view(name,stack('<div class="line kicker">'+ico('shield',16)+' Laboratorio · Dati locali</div>'+h),{bg:'arte/atlante.webp',cls:'lab'})}
function log(t){A.log.unshift({who:S.name,t,at:new Date().toLocaleString('it-IT')});A.log=A.log.slice(0,180);save()}
function done(t){log(t);refresh();toast(t)}
function confirm(t,d,a){pop(t,'<p>'+esc(d)+'</p>'+btn('Conferma',a)+btn('Annulla',closePop,'soft'))}
const input=(id,desc,def='',max=80)=>'<label class="stack">'+esc(desc)+'<input autocomplete="off" class="field" id="ad-'+id+'" value="'+esc(def)+'" maxlength="'+max+'"></label>'
const read=id=>$('#ad-'+id)?.value.trim()
const choices=(opts,id='ad-sel')=>'<select aria-label="Selezione" class="field" id="'+id+'">'+opts.map(([id,n])=>'<option value="'+esc(id)+'">'+esc(n)+'</option>').join('')+'</select>'
function searching(handler){bind('#ad-find','input',e=>handler(e.target.value.trim().toLowerCase()))}
function numbers(nums){return '<div class="grid">'+nums.map(([n,d])=>box('<div class="kicker">'+esc(d)+'</div><h1>'+esc(n)+'</h1>')).join('')+'</div>'}
function empty(t='Nessuna voce in questa sezione.'){return box('<div class="aqua">'+ico('check')+' '+esc(t)+'</div>'+sub('I dati della prova sono conservati in questo browser.'))}
add('admin','Laboratorio',()=>{
 render('Laboratorio',head('Anteprima privata','Sala di regia','Le azioni restano in questo browser. Nessun collegamento alla produzione.','arte/osservatorio.webp')+input('find','Cerca un pannello')+'<div class="stack" id="ad-list"></div>')
 const display=k=>{const list=pages.filter(a=>a.join(' ').toLowerCase().includes(k));$('#ad-list').innerHTML=list.map(([id,t,d,ic])=>row(t,d,id==='rivali'?'rivali':'admin-'+id,ic)).join('')||empty()}
 display('');searching(display)
})
let all;
async function catalog(fn){
 const p=CE.page;
 try{
  all??=(await (await fetch('assets/catalogo.json')).json()).enigmi;
  if(CE.page===p)fn([...all,...Object.values(A.items)].map(e=>A.edits[e.id]||e))
 }catch(err){if(CE.page===p){render('Catalogo',sub('Il catalogo non è disponibile.')+btn('Riprova',refresh))}}
}
function entry(e){return row(e.parola,(e.difficolta||'Locale')+' · '+e.indizi.length+' indizi',()=>edit(e),'book')}
function edit(e){
 pop('Scheda enigma',input('w','Parola',e.parola)+'<label class="stack">Indizi, uno per riga<textarea id="ad-h" class="field" rows="7">'+esc(e.indizi.join('\n'))+'</textarea></label>'+
 btn('Salva la copia locale',()=>{
  let parola=read('w'),indizi=read('h').split('\n').map(s=>s.trim()).filter(Boolean)
  if(!parola||!indizi.length)return toast('Inserisci una parola e almeno un indizio.')
  A.edits[e.id]={...e,parola,indizi};done('Scheda aggiornata · '+parola)
 })+btn('Confronta le lingue',()=>go('admin-revisione',{id:e.id}),'soft','globe')+btn('Revisione cieca',()=>go('revisione-cieca',{e}),'soft','eye')+btn('Prova l’originale',()=>go('partita',{mode:'solo',word:e.parola}),'soft','play'))
}
add('admin-catalogo','Catalogo',p=>{
 render('Catalogo',input('find','Ricerca per parola o indizio',p.q||'')+'<div class="grid">'+btn('Importa','admin-importa','soft','plus')+btn('Ricerca','admin-ricerca','soft','search')+'</div><div class="stack" id="ad-results" aria-live="polite"></div>')
 catalog(items=>{
 const show=term=>{
  p.q=term;const list=items.filter(e=>(e.parola+' '+e.indizi.join(' ')).toLowerCase().includes(term)),n=p.n||12
  $('#ad-results').innerHTML=sub(list.length+' risultati')+list.slice(0,n).map(entry).join('')+(n<list.length?btn('Mostra altri',()=>{p.n=n+20;show(term)},'soft','plus'):'')
 };show(p.q||'');searching(t=>{p.n=12;show(t)})
 })
})
add('admin-importa','Importa JSON',()=>{
 render('Importa JSON',box(sub('Incolla un massimo di 50 schede. L’importazione riguarda solo il catalogo locale.')+'<textarea id="ad-data" class="field" aria-label="JSON" rows="9">[{"parola":"lanterna","indizi":["Custodisco una fiamma.","Mi porti nella notte."]}]</textarea>'+btn('Controlla le schede',()=>{
 try{
  let arr=JSON.parse(read('data'));arr=arr.enigmi||arr;if(!Array.isArray(arr))arr=[arr];
  if(!arr.length||arr.length>50||!arr.every(e=>typeof e.parola==='string'&&e.parola.trim()&&e.indizi?.length&&e.indizi.every(i=>typeof i==='string'&&i.trim())))throw Error()
  confirm('Importazione locale',arr.map(e=>e.parola).join(', '),()=>{arr.forEach((v,i)=>{const id='loc-'+Date.now()+i;A.items[id]={id,parola:v.parola,indizi:v.indizi}});log(arr.length+' schede importate');go('admin-catalogo',{q:arr[0].parola})})
 }catch{toast('Controlla la sintassi, la parola e gli indizi.')}
 })))
})
add('admin-ricerca','Crea con ricerca',()=>{
 render('Crea con ricerca',box(sub('Cerca nel catalogo locale per preparare una bozza senza interrogare fonti esterne.')+input('find','Parola o indizio','cielo')+'<div id="ad-result" class="stack"></div>'))
 catalog(list=>{
  const update=k=>{$('#ad-result').innerHTML=list.filter(e=>e.indizi.join(' ').toLowerCase().includes(k)||e.parola.includes(k)).slice(0,5).map(e=>row(e.parola,e.indizi[0],()=>{if(A.topics.some(x=>x.word===e.parola))return toast('Scheda già in revisione');A.topics.push({word:e.parola,hints:e.indizi,id:'local-'+e.id});log('Bozza · '+e.parola);go('admin-enigmi')},'plus')).join('')||empty('Nessuna parola trovata.')};update('cielo');searching(update)
 })
})
const demo={word:'meridiana',id:'orologio',hints:['Aspetto il ritorno del sole.','Le mie ore sono ferme sul muro.','Per funzionare ho bisogno di un’ombra.']}
function review(a){
 pop('Valuta proposta','<h2>'+esc(a.word)+'</h2>'+a.hints.map((h,i)=>sub((i+1)+' · '+h)).join('')+btn('Revisione cieca',()=>go('revisione-cieca',{e:{parola:a.word,indizi:a.hints}}),'soft','eye')+['Approva','Da rivedere','Rifiuta'].map((t,i)=>btn(t,()=>{a.stato=['approvato','da_rivedere','rifiutato'][i];A.results[a.id]=t;if(i===0&&String(a.id).startsWith('mg-user-'))award('mg-proposta-'+a.id,50);done(t+' · '+a.word)},['primary','soft','danger'][i])).join(''))
}
add('admin-enigmi','Enigmi',()=>render('Enigmi',btn('Revisione affiancata','admin-revisione','soft','globe')+btn('Crea con ricerca','admin-ricerca','soft','search')+
 [demo,...A.topics,...(S.giochi?.proposte||[]).filter(a=>a.stato!=='cancellata')].map(a=>row(a.word,A.results[a.id]||'Da approvare',()=>review(a),'edit')).join('')+btn('Catalogo','admin-catalogo','soft')))
add('revisione-cieca','Revisione cieca',p=>{
 const e=p.e||{indizi:demo.hints,parola:demo.word}
 p.n??=1
 render('Revisione cieca',box('<div class="kicker">Indizio '+p.n+' di '+e.indizi.length+'</div>'+e.indizi.slice(0,p.n).map(h=>'<h3>'+esc(h)+'</h3>').join('')+input('guess','La tua ipotesi',p.guess)+
 btn('Verifica',()=>{const v=read('guess');if(!v)return toast('Scrivi la tua ipotesi.');p.guess=v;pop(v.toLowerCase()===e.parola.toLowerCase()?'Corrispondenza':'Un’altra interpretazione','<h2>'+esc(e.parola)+'</h2>'+btn('Chiaro',()=>{log('Indizio chiaro · '+e.parola);back()})+btn('Segnala ambiguità',()=>{A.topics.push({word:e.parola,hints:e.indizi,id:'a'+Date.now()});log('Indizio ambiguo · '+e.parola);go('admin-enigmi')},'soft'))})+
 (p.n<e.indizi.length?btn('Altro indizio',()=>{p.guess=read('guess');p.n++;refresh()},'soft','plus'):'')+btn('Svela',()=>pop('Soluzione','<h2>'+esc(e.parola)+'</h2>'+btn('Chiudi',closePop)),'ghost')))
})
const sets={
 segnalati:[['Indizio · Meridiana','Potrebbe riferirsi anche a un orologio.'],['Chat del club','Messaggio di prova da moderare.']],
 categorie:[['Il porto','Molo, ancora, faro, barca'],['La sartoria','Ago, filo, bottone, orlo']],
 parole:[['Salsedine','Tre tentativi non riconosciuti'],['Abat-jour','Proposta di grafia alternativa']],
 espansioni:[['I giardini sospesi','Anteprima di un capitolo con cinque tappe']],
 casi:[['Il codice scomparso','Un testimone ha visto spegnersi le luci.']],
 pareri:[['Emi · 4 su 5','Vorrei poter rivedere il sentiero illuminato.']]
}
for(const [id,t] of pages.filter(a=>sets[a[0]]))add('admin-'+id,t,p=>{
 const words=[...sets[id]]
 if(id==='pareri'&&S.parere)words.unshift([S.name+' · '+(S.stars||0)+' su 5',S.parere])
 if(id==='segnalati'&&S.segnala)words.unshift(['Problema locale',S.segnala])
 const before={casi:btn('Copertine','admin-copertine','soft','eye')+btn('Apri Detective','detective','soft','book'),espansioni:btn('Fucina di avventure','progetto-avventura','soft','edit')+btn('Libreria','espansioni','soft','book')}
 const rows=words.filter(([k])=>p.all||A.flags[id+k]!=='Archiviato').map(([k,v])=>row(k,A.flags[id+k]||v,()=>{
  const flags=id==='pareri'?['Letto','Da leggere','Archiviato']:['Approvato','Da rivedere','Archiviato']
  pop(k,sub(v)+flags.map((f,i)=>btn(f,()=>{A.flags[id+k]=f;done(f+' · '+k)},i?'soft':'primary')).join(''))
 },'edit')).join('')
 render(t,(before[id]||'')+(rows||empty())+btn(p.all?'Solo in corso':'Mostra anche gli archiviati',()=>{p.all=!p.all;refresh()},'soft','eye'))
})
add('admin-pagella','Pagella',()=>{
 render('Pagella',numbers([['390','Catalogo'],['4,2','Voto medio']])+sub('Campione dimostrativo. Scegli una scheda per rivederla.')+'<div id="ad-top" class="stack"></div>')
 catalog(list=>{$('#ad-top').innerHTML=list.slice(0,15).map((e,i)=>row(e.parola,(92-i*4)+'% di soluzioni · '+e.difficolta,()=>edit(e),'star')).join('')})
})
add('admin-numeri','Numeri',()=>render('Numeri',head('Esempio','Ultimi sette giorni','Le attività di questa prova si sommano a una base fittizia.','arte/anfiteatro.webp')+numbers([[54,'Presenze'],[92+(CE.sfera?.solved?.().length||0),'Enigmi risolti'],[13,'Nuovi profili'],[6,'Club']])+row('Età dei giocatori','Conteggi aggregati','admin-eta','users')+row('Ricavi','Proiezione di esempio','admin-ricavi','shop')))
add('admin-eta','Età dei giocatori',()=>render('Età dei giocatori',sub('Conteggi dimostrativi, senza dati personali.')+numbers([[5,'Sotto i 14'],[8,'14 – 17'],[19,'18 – 29'],[22,'30 o più']])))
add('admin-diagnostica','Diagnostica',()=>render('Diagnostica',numbers([[CE.routes.size,'Destinazioni'],[document.fonts.status==='loaded'?'Pronti':'Attesa','Caratteri']])+box(sub('Schermo')+'<h2>'+innerWidth+' × '+innerHeight+'</h2>'+sub('Archiviazione · '+(CE.local?'Browser':'Sessione'))+sub('Movimento · '+(S.reduce?'Ridotto':'Attivo')))+row('Verifica del catalogo','Leggi le schede locali',()=>catalog(list=>toast(list.length+' enigmi letti')),'check')+row('Test audio e video','Apri il laboratorio effetti','studio-vfx','play')+row('Prova interruzione','Simula uno stop durante la partita','connessione','bolt')+row('Registro','Ultime operazioni','admin-registro','clock')))
for(const [id,t] of [['regali','Giocatori e regali'],['surrexi','Surrexi']])add('admin-'+id,t,()=>{
 const me=id==='regali'
 render(t,head('Premi di prova',me?'Un dono inatteso':'Il pass di Surrexi','Solo i premi al tuo profilo modificano questa sessione.','arte/lanterne.webp')+
 box(choices([['me',S.name],['l','Lina'],['b','Bea']])+input('qty',me?'Monete':'Messaggi',me?'50':'5',4)+btn('Prepara regalo',()=>{
 const v=Number(read('qty')),n=$('#ad-sel').selectedOptions[0].textContent,mine=$('#ad-sel').value==='me'
 if(!Number.isInteger(v)||v<1||v>1000)return toast('Scegli un valore da 1 a 1.000.')
 const message=v+' '+(me?'monete':'messaggi')+' a '+n
 confirm('Regalo locale',message,()=>{if(mine){if(me)S.coins+=v;else S.credits=(S.credits||0)+v}A.presents.unshift(message);done('Regalo · '+message);fx('coin')})
 },'primary','gift'))+A.presents.slice(0,8).map(x=>box(sub(x))).join(''))
})
add('admin-ricavi','Guadagni e pubblicità',()=>{
 render('Guadagni e pubblicità',sub('Simulatore locale. Nessun annuncio e nessuna entrata reale.')+box(input('views','Visualizzazioni','1000')+input('cost','Ricavo per mille in euro','2,50')+'<h1 id="ad-income">2,50 €</h1>'+btn('Aggiorna scenario',()=>{const n=Number(read('views')),c=Number(read('cost').replace(',','.'));if(!Number.isFinite(n*c)||n<0||c<0)return toast('Verifica i valori.');$('#ad-income').textContent=(n*c/1000).toLocaleString('it-IT',{style:'currency',currency:'EUR'});log('Proiezione aggiornata')}))+row('Preferenze','Consenso della prova','consenso','shield'))
})
add('admin-registro','Registro azioni',()=>{
 render('Registro azioni',input('find','Filtra per azione o profilo')+'<div class="stack" id="ad-history"></div>')
 const display=k=>$('#ad-history').innerHTML=A.log.filter(l=>(l.t+l.who).toLowerCase().includes(k)).map(l=>box('<h3>'+esc(l.t)+'</h3>'+sub(l.who+' · '+l.at))).join('')||empty('Nessuna operazione corrispondente.')
 display('');searching(display)
})
add('admin-backup','Backup',()=>{
 const fields=['switch','items','results','edits','topics','flags','scenes','drafts','contents']
 render('Backup',head('Copia locale','Salva il laboratorio','Conserva una sola istantanea di pannelli, temi e bozze. Il portafoglio resta escluso.','arte/atlante.webp')+
 (A.backup?box(sub('Ultimo salvataggio')+'<h2>'+esc(A.backup.when)+'</h2>'+btn('Ripristina copia',()=>confirm('Ripristina le impostazioni?', 'Le modifiche successive nel laboratorio verranno perdute.',()=>{for(const k of fields)A[k]=structuredClone(A.backup.data[k]);done('Copia ripristinata')}),'soft','refresh')):empty('Nessuna copia salvata.'))+
 btn('Crea una copia',()=>confirm('Crea una copia?','Sostituisce l’eventuale copia locale precedente.',()=>{A.backup={when:new Date().toLocaleString('it-IT'),data:structuredClone(Object.fromEntries(fields.map(k=>[k,A[k]])))};done('Backup eseguito')})))
})

const skins=['galassia','aurora','fenice','ghiaccio','oceano','sole','tempesta','infinito'].map(a=>'skin/orbe_'+a+'.webp')
const artList=['arte/osservatorio.webp','arte/carta_detective.webp','arte/anfiteatro.webp','arte/carta_diario.webp','arte/cittadella.webp','arte/lanterne.webp','sfondi/sfondo_party.jpg','sfondi/sfondo_daily.jpg']
function images(arr,select,chosen=''){return '<div class="grid">'+arr.map((src,i)=>'<button data-img="'+esc(src)+'" aria-label="Scegli illustrazione '+(i+1)+'" aria-pressed="'+(src===chosen)+'" class="ad-image"><img src="'+art(src)+'" alt=""></button>').join('')+'</div>'}
function listen(fn){bind('[data-img]','click',e=>fn(e.currentTarget.dataset.img))}
for(const [id,t] of [['admin-copertine','Copertine Detective'],['admin-aspetto','Aspetto e premi']])add(id,t,p=>{
 const cover=id==='admin-copertine'
 A.scenes??={}
 const active=cover?'Detective':'Fondale',curr=p.img||A.scenes[active]||artList[cover?1:0]
 render(t,tile(active,'Apri l’anteprima',()=>pop(active,head('Anteprima',active,'',curr)),curr)+
 (cover?'':row('Home e avvisi','Modifica testi e collegamenti','admin-contenuti','edit')+row('Oggetti e premi','Crea una bozza','admin-studio','gift')+row('Regole','Configura le modalità','admin-interruttori','settings'))+
 images(artList,null,curr)+btn('Salva nel laboratorio',()=>{A.scenes[active]=curr;done('Aggiornato · '+active)})+
 (cover?'':btn('Usa come sfondo della prova',()=>{S.sky=curr;done('Nuovo sfondo predefinito')},'soft')))
 listen(s=>{p.img=s;refresh()})
})
add('admin-studio','Studio',p=>{
 A.drafts??=[]
 render('Studio',head('Bozze','Oggetti da collezione','Prepara un premio, una sfera o un nuovo set per il tuo negozio di prova.','arte/emporio.webp')+
 ['Premio','Sfera','Pacchetto','Scena'].map((t,i)=>row(t,'Crea una bozza',()=>go('admin-editor',{type:t}),['gift','globe','shop','eye'][i])).join('')+
 (A.drafts.length?'<h2>Bozze salvate</h2>'+A.drafts.map((d,i)=>row(d.name,d.type+' · '+d.price+' monete',()=>go('admin-editor',{...d,i}),d.img)).join(''):empty('Nessuna bozza salvata.')))
})
add('admin-editor','Editor oggetti',p=>{
 p.type??='Premio';p.img??=p.type==='Scena'?artList[0]:skins[0]
 render('Editor · '+p.type,box('<img class="ad-preview" src="'+art(p.img)+'" alt="Anteprima">'+input('name','Titolo',p.name||'Lume di Orione')+input('price','Prezzo in monete',p.price??'120',5)+btn('Salva bozza',()=>{
 const name=read('name'),price=Number(read('price'))
 if(!name||!Number.isInteger(price)||price<0)return toast('Controlla titolo e prezzo.')
 const d={name,price,img:p.img,type:p.type};if(p.i!=null)A.drafts[p.i]=d;else A.drafts.push(d);log('Bozza salvata · '+name);go('admin-studio',{},true)
 }))+
 images(p.type==='Scena'?artList:skins,null,p.img))
 listen(s=>{p.name=read('name');p.price=read('price');p.img=s;refresh()})
})
add('admin-contenuti','Home e avvisi',p=>{
 A.contents??={}
 const k=p.tab||'Avvisi',c=A.contents[k]||{},tabs=['Avvisi','Pagine','Ordine','Prezzi']
 const panel=k==='Ordine'?sub('Ordina il menu rapido del laboratorio.')+['Storie','Partita','Party','Shop'].sort((a,b)=>(c[a]||5)-(c[b]||5)).map((x,i)=>row(x,'Posizione '+(i+1)+' · Porta in alto',()=>{c[x]=Math.min(3,...Object.values(c))-1;A.contents[k]=c;done('Ordine aggiornato')},'refresh')).join(''):k==='Prezzi'?row('Pacchetti','Crea e modifica prezzi delle bozze','admin-studio','shop'):box(input('title','Titolo',c.title||'Tra le stelle')+input('body','Testo',c.body||'Accendi il sentiero della Cittadella.',220)+choices([['cittadella','Cittadella'],['storie','Storie'],['party-hub','Party'],['daily','Daily']])+
 btn('Salva nel laboratorio',()=>{if(!read('title'))return toast('Aggiungi un titolo.');A.contents[k]={title:read('title'),body:read('body'),dst:$('#ad-sel').value};done('Salvato · '+k)})+
 (c.title?btn('Rimuovi bozza',()=>{delete A.contents[k];done('Bozza rimossa')},'soft'):''))
 render('Home e avvisi','<div class="grid">'+tabs.map(x=>btn(x,()=>{p.tab=x;refresh()},x===k?'primary':'soft')).join('')+'</div>'+panel+(c.title?tile(c.title,c.body,c.dst,'arte/lanterne.webp'):''))
 if(c.dst)$('#ad-sel').value=c.dst
})
add('admin-interruttori','Interruttori',()=>{
 const ids=['avventura','daily','partita','competizioni','party-hub','minigiochi','detective','surrexi','bacheca','club','ruota','negozio','tornei','battaglia','squadre','stagione','storie']
 render('Interruttori',sub('Le modifiche valgono solo in questa prova. Puoi riattivare ogni destinazione dal laboratorio.')+input('find','Trova una funzione')+'<div class="stack" id="ad-switch"></div>')
 const display=k=>$('#ad-switch').innerHTML=ids.filter(id=>CE.routes.has(id)&&CE.routes.get(id).title.toLowerCase().includes(k)).map(id=>{
 const t=CE.routes.get(id).title,off=A.switch[id]===false
 return row(t,off?'Sospesa':'Attiva',()=>confirm((off?'Attiva ':'Sospendi ')+t+'?', 'Modifichi solo il profilo di prova.',()=>{A.switch[id]=off;done((off?'Attivato · ':'Sospeso · ')+t)}),off?'lock':'check')
 }).join('')||empty()
 display('');searching(display)
})
add('studio-vfx','Laboratorio effetti',p=>{
 const i=p.i||0
 render('Laboratorio effetti',head('Ricompense','La nascita dell’orbe','Scegli la superficie e prova l’effetto con il suono.','arte/arena.webp')+
 '<div class="ad-vfx"><img class="ad-preview" alt="Sfera" src="'+art(skins[i])+'"></div>'+btn('Riproduci',()=>{
 fx('win')
 const n=$('.ad-vfx');if(!S.reduce){n.animate([{transform:'scale(.42)',opacity:.1},{transform:'scale(1.07)',offset:.75},{transform:'scale(1)',opacity:1}],{duration:790,easing:'ease-out'});for(let q=0;q<18;q++){const s=document.createElement('i');n.append(s);s.animate([{transform:'translate(0,0)',opacity:1},{transform:'translate('+Math.round(Math.cos(q*.349)*134)+'px,'+Math.round(Math.sin(q*.349)*94)+'px)',opacity:0}],{delay:400,duration:740}).onfinish=()=>s.remove()}}else toast('Movimento ridotto attivo')
 },'primary','play')+images(skins,null,skins[i]))
 listen(s=>{p.i=skins.indexOf(s);refresh()})
})
let translations;
add('admin-revisione','Revisione affiancata',p=>{
 p.lang??='en'
 render('Revisione',box(sub('Preparazione del catalogo…')))
 const current=CE.page
 catalog(async list=>{
  const e=list.find(e=>e.id===p.id)||list[0],n=list.indexOf(e)
  try{translations??=await (await fetch('assets/lingue-enigmi.json')).json()}catch{if(current===CE.page)render('Revisione',btn('Riprova',refresh));return}
  if(current!==CE.page)return
  const draft=e.id+'-'+p.lang,alt=translations[e.id]?.lingue[p.lang],lines=A.translations?.[draft]||alt?.indizi
  const step=i=>{p.id=list[(n+i+list.length)%list.length].id;refresh()}
  const lang={en:'Inglese',fr:'Francese',de:'Tedesco',es:'Spagnolo',pt:'Portoghese'}
  function correct(i){
   pop('Correggi l’indizio '+(i+1),sub(e.indizi[i])+'<textarea id="ad-translate" class="field" rows="4" aria-label="Traduzione">'+esc(lines[i])+'</textarea>'+btn('Salva la bozza',()=>{
    if(!read('translate'))return toast('Completa la traduzione.')
    A.translations??={};A.translations[draft]=[...lines];A.translations[draft][i]=read('translate');done('Correzione · '+e.parola+' · '+lang[p.lang])
   }))
  }
  render('Revisione', '<div class="spread">'+btn('Precedente',()=>step(-1),'round','back')+'<h2 class="center">'+esc(e.parola)+'</h2>'+btn('Successiva',()=>step(1),'round','next')+'</div>'+
  choices(Object.entries(lang),'ad-lang')+
  (lines?box('<div class="grid"><span class="kicker">Italiano</span><span class="kicker">'+lang[p.lang]+'</span></div><div class="grid"><h3>'+esc(e.parola)+'</h3><h3>'+esc(alt.accettate[0])+'</h3></div>')+e.indizi.map((t,i)=>box('<div class="grid small"><p>'+esc(t)+'</p><p class="aqua">'+esc(lines[i])+'</p></div>'+btn('Correggi '+(i+1),()=>correct(i),'mini','edit'))).join(''):empty('Questa scheda non ha traduzioni.'))+
  btn('Segna come rivista',()=>{log('Verifica · '+e.parola+' · '+p.lang);step(1);toast('Verifica annotata')},'primary','check')+btn('Rimanda',()=>step(1),'soft','clock'))
  $('#ad-lang').value=p.lang;bind('#ad-lang','change',e=>{p.lang=e.target.value;refresh()})
 })
})
})();
