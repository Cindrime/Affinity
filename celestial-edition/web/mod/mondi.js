(() => {
'use strict'
const {S,save,go,back,refresh,route,view,btn,row,tile,head,art,ico,esc,pop,closePop,toast,fx,award,bind,onExit}=CE;
// Catalogo italiano, ordinato per difficoltà e poi per id come il percorso originale.
const catalogue={"candela":["Cielo, luce e orientamento","Casa e oggetti","Oggetti di tutti i giorni"],"bicchiere":["Colazione e cose dolci","Cibo e cucina","In cucina"],"forchetta":["Verdure e cucina","Cibo e cucina","In cucina"],"quercia":["Savana e foreste","Natura","Piante e fiori"],"sedia":["Mobili e stanze","Casa e oggetti","Mobili e stanze"],"imbuto":["Oggetti di tutti i giorni","Cibo e cucina","In cucina"],"orologio":["Oggetti di tutti i giorni","Casa e oggetti","Oggetti di tutti i giorni"],"lucchetto":["Oggetti di tutti i giorni","Casa e oggetti","Oggetti di tutti i giorni"],"ombrello":["Oggetti di tutti i giorni","Casa e oggetti","Oggetti di tutti i giorni"],"chiave":["Oggetti di tutti i giorni","Casa e oggetti","Oggetti di tutti i giorni"],"specchio":["Mobili e stanze","Casa e oggetti","Mobili e stanze"],"pane":["Colazione e cose dolci","Cibo e cucina","Ingredienti"],"gatto":["Animali di casa e del bosco","Natura","Animali di casa e della fattoria"],"calzolaio":["Mestieri","Persone e mestieri","Mestieri"],"cane":["Animali di casa e del bosco","Natura","Animali di casa e della fattoria"],"mouse":["Tecnologia di casa","Tecnologia","Computer e internet"],"equilibrio":["Idee della scienza e del pensiero","Scienza","Fisica"],"memoria":["Emozioni e sentimenti","Mente ed emozioni","Idee e pensiero"],"invidia":["Emozioni e sentimenti","Mente ed emozioni","Emozioni"],"solitudine":["Emozioni e sentimenti","Mente ed emozioni","Emozioni"],"libertà":["Emozioni e sentimenti","Mente ed emozioni","Qualità e valori"],"empatia":["Emozioni e sentimenti","Mente ed emozioni","Emozioni"],"bussola":["Cielo, luce e orientamento","Geografia","Carte e orientamento"],"marea":["Cielo, luce e orientamento","Geografia","Mari, laghi e oceani"],"pinguino":["Animali di casa e del bosco","Natura","Uccelli"],"giraffa":["Savana e foreste","Natura","Animali selvatici"],"pipistrello":["Animali di casa e del bosco","Natura","Animali selvatici"],"camaleonte":["Animali di casa e del bosco","Natura","Animali selvatici"],"castoro":["Savana e foreste","Natura","Animali selvatici"],"riccio":["Animali di casa e del bosco","Natura","Animali selvatici"],"ape":["Piccole creature","Natura","Insetti e piccoli animali"],"canguro":["Animali di casa e del bosco","Natura","Animali selvatici"],"tastiera":["Mobili e stanze","Tecnologia","Computer e internet"],"satellite":["Volare in alto","Scienza","Spazio e astronomia"],"password":["Tecnologia di casa","Tecnologia","Computer e internet"],"drone":["Volare in alto","Tecnologia","Telefoni, audio e video"],"algoritmo":["Idee della scienza e del pensiero","Tecnologia","Computer e internet"],"atomo":["Idee della scienza e del pensiero","Scienza","Chimica ed elementi"],"eclissi":["Cielo, luce e orientamento","Scienza","Spazio e astronomia"],"fotosintesi":["Idee della scienza e del pensiero","Scienza","Biologia"],"venezia":["Grandi città","Geografia","Città italiane"],"giappone":["Paesi e terre del mondo","Geografia","Paesi del mondo"],"egitto":["Paesi e terre del mondo","Geografia","Paesi del mondo"],"everest":["Vulcani, vette e pianeti","Geografia","Montagne e vulcani"],"sicilia":["Paesi e terre del mondo","Geografia","Isole e penisole"],"bibliotecario":["Mestieri","Persone e mestieri","Mestieri"],"architetto":["Mestieri","Persone e mestieri","Mestieri"],"arbitro":["Mestieri","Sport e giochi","Sport di squadra"],"pompiere":["Mestieri","Persone e mestieri","Mestieri"],"romanzo":["Libri e cultura","Arte e cultura","Libri e scrittura"],"orchestra":["Musica e strumenti","Arte e cultura","Musica e strumenti"],"fotografia":["Libri e cultura","Arte e cultura","Arte e spettacolo"],"frigorifero":["Tecnologia di casa","Casa e oggetti","Elettrodomestici"],"lavatrice":["Bagno e pulizia","Casa e oggetti","Elettrodomestici"],"scala":["Mobili e stanze","Casa e oggetti","Mobili e stanze"],"tenda":["Mobili e stanze","Casa e oggetti","Mobili e stanze"],"rubinetto":["Bagno e pulizia","Casa e oggetti","Bagno e pulizia"],"spugna":["Bagno e pulizia","Casa e oggetti","Bagno e pulizia"],"bambù":["Savana e foreste","Natura","Piante e fiori"],"cactus":["Savana e foreste","Natura","Piante e fiori"],"girasole":["Piccole creature","Natura","Piante e fiori"],"oliva":["Colazione e cose dolci","Cibo e cucina","Frutta"],"castagna":["Savana e foreste","Cibo e cucina","Frutta"],"ponte":["Viaggi e grandi distanze","Trasporti e viaggi","Su strada"],"treno":["Mezzi di trasporto","Trasporti e viaggi","Treni e funivie"],"semaforo":["Mezzi di trasporto","Trasporti e viaggi","Su strada"],"ascensore":["Mezzi di trasporto","Casa e oggetti","Mobili e stanze"],"bicicletta":["Mezzi di trasporto","Trasporti e viaggi","Su strada"],"faro":["Cielo, luce e orientamento","Trasporti e viaggi","In acqua"],"cuore":["Emozioni e sentimenti","Scienza","Corpo umano"],"polmone":["Idee della scienza e del pensiero","Scienza","Corpo umano"],"pelle":["Bagno e pulizia","Scienza","Corpo umano"],"sonno":["Animali di casa e del bosco","Scienza","Corpo umano"],"scheletro":["Idee della scienza e del pensiero","Scienza","Corpo umano"],"eco":["Montagna e neve","Scienza","Fisica"],"ombra":["Cielo, luce e orientamento","Scienza","Fisica"],"evaporazione":["Idee della scienza e del pensiero","Scienza","Chimica ed elementi"],"alba":["Cielo, luce e orientamento","Natura","Cielo e meteo"],"scacchi":["Sport","Sport e giochi","Giochi"],"puzzle":["Oggetti di tutti i giorni","Sport e giochi","Giochi"],"dizionario":["Libri e cultura","Arte e cultura","Libri e scrittura"],"lettera":["Oggetti di tutti i giorni","Arte e cultura","Libri e scrittura"],"mappa":["Cielo, luce e orientamento","Geografia","Carte e orientamento"],"traduzione":["Libri e cultura","Arte e cultura","Libri e scrittura"],"roma":["Grandi città","Geografia","Città italiane"],"milano":["Grandi città","Geografia","Città italiane"],"napoli":["Grandi città","Geografia","Città italiane"],"firenze":["Grandi città","Geografia","Città italiane"],"torino":["Grandi città","Geografia","Città italiane"],"parigi":["Grandi città","Geografia","Città del mondo"],"londra":["Grandi città","Geografia","Città del mondo"],"berlino":["Grandi città","Geografia","Città del mondo"],"madrid":["Grandi città","Geografia","Città del mondo"],"lisbona":["Grandi città","Geografia","Città del mondo"],"atene":["Grandi città","Geografia","Città del mondo"],"vienna":["Grandi città","Geografia","Città del mondo"],"tokyo":["Grandi città","Geografia","Città del mondo"],"pechino":["Grandi città","Geografia","Città del mondo"],"mosca":["Grandi città","Geografia","Città del mondo"],"istanbul":["Grandi città","Geografia","Città del mondo"],"sydney":["Grandi città","Geografia","Città del mondo"],"italia":["Paesi e terre del mondo","Geografia","Paesi del mondo"],"francia":["Paesi e terre del mondo","Geografia","Paesi del mondo"],"spagna":["Paesi e terre del mondo","Geografia","Paesi del mondo"],"germania":["Paesi e terre del mondo","Geografia","Paesi del mondo"],"brasile":["Paesi e terre del mondo","Geografia","Paesi del mondo"],"india":["Paesi e terre del mondo","Geografia","Paesi del mondo"],"cina":["Paesi e terre del mondo","Geografia","Paesi del mondo"],"russia":["Paesi e terre del mondo","Geografia","Paesi del mondo"],"australia":["Paesi e terre del mondo","Geografia","Paesi del mondo"],"canada":["Paesi e terre del mondo","Geografia","Paesi del mondo"],"messico":["Paesi e terre del mondo","Geografia","Paesi del mondo"],"grecia":["Paesi e terre del mondo","Geografia","Paesi del mondo"],"svizzera":["Paesi e terre del mondo","Geografia","Paesi del mondo"],"argentina":["Paesi e terre del mondo","Geografia","Paesi del mondo"],"islanda":["Paesi e terre del mondo","Geografia","Paesi del mondo"],"kenya":["Paesi e terre del mondo","Geografia","Paesi del mondo"],"alpi":["Vulcani, vette e pianeti","Geografia","Montagne e vulcani"],"appennini":["Vulcani, vette e pianeti","Geografia","Montagne e vulcani"],"nilo":["Fiumi e acque","Geografia","Fiumi"],"po":["Fiumi e acque","Geografia","Fiumi"],"tevere":["Fiumi e acque","Geografia","Fiumi"],"amazzonia":["Paesi e terre del mondo","Geografia","Deserti, foreste e paesaggi"],"sahara":["Savana e foreste","Geografia","Deserti, foreste e paesaggi"],"himalaya":["Vulcani, vette e pianeti","Geografia","Montagne e vulcani"],"mediterraneo":["Fiumi e acque","Geografia","Mari, laghi e oceani"],"atlantico":["Viaggi e grandi distanze","Geografia","Mari, laghi e oceani"],"pacifico":["Paesi e terre del mondo","Geografia","Mari, laghi e oceani"],"vesuvio":["Vulcani, vette e pianeti","Geografia","Montagne e vulcani"],"etna":["Vulcani, vette e pianeti","Geografia","Montagne e vulcani"],"sardegna":["Paesi e terre del mondo","Geografia","Isole e penisole"],"dolomiti":["Vulcani, vette e pianeti","Geografia","Montagne e vulcani"],"antartide":["Paesi e terre del mondo","Geografia","Deserti, foreste e paesaggi"],"groenlandia":["Paesi e terre del mondo","Geografia","Isole e penisole"],"hawaii":["Paesi e terre del mondo","Geografia","Isole e penisole"],"cuba":["Paesi e terre del mondo","Geografia","Paesi del mondo"],"danubio":["Fiumi e acque","Geografia","Fiumi"],"tamigi":["Fiumi e acque","Geografia","Fiumi"],"senna":["Fiumi e acque","Geografia","Fiumi"],"reno":["Fiumi e acque","Geografia","Fiumi"],"colosseo":["Grandi città","Storia","Antica Roma"],"pompei":["Vulcani, vette e pianeti","Storia","Antica Roma"],"madagascar":["Paesi e terre del mondo","Geografia","Paesi del mondo"],"finestra":["Mobili e stanze","Casa e oggetti","Mobili e stanze"],"cappello":["Oggetti di tutti i giorni","Casa e oggetti","Vestiti e accessori"],"sciarpa":["Oggetti di tutti i giorni","Casa e oggetti","Vestiti e accessori"],"guanto":["Oggetti di tutti i giorni","Casa e oggetti","Vestiti e accessori"],"occhiali":["Oggetti di tutti i giorni","Casa e oggetti","Vestiti e accessori"],"bottone":["Oggetti di tutti i giorni","Casa e oggetti","Oggetti di tutti i giorni"],"cerniera":["Oggetti di tutti i giorni","Casa e oggetti","Oggetti di tutti i giorni"],"borsa":["Oggetti di tutti i giorni","Casa e oggetti","Vestiti e accessori"],"telecomando":["Tecnologia di casa","Tecnologia","Telefoni, audio e video"],"lavagna":["Mobili e stanze","Casa e oggetti","Oggetti di tutti i giorni"],"gomma":["Bagno e pulizia","Casa e oggetti","Oggetti di tutti i giorni"],"aspirapolvere":["Tecnologia di casa","Casa e oggetti","Elettrodomestici"],"frullatore":["Verdure e cucina","Cibo e cucina","In cucina"],"coltello":["Oggetti di tutti i giorni","Cibo e cucina","In cucina"],"tazza":["Colazione e cose dolci","Cibo e cucina","In cucina"],"tappeto":["Mobili e stanze","Casa e oggetti","Mobili e stanze"],"divano":["Mobili e stanze","Casa e oggetti","Mobili e stanze"],"sveglia":["Tecnologia di casa","Casa e oggetti","Oggetti di tutti i giorni"],"campanello":["Tecnologia di casa","Casa e oggetti","Mobili e stanze"],"bandiera":["Cielo, luce e orientamento","Geografia","Carte e orientamento"],"aquilone":["Volare in alto","Sport e giochi","Giochi"],"altalena":["Oggetti di tutti i giorni","Sport e giochi","Giochi"],"ancora":["Viaggi e grandi distanze","Trasporti e viaggi","In acqua"],"paracadute":["Volare in alto","Trasporti e viaggi","In aria"],"razzo":["Volare in alto","Scienza","Spazio e astronomia"],"astronauta":["Volare in alto","Persone e mestieri","Mestieri"],"lumaca":["Piccole creature","Natura","Insetti e piccoli animali"],"ragnatela":["Piccole creature","Natura","Insetti e piccoli animali"],"nido":["Animali di casa e del bosco","Natura","Uccelli"],"uovo":["Colazione e cose dolci","Cibo e cucina","Ingredienti"],"sorpresa":["Emozioni e sentimenti","Mente ed emozioni","Emozioni"],"pioggia":["Cielo, luce e orientamento","Natura","Cielo e meteo"],"musica":["Musica e strumenti","Arte e cultura","Musica e strumenti"],"archivista":["Mestieri","Persone e mestieri","Mestieri"],"pompelmo":["Sapori di mare e d'estate","Cibo e cucina","Frutta"],"saturno":["Vulcani, vette e pianeti","Scienza","Spazio e astronomia"],"montagna":["Montagna e neve","Geografia","Montagne e vulcani"],"giove":["Vulcani, vette e pianeti","Scienza","Spazio e astronomia"],"biscotto":["Colazione e cose dolci","Cibo e cucina","Dolci e colazione"],"orso":["Animali di casa e del bosco","Natura","Animali selvatici"],"melone":["Sapori di mare e d'estate","Cibo e cucina","Frutta"],"zebra":["Savana e foreste","Natura","Animali selvatici"],"lago":["Montagna e neve","Geografia","Mari, laghi e oceani"],"pentola":["Verdure e cucina","Cibo e cucina","In cucina"],"cioccolato":["Colazione e cose dolci","Cibo e cucina","Dolci e colazione"],"tram":["Mezzi di trasporto","Trasporti e viaggi","Treni e funivie"],"violoncello":["Musica e strumenti","Arte e cultura","Musica e strumenti"],"formaggio":["Colazione e cose dolci","Cibo e cucina","Ingredienti"],"sassofono":["Musica e strumenti","Arte e cultura","Musica e strumenti"],"gorilla":["Savana e foreste","Natura","Animali selvatici"],"elicottero":["Volare in alto","Trasporti e viaggi","In aria"],"aeroporto":["Viaggi e grandi distanze","Trasporti e viaggi","In aria"],"telefono":["Tecnologia di casa","Tecnologia","Telefoni, audio e video"],"farina":["Colazione e cose dolci","Cibo e cucina","Ingredienti"],"fisioterapista":["Mestieri","Persone e mestieri","Mestieri"],"penisola":["Paesi e terre del mondo","Geografia","Isole e penisole"],"risotto":["Verdure e cucina","Cibo e cucina","Piatti italiani"],"uva":["Colazione e cose dolci","Cibo e cucina","Frutta"],"autobus":["Mezzi di trasporto","Trasporti e viaggi","Su strada"],"oceano":["Viaggi e grandi distanze","Geografia","Mari, laghi e oceani"],"nave":["Viaggi e grandi distanze","Trasporti e viaggi","In acqua"],"limone":["Colazione e cose dolci","Cibo e cucina","Frutta"],"paura":["Emozioni e sentimenti","Mente ed emozioni","Emozioni"],"cuffie":["Tecnologia di casa","Tecnologia","Telefoni, audio e video"],"microfono":["Tecnologia di casa","Tecnologia","Telefoni, audio e video"],"modem":["Tecnologia di casa","Tecnologia","Computer e internet"],"libellula":["Piccole creature","Natura","Insetti e piccoli animali"],"nebbia":["Cielo, luce e orientamento","Natura","Cielo e meteo"],"curiosità":["Emozioni e sentimenti","Mente ed emozioni","Qualità e valori"],"pittura":["Libri e cultura","Arte e cultura","Arte e spettacolo"],"coccinella":["Piccole creature","Natura","Insetti e piccoli animali"],"speranza":["Emozioni e sentimenti","Mente ed emozioni","Emozioni"],"stalattite":["Montagna e neve","Geografia","Deserti, foreste e paesaggi"],"vergogna":["Emozioni e sentimenti","Mente ed emozioni","Emozioni"],"serpente":["Animali di casa e del bosco","Natura","Animali selvatici"],"fiume":["Fiumi e acque","Geografia","Fiumi"],"arcobaleno":["Cielo, luce e orientamento","Natura","Cielo e meteo"],"sottomarino":["Viaggi e grandi distanze","Trasporti e viaggi","In acqua"],"miele":["Colazione e cose dolci","Cibo e cucina","Dolci e colazione"],"nostalgia":["Emozioni e sentimenti","Mente ed emozioni","Emozioni"],"pazienza":["Emozioni e sentimenti","Mente ed emozioni","Qualità e valori"],"valigia":["Oggetti di tutti i giorni","Casa e oggetti","Oggetti di tutti i giorni"],"router":["Tecnologia di casa","Tecnologia","Computer e internet"],"foresta":["Savana e foreste","Geografia","Deserti, foreste e paesaggi"],"tennis":["Sport","Sport e giochi","Sport individuali"],"fungo":["Savana e foreste","Natura","Piante e fiori"],"canoa":["Sport","Trasporti e viaggi","In acqua"],"pinza":["Oggetti di tutti i giorni","Casa e oggetti","Attrezzi"],"lasagna":["Verdure e cucina","Cibo e cucina","Piatti italiani"],"lampada":["Mobili e stanze","Casa e oggetti","Mobili e stanze"],"elefante":["Savana e foreste","Natura","Animali selvatici"],"martello":["Oggetti di tutti i giorni","Casa e oggetti","Attrezzi"],"tromba":["Musica e strumenti","Arte e cultura","Musica e strumenti"],"lampone":["Colazione e cose dolci","Cibo e cucina","Frutta"],"coraggio":["Emozioni e sentimenti","Mente ed emozioni","Qualità e valori"],"portafoglio":["Oggetti di tutti i giorni","Casa e oggetti","Oggetti di tutti i giorni"],"coniglio":["Animali di casa e del bosco","Natura","Animali di casa e della fattoria"],"cometa":["Cielo, luce e orientamento","Scienza","Spazio e astronomia"],"ciliegia":["Colazione e cose dolci","Cibo e cucina","Frutta"],"magnete":["Idee della scienza e del pensiero","Scienza","Fisica"],"pettine":["Bagno e pulizia","Casa e oggetti","Bagno e pulizia"],"stampante":["Tecnologia di casa","Tecnologia","Computer e internet"],"marte":["Vulcani, vette e pianeti","Scienza","Spazio e astronomia"],"melanzana":["Sapori di mare e d'estate","Cibo e cucina","Verdura"],"forbici":["Bagno e pulizia","Casa e oggetti","Oggetti di tutti i giorni"],"libro":["Libri e cultura","Arte e cultura","Libri e scrittura"],"caffè":["Colazione e cose dolci","Cibo e cucina","Dolci e colazione"],"ciclismo":["Sport","Sport e giochi","Sport individuali"],"scimpanzé":["Savana e foreste","Natura","Animali selvatici"],"larice":["Montagna e neve","Natura","Piante e fiori"],"asciugamano":["Bagno e pulizia","Casa e oggetti","Bagno e pulizia"],"tamburo":["Musica e strumenti","Arte e cultura","Musica e strumenti"],"violino":["Musica e strumenti","Arte e cultura","Musica e strumenti"],"rinoceronte":["Savana e foreste","Natura","Animali selvatici"],"poesia":["Emozioni e sentimenti","Arte e cultura","Libri e scrittura"],"vento":["Cielo, luce e orientamento","Natura","Cielo e meteo"],"grotta":["Montagna e neve","Geografia","Deserti, foreste e paesaggi"],"museo":["Libri e cultura","Arte e cultura","Arte e spettacolo"],"zanzara":["Piccole creature","Natura","Insetti e piccoli animali"],"cuoco":["Mestieri","Persone e mestieri","Mestieri"],"termometro":["Oggetti di tutti i giorni","Scienza","Strumenti scientifici"],"ghepardo":["Savana e foreste","Natura","Animali selvatici"],"zaino":["Oggetti di tutti i giorni","Casa e oggetti","Oggetti di tutti i giorni"],"batteria":["Musica e strumenti","Tecnologia","Telefoni, audio e video"],"insegnante":["Mestieri","Persone e mestieri","Mestieri"],"aereo":["Viaggi e grandi distanze","Trasporti e viaggi","In aria"],"tavolo":["Mobili e stanze","Casa e oggetti","Mobili e stanze"],"cipolla":["Verdure e cucina","Cibo e cucina","Verdura"],"lievito":["Colazione e cose dolci","Cibo e cucina","Ingredienti"],"letto":["Mobili e stanze","Casa e oggetti","Mobili e stanze"],"cacciavite":["Oggetti di tutti i giorni","Casa e oggetti","Attrezzi"],"cavolfiore":["Verdure e cucina","Cibo e cucina","Verdura"],"altoparlante":["Tecnologia di casa","Tecnologia","Telefoni, audio e video"],"telescopio":["Volare in alto","Scienza","Spazio e astronomia"],"padella":["Verdure e cucina","Cibo e cucina","In cucina"],"lattuga":["Verdure e cucina","Cibo e cucina","Verdura"],"delfino":["Fiumi e acque","Natura","Animali del mare"],"duna":["Savana e foreste","Geografia","Deserti, foreste e paesaggi"],"scherma":["Sport","Sport e giochi","Sport individuali"],"pappagallo":["Animali di casa e del bosco","Natura","Uccelli"],"formica":["Piccole creature","Natura","Insetti e piccoli animali"],"microscopio":["Oggetti di tutti i giorni","Scienza","Strumenti scientifici"],"riso":["Verdure e cucina","Cibo e cucina","Ingredienti"],"tartaruga":["Piccole creature","Natura","Animali selvatici"],"rabbia":["Emozioni e sentimenti","Mente ed emozioni","Emozioni"],"neve":["Montagna e neve","Natura","Cielo e meteo"],"arcipelago":["Viaggi e grandi distanze","Geografia","Isole e penisole"],"pallavolo":["Sport","Sport e giochi","Sport di squadra"],"frittata":["Verdure e cucina","Cibo e cucina","Piatti italiani"],"broccolo":["Verdure e cucina","Cibo e cucina","Verdura"],"gelato":["Colazione e cose dolci","Cibo e cucina","Dolci e colazione"],"yogurt":["Colazione e cose dolci","Cibo e cucina","Dolci e colazione"],"calamaro":["Sapori di mare e d'estate","Natura","Animali del mare"],"cavallo":["Animali di casa e del bosco","Natura","Animali di casa e della fattoria"],"torta":["Colazione e cose dolci","Cibo e cucina","Dolci e colazione"],"proiettore":["Tecnologia di casa","Tecnologia","Telefoni, audio e video"],"nuoto":["Sport","Sport e giochi","Sport individuali"],"terremoto":["Vulcani, vette e pianeti","Scienza","Scienze della Terra"],"spaghetti":["Verdure e cucina","Cibo e cucina","Piatti italiani"],"teatro":["Libri e cultura","Arte e cultura","Arte e spettacolo"],"leopardo":["Savana e foreste","Natura","Animali selvatici"],"patata":["Verdure e cucina","Cibo e cucina","Verdura"],"cascata":["Montagna e neve","Geografia","Deserti, foreste e paesaggi"],"stazione":["Mezzi di trasporto","Trasporti e viaggi","Treni e funivie"],"camion":["Mezzi di trasporto","Trasporti e viaggi","Su strada"],"peperone":["Verdure e cucina","Cibo e cucina","Verdura"],"fotocamera":["Tecnologia di casa","Tecnologia","Telefoni, audio e video"],"fragola":["Colazione e cose dolci","Cibo e cucina","Frutta"],"ghiacciaio":["Montagna e neve","Geografia","Montagne e vulcani"],"tornado":["Volare in alto","Natura","Cielo e meteo"],"anguria":["Sapori di mare e d'estate","Cibo e cucina","Frutta"],"orchidea":["Piccole creature","Natura","Piante e fiori"],"ginnastica":["Sport","Sport e giochi","Sport individuali"],"gelosia":["Emozioni e sentimenti","Mente ed emozioni","Emozioni"],"scoiattolo":["Animali di casa e del bosco","Natura","Animali selvatici"],"farfalla":["Piccole creature","Natura","Insetti e piccoli animali"],"polpo":["Sapori di mare e d'estate","Natura","Animali del mare"],"ospedale":["Mestieri","Persone e mestieri","Luoghi di lavoro"],"latte":["Colazione e cose dolci","Cibo e cucina","Dolci e colazione"],"granchio":["Sapori di mare e d'estate","Natura","Animali del mare"],"nuvola":["Cielo, luce e orientamento","Natura","Cielo e meteo"],"chitarra":["Musica e strumenti","Arte e cultura","Musica e strumenti"],"biblioteca":["Libri e cultura","Arte e cultura","Libri e scrittura"],"schermo":["Tecnologia di casa","Tecnologia","Computer e internet"],"trattore":["Mezzi di trasporto","Trasporti e viaggi","Su strada"],"ragno":["Animali di casa e del bosco","Natura","Insetti e piccoli animali"],"cuscino":["Oggetti di tutti i giorni","Casa e oggetti","Mobili e stanze"],"medusa":["Piccole creature","Natura","Animali del mare"],"aglio":["Verdure e cucina","Cibo e cucina","Verdura"],"sci":["Montagna e neve","Sport e giochi","Sport individuali"],"atletica":["Sport","Sport e giochi","Sport individuali"],"burro":["Colazione e cose dolci","Cibo e cucina","Ingredienti"],"fulmine":["Cielo, luce e orientamento","Natura","Cielo e meteo"],"sedano":["Verdure e cucina","Cibo e cucina","Verdura"],"sapone":["Bagno e pulizia","Casa e oggetti","Bagno e pulizia"],"deserto":["Savana e foreste","Geografia","Deserti, foreste e paesaggi"],"arrampicata":["Sport","Sport e giochi","Sport individuali"],"carota":["Verdure e cucina","Cibo e cucina","Verdura"],"vulcano":["Vulcani, vette e pianeti","Geografia","Montagne e vulcani"],"scultura":["Libri e cultura","Arte e cultura","Arte e spettacolo"],"pattinaggio":["Sport","Sport e giochi","Sport individuali"],"pomodoro":["Verdure e cucina","Cibo e cucina","Verdura"],"bottiglia":["Bagno e pulizia","Cibo e cucina","In cucina"],"caricabatterie":["Tecnologia di casa","Tecnologia","Telefoni, audio e video"],"spazzolino":["Bagno e pulizia","Casa e oggetti","Bagno e pulizia"],"funivia":["Montagna e neve","Trasporti e viaggi","Treni e funivie"],"francobollo":["Oggetti di tutti i giorni","Casa e oggetti","Oggetti di tutti i giorni"],"rugby":["Sport","Sport e giochi","Sport di squadra"],"pianoforte":["Musica e strumenti","Arte e cultura","Musica e strumenti"],"rana":["Piccole creature","Natura","Animali selvatici"],"isola":["Viaggi e grandi distanze","Geografia","Isole e penisole"],"metropolitana":["Grandi città","Trasporti e viaggi","Treni e funivie"],"aragosta":["Sapori di mare e d'estate","Natura","Animali del mare"],"luna":["Vulcani, vette e pianeti","Scienza","Spazio e astronomia"],"automobile":["Mezzi di trasporto","Trasporti e viaggi","Su strada"],"calcio":["Sport","Sport e giochi","Sport di squadra"],"penna":["Oggetti di tutti i giorni","Casa e oggetti","Oggetti di tutti i giorni"],"metamorfosi":["Piccole creature","Scienza","Biologia"],"osmosi":["Idee della scienza e del pensiero","Scienza","Chimica ed elementi"],"paradosso":["Idee della scienza e del pensiero","Mente ed emozioni","Idee e pensiero"],"simbiosi":["Idee della scienza e del pensiero","Scienza","Biologia"],"carbonio":["Idee della scienza e del pensiero","Scienza","Chimica ed elementi"],"bilancia":["Mobili e stanze","Scienza","Strumenti scientifici"],"ferro":["Idee della scienza e del pensiero","Scienza","Chimica ed elementi"],"densità":["Idee della scienza e del pensiero","Scienza","Fisica"],"ossigeno":["Idee della scienza e del pensiero","Scienza","Chimica ed elementi"],"prisma":["Idee della scienza e del pensiero","Scienza","Fisica"],"idrogeno":["Idee della scienza e del pensiero","Scienza","Chimica ed elementi"],"rame":["Idee della scienza e del pensiero","Scienza","Chimica ed elementi"],"attrito":["Idee della scienza e del pensiero","Scienza","Fisica"],"notaio":["Mestieri","Persone e mestieri","Mestieri"],"ghiaccio":["Montagna e neve","Natura","Cielo e meteo"],"barometro":["Oggetti di tutti i giorni","Scienza","Strumenti scientifici"],"estuario":["Fiumi e acque","Geografia","Fiumi"],"oro":["Idee della scienza e del pensiero","Scienza","Chimica ed elementi"],"inerzia":["Idee della scienza e del pensiero","Scienza","Fisica"],"acqua":["Bagno e pulizia","Scienza","Chimica ed elementi"],"buco nero":["Vulcani, vette e pianeti","Scienza","Spazio e astronomia"],"fiducia":["Emozioni e sentimenti","Mente ed emozioni","Qualità e valori"],"gravità":["Idee della scienza e del pensiero","Scienza","Fisica"],"ambivalenza":["Idee della scienza e del pensiero","Mente ed emozioni","Idee e pensiero"],"catarsi":["Emozioni e sentimenti","Mente ed emozioni","Idee e pensiero"],"dissonanza":["Idee della scienza e del pensiero","Arte e cultura","Musica e strumenti"],"entropia":["Idee della scienza e del pensiero","Scienza","Fisica"],"euristica":["Idee della scienza e del pensiero","Mente ed emozioni","Idee e pensiero"],"epistemologia":["Idee della scienza e del pensiero","Mente ed emozioni","Idee e pensiero"],"omeostasi":["Idee della scienza e del pensiero","Scienza","Biologia"]}
const words=Object.keys(catalogue)
const unique=arr=>[...new Set(arr)]
const themes=unique(words.map(w=>catalogue[w][0]))
const themeWords=t=>words.filter(w=>catalogue[w][0]===t)
const worlds=themes.filter(t=>themeWords(t).length>=11).sort((a,b)=>themeWords(b).length-themeWords(a).length).slice(0,8)
const categories=unique(words.map(w=>catalogue[w][1])).sort((a,b)=>a.localeCompare(b,'it'))
const getState=()=>S.mondi??={stars:{},chests:[],boss:{},cats:[],medals:[],books:{},closed:{},owned:[0],bookmark:{kind:'case'},step:0}
const bg=n=>n.includes('/')?n:'arte/'+n+'.webp'
const img=n=>new URL(art(bg(n)),document.baseURI).href
const bar=(n,max)=>'<div class="meter"><i style="width:'+Math.min(100,n/max*100)+'%"></i></div>'
const num=n=>String(n).padStart(2,'0')
const pick=arr=>arr[Math.floor(Math.random()*arr.length)]
const getSolved=()=>new Set([...(CE.sfera?.solved?.()||[]),...getState().cats,...Object.keys(getState().stars)])
const draw=(title,html,options={})=>view(title,'<div class="mo-wrap stack">'+html+'</div>',{bg:bg('atlante'),cls:'mo-root',...options})
const sub=(t,k='')=>'<div class="spread mo-sub"><h2>'+esc(t)+'</h2>'+k+'</div>'
const tips=t=>'<p class="small muted">'+esc(t)+'</p>'
const note=(t,k)=>'<div class="panel stack"><h3>'+esc(t)+'</h3>'+tips(k)+'</div>'
const tabs=(arr,sel,key)=>'<div class="mo-tabs">'+arr.map((t,i)=>'<button data-'+key+'="'+i+'" aria-pressed="'+(i===sel)+'">'+esc(t)+'</button>').join('')+'</div>'
const short=(label,id,icon='next')=>'<button class="mo-short" data-mlink="'+id+'">'+esc(label)+ico(icon,16)+'</button>'
const move=()=>bind('[data-mlink]','click',e=>go(e.currentTarget.dataset.mlink))
const gateway=(t,d,id,pic)=>'<button class="mo-gate" data-mlink="'+id+'" style="--art:url('+img(pic)+')"><em>'+esc(t)+'</em><small>'+esc(d)+'</small>'+ico('next',16)+'</button>'
const stamp=(kind,key=0)=>{getState().bookmark={kind,key};save()}
const section=(title,desc,html)=>'<details class="mo-group"><summary><span><em>'+esc(title)+'</em><small>'+esc(desc)+'</small></span>'+ico('next',18)+'</summary><div class="stack">'+html+'</div></details>'
const rules=()=>pop('La via delle stelle','<div class="stack">'+note('Da una a tre stelle','Ottieni tre stelle con uno o due indizi, due con tre o quattro, una con cinque. Ogni nuova stella vale cinque monete.')+note('Il sentiero','Risolvi una tappa per aprire la successiva. Con quindici stelle si apre il prossimo mondo. Con trenta trovi cento monete nel forziere.')+note('Il guardiano','Completa le dieci tappe e poi sfida il boss. Hai due minuti per conquistare cinquanta monete.')+btn('Ho capito',closePop)+'</div>')
route('solo','Solo Mode','Mondi',()=>{
 const solved=getSolved()
 const special=(label,index)=>()=>go('partita',{mode:'solo',label,word:words[index],returnTo:'solo'})
 draw('Solo Mode',head('La tua biblioteca','Un enigma alla volta',solved.size+' parole trovate · '+words.length+' enigmi in italiano',bg('osservatorio'))+
 btn('Gioca in Solo',()=>go('partita',{mode:'solo',returnTo:'solo'}),'primary','play')+
 '<div class="grid">'+gateway('Daily','La sfida di oggi','daily','sfondi/sfondo_daily.jpg')+gateway('Storie','Libri e indagini','storie','atlante')+'</div>'+
 row('Archivio Daily','Recupera le sfide saltate','archivio-daily','clock')+
 sub('Esplora')+'<div class="grid">'+gateway('Detective','Sfoglia i casi','detective','carta_detective')+gateway('Avventura','Esplora i mondi','avventura','sfondi/scena_avventura.webp')+gateway('Infinito','Scegli un tema','infinito','carta_infinito')+gateway('Categorie',categories.length+' argomenti','categorie','carte')+'</div>'+
 section('Altri modi di giocare','Allenamento, Lampo e altre sfide',row('Lampo','Cinque enigmi contro il tempo','lampo','bolt')+row('Allenamento','Rinforza i tuoi punti deboli','allenamento','shield')+row('Al contrario','Tu dai gli indizi, Surrexi indovina','contrario','refresh')+row('Enigma della settimana','La scelta della community',special('Enigma della settimana',83),'star')+row('Nuovi enigmi','Dalla penna di Surrexi',special('Surrexi',words.findLastIndex(w=>!solved.has(w))<0?0:words.findLastIndex(w=>!solved.has(w))),'book'))+
 row('Minigiochi','Sfide brevi con lettere e immagini','minigiochi','cards')+
 section('Oltre la partita','Mappe, collezioni e diario',row('Mappa universale','Stelle scoperte dalla community','mappa','globe')+row('Costellazioni dei temi','Le tue parole divise per tema','costellazioni','star')+row('La mia raccolta','Sfoglia le scoperte','raccolta','book')+row('Bacheca','Comunicazioni dalla community','bacheca','chat')+row('Il diario di Surrexi','Una pagina alla settimana','diario','edit')))
 move()
})
const catWords=(c,sub='')=>words.filter(w=>catalogue[w][1]===c&&(!sub||catalogue[w][2]===sub))
const catTopics=c=>unique(catWords(c).map(w=>catalogue[w][2]))
const worldWords=i=>themeWords(worlds[i]).slice(0,10)
const starCount=i=>worldWords(i).reduce((a,w)=>a+(getState().stars[w]||0),0)
const worldOpen=i=>i===0||starCount(i-1)>=15
const nextStage=i=>worldWords(i).findIndex(w=>!getState().stars[w])
const sendGame=(word,label,returnTo,returnParams,mondi,seconds)=>go('partita',{mode:'solo',word,label,returnTo,returnParams,mondi,...(seconds?{seconds}:{})})
CE.mondiSolved=(p,hints)=>{
 const m=getState(),{kind,key=0,k=0}=p.mondi||{},w=String(p.word||'').toLowerCase(),stars=hints<=2?3:hints<=4?2:1
 if(!Object.hasOwn(catalogue,w))return
 if(kind==='world'&&worldOpen(key)&&worldWords(key)[k]===w){
  const was=m.stars[w]||0
  if(was<stars){
   m.stars[w]=stars
   for(let j=was+1;j<=stars;j++)award('mondi-'+w+'-'+j,5,0)
   m.report={key,text:(stars-was===1?'Una nuova stella':(stars-was)+' nuove stelle')+' · +'+(stars-was)*5+' monete'}
  }
  stamp('world',nextStage(key)<0&&key<worlds.length-1?key+1:key)
 }
 if(kind==='boss'&&nextStage(key)<0){
  m.boss[key]=Math.max(m.boss[key]||0,stars)
  if(award('mondi-boss-'+key,50,0))m.report={key,text:'Boss sconfitto · +50 monete'}
 }
 if(kind==='book')completeStop(key,k,true)
 if(!m.cats.includes(w))m.cats.push(w)
 const [,c,sub]=catalogue[w],found=getSolved()
 for(const s of [sub,'']){
  const id=c+'|'+s
  if(!m.medals.includes(id)&&catWords(c,s).every(x=>found.has(x))){
   m.medals.push(id)
   if(award('medaglia-'+id,30,0))(m.honours??=[]).push(s||c)
  }
 }
 save()
}
route('categorie','Categorie','Mondi',p=>{
 const m=getState(),found=getSolved()
 function start(c,sub){
  const set=catWords(c,sub),todo=set.filter(w=>!found.has(w))
  sendGame(pick(todo.length?todo:set),sub||c,'categorie',{c},{kind:'cat'})
 }
 const progress=(c,s)=>{const a=catWords(c,s),n=a.filter(w=>found.has(w)).length;return (n===a.length?'Completata · ':'')+n+' di '+a.length}
 const groups=categories.map((c,i)=>{
  const subs=catTopics(c)
  return '<details class="mo-group" '+(p.c===c?'open':'')+'><summary><span class="mo-medallion">'+ico(['book','home','heart','globe','moon','sun','users','star','trophy','flag','bolt','compass'][i])+'</span><span><em>'+esc(c)+'</em><small>'+progress(c)+' · '+subs.length+' '+(subs.length===1?'tema':'temi')+'</small></span>'+ico('next',18)+'</summary><div class="stack">'+btn('Gioca tutta la categoria',()=>start(c),'soft','play')+subs.map(s=>row(s,progress(c,s),()=>start(c,s),m.medals.includes(c+'|'+s)?'trophy':'star')).join('')+'</div></details>'
 }).join('')
 draw('Categorie',head('La sala delle carte','Dove vuoi iniziare?',words.length+' enigmi · '+m.medals.length+' medaglie',bg('carte'))+btn('Sorprendimi',()=>start(pick(categories)),'primary','star')+tips('Completa un argomento o una categoria per ricevere una medaglia e 30 monete.')+groups)
 if(p.c)document.querySelector('.mo-group[open]')?.scrollIntoView({block:'nearest'})
 if(m.honours?.length){const won=m.honours.splice(0);save();pop('Medaglie conquistate','<div class="stack">'+won.map(s=>note(s,'+30 monete')).join('')+btn('Continua',closePop)+'</div>');fx('win')}
})
route('avventura','Avventura','Mondi',()=>{
 const m=getState()
 draw('Avventura','<article class="mo-citadel"><p class="kicker">Capitolo illustrato</p><h1>La Cittadella</h1><p>'+m.step+' di 5 stelle accese</p>'+btn(m.step===0?'Inizia il viaggio':m.step===5?'Rivedi la torre':'Riprendi il viaggio','cittadella','mini','compass')+'</article>'+
 sub('Gli otto mondi',btn('Regole',rules,'mini','help'))+
 worlds.map((t,i)=>row(t,(worldOpen(i)?starCount(i)+' / 30 stelle · '+(nextStage(i)===-1?'Dieci tappe risolte':'Tappa '+(nextStage(i)+1)):'Servono 15 stelle nel mondo '+i),()=>worldOpen(i)?go('mondo',{i}):pop('Mondo da sbloccare','<div class="stack">'+tips('Ottieni 15 stelle in «'+worlds[i-1]+'». Ne hai '+starCount(i-1)+'.')+btn('Vai al percorso',()=>go('mondo',{i:worlds.findIndex((t,k)=>starCount(k)<15)}))+'</div>'),worldOpen(i)?bg(worldArt[i]):'lock')).join('')+row('Costellazioni dei temi','Ritrova le tue parole','costellazioni','star'),{bg:bg('cittadella')})
})
route('cittadella','La Cittadella','Mondi',()=>{
 const m=getState()
 CE.cittadella={step:m.step,reduce:S.reduce,update(n){m.step=n;stamp('cittadella');if(n===5){award('lanterne-cittadella',50,50);fx('win')}else if(n)fx('star')}}
 view('Avventura','<iframe class="mo-atlas" src="mod/mondi/atlante/index.html" title="La Cittadella, cinque tappe"></iframe>',{bg:bg('cittadella'),cls:'mo-root',fixed:true,flush:true,right:btn('Mondi','avventura','mini','compass')})
 onExit(()=>{delete CE.cittadella})
})
const worldArt=['sfondi/scena_passaporto.webp','neurale','atlante','sfondi/sfondo_daily.jpg','cittadella','emporio','lanterne','avventura']
route('mondo','Sentiero delle stelle','Mondi',p=>{
 const i=worlds[p.i]&&worldOpen(+p.i)?+p.i:0,m=getState(),track=worldWords(i),next=nextStage(i),n=starCount(i)
 const start=k=>{stamp('world',i); sendGame(k===10?themeWords(worlds[i]).at(-1):track[k],k===10?'Boss · '+worlds[i]:'Tappa '+(k+1)+' · '+worlds[i],'mondo',{i},{kind:k===10?'boss':'world',key:i,k},k===10?120:0)}
 const coords=[[18,85],[47,83],[80,75],[56,61],[24,64],[19,41],[47,40],[78,47],[75,22],[41,14]]
 const links=coords.slice(1).map(([x,y],j)=>{
  const [u,v]=coords[j],done=next<0||next>j
  return '<path d="M'+u+' '+v+' C'+(u+.35*(x-u))+' '+(v-7)+' '+(x+.35*(u-x))+' '+(y+7)+' '+x+' '+y+'" stroke="'+(done?'#ffdf95':'#e5e5ffa6')+'" stroke-dasharray="'+(done?'none':'1.4 1.6')+'" stroke-width="'+(done?'.68':'.47')+'"/>'
 }).join('')
 let sky='<div class="mo-trail" style="--art:url('+img(worldArt[i])+')"><svg viewBox="0 0 100 100" fill="none" preserveAspectRatio="none" aria-hidden="true">'+links+'</svg>'
 track.forEach((w,k)=>{
  const stars=m.stars[w]||0
  sky+='<button class="mo-node '+(next===k?'mo-active':stars?'mo-done':'mo-locked')+'" data-stage="'+k+'" style="left:'+(coords[k][0])+'%;top:'+(coords[k][1])+'%" aria-label="Tappa '+(k+1)+', '+(stars?stars+' stelle':k===next?'gioca':'bloccata')+'">'+(stars||k===next?k+1:ico('lock',18))+'<span>'+ico('star',13).repeat(stars)+'</span></button>'
 })
 sky+='</div>'
 function chest(){
  if(n<30||m.chests.includes(i))return pop('Il forziere',tips(m.chests.includes(i)?'Hai già ricevuto il premio di questo mondo.':'Trova ancora '+(30-n)+' stelle per aprire il forziere.'))
  m.chests.push(i);award('scrigno-mondo-'+i,100,0);save();refresh();fx('win')
  pop('Trenta stelle','<div class="stack center"><img class="mo-loot" alt="" src="'+img('ricompense/scrigno_aperto.png')+'"><h2>+100 monete</h2>'+btn('Continua',closePop)+'</div>')
 }
 draw('Mondo '+(i+1)+' di 8','<div class="spread"><h2>'+esc(worlds[i])+'</h2>'+btn('Regole',rules,'mini','help')+'</div>'+tabs(worlds.map((_,j)=>''+(j+1)),i,'world')+
 '<div class="grid">'+btn(m.chests.includes(i)?'Riscosso':n+' / 30 stelle',chest,'soft','gift')+btn('Boss'+(m.boss[i]?' · '+m.boss[i]+' ★':''),()=>next>=0?pop('Il guardiano',tips('Completa tutte le tappe per sfidare il boss.')):pop('Il guardiano','<div class="stack">'+tips('Due minuti per risolvere la prova finale.'+(m.boss[i]?' Premio già riscosso.':' In palio 50 monete.'))+btn('Inizia',()=>start(10))+'</div>'),'soft',next>=0?'lock':'crown')+'</div>'+
 (m.report?.key===i?'<div role="status" class="mo-banner">'+esc(m.report.text)+'</div>':'')+sky+
 btn(next<0?'Rigioca la prima tappa':'Gioca la tappa '+(next+1),()=>start(Math.max(0,next)),'primary','play')+row('Torna ai mondi','Scegli il prossimo viaggio','avventura','compass'),{bg:bg(worldArt[i])})
 if(m.report?.key===i){delete m.report;save()}
 bind('[data-world]','click',e=>{let j=+e.currentTarget.dataset.world;worldOpen(j)?go('mondo',{i:j},true):toast('Ottieni 15 stelle nel mondo '+j+'.')})
 bind('[data-stage]','click',e=>{
  let k=+e.currentTarget.dataset.stage
  if(next>=0&&k>next)return pop('Tappa bloccata','<div class="stack">'+tips('Completa la tappa '+(next+1)+' per proseguire.')+btn('Gioca la tappa '+(next+1),()=>start(next))+'</div>')
  if(k===next)return start(k)
  pop('Tappa '+(k+1),' <div class="stack">'+note(track[k],m.stars[track[k]]+' stelle su 3. Conservi il tuo risultato migliore.')+btn('Rigioca',()=>start(k))+'</div>')
 })
 if(innerHeight<720)document.querySelector('.mo-active')?.scrollIntoView({block:'nearest'})
})

// L'atlante mostra solo parole già illuminate. I conteggi della community sono dimostrativi.
const hash=w=>[...w].reduce((h,ch)=>((h*31+ch.codePointAt(0))>>>0),13)
route('mappa','Mappa universale','Mondi',()=>{
 const found=getSolved(),entries=words.slice().sort((a,b)=>hash(a)-hash(b)).map((w,i)=>{
  const n=hash(w)%33,lit=n>=10||found.has(w),r=Math.sqrt(i)*41,theta=2.39996323*i
  return {w,i,lit,n:lit?Math.max(n,10):n,x:860+Math.cos(theta)*r,y:860+Math.sin(theta)*r}
 })
 const bright=entries.filter(a=>a.lit),hot=entries.filter(a=>a.n===9),edges=bright.map(a=>{
  const others=bright.filter(b=>a.i!==b.i&&catalogue[a.w][0]===catalogue[b.w][0])
  const nearest=others.sort((u,v)=>Math.hypot(u.x-a.x,u.y-a.y)-Math.hypot(v.x-a.x,v.y-a.y))[0]
  if(!nearest||Math.hypot(nearest.x-a.x,nearest.y-a.y)>300)return ''
  return '<path d="M'+a.x+' '+a.y+' L'+nearest.x+' '+nearest.y+'"/>'
 }).join('')
 const stars=entries.map(a=>'<button type="button" class="mo-dot '+(a.lit?'mo-lit':a.n===9?'mo-hot':'')+'" style="left:'+a.x+'px;top:'+a.y+'px" data-star="'+a.i+'" aria-label="'+(a.lit?esc(a.w):'Parola nascosta di '+a.w.length+' lettere')+'">'+ico('star',a.lit?16:10)+(a.lit?'<span>'+esc(a.w)+'</span>':'')+'</button>').join('')
 const canvas='<div class="mo-sky" aria-label="Mappa delle scoperte" tabindex="0"><div class="mo-stars"><svg width="1720" height="1720" fill="none" stroke="#abd3ff51">'+edges+'</svg>'+stars+'</div></div>'
 const controls='<div class="mo-controls">'+btn('Riduci',()=>scaleAt(.76),'round','minus')+btn('Centro',()=>centerAt(),'mini','compass')+btn('Ingrandisci',()=>scaleAt(1.34),'round','plus')+btn('Cerca',finder,'mini','search')+'</div>'
 draw('Mappa universale','<div class="panel stack"><div class="spread"><h3>Stelle accese</h3><span class="gold">'+bright.length+' / '+entries.length+'</span></div>'+bar(bright.length,entries.length)+tips('Obiettivo settimanale · '+Math.min(300,bright.length)+' su 300 luci. Community dimostrativa.')+'</div>'+canvas+controls+tips('Trascina per esplorare, pizzica per ingrandire o tocca una stella. Servono dieci scoperte per accenderla.')+(hot.length?row('Parole calde',hot.length+' stelle vicine alla soglia',()=>inspect(pick(hot)),'fire'):'')+row('Costellazioni dei temi','Le stelle che hai acceso tu','costellazioni','star'),{bg:'sfondi/sfondo_nebulosa.jpg'})
 let z=.95,x=0,y=0,dist=0,moved=false,points=new Map()
 const sky=document.querySelector('.mo-sky'),field=sky.firstElementChild
 function paint(){
  const limit=(v,d)=>Math.min(0,Math.max(d-1720*z,v))
  x=limit(x,sky.clientWidth);y=limit(y,sky.clientHeight)
  field.style.transform='translate3d('+x+'px,'+y+'px,0) scale('+z+')';sky.classList.toggle('mo-overview',z<.8)
 }
 function centerAt(a){
  z=a?1.32:.95
  x=sky.clientWidth/2-(a?a.x:860)*z;y=sky.clientHeight/2-(a?a.y:860)*z;paint()
 }
 function scaleAt(f,cx=sky.clientWidth/2,cy=sky.clientHeight/2){
  const before=z;z=Math.min(2.2,Math.max(.43,z*f))
  x=cx-(cx-x)*z/before;y=cy-(cy-y)*z/before;paint()
 }
 centerAt()
 sky.onwheel=e=>{if(e.ctrlKey||e.metaKey){e.preventDefault();scaleAt(e.deltaY<0?1.08:.92)}}
 sky.onpointerdown=e=>{
  if(!points.size)moved=false
  points.set(e.pointerId,[e.clientX,e.clientY]);e.target.setPointerCapture(e.pointerId);dist=0
 }
 sky.onpointermove=e=>{
  const q=points.get(e.pointerId);if(!q)return
  const dx=e.clientX-q[0],dy=e.clientY-q[1]
  if(!moved&&Math.hypot(dx,dy)<4)return
  moved=true;points.set(e.pointerId,[e.clientX,e.clientY])
  if(points.size===1){x+=dx;y+=dy;paint();return}
  const [a,b]=points.values(),d=Math.max(1,Math.hypot(b[0]-a[0],b[1]-a[1])),r=sky.getBoundingClientRect()
  if(dist)scaleAt(d/dist,(a[0]+b[0])/2-r.left,(a[1]+b[1])/2-r.top)
  dist=d
 }
 sky.onpointerup=sky.onpointercancel=e=>{points.delete(e.pointerId);dist=0}
 sky.onclick=e=>{const el=e.target.closest('[data-star]');if(el&&(!moved||!e.detail))inspect(entries[+el.dataset.star])}
 sky.onkeydown=e=>{
  if(!['ArrowLeft','ArrowUp','ArrowDown','ArrowRight'].includes(e.key))return
  e.preventDefault();x+=e.key==='ArrowLeft'?55:e.key==='ArrowRight'?-55:0;y+=e.key==='ArrowUp'?55:e.key==='ArrowDown'?-55:0;paint()
 }
 sky.onfocusin=e=>{if(e.target.dataset.star&&e.target.matches(':focus-visible')){sky.scrollLeft=0;sky.scrollTop=0;centerAt(entries[+e.target.dataset.star])}}
 function inspect(a){
  const similar=bright.filter(b=>b.w!==a.w&&catalogue[b.w][0]===catalogue[a.w][0]).slice(0,3)
  pop(a.lit?a.w:a.n===9?'Parola calda':'Stella in attesa','<div class="stack">'+(a.lit?'<p class="aqua">'+esc(found.has(a.w)&&hash(a.w)%33<10?'Accesa da te':'Accesa da @'+['lina','teo','bea','mira','andrea'][a.i%5])+'</p>'+tips('Scoperta o usata '+a.n+' volte')+sub('Parole al suo interno')+tips('Tentativi della community · '+(similar.slice(0,2).map(s=>s.w).join(', ')||'Nessuno'))+sub('Stelle vicine')+similar.map(b=>row(b.w,catalogue[b.w][0],()=>{closePop();centerAt(b)},'star')).join(''):tips('Parola nascosta di '+a.w.length+' lettere · '+a.n+' scoperte su 10')+bar(a.n,10)+tips(a.n===9?'Una scoperta e brillerà per tutti.':'Le stelle nascoste si accendono alla decima scoperta.'))+btn('Guarda sulla mappa',()=>{closePop();centerAt(a)},'soft','compass')+'</div>')
 }
 function finder(){
  pop('Trova una stella','<div class="stack"><input class="field" placeholder="Cerca tra le parole accese" aria-label="Nome della stella" id="mo-find"><div id="mo-hits" class="stack"></div></div>')
  const field=document.querySelector('#mo-find'),hits=document.querySelector('#mo-hits')
  if(!field)return
  function match(){
   const list=bright.filter(a=>a.w.includes(field.value.trim().toLowerCase())).slice(0,16)
   hits.innerHTML=list.map(a=>'<button class="mo-hit" data-hit="'+a.i+'">'+ico('star',16)+esc(a.w)+'</button>').join('')||tips('Nessuna stella accesa con questo nome.')
  }
  hits.onclick=e=>{const el=e.target.closest('[data-hit]');if(el){closePop();centerAt(entries[+el.dataset.hit])}}
  field.oninput=match;match();field.focus()
 }
})
route('costellazioni','Costellazioni dei temi','Mondi',()=>{
 const solved=getSolved()
 const cards=themes.slice().sort((a,b)=>a.localeCompare(b,'it')).map((t,i)=>{
  const group=themeWords(t),lit=group.filter(w=>solved.has(w))
  const points=group.map((w,j)=>[8+j*285/Math.max(1,group.length-1),10+hash(w)%72])
  return '<button class="mo-cluster" data-cluster="'+i+'"><strong>'+esc(t)+'</strong><span>'+lit.length+' / '+group.length+'</span><svg viewBox="0 0 300 94" aria-hidden="true"><polyline fill="none" stroke="#8ac4ff5c" points="'+points.map(a=>a.join(',')).join(' ')+'"/>'+points.map(([x,y],j)=>'<circle cx="'+x+'" cy="'+y+'" r="'+(solved.has(group[j])?4:2)+'" fill="'+(solved.has(group[j])?'#ffe9ac':'#8ba4d7')+'"/>').join('')+'</svg></button>'
 })
 draw('Costellazioni',head('Nel tuo cielo','Una parola, una luce','Risolvi gli enigmi per accendere i temi.',bg('orizzonte'))+cards.join(''),{bg:'sfondi/sfondo_nebulosa.jpg'})
 const order=themes.slice().sort((a,b)=>a.localeCompare(b,'it'))
 bind('[data-cluster]','click',e=>{
  const t=order[+e.currentTarget.dataset.cluster],group=themeWords(t),missing=group.filter(w=>!solved.has(w))
  pop(t,'<div class="stack">'+tips(group.filter(w=>solved.has(w)).join(' · ')||'Accendi la prima stella di questa costellazione.')+btn(missing.length?'Trova una parola':'Rigioca',()=>sendGame(pick(missing.length?missing:group),t,'costellazioni',{},{kind:'theme'}))+'</div>')
 })
})

// Fascicoli locali. In ciascun capitolo si conserva o si scarta ogni pista.
const people=[['Adele','Bibliotecaria','bibliotecaria'],['Neri','Custode','cavaliere_lunare'],['Elio','Direttore','cartografo']]
const suspectImg=name=>'avatar/avatar_'+name+'.webp'
const chap=(place,text,word,hint,clues)=>({place,text,word,hint,clues:clues.map(s=>({true:s[0]==='+',text:s.slice(1)}))})
const cases=[
 {title:'Il codice sparito nel temporale',cover:'carta_detective',place:'Biblioteca di Valcerreto',people,truth:1,reason:2,
 teaser:'Novanta secondi di buio. Un manoscritto scomparso. E la teca è ancora chiusa a chiave.',
 intro:'Alle 21:05 sei in prima fila per vedere il Codice delle Stelle, un manoscritto del Trecento. Adele, la bibliotecaria, volta la pagina sulla prima eclissi e richiude la teca.\nUn tuono. Buio. Senti due scatti metallici. Qualcuno ti urta con una manica fradicia.\nNovanta secondi dopo torna la luce. Il libro è sparito. Adele scuote la teca. «È ancora chiusa.»',
 goal:'Solo Adele, il custode Neri e il direttore Elio hanno la chiave. Scopri chi ha preso il Codice e perché, prima che riaprano i cancelli.',
 voices:['Ho lasciato il libro aperto sull’eclissi. Poi sono tornata al banco dei prestiti.','Ho passato tutto il temporale nella guardiola. Se qualcuno fosse uscito, l’avrei visto.','Stava piovendo sui libri del terzo piano. Sono salito a fermare la perdita.'],
 scenes:[
 {title:'La prima chiave',scene:'Elio, il direttore, rientra gocciolando. Ti chiedi se fosse sua la manica che hai sentito al buio. Dal piano di sopra arriva la voce dell’elettricista. Un tuono copre una parola.',after:'L’elettricista raggiunge Elio. Sono scesi insieme dalla scala di servizio. Anche un innocente può avere le maniche bagnate.',lead:'Adele dice di essere tornata al banco. Qualcuno l’ha vista?'},
 {title:'La mano blu',scene:'Al banco un ragazzo stringe un atlante. «Mi è caduta la penna proprio quando è andata via la luce. Adele mi ha aiutato a cercarla.» Ti mostra la mano blu.',after:'Le dita di Adele portano la stessa macchia. Il ragazzo ha parlato con lei fino al ritorno della luce.',lead:'Dalla pozza davanti al banco una scia blu arriva fino alla porta di servizio.'},
 {title:'Un passo di troppo',scene:'Accosti la torcia al pavimento. Qualcuno è passato di qui prima che la macchia si asciugasse. Un’impronta è rimasta intatta sulla soglia.',after:'Alla guardiola, Neri accavalla le gambe. Sotto il suo stivale sinistro brilla ancora una goccia blu.',lead:'Segui le impronte giù per i gradini che portano alle caldaie.'},
 {title:'Oltre il cancello',scene:'Dietro una tubatura spunta un lembo di velluto. Lo sollevi e ritrovi la pagina dell’eclissi. Fra le pieghe del telo c’è una busta con il sigillo di un noto collezionista.',after:'«La somma pattuita è già in macchina. Al secondo colpo di clacson vieni al cancello.» Dal viale arriva un suono breve.',lead:'Hai il tempo di fermare una sola persona. A chi era destinato il messaggio?'}],
 chapters:[
 chap('La teca','«Quando si è spenta la luce, Elio era con me sul ___ a rimettere a posto le tegole.»','tetto','È la parte di una casa che si copre di tegole.',[
 '−Sotto l’ombrello di Elio si è formata una pozza.','+Neri ti porge il mazzo. Sull’anello «Teca» manca la chiave.','+L’elettricista è rimasto con Elio per tutti i novanta secondi.']),
 chap('La sala di lettura','La penna si è rotta nella caduta. Dalla cartuccia cola ancora ___ .','inchiostro','Il liquido che riempie la penna.',[
 '+Il lettore ha parlato con Adele per tutta la durata del blackout.','−Anche il miniatore del Codice usava il blu.']),
 chap('La porta di servizio','Sul tacco sinistro distingui il disegno di una ___ crescente. Manca una delle due punte.','luna','Il satellite della Terra.',[
 '−Tra le nuvole si apre uno squarcio di cielo.','+Il tacco sinistro di Neri ha la stessa mezzaluna spezzata ed è macchiato di blu.']),
 chap('Il locale caldaie','Rompi il sigillo. Dentro trovi una ___ scritta a mano, senza data né firma.','lettera','Un messaggio di carta che si spedisce in una busta.',[
 '+Sulla busta del collezionista leggi «Per Neri, saldo alla consegna del Codice».','−Sulla scrivania c’è un ordine di Adele per venti risme di carta.'])],
 motives:['Proteggere il codice dalla pioggia','Nascondere una pagina strappata','Venderlo a un collezionista'],
 big:'Elio e Adele hanno un testimone. Una suola scheggiata collega la teca al nascondiglio. La busta spiega perché qualcuno aspetta fuori.',
 end:'Al secondo colpo di clacson, Neri allunga la mano verso il chiavistello. Gli mostri la busta. «Avevo già speso l’anticipo», mormora.\nNel buio aveva aperto e richiuso la teca con la sua chiave. Da lì i due scatti. Ti aveva urtato con la divisa ancora zuppa dopo il giro di ronda. Poi, correndo verso le caldaie, aveva calpestato l’inchiostro.\nAdele riapre il Codice sull’eclissi. Da fuori, invano, suona il terzo colpo di clacson.'},
 {title:'Il buio del faro',cover:'lanterne',place:'Faro di Capovento',requires:0,
 teaser:'Due capitani hanno seguito la luce giusta. Perché hanno rischiato il naufragio?',
 intro:'Alle tre ti sveglia la sirena del porto. Dalla finestra vedi due traghetti virare verso la scogliera. I motori si fermano appena in tempo.\n«Due lampi e una pausa. Ho seguito il vostro segnale», insiste un capitano alla radio. Il guardiano ti tende il binocolo. Il faro funziona.\nIn lontananza risponde una terza sirena. Sta arrivando un’altra nave.',
 goal:'Scopri quale luce hanno seguito i due capitani. Devi dire alla prossima nave di cosa diffidare.',
 mystery:true,people:[],truth:2,scenes:[
 {title:'La luce invisibile',scene:'In cima alla torre il cielo è limpido. Ma dalla ringhiera non riesci a vedere neppure i tetti del porto. Nel registro del guardiano una goccia di pioggia ha cancellato una parola.',after:'Scendi fino al molo e alzi gli occhi. Da quaggiù la cima della torre è scomparsa. Eppure nella cala due lampi tagliano il buio.',lead:'Prendi il canotto e segui la luce lungo la costa.'},
 {title:'La stella che ondeggia',scene:'Spegni il motore. Due lampi, una pausa. La luce sale e scende, ma rimane sempre davanti alla stessa roccia. Senti una catena tendersi sotto di te.',after:'La luce si alza a ogni onda. Ora distingui una piccola imbarcazione da pesca. A bordo non risponde nessuno.',lead:'Sali a bordo per capire come si ripete il segnale.'},
 {title:'Due lampi e una pausa',scene:'Un ticchettio regolare viene dalla prua. Dietro una lastra di vetro una vecchia ruota dentata continua a girare. Sulla cassa leggi un’istruzione scolorita.',after:'Blocchi la ruota. La luce diventa fissa. «Dove sono finiti i lampi?» chiede una voce alla radio.',lead:'Il terzo capitano è in ascolto. Ora puoi spiegargli quello che ha visto.'}],
 chapters:[
 chap('Il registro','«Ore 03:00. Banco di ___ fra il mare e la lanterna. Costa invisibile dall’alto.»','nebbia','Una nube molto bassa.',[
 '+Dal mare la luce della torre è invisibile.','−Il vento ha rotto il vetro della cucina.']),
 chap('La cala','La catena scende da una prua e termina sul fondale, dove una pesante ___ tiene ferma la barca.','ancora','Si cala in mare per fermare un’imbarcazione.',[
 '−La vernice dello scafo era verde prima dell’ultima estate.','+La luce oscilla a filo d’acqua seguendo le onde.']),
 chap('La barca','«Prima di sostituire la lampadina, spegnere la ___ e fermare la griglia rotante.»','lampada','La accendi per illuminare.',[
 '+La griglia lascia passare due lampi a ogni giro, proprio come il faro.','−Una rete è ripiegata sul fondo della barca.'])],
 answers:['Le due navi hanno perso il timone','La luce del faro si è spenta','Una barca ha imitato il faro'],
 big:'La vera lanterna era nascosta. Quella che i capitani vedevano si muoveva con le onde e aveva lo stesso ritmo.',
 end:'«Fermi i motori. Quella luce è troppo bassa.» Nel silenzio senti la terza nave gettare l’ancora.\nAll’alba un pescatore torna alla sua barca. Aveva montato la griglia per attirare i calamari. Rimettete in moto la ruota. Solo contando i lampi insieme a te capisce di aver costruito un secondo faro.'},
 {title:'La collana del secondo atto',cover:'castello',place:'Teatro delle ombre',
 teaser:'Una collana sparisce durante un assolo. Qualcuno vuole impedire l’asta di mezzanotte.',
 intro:'Alla prima del Teatro delle ombre ti affidano la custodia di una collana di rubini. A mezzanotte verrà venduta per salvare il teatro.\nLa chiudi nel camerino. Durante l’assolo senti una corda spezzarsi. Nello specchio del corridoio vedi la porta del camerino richiudersi.\nSul cuscino è rimasto solo un nastro. Sul palco la cantante aspetta il suo gioiello.',
 goal:'Tre persone hanno una copia della chiave. Ritrova la collana e scopri perché qualcuno ha rischiato di far saltare l’asta.',
 people:[['Iris','Scenografa','maga_stelle'],['Milo','Violinista','bardo'],['Lia','Costumista','giardiniera_lunare']],truth:0,reason:1,
 voices:['Ho passato l’intervallo a ritoccare la cornice dello specchio. Non ho mai toccato il gioiello.','Una corda mi ha tagliato il dito. Lia era accanto a me e me l’ha fasciato.','Ho notato un difetto sulla pietra. L’ho detto al direttore, ma il catalogo era già in stampa.'],
 scenes:[
 {title:'Polvere sul velluto',scene:'Sotto le luci di scena il nastro scintilla. Lia stacca una scaglia dal nodo e te la posa sul palmo. «Questa non viene dalla collana.»',after:'Sul retro del nastro trovi la stessa colla appiccicosa della cornice di Iris. Dal palco qualcuno chiama il medico.',lead:'Raggiungi Milo. La corda si è spezzata proprio mentre si chiudeva la porta.'},
 {title:'La nota interrotta',scene:'Il tecnico ha registrato tutto lo spettacolo. «Dimmi quale strumento vuoi sentire e isolo la traccia.» Sullo schermo riconosci Milo in primo piano.',after:'Fermi il video sullo schiocco della corda. Nello specchio alle spalle di Milo si vede anche Lia, già china sulla sua mano.',lead:'In fondo al fotogramma, la porta del laboratorio è aperta. Sul tavolo brilla qualcosa.'},
 {title:'La pietra scheggiata',scene:'Nel laboratorio trovi la collana sotto una cornice. Accanto c’è il catalogo dell’asta. La didascalia promette un gioiello «senza alcun difetto». Dalla tasca del grembiule di Iris spunta un angolo di carta lucida.',after:'È un ritratto di famiglia. Una bambina indica la scheggiatura sul rubino che sua madre porta al collo. Riconosci il sorriso di Iris.',lead:'Confronta la dedica sul retro con l’elenco dei lotti in vendita.'}],
 chapters:[
 chap('La quinta','La scaglia sembra metallo prezioso. È una foglia d’___ sottile come un velo.','oro','Metallo prezioso di colore giallo.',[
 '+Quel pomeriggio soltanto Iris ha usato foglia dorata e colla fresca.','−Milo porta un anello dorato.']),
 chap('Il golfo mistico','«Cerca lo strumento che Milo tiene fra il mento e la spalla. È il primo ___ dell’orchestra.»','violino','Uno strumento ad arco con quattro corde.',[
 '−La custodia si chiude con due lucchetti.','+La ripresa continua mostra Milo e Lia sul palco dal momento in cui chiudi il camerino fino al furto.']),
 chap('Il laboratorio','Sul bordo bianco leggi il nome dello studio che ha scattato la ___ .','fotografia','Un’immagine ottenuta con uno scatto.',[
 '+«A Iris, perché un giorno ti torni la mia collana. Al teatro l’ho solo prestata. Mamma.» La scheggiatura coincide.','−Il fotografo firmava sempre con la penna verde.'])],
 motives:['Chiedere un riscatto','Impedire che vendessero il gioiello di sua madre','Cambiare il costume della cantante'],
 big:'Due persone compaiono nella ripresa. La colla riconduce al laboratorio. La dedica e il rubino raccontano a chi apparteneva la collana.',
 end:'Iris chiude le dita intorno alla foto. «Mi chiedevano una ricevuta. Io avevo solo questa.» Aveva aperto il camerino con la propria chiave e sciolto il nodo con le mani ancora sporche di colla.\nL’asta viene sospesa. Nell’archivio, alla voce “prestiti”, il direttore trova la firma della madre di Iris. Quando si alza il sipario è Iris, dalla prima fila, a indossare la collana.'}]
const customPlaces=['Un museo di notte','Un treno per Venezia','Una villa sul lago','Un circo','Una nave da crociera','Un castello in montagna']
function localCase(i){
 const files=[
  {
   title:'Il nome cancellato',cover:'carta_detective',
   people:[['Adele','Archivista','bibliotecaria'],['Neri','Custode','cavaliere_lunare'],['Elio','Direttore','cartografo']],
   intro:'All’inaugurazione della sala delle meteoriti si alza un grido. Accorri alla teca. Sotto il vetro c’è ancora la pietra più preziosa, ma al posto della targa trovi un biglietto. «Avete dimenticato chi l’ha trovata».',
   goal:'Scopri chi ha tolto la targa e quale nome voleva far incidere.',
   voices:['«Da piccola mi addormentavo ascoltando la storia di quella notte.»','«Accompagnavo Elio sul palco. Era emozionatissimo.»','«Ho letto il nome del professor Riva davanti a tutti.»'],
   scenes:[
    {title:'Un furto a rovescio',scene:'Torni con la mente a pochi istanti prima del grido. All’inizio dell’applauso la targa era ancora al suo posto. Ti fai dare la registrazione della serata.',after:'Rivedi la diretta della cerimonia. Per tutta la durata dell’applauso due delle tre persone con la chiave sono sul palco.',lead:'Sul retro del biglietto trovi il numero di un fascicolo. Cercalo in archivio.'},
    {title:'La prima a trovarla',scene:'Il fascicolo contiene un ritaglio di giornale. Il professor Riva sorride accanto alla pietra già ripulita. Sotto la foto spunta un foglio piegato in otto.',after:'Una croce segna il punto in cui la pietra è caduta. Accanto, una firma e una data di due giorni prima della scoperta ufficiale.',lead:'Confronta la firma con la dedica sul retro del foglio.'}
   ],
   chapters:[
    chap('La sala delle meteoriti','Digiti il titolo per cercare il filmato. «Una notte al ___, fra statue e stelle cadenti».','museo','Un edificio dove si espongono opere e reperti.',[
     '+Durante la scomparsa della targa la diretta inquadra Neri ed Elio sul palco.','−Il presentatore porta un papillon di velluto.']),
    chap('L’archivio','Sul foglio riconosci il fiume e le strade della valle. È una ___ dei luoghi di ritrovamento.','mappa','Si consulta per orientarsi e ha una legenda.',[
     '−Il giornale costava cento lire.','+«Ho trovato la pietra qui. Bianca Mori». Sul retro leggi «Ad Adele, la mia bambina. Mamma».'])
   ],
   motives:['Far riconoscere la scoperta alla madre','Vendere l’ottone della targa','Far annullare la mostra'],
   big:'Due chiavi erano sul palco. Chi è cresciuto sentendo raccontare la scoperta da Bianca?',
   end:'Adele ti restituisce la targa. Sua madre Bianca aveva trovato la meteorite e l’aveva portata a Riva per farla studiare. Sul nuovo ottone, accanto al nome del professore, ora si legge «Ritrovata da Bianca Mori».'
  },
  {
   title:'Lo scompartimento sette',cover:'carta_filo',
   people:[['Lia','Capotreno','viaggiatrice'],['Bruno','Fotografo','cartografo'],['Teo','Giurato','bardo']],
   intro:'Viaggi verso Venezia con la giuria del concorso «Dal finestrino». Manca un’ora alla premiazione quando la foto vincitrice sparisce dalla cornice. Sul vetro è rimasto un cerchio di pennarello rosso.',
   goal:'Ritrova la foto e capisci perché qualcuno ha cerchiato un dettaglio.',
   voices:['«Ho fatto un annuncio insieme a Teo. La linea era quella di sempre.»','«Lo scatto è mio. L’ho fatto ieri dal posto 7, come da regolamento.»','«Ho visto un passeggero disegnare quel cerchio. Poi sono andato in cabina.»'],
   scenes:[
    {title:'Il cerchio rosso',scene:'La cornice è appesa accanto al posto 7. Una passeggera ti mostra un video girato durante l’annuncio. All’inizio la foto è lì, alla fine resta solo il vetro.',after:'Nel riflesso del vetro riconosci un polsino a righe mentre una mano sfila la foto. Un angolo della stampa spunta da sotto il sedile.',lead:'Recupera la stampa e rimettila dietro il vetro.'},
    {title:'Un ponte di troppo',scene:'Il cerchio incornicia un ponte sospeso. Sulla trave si legge «Valnera». Per verificare il racconto di Bruno cerchi il percorso del viaggio di ieri.',after:'Segui con il dito il tracciato fino alla laguna. La linea di Valnera si stacca molto prima e corre dall’altra parte dei monti.',lead:'Ripensa alla regola del concorso e al polsino nel video.'}
   ],
   chapters:[
    chap('Il posto 7','Nel video si sente Lia al microfono. «Il nostro ___ entrerà in stazione al binario tre».','treno','Una locomotiva con una fila di carrozze.',[
     '+Nel video il polsino di chi sfila la foto è a righe. Solo Bruno porta una camicia a righe.','−La maniglia del finestrino è stata appena lucidata.']),
    chap('Il corridoio','Nel registro leggi «Venezia, binario tre». È la ___ di arrivo.','stazione','Qui si comprano i biglietti e si aspettano i convogli.',[
     '−Il posto 7 è prenotato anche per il ritorno.','+Il convoglio di ieri non passava per Valnera. Per concorrere bisognava scattare la foto durante quel viaggio.'])
   ],
   motives:['Nascondere uno scatto fuori concorso','Conservare un ricordo di Venezia','Impedire al pubblico di copiare la foto'],
   big:'Chi indossa le righe ha visto il cerchio e ha capito cosa provava quel ponte.',
   end:'Bruno ammette di aver usato una vecchia foto di Valnera. Appena un passeggero ha cerchiato il ponte, ha sfilato la stampa per evitare la squalifica. A Venezia vince una foto meno spettacolare. Due bambini disegnano i baffi al proprio riflesso sul vetro.'
  },
  {
   title:'La villa chiusa',cover:'avventura',
   people:[['Eva','Giardiniera','giardiniera_lunare'],['Lupo','Barcaiolo','pirata_cielo'],['Silvio','Proprietario','cartografo']],
   intro:'Torni alla villa dove passavi le estati da bambino. Stamattina una catena chiude il cancello del sentiero e dieci famiglie aspettano fuori. Al posto del cartello del Comune qualcuno ha appeso «Spiaggia privata».',
   goal:'Scopri chi ha chiuso il sentiero e se aveva il diritto di farlo.',
   voices:['«Stavo aiutando Lupo a calare la barca. Il cancello era aperto.»','«Ho filmato Eva al varo. Poi abbiamo sentito il rumore della catena.»','«Il sentiero è mio da sempre. Chiedetelo pure al Comune.»'],
   scenes:[
    {title:'Dall’altra riva',scene:'Lupo ti passa il telefono. Appena prima del rumore metallico, la ripresa si sposta verso la villa. Ingrandisci il riflesso nella vetrata del portico.',after:'Nel vetro si vede una persona in vestaglia che stringe la catena. Sul cartello privato riconosci il marchio di un’agenzia immobiliare.',lead:'Porta il numero della particella al Comune e chiedi di vedere i confini.'},
    {title:'La striscia bianca',scene:'L’impiegata apre un registro. La proprietà della villa è colorata in verde, ma fra i cipressi corre una sottile striscia bianca. Qualcuno ha chiesto una copia ieri.',after:'La striscia bianca corre tutta fuori dalla linea rossa. È un passaggio pubblico. Alla richiesta di Silvio è ancora spillata una bozza dell’annuncio di vendita.',lead:'Leggi quale vantaggio il venditore promette a chi comprerà la villa.'}
   ],
   chapters:[
    chap('Il pontile','Eva trattiene la cima mentre la barca scivola nel ___, lo specchio d’acqua dolce fra i monti.','lago','Un bacino d’acqua circondato da terra.',[
     '+Nel video Silvio chiude il cancello in vestaglia, mentre Eva e Lupo sono al pontile.','−La barca ha ricevuto una seconda mano di vernice.']),
    chap('L’ufficio del catasto','Fra due appezzamenti corre una linea rossa. Secondo la legenda segna il ___ della proprietà.','confine','Una linea che separa due territori.',[
     '−Il registro contiene anche un vecchio disegno del pontile.','+Il passaggio è pubblico. Nell’annuncio Silvio chiede trentamila euro in più per «accesso esclusivo alla spiaggia».'])
   ],
   motives:['Alzare il prezzo di vendita della villa','Proteggere le aiuole dal passaggio','Riservare la spiaggia a una festa'],
   big:'Chi ha chiuso il cancello sapeva già che il sentiero era pubblico. Quanto valeva far credere il contrario?',
   end:'Silvio aveva chiuso il passaggio per mostrare ai compratori una spiaggia tutta loro. Davanti al documento del Comune corregge l’annuncio e apre il lucchetto. La prima a passare è una bambina con un salvagente più largo del cancello.'
  },
  {
   title:'Il biglietto strappato',cover:'lanterne',
   people:[['Mina','Acrobata','maga_stelle'],['Piero','Cassiere','monaco'],['Otto','Clown','bardo']],
   intro:'Alla prima dello spettacolo ti chiamano in platea. Sei persone hanno lo stesso posto in prima fila, l’A1. Ognuna stringe metà di un biglietto autentico e giura di averlo ricevuto in regalo.',
   goal:'Trova chi ha distribuito i sei mezzi biglietti e dove devono sedersi gli ospiti.',
   voices:['«Quando ero piccola guardavo le prove da un buco nel telo.»','«Otto mi aiutava a contare l’incasso. Quei tagliandi vengono dal blocco degli artisti.»','«Se avessi voluto fare uno scherzo, avrei scelto un posto in pista!»'],
   scenes:[
    {title:'Sei volte A1',scene:'Chiedi agli ospiti di appoggiare i biglietti sul banco. I bordi sono strappati tutti nello stesso punto, subito dopo l’uno. Per terra trovi una scia di coriandoli dello stesso colore.',after:'Accanto al baule degli attrezzi di scena trovi sei strisce di carta. Un bambino riconosce il costume di chi gli ha regalato il biglietto.',lead:'Ricomponi le sei strisce di carta sul coperchio del baule.'},
    {title:'L’ultima cifra',scene:'Le metà mancanti riportano sei cifre diverse, da zero a cinque. Adesso hai i posti da A10 ad A15. Sul blocchetto che usano gli artisti per invitare gli amici leggi «Esclusi i posti degli sponsor».',after:'I sei posti sono nel palco d’onore, riservato agli sponsor. Sotto il disegno trovi una lettera della scuola del quartiere firmata da sei bambini.',lead:'Leggi la promessa scritta in fondo alla lettera e guarda chi aspetta in platea.'}
   ],
   chapters:[
    chap('Dietro il tendone','La scia finisce sotto una piccola ___ da campeggio, con il telo a righe e quattro picchetti.','tenda','Un riparo di tela per dormire all’aperto.',[
     '+Tutti e sei ricordano la donna che scendeva dai nastri rossi. Solo Mina si esibisce ai nastri.','−Il baule viaggia su quattro ruote.']),
    chap('Il baule di scena','Sul disegno della platea la A indica la prima ___ di poltrone, da sinistra a destra.','fila','Una serie di sedili uno accanto all’altro.',[
     '−La pista ha un diametro di tredici metri.','+Gli sponsor hanno disdetto. Ai sei bambini della scuola in platea qualcuno ha scritto «Stasera vedrete lo spettacolo dal palco d’onore».'])
   ],
   motives:['Regalare i posti degli sponsor ai bambini','Rivendere sei volte lo stesso posto','Far saltare il numero di apertura'],
   big:'Chi scende dai nastri sa cosa vuol dire restare fuori. Solo i posti degli sponsor erano vietati agli ospiti degli artisti.',
   end:'Mina aveva strappato l’ultima cifra perché all’ingresso avrebbero respinto i bambini con i biglietti degli sponsor. Contava di sistemarli di persona dopo il primo numero. Il direttore li accompagna al palco. Quando Mina si lancia, sei paia di mani si alzano per prenderla.'
  },
  {
   title:'Buio a mezzanotte',cover:'orizzonte',
   people:[['Alma','Comandante','pilota'],['Dario','Biologo','cartografo'],['Remo','Pianista','bardo']],
   intro:'Sei sul ponte per il concerto di mezzanotte. Alla prima nota si spengono tutte le luci decorative. Le luci di sicurezza restano accese e, per trenta secondi, dal mare sale un bagliore azzurro.',
   goal:'Scopri chi ha programmato il buio e perché ha scelto quel momento.',
   voices:['«Dalla plancia ho controllato i motori. Tutto regolare.»','«Ho chiesto ai ragazzi di tenere gli occhi sulla scia.»','«Ho continuato a suonare. Pensavo fosse un effetto di scena.»'],
   scenes:[
    {title:'Trenta secondi esatti',scene:'Le lampadine si riaccendono tutte insieme. Il tecnico ti mostra la centralina del ponte. Qualcuno ha programmato una pausa di trenta secondi usando un tesserino di bordo.',after:'Il registro conserva il numero del tesserino e un orario preciso al secondo. Accanto al lettore trovi una goccia d’acqua salata e un appunto con due coordinate.',lead:'Porta le coordinate al laboratorio di bordo.'},
    {title:'Stelle nella scia',scene:'Su uno schermo scorrono le osservazioni dei ragazzi del corso di biologia. Una fascia azzurra attraversa la rotta proprio nel punto in cui si sono spente le luci.',after:'Agiti la provetta. Per un istante minuscoli organismi si accendono come stelle. Sotto la lampada del banco il bagliore è invisibile.',lead:'Controlla quale osservazione mancava ancora ai ragazzi del corso.'}
   ],
   chapters:[
    chap('Il ponte di poppa','Il lettore riconosce i tesserini di tutto l’equipaggio della ___ da crociera.','nave','Un grande mezzo di trasporto che salpa dal porto.',[
     '+La pausa è stata impostata con il tesserino 08. Il registro riporta la firma di Dario al ritiro e alla restituzione.','−Il tecnico ha sostituito una lampadina a prua ieri mattina.']),
    chap('Il laboratorio di bordo','Il tecnico ti indica un sottile tubo di vetro. «Il campione di quel tratto di mare è nella ___ numero otto».','provetta','Un piccolo recipiente cilindrico usato in laboratorio.',[
     '−Le provette sono numerate con inchiostro verde.','+Sul diario del corso leggi «Ultima occasione per vedere il plancton luminoso. A mezzanotte servono trenta secondi di buio».'])
   ],
   motives:['Mostrare ai ragazzi il plancton luminoso','Nascondere un guasto ai motori','Interrompere il concerto di Remo'],
   big:'Il tesserino identifica chi ha impostato la pausa. Confronta la sua durata con il diario del corso.',
   end:'Dario aveva calcolato l’istante in cui la scia avrebbe acceso il plancton. Voleva che i ragazzi vedessero il mare brillare almeno una volta. Si scusa con Remo per la sorpresa. «La prossima volta avvertimi» dice il pianista. «Ho il pezzo giusto».'
  },
  {
   title:'La campana muta',cover:'castello',
   people:[['Nora','Castellana','oracolo'],['Rocco','Campanaro','cavaliere_lunare'],['Aldo','Guida alpina','cartografo']],
   intro:'Al castello aspetti i dodici rintocchi che aprono la gara delle slitte. La corda si muove, la campana oscilla e dalla torre non arriva un suono. Qualcuno ha avvolto il battaglio in una sciarpa.',
   goal:'Trova chi ha zittito la campana prima di autorizzare la partenza.',
   voices:['«Ho letto i nomi dei concorrenti in cortile con Rocco.»','«Tiravo la corda dal basso. Un’ora fa il suono era perfetto.»','«Sono tornato dal passo. Ho cercato il giudice dappertutto.»'],
   scenes:[
    {title:'Una scala all’aperto',scene:'Il portone della torre è murato da anni. Si sale solo dalla scala esterna. Dopo la prova del suono una breve bufera ha imbiancato i gradini. Distingui una sola pista.',after:'Nelle impronte del ritorno manca un tassello triangolare sul tacco destro. Alla sciarpa è appuntato un pezzo di stoffa arancione con il numero quattro.',lead:'Vai alla partenza e confronta gli scarponi. Cerca poi il numero quattro lungo il percorso.'},
    {title:'La quarta bandierina',scene:'Il giudice ti mostra il tracciato. La quarta bandierina segna il punto in cui si attraversa il torrente. Dalla radio del posto di controllo arriva una voce spezzata.',after:'Un volontario ha raggiunto il ponte. Il vento ha strappato via la segnalazione arancione e una trave si è spezzata sotto il peso del ghiaccio.',lead:'Ricorda quale segnale avrebbe mandato le slitte verso il ponte.'}
   ],
   chapters:[
    chap('La torre','Sui gradini la ___ fresca ha conservato ogni dettaglio delle suole.','neve','Cade in fiocchi e imbianca i tetti.',[
     '+Solo lo scarpone destro di Aldo ha lo stesso tassello mancante dell’unica pista sulle scale.','−La sciarpa è lavorata a maglia con due fili di lana.']),
    chap('La partenza','«Posto quattro a partenza. Qui si rischia di finire in acqua. Non mandate nessuno sul ___ di legno!»','ponte','Una costruzione che permette di superare un fiume.',[
     '−Il percorso passa davanti a tre abeti centenari.','+Al punto quattro il ponte è pericolante. Per regolamento le slitte partono al primo rintocco, anche se la radio è guasta.'])
   ],
   motives:['Fermare la gara prima del ponte','Evitare di svegliare gli ospiti','Aiutare un concorrente in ritardo'],
   big:'Il tacco ti dice chi è salito. La stoffa arancione lega quella persona al tratto più pericoloso della gara.',
   end:'Aldo aveva visto cedere il ponte. Non riuscendo a trovare il giudice, era salito a bloccare il segnale di partenza. La gara riprende il giorno dopo su un percorso sicuro. Ogni slitta porta una sciarpa arancione.'
  }
 ]
 return {...files[i],place:customPlaces[i],truth:i%3,reason:0}
}
// Cindrime/Affinity · eco/saghe/eredita-del-corvo.json · episodio 1, lingue.it
const corvoId=9
const corvo=(()=>{
 const e={
  "titolo": "La caduta del Corvo",
  "intro": "Valdombra, 3 novembre. Alla mostra sulla piena del 1998 sparisce il registro delle autorizzazioni idrauliche. Nella teca resta una piuma nera. L'ispettore Elia Serra conosce bene quel registro: contiene il nome di suo padre, condannato all'epoca per aver ordinato l'apertura della diga. L'archivista Ada Riva gli chiede di non confondere ciò che è scritto con ciò che è accaduto.",
  "sospettati": [
    {
      "nome": "Dario Neri",
      "ruolo": "restauratore orgoglioso e indebitato"
    },
    {
      "nome": "Ada Riva",
      "ruolo": "archivista riservata e precisa"
    },
    {
      "nome": "Marta Lodi",
      "ruolo": "giornalista impaziente in cerca di uno scoop"
    },
    {
      "nome": "Bruno Valli",
      "ruolo": "presidente della fondazione, elegante e attento alla reputazione"
    }
  ],
  "colpevole": "Dario Neri",
  "movente": "Era pieno di debiti: un intermediario sconosciuto lo ha pagato per prendere il registro.",
  "moventiFalsi": [
    "Cercava la fama: voleva il ritorno del Corvo su tutti i giornali.",
    "Era furioso con la fondazione, che gli aveva tolto un incarico."
  ],
  "capitoli": [
    {
      "testo": "Alle 18:00 una fotografia di controllo mostra il registro nella teca; alle 18:12 la teca è vuota. Il vetro è intatto e la serratura non è forzata: qualcuno l'ha aperta con una chiave. Sul pavimento c'è una piuma nera, accanto a un ___ da parete caduto, fermo sulle 18:07. Ada impallidisce: la seconda chiave della teca è chiusa nel cassetto della sua scrivania.",
      "parola": "orologio",
      "aiuto": "Segna le ore",
      "indizi": [
        {
          "testo": "La serratura della teca non è forzata: è stata aperta con una chiave.",
          "vero": true
        },
        {
          "testo": "L'orologio caduto accanto alla piuma è fermo sulle 18:07, l'ora del furto.",
          "vero": false
        },
        {
          "testo": "La seconda chiave della teca è nel cassetto della scrivania di Ada.",
          "vero": false
        }
      ]
    },
    {
      "testo": "Ada mostra il registro degli accessi: dalle 18:00 alle 18:15 era nel cortile a firmare una consegna, ripresa senza interruzioni dalla telecamera esterna. Marta, la giornalista, alle 18:20 ha pubblicato online la foto della teca vuota, prima ancora che qualcuno desse l'allarme. Neri, il restauratore, dice di non essersi mosso dal laboratorio, e il lettore del badge gli dà ragione: nessuna uscita fra le 17:50 e le 18:30. Dalla sua ___ da lavoro spunta una ricevuta.",
      "parola": "borsa",
      "aiuto": "Si porta a mano e contiene gli attrezzi",
      "indizi": [
        {
          "testo": "Dalle 18:00 alle 18:15 Ada è ripresa senza interruzioni nel cortile, a firmare una consegna.",
          "vero": true
        },
        {
          "testo": "Marta ha pubblicato la foto della teca vuota alle 18:20, prima che qualcuno desse l'allarme.",
          "vero": false
        },
        {
          "testo": "Il badge del laboratorio non registra uscite del restauratore fra le 17:50 e le 18:30.",
          "vero": false
        }
      ]
    },
    {
      "testo": "La ricevuta attesta il prestito della chiave della teca a Neri, una settimana fa, per sistemare il vetro: non risulta restituita. Marta mostra il messaggio da cui ha preso la foto: gliel'ha mandata un visitatore alle 18:19. La sua intervista a Valli è registrata per intero nello studio, dalle 17:58 alle 18:16. Il segretario della fondazione aggiunge che la settimana scorsa Valli ha fatto alzare l'assicurazione del registro. Nel laboratorio, su un ___ da lavoro, Serra vede carta assorbente ancora umida e un cartoncino con la sigla R17, la stessa del supporto del registro.",
      "parola": "tavolo",
      "aiuto": "Mobile con un piano su cui lavorare",
      "indizi": [
        {
          "testo": "La chiave della teca, prestata al restauratore una settimana fa, non è mai stata restituita.",
          "vero": true
        },
        {
          "testo": "Dalle 17:58 alle 18:16 Marta e Valli sono registrati nello studio, e la foto della teca l'ha mandata a Marta un visitatore.",
          "vero": true
        },
        {
          "testo": "La settimana scorsa Valli ha fatto alzare l'assicurazione del registro.",
          "vero": false
        }
      ]
    },
    {
      "testo": "Neri spiega che sul suo tavolo c'era una copia del registro da restaurare, con la stessa sigla. Ma il catalogo della mostra non registra copie, e la fotografia del mattino mostra la sigla R17 sul pezzo autentico. La seconda chiave di Ada è nel cassetto, in un plico sigillato a settembre: il sigillo è intatto. Il custode ricorda che il laboratorio ha una porta di servizio sul corridoio della sala, che si apre con una chiave e non registra i badge. Serra chiede di aprire il ___ di Neri.",
      "parola": "armadietto",
      "aiuto": "Mobiletto personale che si chiude a chiave",
      "indizi": [
        {
          "testo": "Il catalogo della mostra non registra nessuna copia del registro.",
          "vero": true
        },
        {
          "testo": "Sul tavolo del restauratore c'era soltanto una copia da restaurare, con la stessa sigla R17.",
          "vero": false
        },
        {
          "testo": "La seconda chiave di Ada è in un plico sigillato a settembre, con il sigillo intatto.",
          "vero": true
        },
        {
          "testo": "Il laboratorio ha una porta di servizio sul corridoio della sala, che non registra i badge.",
          "vero": true
        }
      ]
    },
    {
      "testo": "La telecamera del corridoio riprende, alle 18:04, una figura con il cappuccio che entra nella sala con una custodia rigida per documenti, ed esce alle 18:09. Il volto non si vede. Nel cortile, intanto, il furgone delle consegne riparte alle 18:15. Serra ingrandisce la fotografia del mattino: fra le pagine del registro si vede una vecchia ___ senza francobollo, con la scritta «controprova — R17».",
      "parola": "busta",
      "aiuto": "Involucro di carta per una lettera",
      "indizi": [
        {
          "testo": "Alle 18:04 una figura con il cappuccio entra nella sala con una custodia rigida per documenti, ed esce alle 18:09.",
          "vero": true
        },
        {
          "testo": "Il furgone delle consegne riparte dal cortile alle 18:15, subito dopo il furto.",
          "vero": false
        }
      ]
    },
    {
      "testo": "Nell'armadietto di Neri ci sono una custodia rigida chiusa con un lucchetto e una scatola di piume decorative uguali a quella della teca. In redazione, intanto, arriva una lettera firmata «Il Corvo» che rivendica il furto. Ada la osserva a lungo: nel fascicolo del 1998 la piuma del Corvo non era una piuma vera, ma un disegno fatto a ___.",
      "parola": "matita",
      "aiuto": "Strumento per scrivere con la mina di grafite",
      "indizi": [
        {
          "testo": "Nell'armadietto del restauratore c'è una scatola di piume decorative identiche a quella della teca.",
          "vero": true
        },
        {
          "testo": "Il furto è firmato «Il Corvo», come le denunce anonime del 1998.",
          "vero": false
        }
      ]
    }
  ],
  "finale": "Una chiave mai restituita, una porta di servizio che non registra i badge e una figura con la custodia rigida alle 18:04: per entrare nella sala non serviva passare dalla porta principale del laboratorio. La piuma vera è solo una firma presa in prestito.",
  "saga": {
    "titolo": "L’eredità del Corvo",
    "epilogo": "Nella custodia chiusa nell'armadietto c'è il registro, con la busta «controprova — R17» vuota fra le pagine. Neri ammette di essere stato pagato da un intermediario sconosciuto: era pieno di debiti. Alle 18:04 è uscito dalla porta di servizio del laboratorio, che non registra i badge, ha aperto la teca con la chiave mai restituita ed è rientrato alle 18:09. Viene arrestato. La piuma vera è una messinscena: nel 1998 il Corvo la disegnava a matita. Restano aperti due misteri: la sigla R17 e la busta vuota."
  }
}
 const portraits=['alchimista','bibliotecaria','viaggiatrice','cartografo']
 const titles=['La teca vuota','Gli alibi','La ricevuta','La porta di servizio','La fotografia','La firma del Corvo']
 const places=['La mostra','Il registro degli accessi','Il laboratorio','Il corridoio','La telecamera','La redazione']
 // La frase con la lacuna va sul foglio, il resto segue l’ordine originale.
 const chapters=e.capitoli.map((p,i)=>{
  const at=p.testo.indexOf('___'),left=p.testo.lastIndexOf('. ',at)+2,right=p.testo.indexOf('. ',at)
  const cut=left===1?0:left,end=right<0?p.testo.length:right+1
  return {place:places[i],before:p.testo.slice(0,cut).trim(),text:p.testo.slice(cut,end),after:p.testo.slice(end).trim(),word:p.parola,hint:p.aiuto,
   clues:p.indizi.map(a=>({true:a.vero,text:a.testo}))}
 })
 const scenes=chapters.map((p,i)=>({title:titles[i],scene:p.before,after:p.after,lead:''}))
 return {catalog:true,cover:'arte/corvo-copertina.jpg',background:'arte/corvo-sfondo.jpg',series:e.saga.titolo,title:e.titolo,
  place:e.saga.titolo+' · Episodio 1',intro:e.intro.replace(' L’ispettore','\nL’ispettore').replace(" L'ispettore","\nL'ispettore").replace(" L'archivista","\nL'archivista"),
  teaser:e.intro.split('. ').slice(0,3).join('. ')+'.',goal:'Aiuta Elia Serra a scoprire chi ha preso il registro e per quale motivo.',
  people:e.sospettati.map((p,i)=>[p.nome,p.ruolo,portraits[i]]),truth:e.sospettati.findIndex(p=>p.nome===e.colpevole),
  motives:[e.moventiFalsi[0],e.movente,e.moventiFalsi[1]],reason:1,chapters,scenes,big:e.finale,end:e.saga.epilogo}
})()
const getCase=i=>i===corvoId?corvo:i<cases.length?cases[i]:localCase(i-cases.length)
const makeCase=i=>({i,n:0,phase:'read',clues:{},dismissed:[],aids:{},attempts:[],revealed:false})
const book=(t,pic,flag=false)=>'<span class="mo-book" style="--art:url('+img(pic)+')"><b>'+esc(t)+'</b>'+(flag?'<i></i>':'')+'</span>'
const volume=(t,pic,d,action,flag=false)=>'<button class="mo-volume" data-volume="'+action+'">'+book(t,pic,flag)+'<small>'+esc(d)+'</small></button>'
function openFile(m,i,replay=false){
 const parked=m.parked??={}
 if(m.current?.i===i&&(!replay||m.current.phase!=='end'))return m.current
 if(m.current&&m.current.phase!=='end')parked[m.current.i]=m.current
 m.current=parked[i]??makeCase(i)
 delete parked[i]
 return m.current
}
function startCase(i){
 const m=getState(),c=getCase(i)
 if(c.requires!=null&&!m.closed[c.requires])return pop('Episodio bloccato',tips('Concludi «'+getCase(c.requires).title+'» per accedere al prossimo episodio.'))
 openFile(m,i,true);stamp('case',i);go('indagine')
}
function badge(t,pic,label,details,cta,callback){
 return '<div class="mo-feature"><div class="mo-ftext"><p class="kicker">'+esc(label)+'</p><h1>'+esc(t)+'</h1><p>'+esc(details)+'</p>'+btn(cta,callback,'primary','book')+'</div>'+book(t,pic,true)+'</div>'
}
route('detective','Detective','Storie',()=>{
 const m=getState(),d=m.current?.phase!=='end'?m.current:null
 const featured=d?.i??corvoId,c=getCase(featured)
 const ids=unique([0,1,2,...Object.keys(m.parked||{}).map(Number),...Object.keys(m.closed).map(Number)]).filter(i=>i!==featured&&i!==corvoId)
 const shelf=list=>'<div class="mo-shelf">'+list.map(i=>{
  const c=getCase(i),locked=c.requires!=null&&!m.closed[c.requires]
  return volume(c.title,c.cover,m.parked?.[i]?'Riprendi':m.closed[i]?'Letto':locked?'Dopo il codice sparito':c.mystery?'Mistero':c.chapters.length+' capitoli',i)
 }).join('')+'</div>'
 const read=ids.filter(i=>m.closed[i]),fresh=ids.filter(i=>!m.closed[i])
 draw('Detective',badge(c.title,c.cover,d?'In corso':c.series||'Dall’archivio',d&&d.hasReadPrologue?'Capitolo '+(d.n+1)+' · '+c.scenes[d.n].title:c.teaser||c.goal,d?'Riprendi':m.closed[featured]?'Riapri il caso':'Apri il caso',()=>startCase(featured))+
 (featured!==corvoId?row(corvo.title,corvo.series+(m.parked?.[corvoId]?' · Riprendi':' · Episodio 1'),()=>startCase(corvoId),corvo.cover):'')+
 (fresh.length?sub('Fascicoli di prova')+shelf(fresh):'')+(read.length?sub('Archivio')+shelf(read):'')+
 row('Una nuova indagine','Scegli una delle sei ambientazioni','nuovo-caso','edit'),{bg:c.background||'sfondi/scena_passaporto.webp'})
 bind('.mo-feature h1,.mo-feature .mo-book','click',()=>startCase(featured))
 bind('[data-volume]','click',e=>startCase(+e.currentTarget.dataset.volume))
})
route('nuovo-caso','Un nuovo caso','Storie',()=>{
 draw('Una nuova indagine',head('Racconti di Surrexi','Dove si svolge?','Sei fascicoli preparati per questa edizione.',bg('carta_detective'))+customPlaces.map((t,i)=>row(t,localCase(i).title,()=>startCase(i+cases.length),bg(localCase(i).cover))).join(''),{bg:'sfondi/scena_passaporto.webp'})
})
const norm=s=>s.trim().toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g,'')
route('indagine','Il fascicolo','Storie',()=>{
 const m=getState(),direct=location.hash==='#indagine?corvo'
 const d=direct?openFile(m,corvoId):m.current??=makeCase(corvoId),c=getCase(d.i),part=c.chapters[d.n],key=j=>d.n+'-'+j
 stamp('case',d.i)
 const all=c.chapters.flatMap((p,i)=>p.clues.map((a,j)=>({...a,choice:d.clues[i+'-'+j]})))
 const correct=all.filter(a=>a.choice===a.true).length,perfect=correct===all.length
 const update=(reset=false)=>{save();refresh();if(reset)document.querySelector('#content').scrollTop=0}
 const setPhase=s=>{d.phase=s;update(true)}
 function done(){
  const score=c.chapters.reduce((sum,_,i)=>sum+(d.aids[i]?2:4),0)+correct*2+(d.accused===c.truth?20:0)+(c.motives&&c.reason===d.reason?10:0)
  d.reward=award('fascicolo-'+d.i,score,0)?score:0
  m.closed[d.i]={ok:d.accused===c.truth,score}
  fx(d.accused===c.truth?'win':'star');setPhase('end')
 }
 function reveal(){
  d.revealed=true;d.draft='';fx('star');update(true)
 }
 function guess(){
  const w=norm(document.getElementById('mo-word').value)
  if(!w)return toast('Scrivi la parola mancante.')
  const aliases={fotografia:['foto'],mappa:['cartina','carta'],confine:['limite','perimetro'],luna:['mezzaluna'],fila:['riga'],lettera:['missiva'],lampada:['luce'],stazione:['fermata']}
  if(w===norm(part.word)||aliases[part.word]?.includes(w))return reveal()
  if(!d.attempts.includes(w)){d.attempts.push(w);d.attempts=d.attempts.slice(-12)}
  save();fx('error');document.querySelector('#mo-message').textContent='«'+w+'» non completa la frase. Riprova.'
  document.getElementById('mo-word').select()
 }
 const scene=c.scenes[d.n],opening=!d.hasReadPrologue&&d.phase!=='end'
 const prose=(s,cls='')=>!s?'':'<div class="mo-prose '+cls+'">'+s.split('\n').map(t=>'<p>'+esc(t)+'</p>').join('')+'</div>'
 const mission=()=>'<div class="mo-mission"><span class="kicker">Il tuo incarico</span><p>'+esc(c.goal)+'</p></div>'
 const line=i=>{const s=c.voices[i];return s.startsWith('«')?s:'«'+s+'»'}
 const statement=i=>{
  if(!c.catalog)return prose(line(i),'mo-quote')
  const [name,role]=c.people[i],surname=name.split(' ').pop()
  const records=c.chapters.slice(0,d.n+Number(d.revealed)).flatMap(p=>p.clues)
   .filter(a=>[surname,name.split(' ')[0],role.split(' ')[0]].some(word=>a.text.includes(word)))
  return '<div class="stack">'+prose(role)+(records.length?'<div class="kicker">Indizi da valutare</div>'+records.map(a=>tips(a.text)).join(''):'')+'</div>'
 }
 function followup(i){
  if(d.i!==0||d.phase==='end')return ''
  const entries=[
   [1,'Era troppo buio per riconoscere qualcuno?','Sì, ma ho sentito passare un mazzo di chiavi. Poi una chiave è caduta e qualcuno ha imprecato vicino alla porta.'],
   [2,'Come spieghi la macchia blu sullo stivale?','La macchia? Sarà vecchia. Te l’ho detto, dalla guardiola non mi sono mosso.'],
   [0,'Chi ha chiuso i cancelli stasera?','Il custode, come sempre. Strano però. Quando sono salito con l’elettricista, la guardiola era vuota.']
  ]
  const [chapter,q,a]=entries[i]
  return d.n>chapter||(d.n===chapter&&d.revealed)?section('Chiedi ancora',q,prose('«'+a+'»')):''
 }
 const statementButton=i=>btn(d.dismissed.includes(i)?'Riammetti tra i sospettati':'Escludi dai sospetti',()=>{
  d.dismissed=d.dismissed.includes(i)?d.dismissed.filter(k=>k!==i):d.dismissed.concat(i)
  update();document.querySelector('[data-who="'+i+'"]')?.focus({preventScroll:true})
 },'soft',d.dismissed.includes(i)?'plus':'close')
 function interview(i,fromBook=false){
  const [name,role,pic]=c.people[i]
  pop(c.catalog?name:name+' · '+role,'<div class="mo-witness"><img alt="" src="'+img(suspectImg(pic))+'">'+statement(i)+'</div>'+followup(i)+
   (d.phase==='end'?'':tips('Puoi cambiare idea in qualsiasi momento prima della conclusione.')+statementButton(i))+
   btn(fromBook?'Torna al quaderno':'Torna al caso',fromBook?journal:closePop,'ghost'))
 }
 const resolved=(p,ok)=>esc(p.text).replace('___',ok?'<b>'+esc(p.word)+'</b>':'<b class="mo-under" aria-label="parola mancante">　　　　</b>').replace(/ (\.|,)/g,'$1')
 const recap=(p,i)=>{
  const s=c.scenes[i],known=i<d.n||d.revealed||d.phase!=='read'
  return section(num(i+1)+' · '+s.title,p.place,prose(s.scene)+'<p class="mo-fragment">'+resolved(p,known)+'</p>'+(!known&&c.catalog?prose(s.after):'')+
   (known?prose(s.after)+p.clues.map((a,j)=>{const v=d.clues[i+'-'+j];return tips((v==null?'Da valutare':v?'Tenuto':'Scartato')+' · '+a.text)}).join('')+(s.lead?tips(s.lead):''):''))
 }
 function journal(){
  const pages=opening&&d.n===0&&!d.revealed?[]:c.chapters.slice(0,d.n+1)
  pop('Quaderno delle prove','<h3>'+esc(c.title)+'</h3>'+mission()+
   section('Prologo',c.place,prose(c.intro))+
   (pages.length?pages.map(recap).join(''):'')+
   (d.phase==='end'?section('Epilogo','La ricostruzione',prose(c.end)):'')+
   (c.mystery?'':sub(c.catalog?'I sospettati':'Le testimonianze')+c.people.map(([n,role,pic],i)=>row(n,role+(d.dismissed.includes(i)?' · Escluso':''),()=>interview(i,true),suspectImg(pic))).join(''))+
   btn('Riprendi',closePop))
 }
 const lineup=c.mystery?'':sub('I sospettati')+'<div class="mo-portraits'+(c.catalog?' mo-quartet':'')+'">'+c.people.map(([name,job,pic],i)=>'<button data-who="'+i+'" aria-pressed="'+d.dismissed.includes(i)+'" aria-label="'+esc(name+', '+job+(d.dismissed.includes(i)?', escluso':'')+(c.catalog?'. Apri il profilo':'. Leggi la testimonianza'))+'"><img alt="" src="'+img(suspectImg(pic))+'"><b>'+esc(name)+'</b><small>'+esc(d.dismissed.includes(i)?'Escluso':c.catalog?job.split(' ')[0]:job)+'</small></button>').join('')+'</div>'+tips(c.catalog?'Tocca un ritratto per consultare il profilo e gli indizi raccolti.':'Tocca un ritratto per leggere la testimonianza.')
 const title='<div class="mo-file"><div class="kicker">'+(opening?'Prologo':('Capitolo '+(d.n+1)+' di '+c.chapters.length))+'</div><h1>'+esc(opening?c.title:scene.title)+'</h1><p>'+esc(opening?c.place:part.place)+'</p><div class="mo-lens" aria-hidden="true"><div></div></div></div>'
 const sheet='<div class="mo-sheet"><div>'+(d.revealed?'Il frammento ricostruito':'Completa il frammento')+'</div><p>'+resolved(part,d.revealed)+'</p></div>'
 const notebook=()=>btn('Rileggi la storia',journal,'ghost','book')
 let html=''
 if(opening){
  const resume=d.n>0||d.revealed||d.attempts.length||d.draft||d.aids[0]
  html=title+prose(c.intro,'mo-opening')+mission()+
   btn(resume?'Riprendi l’indagine':'Inizia l’indagine',()=>{d.hasReadPrologue=true;update(true)},'primary','next')+lineup
 }else if(d.phase==='read'&&!d.revealed){
  const aids=d.aids[d.n]||0
  const aid=n=>()=>{d.aids[d.n]=aids|n;update()}
  html=title+prose(scene.scene)+sheet+(c.catalog?prose(scene.after):'')+
  '<div class="mo-entry"><input id="mo-word" class="field" placeholder="La parola mancante…" aria-label="Parola mancante" enterkeyhint="done" maxlength="35" autocomplete="off">'+btn('Prova',guess,'mini','send')+'</div><p class="small aqua" id="mo-message" role="status">'+(d.attempts.length?'Tentativi · '+esc(d.attempts.join(', ')):'Ricostruisci la frase per scoprire gli indizi.')+'</p>'+
  '<div class="mo-controls">'+btn('Aiuto',aids&1?null:aid(1),'mini','help')+btn('Iniziale',aids&2?null:aid(2),'mini','star')+btn('Svela',()=>pop('Svelare la parola?',tips('Questa tappa varrà due monete invece di quattro.')+btn('Svela',()=>{d.aids[d.n]=3;reveal()})),'mini','eye')+'</div>'+
  (aids&1?note('Suggerimento',part.hint):'')+(aids&2?tips('Inizia con «'+part.word[0].toUpperCase()+'» · '+part.word.length+' lettere'):'')+notebook()+lineup
 }else if(d.phase==='read'){
  const picked=part.clues.filter((_,j)=>d.clues[key(j)]!=null).length,last=d.n===c.chapters.length-1
  const choose=(j,val)=>()=>{d.clues[key(j)]=val;update()}
  html=title+(c.catalog?prose(scene.scene)+sheet+prose(scene.after):prose(scene.after)+sheet)+sub('Quali indizi contano?','<small class="gold">'+picked+' di '+part.clues.length+'</small>')+
  tips(c.catalog?'Tieni le prove attendibili. Scarta le deduzioni infondate e le false piste.':'Tieni ciò che aiuta a risolvere il caso. Scarta i dettagli irrilevanti.')+part.clues.map((a,j)=>{
   const val=d.clues[key(j)]
   return '<div class="mo-clue"><strong>'+num(j+1)+'</strong><div><p>'+esc(a.text)+'</p><div class="spread">'+(val==null?btn('Tieni',choose(j,true),'mini','check')+btn('Scarta',choose(j,false),'mini','close'):'<span class="'+(val?'aqua':'mo-rose')+'">'+ico(val?'check':'close',15)+(val?' Tenuto':' Scartato')+'</span>'+btn('Cambia',choose(j,null),'mini'))+'</div></div></div>'
  }).join('')+(picked===part.clues.length?prose(scene.lead,'mo-bridge'):'')+btn(last?'Unisci gli indizi':'Prosegui · '+c.chapters[d.n+1].place,picked!==part.clues.length?null:()=>{if(last)return setPhase('evidence');d.n++;d.attempts=[];d.revealed=false;update(true)},'primary next-chapter','next')
 }else if(d.phase==='evidence'){
  html=head('Il fascicolo',perfect?'Il filo che lega le prove':'Ricomponi i fatti',perfect?c.big:c.goal,bg(c.cover))+sub('Gli indizi che hai tenuto')+
  (all.filter(a=>a.choice).map(a=>'<div class="panel">'+esc(a.text)+'</div>').join('')||tips('Hai scartato tutti gli indizi. Puoi ancora consultarli qui sotto.'))+
  (all.some(a=>!a.choice)?section('Gli indizi scartati','Rileggili prima di decidere',all.filter(a=>!a.choice).map(a=>tips(a.text)).join('')):'')+
  btn('Concludi il caso',()=>setPhase('accuse'))+notebook()
 }else if(d.phase==='accuse'){
  html=head('L’ultima scelta',c.mystery?'Qual è la spiegazione?':'Chi è il colpevole?',c.mystery?'Hai una sola risposta.':c.catalog?'Confronta gli alibi con gli indizi raccolti.':'Confronta le dichiarazioni con le prove.',bg(c.cover))+
  (c.mystery?c.answers:c.people).map((person,i)=>row(c.mystery?person:person[0],c.mystery?'':person[1]+(d.dismissed.includes(i)?' · Escluso da te':'')+(c.catalog?'':' · '+line(i)),()=>{d.accused=i;if(c.mystery)return done();setPhase('motive')},c.mystery?'eye':suspectImg(person[2]))).join('')+btn('Rivedi le prove',()=>setPhase('evidence'),'soft')
 }else if(d.phase==='motive'){
  html=head('Il movente','Perché l’ha fatto?','Hai indicato '+c.people[d.accused][0]+'. Scegli il movente per confermare.',bg(c.cover))+c.motives.map((_,j)=>{const i=(j+(d.i>=3?1+((d.i-3)%3):0))%3;return row(c.motives[i],'',()=>{d.reason=i;done()},'help')}).join('')+btn('Cambia sospettato',()=>setPhase('accuse'),'soft')
 }else{
  const ok=d.accused===c.truth
  html=head('Epilogo',ok?(c.mystery?'Mistero risolto!':'Caso risolto!'):'La verità è un’altra',c.mystery?c.answers[c.truth]:'Le prove portano a '+c.people[c.truth][0]+'.',bg(c.cover))+
  prose(c.end,'mo-opening')+(c.mystery?'':note(c.reason===d.reason?'Movente corretto':'Il vero movente',c.motives[c.reason]))+
  note(correct+' di '+all.length+' indizi valutati bene',d.reward?'Hai ricevuto '+d.reward+' monete.':'Hai già ricevuto il premio del fascicolo.')+
  section('Ricostruzione','Distingui le prove dai dettagli irrilevanti',all.map(a=>tips((a.true?'Utile · ':'Irrilevante · ')+a.text)).join(''))+notebook()+
  (d.i===0?btn('Apri il secondo episodio',()=>startCase(1),'primary','book'):'')+btn('Un altro caso',()=>go('detective',{},true),'soft')
 }
 draw('Detective',html,{bg:c.background||'sfondi/scena_passaporto.webp',right:btn('Quaderno delle prove',journal,'round','book'),cls:'mo-root mo-folio'+(c.catalog?' mo-corvo':'')})
 bind('[data-who]','click',e=>interview(+e.currentTarget.dataset.who))
 const input=document.querySelector('#mo-word')
 if(input){
  input.value=d.draft||''
  input.oninput=()=>{d.draft=input.value}
  const keepDraft=()=>{if(d.draft!==undefined)save()}
  window.addEventListener('pagehide',keepDraft)
  onExit(()=>{window.removeEventListener('pagehide',keepDraft);keepDraft()})
 }
 bind('#mo-word','keydown',e=>{if(e.key==='Enter'){e.preventDefault();guess()}})
})

// Libri illustrati: i passi narrativi incorniciano l'enigma del catalogo, senza anticiparne la risposta.
const adventures=[
 {title:'Il sentiero di vetro',cover:'avventura',prize:'Rosa dei venti di vetro',price:0,chapter:'La riva immobile',
 prologue:'Sopra il lago corre una linea sottilissima. Sulla prima pietra è inciso il tuo nome. Qualcuno ha attraversato quella linea per venirti a cercare.',
 epilogue:'La luce corre nell’altra direzione. Sulla sponda di fronte, una bambina fa il tuo stesso gesto. Anni fa eri tu, con una mappa in tasca e il desiderio di tornare.',
 stops:[
 ['La prima pietra','mappa','Da una fessura emerge una carta piegata. Una mano ha tracciato una strada sopra l’acqua.','Se segui il segno con il dito, la riva lontana si avvicina.'],
 ['Il viandante','bussola','Un anziano ti posa sul palmo un disco di ottone. Il suo ago sembra impazzito.','L’ago punta sotto la superficie. Lì sotto è accesa una finestra.'],
 ['La casa sommersa','finestra','La casa sotto il lago ha una sola apertura illuminata. Qualcuno tira una tenda.','Dietro il vetro scorgi una ragazza identica a te. Ti mostra un disegno.'],
 ['Il disegno','ponte','Nel disegno, una via sottile unisce le due rive. Sposti il piede sul vuoto.','Un passo alla volta, un arco di vetro prende corpo. La ragazza batte le mani.'],
 ['L’ultimo passo','eco','Dall’altra riva una voce ripete il tuo nome. Pronunci il suo. È lo stesso.','Il vetro si accende al suono della tua voce. Nella mano rimane una piccola rosa dei venti.']]},
 {title:'La stazione delle nuvole',cover:'orizzonte',price:220,chapter:'Il biglietto di sola andata',prize:'Biglietto del vento',
 prologue:'Una stazione senza rotaie apre per un solo minuto all’alba. Il capostazione aspetta un passeggero che non scende da cento anni.',
 epilogue:'Il capostazione indossa il vecchio berretto. Sul primo sedile trova ad aspettarlo la figlia ormai anziana. Il viaggio rimandato può finalmente cominciare.',
 stops:[
 ['Binario zero','stazione','Sulla pensilina non compare nessuna città, solo un orario.','Alle cinque in punto un fischio arriva dal cielo.'],
 ['Il primo bagaglio','valigia','Un bagaglio cade lentamente dalle nuvole. Le iniziali sono quelle del capostazione.','Dentro c’è il berretto che indossava da giovane.'],
 ['Il messaggio','lettera','Nella fodera senti lo scricchiolio di un foglio chiuso con la cera.','«Torna a casa, papà. Ti aspetto in prima carrozza.»'],
 ['La corsa','treno','Una fila di finestrini illuminati si materializza sul binario.','Il capostazione ti porge il fischietto. Solo tu puoi dare il segnale.'],
 ['Il saluto','vento','A un tuo cenno le foglie del piazzale corrono verso il sole.','Le porte si spalancano. La destinazione adesso è visibile. Si chiama Casa.']]},
 {title:'L’orchestra scomparsa',cover:'anfiteatro',price:280,chapter:'Lo spartito vuoto',prize:'Chiave di cristallo',
 prologue:'Il pubblico è già seduto. Dal palco deserto arriva il colpo secco di una bacchetta e uno spartito senza note cade sulle tue ginocchia.',
 epilogue:'L’orchestra ha solo cambiato posto. Da ogni poltrona si alza una nota e tu riconosci finalmente la melodia. È la voce della città.',
 stops:[
 ['La prima corda','violino','Un archetto si alza nel buio all’altezza di una spalla.','Una corda vibra nella fila alle tue spalle.'],
 ['Un cuore di pelle','tamburo','Dal loggione arriva un battito perfetto, uno ogni due secondi.','La pelle tesa risponde al battito dei piedi del pubblico.'],
 ['Il fiato','tromba','Un riflesso d’ottone illumina il palco vuoto.','Qualcuno in platea intona la prima frase.'],
 ['I tasti','pianoforte','Una fila bianca e nera corre lungo il parapetto.','Lo spartito si riempie di piccoli nomi al posto delle note.'],
 ['Il gesto','orchestra','Ogni spettatore ha uno strumento sotto la poltrona. La bacchetta ora è tua.','Al tuo primo gesto tutta la sala respira insieme.']]},
 {title:'L’atlante delle isole',cover:'atlante',price:140,album:true,prize:'',chapter:'Isole del mondo',
 prologue:'Cinque enigmi di geografia. Scegli liberamente l’ordine delle tue scoperte.',epilogue:'Hai esplorato le cinque isole.',
 stops:['sicilia','sardegna','madagascar','islanda','cuba'].map((w,j)=>['Isola '+(j+1),w,'Una nuova tappa di geografia.','Una nuova isola sulla carta.'])}
]
const bookState=i=>getState().books[i]??={visited:[],solved:[],time:0}
const owned=i=>getState().owned.includes(i)
const nextBook=i=>adventures[i].stops.findIndex((_,j)=>!bookState(i).visited.includes(j))
function completeStop(i,j,solved){
 const b=adventures[i]
 if(!b||!b.stops[j]||(!owned(i)&&j!==0))return
 const s=bookState(i)
 if(!s.visited.includes(j))s.visited.push(j)
 if(solved&&!s.solved.includes(j))s.solved.push(j)
 s.time=Date.now();s.last=j;stamp('book',i)
}
function buy(i){
 const b=adventures[i]
 if(owned(i))return go('avventura-espansione',{i})
 const enough=S.coins>=b.price
 pop('Sblocca il volume',note(b.title,'Cinque '+(b.album?'enigmi':'tappe')+' · '+b.price+' monete di prova.')+
 tips('Hai '+S.coins+' monete. Il volume rimarrà in questa biblioteca sul dispositivo.')+
 (enough?btn('Conferma · '+b.price+' monete',()=>{if(owned(i)||S.coins<b.price)return;S.coins-=b.price;getState().owned.push(i);save();go('avventura-espansione',{i},true);fx('win')},'primary','book'):btn('Apri il negozio','negozio','primary','shop'))+btn('Annulla',closePop,'soft'))
}
function feature(){
 const m=getState(),b=m.bookmark,d=m.current
 if(b.kind==='cittadella')return badge('La Cittadella','cittadella','Avventura',m.step+' di 5 stelle accese','Riprendi','cittadella')
 if(b.kind==='world')return badge(worlds[b.key],worldArt[b.key],'Avventura','Mondo '+(b.key+1)+' · '+starCount(b.key)+' stelle','Riprendi',()=>go('mondo',{i:b.key}))
 if(b.kind==='book'||d?.phase==='end'){
  const i=b.kind==='book'?b.key:0,s=bookState(i),a=adventures[i]
  return badge(a.title,a.cover,s.visited.length?'In lettura':'Dalla biblioteca',s.visited.length+' tappe di '+a.stops.length,s.visited.length?'Riprendi':'Inizia',()=>go('avventura-espansione',{i}))
 }
 const c=getCase(d?.i??corvoId)
 return badge(c.title,c.cover,d?'In lettura':c.series||'Il caso della settimana',d?.hasReadPrologue?'Detective · Capitolo '+(d.n+1)+' di '+c.chapters.length:'Detective · Prologo',d?'Riprendi il caso':'Apri il caso',()=>startCase(d?.i??corvoId))
}
const openBooks=()=>bind('[data-volume]','click',e=>{const [type,id]=e.currentTarget.dataset.volume.split(':');if(type==='case')startCase(+id);else if(type==='cit')go('cittadella');else go('avventura-espansione',{i:+id})})
function library(){
 const m=getState(),d=m.current
 const volumes=unique([d?.i??corvoId,corvoId,...Object.keys(m.parked||{}).map(Number),...Object.keys(m.closed).map(Number)]).map(i=>{
  const c=getCase(i)
  return volume(c.title,c.cover,m.parked?.[i]?'Riprendi':m.closed[i]?'Completato':d?.i===i?(d.hasReadPrologue?'Cap. '+(d.n+1)+' di '+c.chapters.length:'Prologo'):'Da iniziare','case:'+i,d?.i===i&&d.phase!=='end')
 })
 for(const i of m.owned){const a=adventures[i],count=bookState(i).visited.length;volumes.push(volume(a.title,a.cover,count===a.stops.length?'Completato':count?count+' di '+a.stops.length:'Da iniziare','book:'+i,count>0&&count<a.stops.length))}
 volumes.push(volume('La Cittadella','cittadella',m.step+' di 5','cit:0',m.step>0&&m.step<5))
 return '<div class="mo-shelf">'+volumes.join('')+'</div>'
}
route('storie','Storie','Storie',()=>{
 draw('Storie',feature()+'<div class="grid">'+gateway('Detective','Sfoglia i casi','detective','carta_detective')+gateway('Avventura','Esplora i mondi','avventura','sfondi/scena_avventura.webp')+'</div>'+
 sub('La mia biblioteca',short('Tutte','espansioni'))+library()+
 row('Segnalibri','Ritrova le tue letture','ripresa-lettura','book')+row('Testimone bugiardo','Confronta le deposizioni','testimone-bugiardo','eye')+row('Espansioni da scoprire','Prova la prima tappa','espansioni','book')+row('Ricordi delle avventure','La tua collezione di viaggio','ricordi','gift')+row('Il diario di Surrexi','Leggi le sue pagine','diario','edit'),{bg:bg('atlante')})
 move();openBooks()
})
route('espansioni','Espansioni','Storie',()=>{
 draw('Espansioni',sub('La mia biblioteca')+library()+sub('Da scoprire')+(adventures.every((b,i)=>owned(i))?note('Scaffale completo','Tutti i volumi di questa edizione sono nella tua biblioteca.'):adventures.map((a,i)=>owned(i)?'':tile(a.title,(a.album?'Album':'Racconto')+' · '+a.price+' monete · Prova gratuita',()=>go('avventura-espansione',{i}),bg(a.cover))).join(''))+row('Ricordi delle avventure','Consulta gli oggetti ottenuti','ricordi','gem'))
 openBooks()
})
route('avventura-espansione','Percorso di lettura','Storie',p=>{
 const i=adventures[p.i]?+p.i:0,a=adventures[i],s=bookState(i),next=nextBook(i),full=owned(i),has=s.visited.length
 stamp('book',i)
 function epilogue(){pop('Epilogo',note(a.title,a.epilogue)+(!a.album?row(a.prize,'Guarda i ricordi','ricordi','gem'):'')+btn('Torna alla biblioteca','storie'))}
 function play(j){
  if(!full&&j>0)return buy(i)
  if(!a.album&&next>=0&&j>next)return toast('Completa prima la tappa '+(next+1)+'.')
  const [title,word,before]=a.stops[j]
  const begin=()=>sendGame(word,title,'avventura-espansione',{i,after:j},{kind:'book',key:i,k:j})
  pop(title,head(a.chapter,'Tappa '+(j+1),before,bg(a.cover))+btn('Gioca l’enigma',begin,'primary','play')+(!a.album?btn('Rivela e continua',()=>pop('Rivelare la soluzione?',tips('Esplorerai la tappa senza segnare l’enigma come risolto.')+btn('Continua',()=>{completeStop(i,j,false);go('avventura-espansione',{i,after:j,reveal:true},true)})+btn('Indietro',()=>play(j),'soft')),'ghost','eye'):''))
 }
 let html=head(a.album?'Album di enigmi':'Capitolo 1 · '+a.chapter,a.title,a.prologue,bg(a.cover))+
 '<div class="panel stack"><div class="spread"><b>'+has+' di '+a.stops.length+' tappe</b><span class="aqua small">'+s.solved.length+' risolte</span></div>'+bar(has,a.stops.length)+'</div>'
 if(!full)html+=btn('Sblocca · '+a.price+' monete',()=>buy(i),'primary','book')+btn(has?'Rigioca la prima tappa':'Prova la prima tappa gratuita',()=>play(0),'soft','play')
 else if(next>=0)html+=btn(has?'Continua la storia':'Inizia il viaggio',()=>play(next),'primary','play')
 else html+=btn('Rileggi il finale',epilogue,'primary','book')
 html+=a.stops.map(([t],j)=>{
  const locked=!full&&j>0||!a.album&&next>=0&&j>next
  return row(num(j+1)+' · '+t,s.solved.includes(j)?'Risolta · Rigioca':s.visited.includes(j)?'Esplorata · Riprova':locked?'Da sbloccare':'Da esplorare',()=>play(j),locked?'lock':s.solved.includes(j)?'check':'compass')
 }).join('')
 if(!a.album)html+=row(a.prize,next<0?'Aggiunto ai tuoi ricordi':'Esplora tutte le tappe per ottenere il ricordo','ricordi','gem')
 draw(a.album?'Album':'Percorso',html,{bg:bg(a.cover)})
 const j=p.after
 if(j!=null&&s.visited.includes(j)){
  delete p.after
  pop(!full?'La prima scoperta':next<0?'Il viaggio si conclude':'La storia continua',note(p.reveal?'La parola era «'+a.stops[j][1]+'»':a.stops[j][0],a.stops[j][3])+(!full?btn('Sblocca le altre tappe · '+a.price,()=>buy(i)):next<0?btn('Leggi il finale',epilogue):btn('Prossima tappa',()=>play(next)))+btn('Guarda il percorso',closePop,'soft'))
 }else if(has&&Date.now()-s.time>172800000&&next>=0&&!a.album){
  pop('Nella puntata precedente…',note(a.stops[s.last][0],a.stops[s.last][3])+btn('Riprendi',()=>{s.time=Date.now();save();closePop()}))
 }
})
route('ricordi','Ricordi delle avventure','Storie',()=>{
 const ids=getState().owned.filter(i=>nextBook(i)<0&&!adventures[i].album)
 draw('Ricordi',head('La tua collezione','Ricordi di viaggio',ids.length+' volumi completati',bg('passaporto'))+
 (getState().step===5?tile('Lanterna celeste','La Cittadella','cittadella',bg('lanterne')):'')+
 ids.map(i=>tile(adventures[i].prize,adventures[i].title,()=>go('avventura-espansione',{i}),bg(adventures[i].cover))).join('')+
 (!ids.length&&getState().step!==5?note('Il primo ricordo','Esplora tutte le tappe di un racconto o raggiungi la torre della Cittadella.'):'')+btn('Apri la biblioteca','storie','soft','book'))
})
const diary=[
 ['La pazienza del vetro','Avete provato «fiume», «specchio» e perfino «silenzio». Vi guardavo avvicinarvi alla parola «lago». È curioso quante strade passino dall’acqua prima di darle un nome.','avventura'],
 ['Le parole che ritornano','Qualcuno ha scritto «casa» per cercare «nido». Un altro ha fatto il viaggio inverso. Sulla mia carta adesso le due stelle sono così vicine che sembra una sola.','carta_diario'],
 ['La prima luce','Stamattina ho contato le luci ancora accese nella torre. Una per ogni parola trovata dopo l’ultimo indizio. Avete pazienza. Forse è da voi che sto imparando ad aspettare.','lanterne']]
route('diario','Il diario di Surrexi','Storie',()=>{
 const start=new Date();start.setDate(start.getDate()-(start.getDay()+6)%7)
 draw('Il diario di Surrexi',diary.map(([t,txt,pic],i)=>{
  let d=new Date(start);d.setDate(d.getDate()-7*i)
  return '<article class="mo-diary"><header style="--art:url('+img(pic)+')"><p class="kicker">'+d.toLocaleDateString('it-IT',{day:'numeric',month:'long'})+'</p><h2>'+esc(t)+'</h2></header><p>'+esc(txt)+'</p><em>Surrexi</em></article>'
 }).join('')+btn('Le mie storie','storie','soft','book'),{bg:bg('carta_diario')})
})
route('ripresa-lettura','Segnalibri','Storie',()=>{
 const m=getState(),d=m.current
 draw('Segnalibri',feature()+sub('Dove eri rimasto')+(d?row(getCase(d.i).title,d.phase==='end'?'Caso archiviato':'Capitolo '+(d.n+1),'indagine','search'):'')+
 row('La Cittadella',m.step+' di 5 stelle','cittadella','compass')+m.owned.map(i=>row(adventures[i].title,bookState(i).visited.length+' tappe esplorate',()=>go('avventura-espansione',{i}),'book')).join('')+btn('Riapri la biblioteca','storie','soft','book'))
})

// Fucina separata dal percorso pubblico. La revisione salva solo in questo browser.
const pathBook=()=>getState().project??={n:5,theme:'',draft:'',ok:[]}
const fallbackHints=w=>CE.sfera?.hints?.(w)?.slice(0,5)||['Tema · '+catalogue[w][0],'Categoria · '+catalogue[w][1],'Ha '+w.length+' lettere.','Inizia per '+w[0]+'.','Finisce con '+w.slice(-2)+'.']
const makeDraft=(theme,n,empty=false)=>{
 const number=n/5,stops=adventures.flatMap(a=>a.stops).slice(0,n)
 return {titolo:empty?'':theme,descrizione:empty?'':'Un viaggio di '+n+' tappe tra le pagine di «'+theme+'».',prologo:empty?'':adventures[0].prologue,epilogo:empty?'':adventures[number-1].epilogue,premio:empty?'':adventures[0].prize,capitoli:Array.from({length:number},(_,j)=>({titolo:empty?'Capitolo '+(j+1):adventures[j].chapter,introduzione:empty?'':adventures[j].prologue,conclusione:empty?'':adventures[j].epilogue})),tappe:stops.map(([title,w,b,a],i)=>({id:'t'+(i+1),titolo:empty?'':title,parola:empty?'':w,indizi:empty?['','','','','']:fallbackHints(w),definizione:empty?'':fallbackHints(w).at(-1),forme:[],difficolta:'normal',scena_prima:empty?'':b,scena_dopo:empty?'':a}))}
}
const serialize=d=>JSON.stringify(d,null,2)
const validateDraft=d=>{
 if(!d||typeof d!=='object'||Array.isArray(d))return 'Serve un oggetto JSON.'
 const ok=v=>typeof v==='string'&&v.trim().length>0
 if(!['titolo','prologo','epilogo','premio'].every(k=>ok(d[k])))return 'Completa il titolo, il prologo, l’epilogo e il ricordo.'
 if(!Array.isArray(d.tappe)||![5,10,20].includes(d.tappe.length))return 'Prepara 5, 10 o 20 tappe.'
 if(!Array.isArray(d.capitoli)||d.capitoli.length*5!==d.tappe.length||!d.capitoli.every(c=>ok(c?.titolo)))return 'Assegna un capitolo con titolo ogni cinque tappe.'
 const used=new Set()
 for(const [j,t] of d.tappe.entries()){
  const issue='Tappa '+(j+1)+' · '
  if(!t||!['titolo','parola','scena_prima','scena_dopo'].every(k=>ok(t[k])))return issue+'Completa titolo, soluzione ed entrambe le scene.'
  const w=t.parola.trim().toLowerCase()
  if(!Object.hasOwn(catalogue,w))return issue+'Scegli una soluzione nel catalogo italiano.'
  if(used.has(w))return issue+'Questa soluzione compare due volte.'
  if(!Array.isArray(t.indizi)||t.indizi.length!==5||!t.indizi.every(ok))return issue+'Servono cinque indizi.'
  if(t.forme!=null&&(!Array.isArray(t.forme)||!t.forme.every(ok)))return issue+'Le forme devono essere un elenco di parole.'
  t.parola=w;used.add(w)
 }
 return ''
}
route('progetto-avventura','Fucina delle avventure','Redazione',()=>{
 const s=pathBook()
 draw('Fucina delle avventure',head('Laboratorio locale','Un racconto da giocare','Cinque scoperte per capitolo. La bozza resta solo in questo browser.',bg('carte'))+
 '<label>Tema e atmosfera<input id="mo-theme" class="field" placeholder="Il sentiero di vetro" maxlength="60" value="'+esc(s.theme)+'"></label>'+
 '<label>Dimensione<select class="field" id="mo-size">'+[5,10,20].map(n=>'<option value="'+n+'" '+(n===s.n?'selected':'')+'>'+n+' tappe · '+n/5+(n===5?' capitolo':' capitoli')+'</option>').join('')+'</select></label>'+
 btn('Prepara una bozza locale',()=>prepare(false),'primary','edit')+btn('Crea un modello vuoto',()=>prepare(true),'soft','plus')+
 tips('Il modello usa il tema come titolo e raccoglie scene ed enigmi già disponibili. Puoi sostituirli in revisione.')+
 '<label>Progetto JSON<textarea class="field mo-code" id="mo-draft" rows="9" spellcheck="false" maxlength="250000">'+esc(s.draft)+'</textarea></label><div role="alert" id="mo-problem" class="mo-rose small"></div>'+
 btn('Copia la bozza',async()=>{try{await navigator.clipboard.writeText(code.value);toast('Bozza copiata.')}catch{code.select();toast('Seleziona Copia per conservare la bozza.')}},'soft','copy')+
 btn('Importa in revisione',ingest,'primary','check')+(s.review?btn('Torna alla revisione','revisione-avventura','soft','book'):''))
 const code=document.querySelector('#mo-draft'),problem=document.querySelector('#mo-problem')
 bind('#mo-theme','change',e=>{s.theme=e.target.value.trim();save()})
 bind('#mo-size','change',e=>{s.n=+e.target.value;save()})
 code.onchange=()=>{s.draft=code.value;save()}
 function prepare(empty){
  const run=()=>{s.draft=serialize(makeDraft(s.theme||'Il sentiero di vetro',s.n,empty));save();refresh();document.querySelector('#mo-draft').scrollIntoView({block:'center'})}
  if(code.value.trim())pop('Sostituire la bozza?',tips('La revisione precedente resta disponibile fino alla prossima importazione.')+btn('Sostituisci',run)+btn('Conserva',closePop,'soft'))
  else run()
 }
 function ingest(){
  let d
  try{d=JSON.parse(code.value)}catch{problem.textContent='JSON non valido. Controlla le parentesi e le virgolette.';return}
  const issue=validateDraft(d)
  if(issue){problem.textContent=issue;return}
  const apply=()=>{s.ok=[];s.review=d;s.draft=serialize(d);save();go('revisione-avventura')}
  if(s.review)pop('Sostituire la revisione?',tips('Le spunte della revisione precedente verranno cancellate.')+btn('Importa',apply)+btn('Annulla',closePop,'soft'))
  else apply()
 }
})
route('revisione-avventura','Revisione del percorso','Redazione',()=>{
 const s=pathBook(),d=s.review
 if(!d)return draw('Revisione',head('Redazione','Nessun percorso caricato','Importa una bozza dalla Fucina oppure esamina un esempio.',bg('atlante'))+btn('Apri la Fucina','progetto-avventura')+btn('Carica il percorso di esempio',()=>{s.review=makeDraft('Il sentiero di vetro',5);s.ok=[];save();refresh()},'soft'))
 const approve=i=>()=>{s.ok=s.ok.includes(i)?s.ok.filter(x=>x!==i):[...s.ok,i];save();refresh()}
 draw('Revisione',head('Bozza privata',d.titolo,s.ok.length+' di '+d.tappe.length+' enigmi approvati in locale',bg('atlante'))+bar(s.ok.length,d.tappe.length)+
 btn('Anteprima giocabile',()=>go('prova-avventura',{j:0}),'primary','play')+btn('Modifica racconto e ricordo',()=>edit(-1),'soft','edit')+
 d.tappe.map((t,i)=>(i%5===0?sub(d.capitoli[Math.floor(i/5)].titolo):'')+'<article class="panel stack"><div class="kicker">Tappa '+num(i+1)+'</div><h3>'+esc(t.titolo)+'</h3>'+tips(t.scena_prima)+btn('Prova senza soluzione',()=>go('prova-avventura',{j:i}),'soft','eye')+'<div class="spread">'+btn('Modifica',()=>edit(i),'mini','edit')+btn(s.ok.includes(i)?'Approvato':'Approva',approve(i),'mini',s.ok.includes(i)?'check':'plus')+'</div></article>').join('')+
 btn('Torna al progetto','progetto-avventura','soft','book')+tips('Le approvazioni non pubblicano il contenuto.'))
 function edit(i){
  const editing=i>=0,a=JSON.parse(JSON.stringify(d)),v=editing?a.tappe[i]:a
  const fields=[]
  function input(obj,k,t,max=300){
   fields.push([obj,k]);return '<label>'+esc(t)+'<textarea class="field mo-edit" rows="'+(max<100?1:2)+'" maxlength="'+max+'">'+esc(obj[k]||'')+'</textarea></label>'
  }
  const basic=input(v,'titolo','Titolo',80)
  const rest=editing?input(v,'parola','Soluzione',50)+input(v,'scena_prima','Prima della partita')+v.indizi.map((_,j)=>input(v.indizi,j,'Indizio '+(j+1),220)).join('')+input(v,'definizione','Definizione',220)+input(v,'scena_dopo','Dopo la partita')+'<label>Forme alternative separate da virgola<input class="field" id="mo-forms" maxlength="250" value="'+esc((v.forme||[]).join(', '))+'"></label>':input(v,'descrizione','Descrizione')+input(v,'prologo','Prologo',600)+v.capitoli.map((c,j)=>input(c,'titolo','Capitolo '+(j+1),70)+input(c,'introduzione','Apertura')+input(c,'conclusione','Chiusura')).join('')+input(v,'epilogo','Epilogo',600)+input(v,'premio','Ricordo finale',80)
  pop(editing?'Rifinisci l’enigma':'Racconto e ricordo',basic+rest+'<div id="mo-err" role="alert" class="mo-rose"></div>'+btn('Salva',()=>{
   document.querySelectorAll('#dialogue .mo-edit').forEach((el,k)=>{const [obj,key]=fields[k];obj[key]=el.value.trim()})
   if(editing)v.forme=document.querySelector('#mo-forms').value.split(',').map(s=>s.trim()).filter(Boolean)
   const issue=validateDraft(a)
   if(issue){document.querySelector('#mo-err').textContent=issue;return}
   s.review=a;s.draft=serialize(a);s.ok=editing?s.ok.filter(x=>x!==i):[];save();refresh()
  })+btn('Annulla',closePop,'soft'))
 }
})
route('prova-avventura','Anteprima editoriale','Redazione',p=>{
 const s=pathBook(),d=s.review||makeDraft('Il sentiero di vetro',5),i=+p.j||0,t=d.tappe[i]||d.tappe[0]
 let n=1
 draw('Prova editoriale',head('Senza premi · Tappa '+(i+1),t.titolo,t.scena_prima,bg('carta_classica'))+
 '<div class="panel stack" id="mo-prompts">'+tips(t.indizi[0])+'</div><input class="field" id="mo-preview" maxlength="50" placeholder="Prova una soluzione" aria-label="Soluzione"><p id="mo-response" class="aqua small" role="status"></p>'+
 btn('Rispondi',guess,'primary','send')+btn('Altro indizio',e=>{if(n<5){document.querySelector('#mo-prompts').insertAdjacentHTML('beforeend',tips(t.indizi[n++]));if(n===5)e.currentTarget.disabled=true}},'soft','help')+btn('Svela',()=>solved(false),'ghost','eye')+btn('Torna in revisione',()=>go('revisione-avventura',{},true),'soft','back'))
 const input=document.querySelector('#mo-preview')
 function guess(){if([t.parola,...(t.forme||[])].some(a=>norm(a)===norm(input.value)))solved(true);else{document.querySelector('#mo-response').textContent='La soluzione non coincide. Riprova.';input.select()}}
 function solved(won){pop(won?'Parola trovata':'Soluzione',note(t.parola,t.scena_dopo)+(i<d.tappe.length-1?btn('Tappa successiva',()=>go('prova-avventura',{j:i+1},true)):tips(d.epilogo))+btn('Torna in revisione',()=>go('revisione-avventura',{},true),'soft'))}
 input.onkeydown=e=>{if(e.key==='Enter')guess()}
})
})();
