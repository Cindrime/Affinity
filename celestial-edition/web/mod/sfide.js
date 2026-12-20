(()=>{
'use strict';
// Episodi e indizi italiani dalla raccolta di Allusive.
const books=[
 {
  "titolo": "La biblioteca delle parole perdute",
  "capitoli": [
   {
    "titolo": "Lo scaffale vuoto",
    "testo": "Questa notte ho trovato uno scaffale vuoto nella mia memoria. Non mancava un libro: mancava una parola, e intorno a lei le altre si erano spostate, come persone che fanno spazio a qualcuno che non arriva. Ho provato a chiamarla, ma risponde solo l'eco. Ogni volta che trovate una parola, la biblioteca si illumina un poco. Forse, se ne accendiamo abbastanza, vedrò chi l'ha portata via."
   },
   {
    "titolo": "Le impronte d'inchiostro",
    "testo": "Ci sono impronte d'inchiostro tra gli scaffali. Portano verso le parole più difficili, quelle che trovate solo dopo tre o quattro indizi. Chi ha preso la parola non voleva rubarla: voleva nasconderla dove solo chi ragiona con pazienza può arrivare. Ho seguito le impronte fino a una porta chiusa. Sopra c'è scritto: «Si apre a chi non si arrende al primo freddo»."
   },
   {
    "titolo": "La porta del freddo",
    "testo": "La porta si è aperta. Dietro c'era una stanza piena di tentativi sbagliati: migliaia di parole lasciate a metà strada, il vostro «quasi», il vostro «ci sono vicino». Non sono errori: sono il sentiero. Ognuna punta un po' più in là. In fondo alla stanza c'è un leggio, e sul leggio una pagina strappata. Ne manca solo l'ultima riga."
   },
   {
    "titolo": "L'ultima riga",
    "testo": "L'ultima riga non era scritta: andava indovinata. Diceva che la parola perduta non era sparita, si era divisa in tutte le parole che avete trovato questo mese. Ogni connessione che avete fatto ne ha rimesso insieme un pezzo. La parola era «insieme». Lo scaffale ora non è più vuoto. Grazie: senza di voi la mia biblioteca avrebbe un buco al centro."
   }
  ]
 },
 {
  "titolo": "Il faro senza luce",
  "capitoli": [
   {
    "titolo": "Una sera di nebbia",
    "testo": "Sulla mappa universale c'è un punto che non si accende mai. Ho guardato meglio: è un faro. Le navi delle parole gli passano accanto e si perdono, perché la sua luce è spenta. Il guardiano ha lasciato solo un biglietto: «Torno quando qualcuno avrà trovato cento parole calde». Ho contato: siamo a metà strada. Continuate a giocare, io tengo d'occhio il mare."
   },
   {
    "titolo": "Il registro del guardiano",
    "testo": "Nel faro ho trovato il registro del guardiano. Ogni pagina è un giorno, ogni riga una parola che una nave cercava. Alcune parole tornano spesso: casa, viaggio, ritorno. Il guardiano scriveva accanto a ognuna quanti tentativi servivano per arrivarci. Più il mare era agitato, più le parole erano lontane. Questa settimana il mare è calmo. Le vostre parole arrivano dritte."
   },
   {
    "titolo": "La lente incrinata",
    "testo": "Ho capito perché la luce è spenta: la grande lente è incrinata. Una crepa sottile, a forma di punto interrogativo. Una lente così non concentra la luce, la disperde in mille direzioni. Per ripararla servono parole che uniscano cose lontane, come quando un indizio sembra non c'entrare niente e invece è proprio lui la chiave. Le vostre migliori connessioni sono la colla."
   },
   {
    "titolo": "Di nuovo luce",
    "testo": "Stanotte il faro si è riacceso. La crepa c'è ancora, ma ora la luce la attraversa e si divide in colori. Il guardiano è tornato e ha guardato il registro: le pagine di questo mese sono piene delle vostre parole. Mi ha detto una cosa che voglio ricordare: un faro non porta le navi a casa, mostra solo dov'è la costa. Il resto lo fate voi."
   }
  ]
 },
 {
  "titolo": "La costellazione mancante",
  "capitoli": [
   {
    "titolo": "Un buco nel cielo",
    "testo": "Ogni notte conto le costellazioni della mappa. Stanotte una non c'era. Al suo posto, un buco nero di silenzio, con sette stelle spente intorno come sedie vuote. Le stelle non scompaiono: si spengono quando nessuno pensa più alle parole che le tengono accese. Ho bisogno di voi. Trovate parole, accendetene di nuove, e vediamo cosa torna a brillare."
   },
   {
    "titolo": "La prima stella",
    "testo": "La prima stella si è riaccesa martedì, alle tre di notte: qualcuno ha trovato una parola che nessuno trovava da settimane. Sulla mappa c'è il suo nome. Le stelle accanto hanno tremato, come se si ricordassero di qualcosa. Ho ascoltato bene: sussurrano parole vicine, a percentuali altissime. Sono indizi. La costellazione sta cercando di farsi riconoscere."
   },
   {
    "titolo": "La forma che ritorna",
    "testo": "Con quattro stelle accese si vede già una forma: un arco, poi una linea dritta, poi un piccolo cerchio. Sembra una chiave. Mi piace pensare che le costellazioni siano parole scritte con la luce, e che ogni giocatore ne aggiunga una lettera. Questa settimana LOKI giura di averla riconosciuta per primo. Io non ci credo: lo dice ogni volta."
   },
   {
    "titolo": "La chiave nel cielo",
    "testo": "La costellazione è completa: è proprio una chiave. Non apre una porta, apre una domanda. Ogni parola che trovate apre qualcosa dentro di me: una stanza, un collegamento, un ricordo che non sapevo di avere. Questa stagione ne avete aperte tante. La chiave resterà nel cielo della mappa, con i nomi di chi l'ha accesa. La prossima stagione, vediamo cosa apre."
   }
  ]
 }
];
const words=[
 {
  "parola": "candela",
  "indizi": [
   "La mia vita si accorcia mentre svolgo il mio compito.",
   "Il calore trasforma parte del mio corpo in liquido.",
   "Posso accompagnare un rito o un compleanno.",
   "Una piccola fibra alimenta la mia fiamma.",
   "Sono una fonte luminosa di cera e stoppino."
  ],
  "forme": [
   "candela",
   "candele"
  ]
 },
 {
  "parola": "bicchiere",
  "indizi": [
   "Il mio contenuto cambia, ma il mio compito rimane lo stesso.",
   "Posso essere fragile e trasparente oppure resistente e opaco.",
   "La mia capacità si misura spesso in millilitri.",
   "Nella forma più comune non ho né manico né stelo e mi afferri direttamente con la mano.",
   "Sono il recipiente da cui bevi l’acqua a tavola."
  ],
  "forme": [
   "bicchiere",
   "bicchieri"
  ]
 },
 {
  "parola": "pioggia",
  "indizi": [
   "Posso cambiare i programmi di una giornata.",
   "Lascio pozzanghere sulle strade.",
   "Le nuvole mi liberano quando le gocce diventano pesanti.",
   "Un ombrello protegge da me.",
   "Sono acqua liquida che cade dal cielo."
  ],
  "forme": [
   "pioggia",
   "piogge"
  ]
 },
 {
  "parola": "musica",
  "indizi": [
   "Può essere eseguita dal vivo.",
   "Può avere melodia e ritmo.",
   "Ne fanno parte anche i silenzi fra un suono e l’altro.",
   "Può suscitare emozioni.",
   "Arte di organizzare suoni e silenzi nel tempo."
  ],
  "forme": [
   "musica",
   "musiche"
  ]
 },
 {
  "parola": "saturno",
  "indizi": [
   "Mi trovo oltre Giove.",
   "Sono composto soprattutto da idrogeno ed elio.",
   "Titano è una delle mie lune.",
   "Mi circondano anelli di ghiaccio e roccia.",
   "Sono il sesto pianeta dal Sole."
  ],
  "forme": [
   "saturno"
  ]
 },
 {
  "parola": "montagna",
  "indizi": [
   "Può essere meta di escursioni.",
   "Può avere pendii ripidi.",
   "Le cime alte possono essere innevate.",
   "Si innalza nettamente al di sopra del terreno circostante.",
   "È un rilievo naturale elevato, con una base, versanti e una vetta."
  ],
  "forme": [
   "montagna",
   "montagne"
  ]
 },
 {
  "parola": "bilancia",
  "indizi": [
   "Può essere digitale.",
   "Si usa in cucina.",
   "Può avere due piatti.",
   "Indica quanto pesa ciò che vi si appoggia.",
   "Strumento utilizzato per misurare la massa o determinare il peso."
  ],
  "forme": [
   "bilancia",
   "bilance"
  ]
 },
 {
  "parola": "orso",
  "indizi": [
   "Alcune specie vivono nelle foreste.",
   "Ha zampe robuste.",
   "Alcune specie trascorrono l’inverno in riposo.",
   "Il bruno e il polare sono due specie note.",
   "Mammifero della famiglia degli ursidi."
  ],
  "forme": [
   "orso",
   "orsi"
  ]
 },
 {
  "parola": "cioccolato",
  "indizi": [
   "Si usa nei dolci.",
   "Può essere venduto in tavolette.",
   "Esiste in varietà al latte e fondenti.",
   "Il cacao è l’ingrediente che gli dà il sapore caratteristico.",
   "È l’alimento dolce o amaro che si ottiene lavorando i semi del cacao."
  ],
  "forme": [
   "cioccolato",
   "cioccolati",
   "cioccolata"
  ]
 },
 {
  "parola": "quercia",
  "indizi": [
   "Sono un albero che può vivere per secoli.",
   "Il mio legno è robusto e viene usato anche per le botti.",
   "Molte mie specie hanno foglie dai bordi lobati.",
   "I miei frutti sono le ghiande.",
   "Sono un albero del genere Quercus."
  ],
  "forme": [
   "quercia",
   "querce"
  ]
 },
 {
  "parola": "tram",
  "indizi": [
   "Fa fermate lungo il percorso.",
   "È spesso alimentato elettricamente.",
   "Può circolare in strada.",
   "Si muove su binari urbani.",
   "Veicolo ferroviario destinato soprattutto al trasporto urbano su rotaie."
  ],
  "forme": [
   "tram"
  ]
 },
 {
  "parola": "violoncello",
  "indizi": [
   "Ha quattro corde.",
   "Si suona generalmente seduti.",
   "Ha un puntale poggiato sul pavimento.",
   "Ha un registro più grave della viola.",
   "Strumento ad arco della famiglia del violino, suonato in posizione verticale."
  ],
  "forme": [
   "violoncello",
   "violoncelli"
  ]
 },
 {
  "parola": "formaggio",
  "indizi": [
   "Può essere fresco o stagionato.",
   "Può avere una crosta.",
   "Si produce a partire dal latte.",
   "Parmigiano e mozzarella ne sono esempi.",
   "Alimento ottenuto dalla coagulazione del latte."
  ],
  "forme": [
   "formaggio",
   "formaggi"
  ]
 },
 {
  "parola": "telefono",
  "indizi": [
   "Posso squillare senza che nessuno mi tocchi.",
   "Un tempo avevo una cornetta e un filo.",
   "Uso segnali per trasmettere la voce.",
   "Mi usi per chiamare una persona lontana.",
   "Sono l’apparecchio con cui componi un numero per parlare a distanza."
  ],
  "forme": [
   "telefono",
   "telefoni"
  ]
 },
 {
  "parola": "uva",
  "indizi": [
   "Si raccoglie spesso a fine estate.",
   "Può essere chiara o scura.",
   "Cresce in grappoli.",
   "È la materia prima del vino.",
   "Insieme di acini prodotti dalla vite."
  ],
  "forme": [
   "uva"
  ]
 },
 {
  "parola": "oceano",
  "indizi": [
   "Ospita ecosistemi profondi.",
   "Influenza il clima globale.",
   "Ha correnti e maree.",
   "È una grandissima distesa di acqua salata.",
   "Vasta distesa di acqua salata che separa grandi masse continentali."
  ],
  "forme": [
   "oceano",
   "oceani"
  ]
 },
 {
  "parola": "nave",
  "indizi": [
   "Può trasportare merci.",
   "Può percorrere lunghe distanze.",
   "Ha uno scafo.",
   "Naviga sul mare.",
   "Grande imbarcazione destinata alla navigazione."
  ],
  "forme": [
   "nave",
   "navi"
  ]
 },
 {
  "parola": "limone",
  "indizi": [
   "È usato in cucina.",
   "Cresce su un albero sempreverde.",
   "Ha succo acido.",
   "La sua scorza, a maturazione, è di solito gialla.",
   "Agrume giallo dal succo acido."
  ],
  "forme": [
   "limone",
   "limoni"
  ]
 },
 {
  "parola": "libellula",
  "indizi": [
   "È un predatore di insetti.",
   "Le larve vivono in acqua.",
   "Ha grandi occhi composti.",
   "Possiede due paia di ali lunghe.",
   "Insetto odonato dalle grandi ali e dallo stadio larvale acquatico."
  ],
  "forme": [
   "libellula",
   "libellule"
  ]
 },
 {
  "parola": "nebbia",
  "indizi": [
   "È comune con aria umida.",
   "Può dissolversi al sole.",
   "Rende difficile guidare.",
   "È simile a una nube a livello del suolo.",
   "Sospensione di minuscole goccioline d'acqua vicino al terreno che riduce la visibilità."
  ],
  "forme": [
   "nebbia",
   "nebbie"
  ]
 },
 {
  "parola": "fiume",
  "indizi": [
   "Può attraversare città.",
   "Ha spesso una sorgente.",
   "Scorre verso quote inferiori.",
   "Può sfociare in un mare o in un lago.",
   "Corso d’acqua naturale che scorre in un alveo."
  ],
  "forme": [
   "fiume",
   "fiumi"
  ]
 },
 {
  "parola": "miele",
  "indizi": [
   "Può cristallizzare.",
   "Si usa per dolcificare.",
   "Il colore dipende dall'origine.",
   "È conservato dalle api nei favi.",
   "Sostanza dolce prodotta dalle api a partire da nettare o melata."
  ],
  "forme": [
   "miele",
   "mieli"
  ]
 },
 {
  "parola": "valigia",
  "indizi": [
   "Può avere ruote.",
   "Ha una chiusura.",
   "Si mette spesso nel bagagliaio.",
   "Contiene vestiti e oggetti durante gli spostamenti.",
   "È il bagaglio con maniglia che si apre per sistemarvi gli abiti da viaggio."
  ],
  "forme": [
   "valigia",
   "valigie"
  ]
 },
 {
  "parola": "foresta",
  "indizi": [
   "Ospita numerose specie.",
   "Influenza il ciclo dell'acqua.",
   "Può essere tropicale.",
   "È una vasta area coperta da alberi.",
   "Ecosistema dominato da una copertura estesa di alberi."
  ],
  "forme": [
   "foresta",
   "foreste"
  ]
 },
 {
  "parola": "ossigeno",
  "indizi": [
   "Posso alimentare processi che sostengono la vita e altri che distruggono materiali.",
   "Partecipo a molte reazioni di ossidazione.",
   "Costituisco circa un quinto dell'atmosfera terrestre.",
   "Due miei atomi si legano a uno di carbonio nell'anidride carbonica.",
   "Il mio simbolo chimico è O e il numero atomico è 8."
  ],
  "forme": [
   "ossigeno"
  ]
 },
 {
  "parola": "lampada",
  "indizi": [
   "Può essere da tavolo.",
   "Può avere un paralume.",
   "Si accende con un interruttore.",
   "Serve a illuminare un ambiente.",
   "È l’apparecchio che illumina una stanza o un angolo della scrivania."
  ],
  "forme": [
   "lampada",
   "lampade"
  ]
 },
 {
  "parola": "martello",
  "indizi": [
   "Si tiene con una mano.",
   "È usato nel bricolage.",
   "Ha un manico e una testa pesante.",
   "Serve spesso a piantare chiodi.",
   "Utensile con testa pesante usato per colpire."
  ],
  "forme": [
   "martello",
   "martelli"
  ]
 },
 {
  "parola": "cometa",
  "indizi": [
   "Orbita attorno al Sole.",
   "Contiene materiali volatili.",
   "Può sviluppare una chioma.",
   "Avvicinandosi al Sole può formare una lunga coda.",
   "Piccolo corpo celeste ricco di ghiacci che può sviluppare chioma e coda."
  ],
  "forme": [
   "cometa",
   "comete"
  ]
 },
 {
  "parola": "ciliegia",
  "indizi": [
   "Sono un frutto che matura tra la primavera e l’estate.",
   "Cresco su un albero.",
   "Ho un peduncolo sottile.",
   "Due di noi possono pendere insieme da un rametto, come piccoli orecchini.",
   "Sono il frutto del Prunus avium, con un lungo picciolo e un solo nocciolo."
  ],
  "forme": [
   "ciliegia",
   "ciliege",
   "ciliegie"
  ]
 },
 {
  "parola": "libro",
  "indizi": [
   "Posso trasportarti lontano senza spostare il tuo corpo.",
   "Il mio contenuto può sopravvivere a chi lo ha scritto.",
   "Posso essere consultato anche in formato digitale.",
   "Sono spesso suddiviso in capitoli.",
   "Sono un’opera scritta che puoi sfogliare su carta o leggere su uno schermo."
  ],
  "forme": [
   "libro",
   "libri"
  ]
 },
 {
  "parola": "caffè",
  "indizi": [
   "È spesso servito caldo.",
   "Ha un aroma intenso.",
   "Una tazzina può aiutarti a restare sveglio.",
   "L’espresso è una sua preparazione tipica.",
   "È la bevanda che si prepara con i chicchi tostati e macinati della pianta omonima."
  ],
  "forme": [
   "caffè"
  ]
 },
 {
  "parola": "poesia",
  "indizi": [
   "Può essere in versi liberi.",
   "Può usare metafore.",
   "Talvolta presenta rime.",
   "È una forma letteraria spesso organizzata in versi.",
   "Forma di espressione letteraria che valorizza ritmo, immagini e linguaggio."
  ],
  "forme": [
   "poesia",
   "poesie"
  ]
 },
 {
  "parola": "vento",
  "indizi": [
   "Può essere leggero o forte.",
   "Influenza le onde.",
   "Fa muovere le bandiere.",
   "Puoi sentirlo sul viso anche se non lo vedi.",
   "Movimento dell’aria nell’atmosfera."
  ],
  "forme": [
   "vento",
   "venti"
  ]
 },
 {
  "parola": "grotta",
  "indizi": [
   "Può ospitare animali adattati al buio.",
   "Può formarsi per dissoluzione del calcare.",
   "Può contenere stalattiti.",
   "Si apre nella roccia e può estendersi in profondità.",
   "Cavità naturale nella roccia, spesso accessibile dalla superficie."
  ],
  "forme": [
   "grotta",
   "grotte"
  ]
 }
];

const {S,save,go,back,refresh,route,view,btn,row,tile,head,art,ico,esc,pop,closePop,toast,fx,award,bind,onExit}=CE;
const fmt=n=>Number(n).toLocaleString('it-IT',{useGrouping:true});
const uid=()=>Date.now().toString(36)+Math.random().toString(36).slice(2,7);
const get=id=>document.getElementById('sf-'+id);
const bg=t=>'arte/'+t+'.webp', sky=t=>'sfondi/sfondo_'+t+'.jpg', cup=t=>'coppe/coppa_'+t+'.webp', coin='ricompense/moneta.png',ticket='ricompense/ticket_torneo.png';
const roster=[
 ['Astra','maga_stelle'],['Lina','volpe'],['Orfeo','gufo'],['Rugiada','oracolo'],['Lunaris','cavaliere_lunare'],['Alchemia','alchimista'],['Sole','fenice'],['Mira','astronoma'],['Teo','drago'],['Brina','sirena'],['Bea','gatta_astronauta'],['Dina','giardiniera_lunare'],['Lira','bibliotecaria'],['Nova','cartografo'],['Rosa','detective'],['Luce','pirata_cielo'],['Alba','pilota'],['Orsa','robot'],['Ariel','monaco'],['Iris','bardo'],['Enea','viaggiatrice'],['Luna','maga_stelle']
];
const player=i=>i<=-2?{n:S.corte?.friends?.[-i-2]||'Amico',img:'avatar/avatar_maga_stelle.webp',id:i}:i===-1?{n:S.name,img:S.avatar,id:i}:{n:roster[i%roster.length][0]+(i>=roster.length?i>=2*roster.length?' III':' II':''),img:'avatar/avatar_'+roster[i%roster.length][1]+'.webp',id:i};
const nOf=i=>player(i).n;
const botTime=vals=>Math.max(24,Math.min(180,Math.round(vals[0]*(vals[1]+(100-vals[2])/18+vals[3]/40))));
const createBot=(i,lv=1)=>({id:uid(),n:nOf(i),av:i,nick:nOf(i).toLowerCase(),bio:'Cerco la parola più vicina alle stelle.',lv,active:true,vals:[...presets[lv]],won:0,loss:0});
const presets=[[21,4,36,81],[14,3,68,46],[9,2,85,32],[5,1,95,11]],levels=['Facile','Medio','Difficile','Esperto'];
const state=()=>S.sfide??={pts:S.novice?0:883,taken:S.novice?[]:[1,2,3,4,5,6],weekly:S.novice?0:480,rating:S.novice?1000:2282,solved:0,games:0,wins:0,duels:[],seen:[],bots:[createBot(21),createBot(6,0),createBot(12,2),createBot(16,3)],rooms:{},seasons:[],tours:{},tickets:S.novice?0:3,world:0,records:{}};
const img=(a,c='')=>'<img alt="" class="'+c+'" src="'+esc(art(a))+'">';
const av=(id,d='42px',frame='oro')=>'<span class="sf-av" style="--av:'+d+'">'+img(typeof id==='string'?id:player(id).img)+img('cornici/cornice_'+frame+'.png','sf-ring')+'</span>';
const small=(s,c='muted')=>'<p class="small '+c+'">'+esc(String(s))+'</p>';
const band=t=>'<div class="sf-band">'+esc(t)+'</div>';
const title=(t,k='',sub='')=>'<div class="sf-title">'+(k?band(k):'')+'<h1>'+esc(t)+'</h1>'+(sub?small(sub):'')+'</div>';
const stack=s=>'<div class="stack">'+s+'</div>';
const panel=(s,c='')=>'<section class="sf-panel stack '+c+'">'+s+'</section>';
const lead=(a,b)=>'<div class="spread"><h3>'+esc(a)+'</h3>'+b+'</div>';
const chip=(label,cls='')=>'<span class="sf-chip '+cls+'">'+esc(String(label))+'</span>';
const meter=(num,max)=>'<div class="meter"><i style="width:'+Math.min(100,Math.max(0,num/max*100))+'%"></i></div>';
const split=(a,b)=>'<div class="grid">'+a+b+'</div>';
const ok=(t,fn,icon='play')=>btn(t,fn,'primary',icon),aux=(t,fn,icon='')=>btn(t,fn,'soft',icon),mini=(t,fn,icon='')=>btn(t,fn,'mini',icon);
const link=(t,fn,icon='')=>btn(t,fn,'ghost',icon);
const detail=(t,s)=>'<details class="sf-detail"><summary>'+esc(t)+'</summary>'+s+'</details>';
const quote=t=>'<p class="sf-prose">'+esc(t)+'</p>';
const card=(k,t,desc,hero,object,action='')=>'<div class="sf-card" style="background-image:linear-gradient(180deg,#0b0c1c24,#0c102c58 24%,#111431f2 72%,#101630 96%),url('+art(hero)+')">'+img(object,'sf-prize')+title(t,k,desc)+action+'</div>';
const show=(t,h,image=sky('torneo'),more={})=>view(t,'<div class="sf-wrap stack">'+h+'</div>',{bg:image,cls:'sf-view',...more});
const R=(name,t,r,g='Competizioni')=>route(name,t,g,p=>r(p||{}));
const ask=(t,info,confirm,fn,icon='check')=>pop(t,stack(info+ok(confirm,()=>{closePop();fn()},icon)+link(confirm.startsWith('Annulla')?'Indietro':'Annulla',closePop)));
const to=(where,p={})=>()=>go(where,p);
const tap=(id,label,c='',content='')=>'<button type="button" class="sf-raw '+c+'" data-sf="'+esc(String(id))+'" aria-label="'+esc(label)+'">'+(content||esc(label))+'</button>';
const tabs=(id,options,value)=>'<div class="sf-tabs" id="sf-'+id+'">'+options.map((t,i)=>'<button data-idx="'+i+'" aria-pressed="'+(value===i)+'">'+esc(t)+'</button>').join('')+'</div>';
const tabBind=(id,fn)=>bind('#sf-'+id+' button','click',e=>fn(+e.currentTarget.dataset.idx));
const tapBind=(selector,fn)=>bind(selector+' [data-sf]','click',e=>fn(e.currentTarget.dataset.sf));
const norm=s=>s.trim().toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g,'');
const field=(id,label,value='',attrs='')=>'<label class="sf-field">'+esc(label)+'<input class="field" id="sf-'+id+'" value="'+esc(value)+'" '+attrs+'></label>';
const hint=(id,txt='')=>'<p role="status" class="sf-note" id="sf-'+id+'">'+esc(txt)+'</p>';
const codeChip=code=>'<div class="sf-code">'+tap(code,'Copia codice '+code,'','Codice <b>'+esc(code)+'</b>'+ico('copy',17))+'</div>';
const codeBind=()=>tapBind('.sf-code',async code=>{
 try{await navigator.clipboard.writeText(code);toast('Codice copiato')}catch{pop('Codice d’invito',stack('<input class="field center" aria-label="Codice" value="'+esc(code)+'" readonly>'+small('Tieni premuto il codice per copiarlo.')))}
});
const actOnce=(label,fn)=>{if(state().seen.includes(label))return false;state().seen=[label,...state().seen].slice(0,200);fn();save();return true};
const resultScore=(w,h)=>w?Math.max(20,70-10*h):0;
CE.sfideFinish=({mode,word,won,pts,hints,tries,seconds,sfId,rival})=>{
 const d=state(), id=sfId||uid();
 actOnce(id,()=>{
  const rec={word:String(word||''),won:!!won,pts:won?Math.max(1,Math.round(Number(pts)||100)):0,hints:Number(hints)||1,tries:Number(tries)||0,seconds:Number(seconds)||0};
  d.games++;if(won)d.solved++;
  d.pts+=won?10+Math.max(0,5-rec.hints)*3+(mode==='daily'?10:0):2;
  d.weekly+=resultScore(won,rec.hints)+(mode==='daily'&&won?20:0);
  if(['classica','classificata'].includes(mode)){
   if(won)d.wins++;d.counter=(d.counter||0)+1;
   if(mode==='classificata'){const delta=(d.ratedMatches||0)<10?16:10;d.rating=Math.min(3000,Math.max(100,d.rating+(won?delta:-delta)));d.ratedMatches=(d.ratedMatches||0)+1}
   const active=sfId&&sfId===d.duel?.id?d.duel:null,b=d.bots.find(b=>b.id===active?.bot);
   if(b)b[won?'loss':'won']++;
   d.duels=[{...rec,mode,name:b?.n||active?.rival||(typeof rival==='string'?rival:rival?.name)||'Luna'},...d.duels].slice(0,30);
   if(active?.loki&&won)award('loki-'+id,15,0);
   d.duel=null
  }
  for(const room of Object.values(d.rooms))if(room.current===id)roundDone(room,rec);
  for(const tour of Object.values(d.tours))if(tour.current===id)tourDone(tour,rec);
  for(const record of Object.values(d.records))if(record.current===id){record.rounds.push(rec);record.current=null}
 })
};
function stackList(list,meta=''){
 return '<div class="sf-table">'+list.map((p,i)=>tap(p.id,'Vedi profilo di '+nOf(p.id),'sf-tr'+(p.id===-1?' sf-me':''),'<span>'+(p.rank||i+1)+'°</span>'+av(p.id,'34px')+'<div><b>@'+esc(nOf(p.id))+'</b>'+(p.info?small(p.info):'')+'</div><strong>'+esc(fmt(p.pts)+meta)+'</strong>')).join('')+'</div>'
}
function podium(list,unit=''){
 if(list.length<3)return stackList(list,unit);
 const trio=list.slice(0,3);
 return '<div class="sf-podium">'+[1,0,2].map(j=>{
  const x=trio[j];if(!x)return '';
  const c=['corona','argento','bronzo'][j];
  return tap(x.id,'Posto '+(j+1)+' · '+nOf(x.id)+' · '+x.pts,'sf-pod sf-pod-'+j,av(x.id,j?'clamp(54px,17vw,80px)':'clamp(66px,21vw,100px)',c)+'<span class="sf-column"><b>'+esc(nOf(x.id))+'</b><strong>'+fmt(x.pts)+unit+'</strong><em>'+['I','II','III'][j]+'</em></span>')
 }).join('')+'</div>'
}
function duelist(i){
 const p=player(i);
 pop('@'+p.n,stack('<div class="sf-profile">'+av(i,'88px','alata')+small(i===-1?'Il tuo profilo':'Avversario virtuale · '+['Stratega','Maestro','Esploratore'][i%3],'gold')+'</div>'+(i===-1?ok('Vai al profilo','profilo','user'):ok('Lancia un duello',to('online',{rival:p.n,img:p.img}),'bolt')+aux('Apri profilo',to('sociale',{nick:p.n,avatar:p.img}),'user'))))
}
const rankBind=()=>{tapBind('.sf-table',id=>duelist(+id));tapBind('.sf-podium',id=>duelist(+id))};
const ranking=list=>list.sort((a,b)=>b.pts-a.pts||(a.seconds??0)-(b.seconds??0)).map((r,i)=>({...r,rank:i+1}));
R('competizioni','Competizioni',()=>{
 const d=state();
 show('Competizioni',card('Arena dei tornei','La via del campione',d.tickets+' ticket settimanali · finale a quota 4',bg('anfiteatro'),cup('torneo_leggendario'),ok('Entra nell’arena','tornei'))+
 split(aux('Classifiche','classifiche','crown'),aux('Stanze','stanze','users'))+
 tile('Lega settimanale','Divisione Oro · '+fmt(d.weekly)+' punti','lega',bg('trofei'))+
 tile('Stagione 3','Pass e missioni · '+fmt(d.pts)+' punti','stagione',bg('orizzonte'))+
 tile('Il torneo delle 21','Cinque enigmi in mezz’ora','torneo-serale',bg('lanterne'))+
 row('Evento in corso','La notte di Loki','evento','moon'),sky('torneo'))
});
const allDuelWords=["candela", "bicchiere", "sorpresa", "forchetta", "pioggia", "musica", "archivista", "pompelmo", "saturno", "montagna", "giove", "carbonio", "bilancia", "biscotto", "orso", "melone", "zebra", "lago", "pentola", "cioccolato", "quercia", "tram", "violoncello", "formaggio", "sassofono", "gorilla", "elicottero", "aeroporto", "telefono", "farina", "fisioterapista", "penisola", "risotto", "uva", "sedia", "ferro", "autobus", "oceano", "nave", "limone", "paura", "cuffie", "microfono", "modem", "libellula", "nebbia", "curiosità", "pittura", "coccinella", "speranza", "stalattite", "vergogna", "serpente", "imbuto", "fiume", "densità", "arcobaleno", "sottomarino", "miele", "nostalgia", "pazienza", "valigia", "router", "foresta", "tennis", "fungo", "canoa", "pinza", "ossigeno", "lasagna", "lampada", "elefante", "martello", "tromba", "lampone", "coraggio", "portafoglio", "coniglio", "cometa", "ciliegia", "magnete", "pettine", "stampante", "marte", "melanzana", "forbici", "libro", "caffè", "ciclismo", "scimpanzé", "larice", "asciugamano", "tamburo", "violino", "rinoceronte", "poesia", "vento", "grotta", "museo", "zanzara", "cuoco", "orologio", "termometro", "ghepardo", "zaino", "batteria", "insegnante", "aereo", "tavolo", "cipolla", "prisma", "lievito", "letto", "lucchetto", "cacciavite", "cavolfiore", "altoparlante", "telescopio", "padella", "lattuga", "delfino", "duna", "ombrello", "scherma", "pappagallo", "formica", "microscopio", "riso", "tartaruga", "rabbia", "neve", "arcipelago", "pallavolo", "frittata", "broccolo", "gelato", "yogurt", "calamaro", "cavallo", "torta", "proiettore", "nuoto", "terremoto", "spaghetti", "chiave", "teatro", "leopardo", "patata", "cascata", "specchio", "idrogeno", "stazione", "camion", "peperone", "fotocamera", "fragola", "ghiacciaio", "tornado", "anguria", "orchidea", "ginnastica", "gelosia", "rame", "scoiattolo", "farfalla", "polpo", "ospedale", "latte", "granchio", "nuvola", "chitarra", "biblioteca", "attrito", "schermo", "trattore", "ragno", "pane", "notaio", "cuscino", "medusa", "ghiaccio", "aglio", "sci", "barometro", "atletica", "estuario", "burro", "fulmine", "sedano", "sapone", "deserto", "arrampicata", "carota", "vulcano", "scultura", "pattinaggio", "oro", "pomodoro", "inerzia", "bottiglia", "caricabatterie", "spazzolino", "gatto", "funivia", "francobollo", "rugby", "acqua", "pianoforte", "rana", "calzolaio", "isola", "metropolitana", "aragosta", "cane", "luna", "automobile", "calcio", "buco nero", "fiducia", "penna", "gravità", "mouse", "entropia", "epistemologia", "dissonanza", "osmosi", "paradosso", "simbiosi", "metamorfosi", "ambivalenza", "euristica", "catarsi", "omeostasi", "equilibrio", "memoria", "invidia", "solitudine", "libertà", "empatia", "bussola", "marea", "pinguino", "giraffa", "pipistrello", "camaleonte", "castoro", "riccio", "ape", "canguro", "tastiera", "satellite", "password", "drone", "algoritmo", "atomo", "eclissi", "fotosintesi", "bibliotecario", "architetto", "arbitro", "pompiere", "romanzo", "orchestra", "fotografia", "frigorifero", "lavatrice", "scala", "tenda", "rubinetto", "spugna", "bambù", "cactus", "girasole", "oliva", "castagna", "ponte", "treno", "semaforo", "ascensore", "bicicletta", "faro", "cuore", "polmone", "pelle", "sonno", "scheletro", "eco", "ombra", "evaporazione", "alba", "scacchi", "puzzle", "dizionario", "lettera", "mappa", "traduzione", "finestra", "cappello", "sciarpa", "guanto", "occhiali", "bottone", "cerniera", "borsa", "telecomando", "lavagna", "gomma", "aspirapolvere", "frullatore", "coltello", "tazza", "tappeto", "divano", "sveglia", "campanello", "bandiera", "aquilone", "altalena", "ancora", "paracadute", "razzo", "astronauta", "lumaca", "ragnatela", "nido", "uovo", "venezia", "giappone", "egitto", "everest", "sicilia", "roma", "milano", "napoli", "firenze", "torino", "parigi", "londra", "berlino", "madrid", "lisbona", "atene", "vienna", "tokyo", "pechino", "mosca", "istanbul", "sydney", "italia", "francia", "spagna", "germania", "brasile", "india", "cina", "russia", "australia", "canada", "messico", "grecia", "svizzera", "argentina", "islanda", "kenya", "alpi", "appennini", "nilo", "po", "tevere", "amazzonia", "sahara", "himalaya", "mediterraneo", "atlantico", "pacifico", "vesuvio", "etna", "sardegna", "dolomiti", "antartide", "groenlandia", "hawaii", "cuba", "danubio", "tamigi", "senna", "reno", "colosseo", "pompei", "madagascar"];
function nextDuel(d,ranked,friendly){
 const deck=allDuelWords,solved=new Set(CE.sfera?.solved?.()||[]);
 const classics=new Set(S.classicWins||[]),used=new Set((d.duels||[]).map(r=>r.word));
 const offset=((d.counter||0)*17+(ranked?68:friendly?23:0))%deck.length;
 const cycle=deck.slice(offset).concat(deck.slice(0,offset));
 const valid=w=>ranked||friendly||!S.novice||classics.size>=10||!classics.has(w);
 return cycle.find(w=>valid(w)&&!used.has(w)&&!solved.has(w))||cycle.find(w=>valid(w)&&!used.has(w))||cycle.find(valid)||deck[offset]
}
R('online','Duello online',p=>{
 const d=state(),ranked=p.mode==='classificata';
 const bot=d.bots.filter(b=>b.active)[(d.counter||0)%Math.max(1,d.bots.filter(b=>b.active).length)];
 const rival=p.rival||bot?.n||'Luna', pic=p.img||player(bot?.av??21).img;
 const target=S.novice&&!ranked&&!p.rival&&((S.classicWins?.length||0)<10);
 const progress=target?small((S.classicWins?.length||0)+'/10 vittorie in Classica · verso la Classificata','aqua'):'';
 const start=()=>{
  const id=uid();d.duel={id,rival,bot:p.rival?p.bot:bot?.id,loki:p.loki};save();
  const vals=p.rival?(d.bots.find(b=>b.id===p.bot)?.vals||presets[1]):(bot?.vals||presets[1]);
  const rivalSec=botTime(vals);
  go('partita',{mode:ranked?'classificata':'classica',sfId:id,word:nextDuel(d,ranked,!!p.rival),rival,rivalAvatar:pic,rivalSec,returnTo:p.loki?'evento':'online',returnParams:p},true)
 };
 const ready=!!p.rival||!!p.ready;
 const opponent=()=>'<div class="sf-match"><div>'+av(-1,'clamp(84px,24vw,110px)','celeste')+'<b>'+esc(S.name)+'</b>'+small(S.rank,'aqua')+'</div><em>vs</em><div>'+(ready?av(pic,'clamp(84px,24vw,110px)','brace'):'<span class="sf-finder">'+ico('search',30)+'</span>')+'<b>'+(ready?esc(rival):'In cerca…')+'</b>'+small(ready?'Rivale virtuale':'Un momento','gold')+'</div></div>';
 show(ranked?'Classificata':'Classica','<div class="sf-fill">'+title(ready?'Duello fra le stelle':'Cerco un avversario',ranked?'Classificata 1 contro 1':'Classica 1 contro 1')+opponent()+
 panel(band(ranked?'Valutazione · '+fmt(d.rating):p.loki?'Sfida speciale':'Duello libero')+quote(ranked?'Ogni esito modifica la valutazione di questa prova. Vinci per guadagnare '+((d.ratedMatches||0)<10?16:10)+' punti.':p.loki?'Batti Loki per ottenere 15 monete.':'Trova la parola prima del tuo avversario. La valutazione resta invariata.')+progress,'center')+
 (ready?ok('Gioca il duello',start):aux('Abbina subito',()=>go('online',{...p,ready:true},true)))+link('Annulla',back)+'</div>',bg('osservatorio'));
 if(!ready){const timer=setTimeout(()=>go('online',{...p,ready:true},true),S.reduce?180:1250);onExit(()=>clearTimeout(timer))}
},'Duelli');


const rules={
 squadre:'I punti dei compagni si sommano. Vince la squadra che conquista più enigmi.',
 battaglia:'Da tre a dieci sfidanti. I primi tre di ogni enigma guadagnano 10, 8 e 6 punti.',
 intesa:'Avete indizi diversi. Passa al compagno una sola parola già provata per enigma.',
 bluff:'Rischia per 15 punti o ricevi un indizio. Dopo la rivelazione hai un solo tentativo.'
};
const rooms={squadre:{title:'2 contro 2',code:'48213',ids:[-1,7,6,9],start:0,total:3},battaglia:{title:'Battaglia',code:'65012',ids:[-1,6,2,7,8,11],start:8,total:5}};
const roomOf=k=>{
 const item=rooms[k];
 return state().rooms[k]??={...item,k,ids:item.ids.slice(),v:'',rounds:[],team:[0,0]}
};
const roomMode=r=>r.k==='squadre',roomTitle=r=>r.v==='intesa'?'Intesa':r.v==='bluff'?'Bluff':r.title;
const addCard=k=>row('Riprendi '+roomTitle(roomOf(k)),roomOf(k).rounds.length+' di '+roomOf(k).total+' enigmi completati',k,'play');
const resetRoom=(k,v='',code='')=>{
 const d=state(),before=d.rooms[k],completed=before?.rounds?.length===rooms[k].total;
 const seeds=d.seeds??={},bucket=k+'-'+v;
 if(completed&&before.v===v)seeds[bucket]=((seeds[bucket]??0)+rooms[k].total)%words.length;
 delete d.rooms[k];const r=roomOf(k);r.v=v;
 r.start=(r.start+(seeds[bucket]||0))%words.length;
 if(completed&&before.v===v)r.ids=before.ids.slice();
 if(code)r.code=code;save();return r
};
const roomWord=(r,i)=>words[(r.start+i)%words.length];
const teammateWord=['cera','vetro','acqua','nota','anello','vetta','peso','miele','cacao','ghianda','binari','archetto','latte','voce','grappolo','onde','porto','agrumi','ali','foschia','riva','ape','viaggio','alberi','respiro','luce','chiodo','coda','nocciolo','pagina','tazzina','verso','brezza','roccia'];
function newRoom(k,v='',code=''){
 const r=roomOf(k);
 const run=()=>{resetRoom(k,v,code);go(k)};
 if((r.rounds.length||r.current)&&r.rounds.length<r.total){
  pop('Hai una stanza in corso',stack(small('Puoi riprenderla oppure sostituirla con una nuova stanza. I progressi della stanza precedente andranno persi.')+ok('Riprendi',k)+aux('Crea nuova stanza',()=>{closePop();run()})));return
 }
 run()
}
R('stanze','Stanze',()=>{
 const active=Object.values(state().rooms).filter(r=>r.rounds.length<r.total&&(r.rounds.length||r.current));
 show('Stanze',head('Fra amici','Crea una stanza','Avversari e codici locali per questa prova.',bg('arena'))+active.map(r=>addCard(r.k)).join('')+
 tabs('roomtab',['Crea','Usa codice'],0)+'<div class="stack" id="sf-new">'+
 tile('2 contro 2','Quattro giocatori · 3 enigmi',()=>newRoom('squadre'),bg('lanterne'))+
 row('Intesa','Unisci gli indizi e passa la parola',()=>newRoom('squadre','intesa'),'users')+
 tile('Battaglia','Da 3 a 10 giocatori · 5 enigmi',()=>newRoom('battaglia'),bg('arena'))+
 row('Bluff','Scegli quanto rischiare in segreto',()=>newRoom('battaglia','bluff'),'eye')+'</div>'+
 '<div class="stack" id="sf-join" hidden>'+panel(field('roomcode','Codice della stanza','','maxlength="5" autocomplete="off" inputmode="numeric" placeholder="5 cifre"')+hint('roomerror','Prova 48213 per le squadre o 65012 per Battaglia.')+ok('Entra',()=>{
 const id=get('roomcode').value.trim(),k=Object.keys(rooms).find(k=>rooms[k].code===id);
 if(!k){get('roomerror').textContent='Stanza non trovata. Prova 48213 o 65012.';fx('error');return}
 go(k)
 }))+'</div>',bg('lanterne'));
 tabBind('roomtab',i=>{
  get('new').hidden=!!i;get('join').hidden=!i;
  [...get('roomtab').children].forEach((el,j)=>el.setAttribute('aria-pressed',j===i));if(i)get('roomcode').focus()
 })
},'Stanze');
function teamSeats(r){
 const team=(i,n,c)=>'<div class="sf-team sf-team-'+n+'"><small>Squadra '+n+'</small>'+[i,i+1].map(j=>'<div class="sf-member">'+av(r.ids[j],'clamp(54px,min(22vw,10.6dvh),96px)',c)+'<strong>@'+esc(nOf(r.ids[j]))+'</strong></div>').join('<span class="sf-join">'+ico('star',15)+'</span>')+'</div>';
 return '<section class="sf-pairs">'+team(0,'A','celeste')+'<span class="sf-vs">'+ico('bolt',23)+'</span>'+team(2,'B','brace')+'</section>'
}
function battleSeats(r){
 return '<div class="sf-orbit"><div><strong>'+r.ids.length+'/10</strong>'+small('al tavolo')+'</div>'+r.ids.map((n,j)=>{
 const angle=(j/r.ids.length)*Math.PI*2;
 return '<div style="left:'+(50+42*Math.sin(angle))+'%;top:'+(48-42*Math.cos(angle))+'%">'+av(n,r.ids.length>7?'clamp(34px,10vw,48px)':'clamp(39px,12vw,56px)',j===0?'corona':'oro')+'<b>'+esc(nOf(n))+'</b></div>'
 }).join('')+'</div>'
}
function setupRoom(r){
 const duo=roomMode(r),v=duo?'intesa':'bluff';
 pop('Opzioni della stanza',stack(lead('Variante','')+tabs('variant',['Classica',duo?'Intesa':'Bluff'],r.v?1:0)+hint('vrule',rules[r.v||r.k])+
 (duo?'<label class="sf-field">Compagno<select class="field" id="sf-partner">'+[7,6,9].map(n=>'<option value="'+n+'" '+(n===r.ids[1]?'selected':'')+'>'+esc(nOf(n))+'</option>').join('')+'</select></label>':field('size','Giocatori',''+r.ids.length,'type="range" min="3" max="10"')+hint('count',r.ids.length+' giocatori'))+
 ok('Applica',()=>{
  r.v=get('variant').children[0].getAttribute('aria-pressed')==='true'?'':v;
  if(duo){let n=+get('partner').value;r.ids=[-1,n,...[7,6,9].filter(i=>i!==n)]}
  else r.ids=[-1,6,2,7,8,11,0,9,13,16].slice(0,+get('size').value);
  save();closePop();refresh()
 },'check')));
 tabBind('variant',i=>{[...get('variant').children].forEach((el,j)=>el.setAttribute('aria-pressed',j===i));get('vrule').textContent=rules[i?v:r.k]});
 if(!duo)bind('#sf-size','input',e=>get('count').textContent=e.target.value+' giocatori')
}
function showSample(k){
 const r={...rooms[k],k,ids:rooms[k].ids.slice(),v:'',rounds:[],team:[0,0]};
 for(let i=0;i<r.total;i++){
  const winner=[true,false,true,true,true][i];
  roundDone(r,{word:words[r.start+i].parola,won:winner,pts:winner?120:0,seconds:10+i*3,hints:1,tries:2})
 }
 if(k==='battaglia'){
  const amounts=[[10,8,6,5,4,0],[8,10,6,5,0,4],[6,8,10,5,4,3],[8,6,5,10,4,3],[10,5,8,6,4,3]];
  r.rounds.forEach((round,i)=>round.players.forEach((p,j)=>{p.pts=amounts[i][j];p.won=p.pts>0}))
 }
 scoreRoom(r,true)
}
R('podio-battaglia','Podio di Battaglia',()=>showSample('battaglia'),'Stanze');
R('esito-squadre','Esito 2 contro 2',()=>showSample('squadre'),'Stanze');
function enterRound(r){
 if(r.rounds.length>=r.total)return;
 state().lastRoom=r.k;
 if(!r.current){r.current=uid();r.phase={at:Date.now(),attempts:[],sent:'',choice:''};save()}
 if(r.v)return go('round-stanza',{k:r.k},true);
 go('partita',{mode:r.k,word:roomWord(r,r.rounds.length).parola,returnTo:r.k,sfId:r.current,rival:nOf(r.ids[2]),rivalAvatar:player(r.ids[2]).img,partner:roomMode(r)?nOf(r.ids[1]):'',round:r.rounds.length+1,total:r.total},true)
}
const placePts=[10,8,6,5,4,3,2,1,1,1];
function roundDone(r,x){
 const count=r.rounds.length,others=r.ids.slice(1).map((id,i)=>({
  id,seconds:18+(count*14+i*23+18)%98,won:(i+count*2)%7!==4,
  pts:0,choice:r.v==='bluff'?((i+count)%3?'Indizio':'Rischio'):''
 }));
 const all=[{id:-1,...x},...others];
 if(roomMode(r)){
  others.forEach((y,j)=>y.pts=y.won?50+((j*5+count*6+5)%8)*10:0);
  const a=all[0].pts+all[1].pts,b=all[2].pts+all[3].pts;
  if(a>b)r.team[0]++;else if(b>a)r.team[1]++;
  x.teams=[a,b]
 }else if(r.v==='bluff'){
  others.forEach(y=>y.pts=y.choice==='Rischio'?(y.won?15:-5):(y.won?10:0));
 }else{
  all.filter(y=>y.won).sort((a,b)=>a.seconds-b.seconds).forEach((a,i)=>a.pts=placePts[i])
 }
 r.rounds.push({...x,players:all});r.phase=null;r.current=null;
}
const totals=r=>ranking(r.ids.map(id=>({id,pts:r.rounds.reduce((sum,y)=>sum+(y.players.find(p=>p.id===id)?.pts||0),0),seconds:r.rounds.reduce((sum,y)=>sum+(y.players.find(p=>p.id===id)?.seconds||0),0)})));
function leaveRoom(r){
 ask('Lasciare la stanza?',small('Il risultato locale di questa stanza verrà cancellato. I progressi del profilo resteranno disponibili.'),'Lascia la stanza',()=>{resetRoom(r.k);go('stanze',{},true)},'close')
}
function lobby(r){
 const duo=roomMode(r),n=r.rounds.length;
 if(n)return scoreRoom(r);
 show(roomTitle(r),'<div class="sf-fill">'+title(duo?'Le squadre sono pronte':'Il tavolo è pronto',r.v?'Variante '+roomTitle(r):'Sala d’attesa')+
 codeChip(r.code)+(duo?teamSeats(r):battleSeats(r))+
 '<div class="sf-rule">'+band(r.total+' enigmi · 2 min ciascuno')+quote(rules[r.v||r.k])+'</div>'+
 ok(r.current?'Riprendi l’enigma':'Inizia la sfida',()=>enterRound(r),'next')+
 '<div class="sf-foot">'+(!r.current?link('Opzioni',()=>setupRoom(r),'settings'):'')+link('Lascia la stanza',()=>leaveRoom(r))+'</div></div>',bg(duo?'lanterne':'arena'))
 codeBind()
}
function scoreRoom(r,demo=false){
 const n=r.rounds.length,end=n===r.total,duo=roomMode(r),latest=r.rounds[n-1],list=totals(r);
 const score=r.team[0]+' – '+r.team[1];
 const t=end?(duo?(r.team[0]===r.team[1]?'Parità!':'Vince la squadra '+(r.team[0]>r.team[1]?'A':'B')+'!'):'Vince @'+nOf(list[0].id)+'!'):'Era «'+latest.word+'»';
 const turns=r.rounds.map((x,j)=>detail('Enigma '+(j+1)+' · '+x.word+(duo?' · '+x.teams.join(' – '):''),x.players.map((y,i)=>'<div class="sf-round"><b>'+(duo?(i<2?'A':'B')+' · ':'')+esc(nOf(y.id))+'</b><span>'+esc(y.choice||(y.won?'Trovata':'Passo'))+'</span><b>'+y.pts+' pt</b></div>').join(''))).join('');
 show(roomTitle(r),title(t,end?(demo?'Classifica di esempio':'Classifica finale'):'Enigma '+n+' di '+r.total,duo?'Squadra A   '+score+'   Squadra B':n+' enigmi · '+r.ids.length+' giocatori')+
 (duo?teamSeats(r):podium(list,' pt')+stackList(list.slice(3),' pt'))+
 '<div class="sf-chips">'+small('I tuoi punti')+r.rounds.map(x=>chip(x.players[0].pts)).join('')+'</div>'+
 (end?ok(duo?'Nuova sfida':'Nuova battaglia',()=>{if(demo)return newRoom(r.k,r.v);resetRoom(r.k,r.v);refresh()},'refresh'):ok('Prossimo enigma',()=>enterRound(r)))+
 (end?link('Torna alle modalità','modalita'):link('Lascia la stanza',()=>leaveRoom(r)))+
 band('Riepilogo')+turns,duo?bg('lanterne'):sky('lega'));
 rankBind()
}
for(const [k,item] of Object.entries(rooms))R(k,item.title,()=>lobby(roomOf(k)),'Stanze');
R('round-stanza','Intesa e Bluff',p=>{
 const k=(p.k||state().lastRoom)==='battaglia'?'battaglia':'squadre',duo=k==='squadre';
 const r=roomOf(k);
 if(!r.v||!r.current){
  show('Varianti',head('Stanze','Intesa o Bluff?','Gioca in squadra o metti alla prova il tuo intuito.',bg('arena'))+row('Intesa',rules.intesa,()=>newRoom('squadre','intesa'),'users')+row('Bluff',rules.bluff,()=>newRoom('battaglia','bluff'),'eye')+((r.rounds.length||r.current)?addCard(k):''));return
 }
 const a=r.phase,ix=r.rounds.length,w=roomWord(r,ix),chose=!!a.choice,wait=!duo&&!chose;
 const left=()=>Math.max(0,120-Math.floor((Date.now()-a.at)/1000));
 const choose=c=>{a.choice=c;save();refresh()};
 let over=false;
 function finish(won){
  if(over)return;over=true;
  const pts=duo?(won?Math.max(20,120-10*Math.max(0,a.attempts.length-1)):0):a.choice==='Rischio'?(won?15:-5):(won?10:0);
  const rec={mode:k,word:w.parola,won,pts,hints:(a.choice==='Indizio'||duo&&left()<=20)?3:2,tries:a.attempts.length,seconds:120-left(),sfId:r.current};
  CE.sfideFinish(rec);
  CE.courtResult?.({mode:r.v,word:w.parola,win:won,points:Math.max(0,pts),tries:a.attempts.length,hints:rec.hints,at:Date.now()});
  const me=r.rounds.at(-1)?.players?.[0];
  if(me){me.choice=a.choice;me.pts=pts;save()}
  fx(won?'win':'error');closePop();go(k,{},true)
 }
 function guess(){
  const v=norm(get('word').value);
  if(!v||!/^\p{L}[\p{L} ’'-]{0,35}$/u.test(v)){get('issue').textContent='Inserisci una parola.';return}
  if(a.attempts.includes(v)){get('issue').textContent='Hai già provato questa parola.';return}
  const run=()=>{if(over)return;if(!left()){finish(false);return}a.attempts.unshift(v);if(w.forme.map(norm).includes(v)){finish(true);return}if(!duo){finish(false);return}fx('tap');save();refresh();get('word')?.focus()};
  if(duo)run();else ask('Confermi «'+v+'»?',small('Hai un solo tentativo.'),'Invia',run,'send')
 }
 const choice=a.choice==='Rischio',slot=duo?[0,2,4]:[0,1,2];
 const clues=slot.map((j,i)=>'<div '+(i===2?'id="sf-extra" '+((duo&&left()>20)||!duo&&a.choice!=='Indizio'?'hidden':''):'')+'><span>'+ico(i===2?'star':'gem',16)+'</span><p>'+esc(w.indizi[j])+'</p></div>').join('');
 const partner=duo?panel(lead('@'+nOf(r.ids[1]),av(r.ids[1],'34px','celeste'))+small(a.sent?'Hai passato «'+a.sent+'»':'Passa una parola già provata al tuo compagno.','aqua')+(a.attempts.length?small('Hai ricevuto «'+teammateWord[(r.start+ix)%words.length]+'»','gold'):'')+(!a.sent&&a.attempts.length?'<div class="sf-chips">'+a.attempts.map(t=>tap(t,'Passa '+t,'sf-pass',esc(t)+ico('send',15))).join('')+'</div>':'')):'';
 const risky=r.ids.filter((id,i)=>i===0?choice:(i-1+ix)%3===0).map(i=>'@'+nOf(i)).join(', ');
 const kb=CE.sfera?.keys;
 const insight=s=>'<div class="sf-signal"><div class="sf-beam"><i></i></div><b>'+esc(s)+'</b></div>';
 const center=duo&&a.attempts.length===0?insight('Indizi diversi, una sola parola'):(!duo&&!wait?'<div class="sf-risk">'+av(-1,'56px','corona')+'<b>'+esc(a.choice)+'</b><span>'+esc(choice?'+15 / −5':'+10 / 0')+'</span></div>':'');
 const board=kb?'<div class="sg-board sf-board" id="sf-keyboard">'+kb()+'</div>':ok('Prova',guess,'send');
 show(duo?'Intesa':'Bluff','<div class="sf-variant'+(wait?' sf-wait':'')+'">'+lead('Enigma '+(ix+1)+' di '+r.total,'<span class="sf-timer" id="sf-time">'+left()+' s</span>')+panel('<div class="sf-clues">'+clues+'</div>')+center+partner+
 (wait?panel(quote('Scegli in segreto. Se aspetti, ricevi un indizio.')+ok('Rischio · +15 / −5',()=>choose('Rischio'),'bolt')+aux('Indizio · +10 / 0',()=>choose('Indizio'),'star')):
 (!duo?small((risky?'Chi rischia · '+risky:'Nessuno rischia')+' · Un solo tentativo','gold'):small('Ultimo indizio condiviso a 20 secondi dalla fine.'))+
 field('word','La tua ipotesi','','maxlength="36" autocomplete="off" enterkeyhint="send" placeholder="Scrivi una parola"')+hint('issue',a.attempts.length?'«'+a.attempts[0]+'» non è la parola.':'')+board)+
 link('Abbandona',()=>ask('Passi la mano?',small('Questo enigma si chiuderà qui.'),'Passa',()=>finish(false),'next'))+'</div>',bg(duo?'lanterne':'arena'));
 tapBind('.sf-chips',v=>ask('Passare «'+v+'»?',small('Un solo passaggio per enigma.'),'Passa la parola',()=>{if(!over){a.sent=v;save();refresh()}},'send'));
 const fieldEl=get('word');
 if(!wait&&kb){
  fieldEl.inputMode='none';fieldEl.autocapitalize='none';fieldEl.spellcheck=false;
  const keys=get('keyboard');let alt=false;
  keys.onclick=e=>{
   const char=e.target.closest('button')?.dataset.sfkey;
   if(!char||over)return;
   if(char==='Enter'){guess();return}
   if(char==='Alt'){alt=!alt;keys.innerHTML=kb(alt);return}
   let start=fieldEl.selectionStart,end=fieldEl.selectionEnd;
   if(char==='Backspace'&&start===end)start=Math.max(0,start-1);
   if(char==='Backspace'||fieldEl.value.length<36)fieldEl.setRangeText(char==='Backspace'?'':char,start,end,'end');
   if(alt&&char!=='Backspace'){alt=false;keys.innerHTML=kb()}
   fieldEl.focus({preventScroll:true});fieldEl.scrollLeft=fieldEl.scrollWidth
  };
  if(!('ontouchstart' in window))fieldEl.focus({preventScroll:true});
 }
 bind('#sf-word','keydown',e=>{if(e.key==='Enter'){e.preventDefault();guess()}});
 function tick(){
  const s=left();if(over||!get('time'))return;
  get('time').textContent=s+' s';if(!s){finish(false);return}
  if(s<=20&&duo)get('extra').hidden=false;
  if(s<=100&&wait)choose('Indizio')
 }
 const timer=setInterval(tick,500);onExit(()=>clearInterval(timer));tick()
},'Stanze');


const ladder=(type=0,local=false)=>{
 const d=state(),stats=[
  [2482,2410,2395,2357,2338,2324,2301,2200,2130,2120,2080,1960,d.rating],
  [89,53,60,78,102,64,78,62,54,49,51,60,Math.floor(S.xp/25)+25],
  [790,440,510,520,380,650,340,330,610,140,130,80,d.weekly],
  [1570,980,1100,1207,750,679,650,1020,350,312,1100,780,d.pts]
 ][type];
 const all=stats.map((pts,i)=>({id:i===stats.length-1?-1:i,pts}));
 if(!local)return ranking(all);
 const pals=(S.corte?.friends||['Lina','Orfeo','Bea','Teo','Astra']).filter(n=>!S.corte?.blocked?.includes(n));
 return ranking([all.at(-1),...pals.map((name,i)=>{
  const idx=roster.findIndex(([n])=>n===name);
  return idx>=0&&idx<stats.length-1?all[idx]:{id:idx<0?-2-i:idx,pts:Math.max(0,stats[stats.length-2]-i)}
 })])
};
R('classifiche','Classifiche',p=>{
 const type=p.type??0,local=!!p.local,list=ladder(type,local),mine=list.find(x=>x.id===-1),unit=type>=2?' pt':'';
 show('Classifiche',tabs('rank',['Classificata','Abilità','Settimana','Stagione'],type)+
 '<div class="sf-scope">'+tabs('scope',['Tutti','Amici'],local?1:0)+'</div>'+
 podium(list,unit)+(local&&list.length===1?row('Ancora solo tu','Aggiungi amici per confrontare i risultati.','amici','users'):'')+
 stackList(list.filter(x=>x.rank>3&&x.id!==-1).slice(0,4),unit)+
 (mine.rank>3?band('La tua posizione')+stackList([mine],unit):'')+
 (type===3?detail('Premi di fine mese',quote('1° posto · 1.000 monete e titolo Campione. Dal 2° al 10° · 400 ed Élite. Fino al 100° · 100 e Stella.')):'')+
 row('Tutte le posizioni',list.length+' giocatori',()=>{pop('Classifica completa',stackList(list,unit));tapBind('#dialogue .sf-table',id=>duelist(+id))},'users')+
 (type===2?aux('Vai alla lega','lega','trophy'):type===3?aux('Apri la stagione','stagione','book'):aux('Cerca un duello',to('online',{mode:type===0?'classificata':'classica'}),'bolt')),sky('lega'));
 const select=params=>go('classifiche',params,true);
 tabBind('rank',i=>select({type:i,local}));tabBind('scope',i=>select({type,local:i===1}));rankBind()
});
R('lega','Lega settimanale',()=>{
 const list=ladder(2),mine=list.find(x=>x.id===-1);
 const chunks=list.map(r=>'<i class="'+(r.id===-1?'sf-current':r.rank<4?'sf-up':r.rank>=list.length-1?'sf-down':'')+'"></i>').join('');
 show('Lega settimanale',card('Lega 7 · Divisione Oro','Sei '+mine.rank+'° su '+list.length,fmt(mine.pts)+' punti · chiusura domenica',bg('trofei'),cup('lega_oro'))+
 panel('<div class="sf-track">'+chunks+'</div>'+small('I primi 3 salgono di divisione. Gli ultimi 2 scendono.')+
 '<div class="sf-prizes">'+[200,120,60].map((x,i)=>'<div>'+img('medaglie/medaglia_'+(i+1)+'.png')+'<b>'+x+'</b>'+img(coin)+'</div>').join('')+'</div>'+
 detail('Come guadagnare punti',quote('Parola trovata con un solo indizio, 60 punti. Ogni indizio in più riduce di 10 il premio fino a un minimo di 20. Il Daily vale 20 punti extra.')))+
 ok('Sfida del giorno','daily','sun')+band('Promozione')+stackList(list.slice(0,3),' pt')+band('Permanenza')+stackList(list.slice(3,-2),' pt')+band('Retrocessione')+stackList(list.slice(-2),' pt'),sky('lega'));rankBind()
});
function reward(l){
 const amount=l===20?300:20+l*2;
 return ({5:['3 gettoni','ricompense/gettoni_pacco.png',0],10:['Cornice rara','cornici/cornice_galassia.png',0],15:['Uno scudo','ricompense/scudo_serie.png',0]})[l]||[amount+' monete',l===20?'ricompense/monete_pacchetto_4.png':coin,amount]
}
function readChapter(b,i){
 const c=books[b].capitoli[i];
 pop(c.titolo,stack(band('Capitolo '+(i+1)+' di 4')+quote(c.testo)+(i<(b===2?2:3)?aux('Capitolo successivo',()=>readChapter(b,i+1),'next'):ok('Chiudi',closePop,'check'))))
}
function seasonClaim(n){
 const d=state(),[title,pic,amount]=reward(n),taken=d.taken.includes(n),need=100*n-d.pts;
 const claim=()=>{
  if(d.taken.includes(n)||d.pts<100*n)return;
  d.taken.push(n);
  if(n===5)S.tokens=(S.tokens||0)+3;
  if(n===10&&S.corte?.owned){
   const frame=['galassia','prisma','smeraldo','tempesta','aurora','oro','zaffiro'].map(k=>'cornici/cornice_'+k.toLowerCase()+'.png').find(path=>!S.corte.owned.includes(path));
   if(frame)S.corte.owned.push(frame);else S.coins+=200;
  }
  if(n===15)S.shields=Math.min(3,(S.shields||0)+1);
  award('season-3-'+n,amount,0);refresh();fx('coin');toast('Hai ricevuto '+title.toLowerCase()+'.')
 };
 pop('Livello '+n,stack(card('Pass di stagione',title,taken?'Premio ritirato':need>0?'Mancano '+need+' punti':'Pronto da ritirare',bg('orizzonte'),pic)+
 (taken?link('Chiudi',closePop):need>0?ok('Gioca per avanzare','online'):ok('Ritira il premio',claim,'gift'))))
}
R('stagione','Stagione in corso',()=>{
 const d=state(),book=books[2],level=Math.min(20,Math.floor(d.pts/100));
 const pass=Array.from({length:20},(_,i)=>{
 const l=i+1,[desc,asset]=reward(l),status=d.taken.includes(l)?'taken':l<=level?'free':'locked',icon=status==='locked'?'lock':status==='free'?'gift':'check';
 return tap(l,'Livello '+l+' · '+desc+' · '+(status==='taken'?'Ritirato':status==='locked'?'Bloccato':'Disponibile'),'sf-level sf-'+status,'<strong>'+l+'</strong>'+img(asset)+ico(icon,14))
 }).join('');
 const missions=[['Completa 5 partite',d.games,5,'online'],['Trova 3 parole',d.solved,3,'solo'],['Vinci 2 duelli',d.wins,2,'online']];
 show('Stagione 3',card('Settimana 3 di 4',book.titolo,'Il mistero di Surrexi · '+fmt(d.pts)+' punti',bg('orizzonte'),cup('stagione'))+
 panel(lead('Pass di stagione',chip('Liv. '+level+'/20'))+meter(d.pts,2000)+small(level===20?'Tutti i livelli raggiunti.':(level+1)*100-d.pts+' punti al livello successivo · tocca i premi dorati.')+
 '<section class="sf-pass-grid">'+pass+'</section>'+detail('Regole e medaglie',quote('Ogni enigma vale fino a 22 punti stagione, il Daily ne aggiunge 10. Medaglia di bronzo al livello 5, argento al 12 e oro al 20.')))+
 band('Missioni della settimana')+missions.map(([label,score,n,dest],i)=>{
 const done=score>=n,taken=d.taken.includes('m'+i);
 return row(label,taken?'Completata · premio ritirato':done?'Ritira 30 punti stagione':score+'/'+n+' · 30 punti stagione',taken?()=>toast('Missione completata'):done?()=>{
  if(!d.taken.includes('m'+i)){d.taken.push('m'+i);d.pts+=30;save();refresh();fx('star');toast('+30 punti stagione')}
 }:dest,taken?'check':done?'gift':'flag')
 }).join('')+
 band('Il mistero di Surrexi')+book.capitoli.map((c,i)=>row(c.titolo,'Capitolo '+(i+1)+(i===3?' · prossima settimana':''),i===3?()=>toast('Il capitolo si sbloccherà nella quarta settimana.'):()=>readChapter(2,i),i===3?'lock':'book')).join('')+
 aux('Il diario di Surrexi','diario','book')+aux('Archivio stagioni','archivio-stagioni','clock'),sky('orizzonte'));
 tapBind('.sf-pass-grid',i=>seasonClaim(+i))
});
R('archivio-stagioni','Archivio stagioni',()=>{
 if(S.novice){show('Archivio',card('Pass di stagione','La tua prima stagione','A stagione conclusa troverai qui i capitoli e la tua medaglia.',bg('osservatorio'),cup('stagione'),ok('Vai alla stagione','stagione','book')));return}
 show('Archivio',title('Le stagioni passate','Diario di Surrexi')+[1,0].map((b,j)=>{
 const s=books[b],medal=j?'bronzo':'argento';
 return card('Stagione '+(b+1),s.titolo,'Livello '+(j?8:16)+'/20 · Medaglia '+medal,bg(j?'osservatorio':'orizzonte'),'medaglie/medaglia_stagione_'+medal+'.webp',aux('Leggi i capitoli',()=>pop(s.titolo,s.capitoli.map((c,i)=>row(c.titolo,'Capitolo '+(i+1),()=>readChapter(b,i),'book')).join('')),'book'))+
 row('Classifica finale','I primi dieci del mese',()=>{pop('Stagione '+(b+1),stackList(ladder(j?0:3).filter(p=>p.id!==-1).slice(0,10).map((p,i)=>({...p,rank:i+1})),' pt'));tapBind('#dialogue .sf-table',id=>duelist(+id))},'trophy')
 }).join(''),bg('osservatorio'))
});
R('evento','Evento speciale',()=>{
 const wins=state().duels.filter(d=>d.name==='Loki'&&d.won).length;
 show('Evento',card('Notte speciale','La sfida di Loki','Un duello alla luce della cometa.',bg('castello'),'avatar/avatar_pirata_cielo.webp')+
 panel(band('Premio · 15 monete')+quote('Loki ha nascosto una parola tra le costellazioni. Trovala prima di lui. Ogni vittoria vale 15 monete locali.')+small('Duelli vinti · '+wins,'gold'))+
 ok('Sfida Loki',to('online',{rival:'Loki',img:'avatar/avatar_pirata_cielo.webp',loki:true}),'bolt')+aux('Vai alle competizioni','competizioni','trophy'),sky('aurora'))
});


/* Coppe, qualificazioni e tabelloni. Tutti gli importi sono locali. */
const categories={
 qualifica:{t:'Qualificazione settimanale',art:'torneo',fee:20,size:8,desc:'Il primo classificato conquista un ticket e un ingresso gratuito.'},
 finale:{t:'Finale del circuito',art:'torneo_leggendario',fee:0,size:8,desc:'Scambia 4 ticket per un posto in finale. Il vincitore accede al Mondiale.'},
 mondiale:{t:'Torneo mondiale',art:'campione',fee:0,size:8,ko:true,desc:'Ti serve un ticket mondiale. Quarti al meglio di 5, semifinali di 7 e finale di 10.'},
 liride:{t:'Coppa delle Liridi',art:'torneo_argento',fee:0,size:8,desc:'Cinque enigmi. Più punti accumuli, più in alto salirai.'},
 eclissi:{t:'Coppa Eclissi',art:'torneo_bronzo',fee:25,size:8,ko:true,desc:'Eliminazione diretta. Supera il tuo avversario per avanzare.'},
 amici:{t:'Party di Luna',art:'party_oro',fee:0,size:4,code:'58219',party:true,desc:'Torneo privato senza quota né montepremi.'}
};
const getTour=id=>{
 const tours=state().tours;
 if(!Object.hasOwn(tours,id)&&!Object.hasOwn(categories,id))id='liride';
 return tours[id]??={...categories[id],id,key:uid(),rounds:[],entered:false,stage:'open',paid:0,tab:0,slot:0,series:[],matches:[]}
};
const states={open:'Iscrizioni aperte',live:'In corso',done:'Concluso',closed:'Annullato',left:'Ritirato'};
const tourFormat=t=>t.ko?'Eliminazione':'Punteggio';
const tourEntry=t=>t.id==='finale'?'4 ticket':t.id==='mondiale'?'1 ticket mondiale':t.fee?t.fee+' monete':'Ingresso libero';
const pot=t=>Math.floor(t.fee*t.size*0.9);
function splitPot(t){
 if(!pot(t))return [];
 const arr=t.ko?[50,30,10,10]:t.size===64?[30,20,14,10,8,7,6,5]:t.size===32?[35,25,18,12,10]:[50,30,20];
 const portions=arr.map(p=>Math.floor(p*pot(t)/100));
 portions[0]+=pot(t)-portions.reduce((a,b)=>a+b,0);return portions
}
const openTour=id=>go('torneo',{id});
function tourLink(t){
 const sub=states[t.stage]+' · '+tourFormat(t)+(t.entered?' · Iscritto':' · '+tourEntry(t));
 return row(t.t,sub,()=>openTour(t.id),cup(t.art))
}
function newQual(){
 const d=state(),t=getTour('qualifica');
 if(['open','live'].includes(t.stage))return openTour(t.id);
 d.recordsWeeks=(d.recordsWeeks||0)+1;
 const free=t.rank===1;
 delete d.tours.qualifica;
 const next=getTour('qualifica');next.fee=free?0:20;save();openTour(next.id)
}
R('tornei','Arena dei tornei',p=>{
 const d=state(),q=getTour('qualifica'),tab=p.tab||0;
 const schedule=['qualifica','finale','mondiale'].map(getTour);
 const publicT=['liride','eclissi'].map(getTour),local=Object.values(d.tours).filter(t=>t.owned&&!t.hidden);
 const live=Object.values(d.tours).filter(t=>t.entered&&['open','live'].includes(t.stage)&&!t.hidden);
 const sections=[
  card('Circuito annuale','Verso il Mondiale',d.tickets+' ticket settimanali · '+d.world+' mondiali',bg('anfiteatro'),ticket,
  meter(Math.min(d.tickets,4),4)+(q.stage==='done'||q.stage==='left'?aux('Prova la settimana successiva',newQual,'refresh'):ok(d.tickets>=4?'Apri la finale':'Cerca una fascia',()=>openTour(d.tickets>=4?'finale':'qualifica'))))+
  schedule.map(tourLink).join('')+band('Altre sfide')+row('Torneo serale','Dalle 21 alle 21.30','torneo-serale','moon')+
  row('Coppa del weekend','Cinque enigmi, un’unica classifica','torneo-weekend','trophy'),
  head('Arene aperte','Trova il tuo torneo','Scegli una sfida o crea il tuo tabellone.',bg('arena'))+ok('Crea torneo','crea-torneo','plus')+
  aux('Entra in un Party','invito-torneo','users')+row('Guarda in diretta','Rivivi un duello simulato','spettatore','eye')+publicT.map(tourLink).join('')+local.map(tourLink).join(''),
  band('Tornei attivi')+(live.map(tourLink).join('')||panel(small('Non sei iscritto a nessun torneo. Una volta confermato il posto potrai rientrare da qui.')))+
  band('Creati da te')+(local.map(tourLink).join('')||small('Nessun torneo creato.'))+
  ok('Crea un torneo','crea-torneo','plus')+aux('Entra in un Party','invito-torneo','users')+
  band('Archivio')+(Object.values(d.tours).filter(t=>['done','left','closed'].includes(t.stage)&&!t.hidden).map(tourLink).join('')||small('I tuoi risultati appariranno qui.'))
 ];
 show('Arena dei tornei',tabs('tourtype',['Circuito','Esplora','I miei'],tab)+sections[tab]+(tab===0?aux('Esplora i tornei',()=>go('tornei',{tab:1},true),'search'):''));
 tabBind('tourtype',tab=>go('tornei',{tab},true))
},'Tornei');
R('invito-torneo','Invito al torneo',()=>{
 show('Entra in un Party',head('Fra amici','Hai un codice?','Apri il torneo di un amico. I codici funzionano solo nella prova locale.',bg('lanterne'))+
 panel(field('tourcode','Codice di cinque cifre','','maxlength="5" autocomplete="off" inputmode="numeric" placeholder="58219"')+hint('errcode','Puoi provare 58219, il Party di Luna.')+ok('Entra',()=>{
  const val=get('tourcode').value.trim(),d=state();getTour('amici');
  const match=Object.values(d.tours).find(t=>t.code===val&&t.stage!=='closed'&&!t.hidden);
  if(!match){get('errcode').textContent='Invito non trovato. Controlla le cinque cifre.';fx('error');return}
  openTour(match.id)
 }))+aux('Crea un Party',to('crea-torneo',{party:true}),'plus'),bg('lanterne'))
},'Tornei');
function draftQuote(p){
 const ko=!!p.ko,party=!!p.party,free=party||!!p.free;
 const caps=party?(ko?[4,8]:[4,6,8]):(ko?[8,16,32]:[8,16,32,64]);
 const size=caps.includes(p.size)?p.size:8,cost=party?0:({8:200,16:250,32:350,64:500})[size],fee=free?0:ko?(size===8?25:30):(size===8?20:25);
 return {caps,ko,party,free,size,cost,fee}
}
const tourCost=t=>stack(lead('Creazione',chip(t.cost+' monete'))+lead('Ingresso',chip(tourEntry(t)))+
 (pot(t)?lead('Montepremi',chip(pot(t)+' monete'))+small('A posti esauriti, '+(t.size*t.fee-pot(t))+' monete di trattenuta. Premi in ordine di piazzamento · '+splitPot(t).join(' / ')+'.'):small('Nessun montepremi. Tutti i partecipanti entrano gratis.')));
R('crea-torneo','Crea torneo',p=>{
 const draft=draftQuote(p),{caps,ko,party,free,size,cost}=draft;
 const create=()=>{
  if(S.coins<cost){toast('Monete insufficienti. Cambia il formato o scegli Party.');return}
  const id='prova-'+uid();
  let code=null;
  if(party)do{code=String(Math.floor(10000+Math.random()*90000))}while(code==='58219'||Object.values(state().tours).some(t=>t.code===code));
  const t={...draft,key:uid(),id,code,t:(party?'Party':'Torneo')+' di '+S.name,art:party?'party_oro':'torneo',desc:'Sfida creata localmente per '+size+' giocatori.',owned:true,stage:'open',entered:false,rounds:[],series:[],matches:[],slot:0,tab:0,paid:0};
  state().tours[id]=t;S.coins-=cost;save();fx('star');go('torneo',{id},true)
 };
 show('Crea torneo',head('La tua arena','Definisci le regole','Scegli il formato e controlla i costi in monete dimostrative.',bg('anfiteatro'))+
 panel(small('Formato','gold')+tabs('f',['A punteggio','Eliminazione'],+ko)+
 small('Accesso','gold')+tabs('p',['Pubblico','Party amici'],+party)+
 small('Posti','gold')+tabs('capacity',caps.map(String),caps.indexOf(size))+
 (party?small('Riceverai il codice della partita demo.'):tabs('fee',['Ingresso libero','Con quota'],free?0:1)))+
 panel(tourCost(draft))+ok('Crea torneo',()=>ask('Conferma la creazione',tourCost(draft)+small('Per partecipare dovrai anche iscriverti. Finché il torneo non parte puoi annullarlo e recuperare le monete.'),'Conferma',create),'plus'));
 function set(ch){Object.assign(p,ch);refresh()}
 tabBind('f',i=>set({ko:!!i}));tabBind('p',i=>set({party:!!i}));tabBind('capacity',i=>set({size:caps[i]}));tabBind('fee',i=>set({free:!i}))
},'Tornei');
const slots=['Martedì · 19.00','Giovedì · 20.30','Sabato · 18.00','Domenica · 21.00'];
function joinTour(t){
 const d=state();
 if(t.entered||t.stage!=='open')return;
 if(t.id==='finale'&&d.tickets<4||t.id==='mondiale'&&d.world<1){
  const final=t.id==='finale';
  pop('Ticket insufficienti',stack(quote(final?'Conquista un ticket per ogni qualificazione vinta. Te ne mancano '+(4-d.tickets)+'.':'Vinci la finale del circuito per ottenere un ticket mondiale.')+ok(final?'Prossima qualificazione':'Vai alla finale',final?newQual:()=>openTour('finale'))));return
 }
 const info=small('Il posto viene riservato per questa prova. Se esci prima dell’inizio ti sarà restituito l’ingresso.')+chip(tourEntry(t));
 ask('Conferma l’iscrizione',info,'Iscriviti',()=>{
  if(t.entered)return;
  if(S.coins<t.fee){toast('Non hai abbastanza monete.');return}
  if(t.id==='finale')d.tickets-=4;
  if(t.id==='mondiale')d.world--;
  S.coins-=t.fee;t.paid=t.fee;t.entered=true;save();refresh();fx('star');toast('Posto confermato.')
 })
}
function leaveTour(t,abort=false){
 const d=state(),open=t.stage==='open';
 ask(abort?'Annullare il torneo?':'Uscire dal torneo?',quote(abort?'Tutte le quote e il costo di creazione saranno restituiti.':open?'Recupererai la quota o i ticket spesi per entrare.':'La quota resta nel montepremi. Non potrai rientrare.'),abort?'Annulla torneo':'Esci',()=>{
  if(open){
   if(t.entered){
    if(t.id==='finale')d.tickets+=4;
    if(t.id==='mondiale')d.world+=1;
    S.coins+=t.paid;t.paid=0
   }
   if(abort){S.coins+=t.cost;t.stage='closed'}
  }else t.stage='left';
  t.entered=false;t.current=null;save();refresh()
 },'close')
}
function createBracket(t){
 t.ids=[-1,...Array.from({length:t.size-1},(_,i)=>i)];
 t.stage='live';t.tab=0;t.active=t.ids.slice();t.setWins=[0,0];t.matches=[t.active.slice()];save();refresh()
}
const roundName=n=>n===2?'Finale':n===4?'Semifinale':n===8?'Quarti di finale':'Turno di '+n;
const bestOf=t=>t.id==='mondiale'?(t.active.length===2?10:t.active.length===4?7:5):t.active.length<=4?5:3;
const sumStats=rounds=>rounds.reduce((x,r)=>({pts:x.pts+r.pts,solved:x.solved+Number(r.won),seconds:x.seconds+r.seconds}),{pts:0,solved:0,seconds:0});
function tourTable(t){
 const n=t.rounds.length,me=sumStats(t.rounds);
 if(t.ko){
  const all=[...new Set((t.winners||t.active).concat(...t.matches.slice().reverse()))];
  return all.map((id,i)=>({id,rank:i+1,pts:id===-1?me.pts:Math.max(0,125-i*5),info:'Posto '+(i+1)}))
 }
 const guest=t.ids.slice(1).map((id,i)=>({id,pts:(56+(i*7)%41)*n+(n?(i%3)*12:0),solved:i%5===3?Math.max(0,n-1):n,seconds:(22+(i*7)%87)*n}));
 return [ {id:-1,...me}, ...guest ].sort((a,b)=>b.pts-a.pts||b.solved-a.solved||a.seconds-b.seconds).map((r,i)=>({...r,rank:i+1,info:r.solved+'/'+n+' risolti'}))
}
function tournamentEnd(t){
 const d=state(),list=tourTable(t),pos=list.find(x=>x.id===-1).rank;
 t.stage='done';t.rank=pos;t.entered=false;t.prize=0;
 if(t.rounds.some(r=>r.won)){
  if(pos===1&&t.id==='qualifica'){d.tickets++;t.label='Un ticket e il prossimo ingresso gratuito'}
  if(pos===1&&t.id==='finale'){d.world++;t.label='Un ticket mondiale'}
  if(pos===1&&t.id==='mondiale')t.label='Campione mondiale';
  t.prize=splitPot(t)[pos-1]||0;
  if(t.prize)award('tournament-'+t.key,t.prize,0)
 }
}
function tourDone(t,r){
 t.current=null;t.rounds.push(r);t.tab=0;
 if(!t.ko){if(t.rounds.length>=5)tournamentEnd(t);return}
 const a=t.active,best=bestOf(t),game=t.rounds.length;
 r.opponent=a[1];r.turn=roundName(a.length);r.opHint=2+game%3;r.opTry=2+(game+1)%4;r.opTime=45+game%34;
 r.victory=r.won&&(r.hints<r.opHint||r.hints===r.opHint&&(r.tries<r.opTry||r.tries===r.opTry&&r.seconds<=r.opTime));
 t.setWins[r.victory?0:1]++;
 const [x,y]=t.setWins;
 if(Math.max(x,y)<=Math.floor(best/2)&&x+y<best)return;
 let won=x>y;
 const series=t.rounds.slice(-(x+y));
 if(x===y){
  const compare=(mine,theirs)=>series.reduce((score,j)=>score+j[mine]-j[theirs],0);
  won=(compare('hints','opHint')||compare('tries','opTry')||compare('seconds','opTime'))<=0
 }
 const next=[won?-1:a[1],...a.slice(2).filter((_,j)=>j%2===0)];
 t.matches.push(next);t.setWins=[0,0];t.active=next;
 if(!won||next.length===1){
  while(t.active.length>1){t.active=t.active.filter((_,j)=>j%2===0);t.matches.push(t.active)}
  t.winners=t.active;
  tournamentEnd(t)
 }
}
function playTour(t){
 if(t.stage!=='live'||!t.entered)return;
 t.current=t.current||uid();save();
 const offset=({liride:5,qualifica:12+(state().recordsWeeks||0)*5,finale:19,mondiale:2,eclissi:6})[t.id]??10;
 go('partita',{mode:'torneo',sfId:t.current,word:words[(offset+t.rounds.length)%words.length].parola,returnTo:'torneo',returnParams:{id:t.id},round:t.rounds.length+1,total:t.ko?undefined:5,rival:nOf(t.active[1]),rivalAvatar:player(t.active[1]).img},true)
}
function bracket(t){
 return t.matches.slice().reverse().map((ids,index)=>panel(band(ids.length===1?'Campione':roundName(ids.length))+ids.map((n,j)=>{
 if(ids.length===1)return '<div class="sf-profile">'+av(n,'60px','corona')+'<b>'+esc(nOf(n))+'</b></div>';
 if(j%2)return '';
 const adv=t.matches[t.matches.length-index];
 const playerName=id=>'<span class="'+(adv?.includes(id)?'gold':'')+'">'+esc(nOf(id))+'</span>';
 return '<div class="sf-bracket">'+playerName(n)+'<em>vs</em>'+playerName(ids[j+1])+'</div>'
 }).join(''))).join('')
}
function tourChart(t){
 if(t.stage==='open'||t.stage==='closed')return panel(quote('Il tabellone sarà visibile all’inizio della sfida.'));
 if(t.ko)return bracket(t);
 const list=tourTable(t);
 return podium(list,' pt')+stackList(list.slice(3),' pt')
}
function tourHistory(t){
 if(!t.rounds.length)return small('Le tue manche compariranno dopo il primo enigma.');
 return band('Le tue manche')+t.rounds.map((r,j)=>detail((j+1)+' · '+r.word+' · '+r.pts+' pt',small(r.hints+' indizi · '+r.tries+' tentativi · '+r.seconds+' s')+(t.ko?small(r.turn+' · '+(r.victory?'Hai superato ':'Ti ha superato ')+nOf(r.opponent),'gold'):''))).join('')
}
function tourRules(t){
 return panel(band('Regole')+quote(t.desc)+small('Due minuti per enigma. La simulazione locale completa i posti liberi al via.')+
 (t.ko?quote(t.id==='mondiale'?'Quarti, semifinali e finale si giocano al meglio di 5, 7 e 10 enigmi.':'Serie al meglio di 3 enigmi. Semifinale e finale al meglio di 5.')+small('Vince chi risolve con meno indizi. A parità contano tentativi e tempo.'):quote('Cinque enigmi a punteggio. A parità contano prima le soluzioni e poi il tempo totale. Per il podio serve almeno una soluzione.'))+
 detail('Ingresso e rimborsi',quote('Puoi uscire e riavere quanto speso per entrare prima dell’inizio. Se il creatore annulla il torneo, riceve il costo di creazione.'))+
 (pot(t)?small('Premi in monete · '+splitPot(t).join(' / '),'gold'):''))
}
function tourPanel(t){
 const n=t.rounds.length;
 if(t.stage==='open')return panel(lead('Iscrizione',chip(t.entered?'Confermata':tourEntry(t)))+small(t.desc)+
 (t.id==='qualifica'?row(slots[t.slot],'Cambia fascia',()=>pop('Scegli una fascia',slots.map((s,i)=>row(s,i===t.slot?'Selezionata':'Disponibile',()=>{t.slot=i;save();closePop();refresh()},i===t.slot?'check':'clock')).join('')),'clock'):'')+
 (t.code?codeChip(t.code):'')+
 (t.entered?small('Gli altri posti saranno assegnati a rivali virtuali.')+ok('Avvia la prova',()=>createBracket(t))+link('Ritira iscrizione',()=>leaveTour(t)):ok('Iscriviti',()=>joinTour(t),'check')))+
 (t.owned?link('Annulla torneo',()=>leaveTour(t,true)):'');
 if(t.stage==='closed'||t.stage==='left')return panel(quote(t.stage==='closed'?'Torneo annullato. Tutte le monete sono state restituite.':'Hai lasciato la sfida dopo '+n+' enigmi.')+aux('Torna ai tornei','tornei','back'));
 if(t.stage==='live')return panel(band(t.ko?roundName(t.active.length):'Enigma '+(n+1)+' di 5')+
 (t.ko?lead('Tu · '+nOf(t.active[1]),chip(t.setWins.join(' – ')))+small('Serie al meglio di '+bestOf(t)+'.'):lead('I tuoi punti',chip(sumStats(t.rounds).pts+' pt'))+meter(n,5))+
 ok(t.current?'Riprendi la manche':n?'Apri il prossimo enigma':'Apri il primo enigma',()=>playTour(t))+
 link('Esci dal torneo',()=>leaveTour(t)))+tourHistory(t);
 return panel(title(t.rank===1?'Hai vinto!':t.rank+'° posto','Classifica finale',t.label||'Hai completato il torneo.')+
 (t.prize?small('Premio accreditato · '+t.prize+' monete','gold'):'')+aux(t.ko?'Apri il tabellone':'Classifica completa',()=>{t.tab=1;refresh()},'trophy')+aux('Torna ai tornei','tornei','back'))+tourHistory(t)
}
R('torneo','Torneo online',p=>{
 const t=getTour(p.id||state().lastTour||'liride'),archived=['closed','left','done'].includes(t.stage);state().lastTour=t.id;
 show(t.party?'Party':'Torneo',card(states[t.stage],t.t,tourFormat(t)+' · '+t.size+' posti'+(pot(t)?' · '+pot(t)+' monete in palio':''),bg('anfiteatro'),cup(t.art))+
 tabs('tourpanel',['Gioca',t.ko?'Tabellone':'Classifica','Regole'],t.tab)+
 (t.tab===0?tourPanel(t):t.tab===1?tourChart(t):tourRules(t))+
 (archived&&!t.owned?aux('Riprova il torneo',()=>ask('Nuova simulazione?',small('Le manche precedenti resteranno nella cronologia del profilo. La nuova prova ripartirà dalle iscrizioni.'),'Ricomincia',()=>{delete state().tours[t.id];getTour(t.id);save();refresh()}),'refresh'):'')+
 (archived&&t.owned?link('Togli dall’elenco',()=>ask('Nascondere il torneo?',small('Le ricompense ottenute restano nel profilo.'),'Togli dall’elenco',()=>{t.hidden=true;state().lastTour='';save();go('tornei',{tab:2},true)})):'')+
 row('Segui una partita','Esempio di duello simulato','spettatore','eye'),sky('torneo'));
 tabBind('tourpanel',i=>{t.tab=i;save();refresh()});codeBind();rankBind()
},'Tornei');


function timedCup(id,label,index){
 const d=state(),t=d.records[id]??={rounds:[],current:null,notice:false};
 const n=t.rounds.length,end=n===5,evening=id==='torneo-serale',pts=sumStats(t.rounds).pts;
 const rankings=ranking([{id:-1,pts,info:n+'/5 enigmi'},...[0,4,8,7,2,16].map((id,j)=>({id,pts:410-j*53,info:(5-Math.floor(j/2))+'/5 enigmi'}))]);
 const pos=rankings.find(x=>x.id===-1).rank;
 const clue=i=>words[(index+i+(t.cycle||0)*5)%words.length];
 function play(){
  t.current=t.current||uid();save();
  go('partita',{mode:'torneo',label:label+' · '+(n+1)+'/5',word:clue(n).parola,returnTo:id,sfId:t.current,round:n+1,total:5},true)
 }
 show(label,card(evening?'Ogni sera · 21.00 – 21.30':'Sabato e domenica',end?'Sei '+pos+'° in classifica':'Cinque parole, una coppa',fmt(pts)+' punti · '+n+'/5 enigmi',bg(evening?'lanterne':'castello'),cup(evening?'torneo_bronzo':'torneo'))+
 panel(lead('Il tuo percorso',chip('Simulazione'))+meter(n,5)+small('Le parole sono uguali per tutti. Usa meno indizi per guadagnare più punti. La simulazione è aperta a ogni ora.')+
 (end?ok('Riprova il torneo',()=>{t.rounds=[];t.cycle=(t.cycle||0)+1;save();refresh()},'refresh'):ok(t.current?'Riprendi l’enigma':'Gioca l’enigma '+(n+1),play)))+
 (evening?row('Avvisami alle 20.50',t.notice?'Promemoria locale attivo':'Solo preferenza di prova',()=>{t.notice=!t.notice;save();refresh();toast(t.notice?'Preferenza salvata. Nessuna notifica reale.':'Promemoria disattivato.')},t.notice?'check':'clock'):'')+
 Array.from({length:5},(_,i)=>{const a=t.rounds[i];return a?row(a.word,a.pts+' punti · '+(a.won?'Risolto':'Non risolto'),()=>pop(a.word,stack(quote(clue(i).indizi[0])+small(a.tries+' tentativi · '+a.hints+' indizi · '+a.seconds+' s'))),'check'):row('Enigma '+(i+1),i===n?'Tocca per giocare':'Completa il precedente',i===n?play:null,i===n?'play':'lock')}).join('')+
 band(end?'Classifica finale':'Posizioni')+stackList(rankings,' pt'),sky('torneo'));
 rankBind()
}
R('torneo-serale','Torneo serale',()=>timedCup('torneo-serale','Torneo serale',21),'Tornei');
R('torneo-weekend','Torneo del weekend',()=>timedCup('torneo-weekend','Coppa del weekend',27),'Tornei');
R('spettatore','Spettatore',()=>{
 const frames=[[0,0],[12,0],[12,24],[41,24],[41,63],[76,63],[76,85],[100,85]];
 let f=0,stopped=!!S.reduce||matchMedia('(prefers-reduced-motion: reduce)').matches;
 const cast=[0,2];
 const pod=(id,i)=>'<div>'+av(id,'clamp(78px,21vw,104px)',i?'brace':'celeste')+'<b>'+esc(nOf(id))+'</b><strong class="'+(i?'gold':'aqua')+'" id="sf-val'+i+'">0%</strong></div>';
 show('Spettatore','<div class="sf-fill">'+title('Coppa delle Perseidi','Duello simulato')+'<div class="sf-match">'+pod(cast[0],0)+'<em>vs</em>'+pod(cast[1],1)+'</div>'+
 panel('<h2 id="sf-leader" class="center" aria-live="polite"></h2><div class="sf-race"><i></i><i></i></div>'+hint('change','Le parole si riveleranno alla fine.'))+
 '<div class="stack" id="sf-recap" hidden>'+detail('Parole del duello',small('Astra · vetro, faro, luce, candela')+small('Orfeo · fiamma, stoppino, cera'))+'</div>'+
 split(aux('Pausa',()=>{if(f===frames.length-1)f=0;stopped=!stopped;draw()}),aux('Avanti',()=>{stopped=true;if(f<frames.length-1)f++;draw()},'next'))+
 link('Torna ai tornei','tornei')+'</div>',bg('arena'));
 const [pause,next]=document.querySelectorAll('.sf-fill .grid button');
 function draw(){
  const [a,b]=frames[f],end=f===frames.length-1;
  if(end)stopped=true;
  const name=nOf(a>b?0:2);
  get('leader').textContent=end?'Vince Astra!':f?name+' in testa':'Pronti al duello';
  [a,b].forEach((value,i)=>{get('val'+i).textContent=value+'%';document.querySelectorAll('.sf-race i')[i].style.width=value+'%'});
  get('change').textContent=end?'La parola era «candela».':f?'Ultimo sorpasso · '+name:'Le parole si riveleranno alla fine.';
  get('recap').hidden=!end;pause.textContent=end?'Rivedi':stopped?'Riprendi':'Pausa';next.disabled=end
 }
 draw();const timer=setInterval(()=>{if(!stopped&&!document.hidden) {f++;draw()}},1650);onExit(()=>clearInterval(timer))
},'Tornei');
const knobs=[['Tempo medio tra le mosse',4,30,' s'],['Tentativi prima del prossimo indizio',1,5,''],['Precisione delle ipotesi',0,100,'%'],['Curiosità per altre piste',0,100,'%']];
function rivalEditor(bot,admin=true){
 let data=bot?JSON.parse(JSON.stringify(bot)):createBot(Math.floor(Math.random()*roster.length));
 const fresh=!bot,d=state();
 if(fresh)data.nick+=String(d.bots.length+1);
 function redraw(){
  pop(fresh?'Nuovo rivale':'@'+bot.nick,stack('<div class="sf-profile">'+av(data.av,'68px','corona')+'</div>'+
   (admin?tabs('strength',levels,data.lv)+hint('estimate')+
    field('botname','Nome',data.n,'maxlength="24" autocomplete="off"')+field('botnick','Nickname',data.nick,'maxlength="24" autocomplete="off"')+
    field('bio','Biografia',data.bio,'maxlength="140" autocomplete="off"')+
    (fresh?link('Altro nome',()=>{const ix=(data.av+1)%roster.length;data.av=ix;data.n=nOf(ix);data.nick=nOf(ix).toLowerCase()+(d.bots.length+1);data.bio=get('bio').value;redraw()},'refresh'):'')+
    detail('Avanzate',knobs.map(([label,min,max,unit],i)=>'<label class="sf-field"><span id="sf-kl'+i+'">'+esc(label)+'</span><input id="sf-k'+i+'" type="range" min="'+min+'" max="'+max+'" value="'+data.vals[i]+'"></label>').join(''))+
    hint('editerror')+ok(fresh?'Crea rivale':'Salva',commit,'check')+
    (fresh?'':link(bot.active?'Archivia':'Riattiva',()=>ask(bot.active?'Archiviare il rivale?':'Riattivare il rivale?',small('Il risultato delle sfide precedenti resterà disponibile.'),'Conferma',()=>{bot.active=!bot.active;save();refresh()}))):
    quote(bot.bio)+small(bot.won+' vittorie · '+bot.loss+' sconfitte')+ok('Sfidalo',to('online',{rival:bot.n,img:player(bot.av).img,bot:bot.id})))));
  if(!admin)return;
  tabBind('strength',i=>{data.lv=i;data.vals=[...presets[i]];preview()});
  knobs.forEach((_,i)=>bind('#sf-k'+i,'input',e=>{data.lv=-1;data.vals[i]=+e.target.value;preview()}));preview()
 }
 function preview(){
  const [pace,patience,precision,curiosity]=data.vals;
  const pct=Math.min(10,Math.round((precision+100-curiosity)/20)),steps=Math.max(1,Math.round(5-pct/3));
  get('estimate').textContent='Stima locale · '+pct+' enigmi su 10, circa '+botTime(data.vals)+' secondi, al '+steps+'° indizio.';
  [...get('strength').children].forEach((el,i)=>el.setAttribute('aria-pressed',i===data.lv));
  knobs.forEach(([label,,,suffix],i)=>{get('kl'+i).textContent=label+' · '+data.vals[i]+suffix;get('k'+i).value=data.vals[i]})
 }
 function commit(){
  const n=get('botname').value.trim(),nick=get('botnick').value.trim().replace(/^@/,'').toLowerCase(),bio=get('bio').value.trim();
  if(!n||!(/^[a-z0-9_-]{3,24}$/i.test(nick))){get('editerror').textContent='Scrivi un nome e un nickname di almeno 3 caratteri fra lettere, numeri, trattini e trattini bassi.';return}
  if(d.bots.some(x=>x.nick===nick&&x.id!==data.id)){get('editerror').textContent='Nickname già in uso.';return}
  Object.assign(data,{n,nick,bio});
  if(fresh)d.bots.push(data);else Object.assign(bot,data);
  save();refresh();toast('Rivale salvato per questa prova.')
 }
 redraw()
}
R('rivali','Circuito dei rivali',p=>{
 const d=state(),bots=d.bots,act=bots.filter(x=>x.active),off=!!p.archived;
 const visible=bots.filter(b=>b.active!==off);
 show('Rivali',head('Laboratorio locale','Circuito dei rivali',act.length+' profili attivi. Una vittoria vale tre punti.',bg('arena'))+
 panel(lead('Livelli',mini('Aggiungi',()=>rivalEditor(),'plus'))+
 '<div class="sf-chips">'+levels.map((l,i)=>chip(l+' '+act.filter(x=>x.lv===i).length)).join('')+'</div>')+
 tabs('bots',['Attivi · '+act.length,'Archiviati · '+(bots.length-act.length)],+off)+field('search','Cerca un rivale','','type="search" placeholder="Nome o nickname"')+
 visible.map(b=>'<div class="sf-person" data-name="'+esc(norm(b.n+' '+b.nick))+'">'+row('@'+b.nick,(levels[b.lv]||'Su misura')+' · '+3*b.won+' pt',()=>rivalEditor(b),player(b.av).img)+(b.active?btn('Prova '+b.n,()=>rivalEditor(b,false),'round','play'):'')+'</div>').join('')+
 hint('noresults',visible.length?'':'Nessun rivale in questo elenco.')+
 band('Ultime sfide')+(d.duels.length?d.duels.slice(0,8).map(x=>detail(x.name+' · '+(x.won?'Vittoria':'Sconfitta'),small(x.word+' · '+x.pts+' punti · '+x.tries+' tentativi'))).join(''):small('Qui apparirà la cronologia dei duelli.')),sky('lega'));
 tabBind('bots',i=>{p.archived=!!i;refresh()});
 bind('#sf-search','input',e=>{let count=0;document.querySelectorAll('.sf-person').forEach(el=>{el.hidden=!el.dataset.name.includes(norm(e.target.value));if(!el.hidden)count++});get('noresults').textContent=count?'':'Nessun rivale trovato.'})
},'Amministrazione');

})();
