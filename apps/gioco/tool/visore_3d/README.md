# Modelli in gioco

Il dettaglio interattivo della galleria e le scene decorative condividono il visore locale. La galleria permette i gesti. Nel gioco i gesti restano ai controlli Flutter e una sola scultura visibile per volta può occupare la vista nativa. Se più soggetti competono vince la priorità maggiore. Per gli elenchi usare `Miniatura3D`. Un nuovo modello richiede una voce in `lib/servizi/catalogo_3d.dart`, un GLB autonomo e una miniatura corrispondente. Non inserire risorse o collegamenti esterni nel file.

Per rigenerare il visore, da questa cartella eseguire `npm install` e `node compila.cjs`. Versionare anche il file HTML risultante, che incorpora la licenza Three.js. Per le miniature occorrono Python, Playwright e Chromium. Eseguire `python3 miniature.py` per tutta la serie o `python3 miniature.py 0261` per un singolo ID. Impostare la variabile CHROMIUM se l'eseguibile è diverso da /usr/bin/chromium. Il rendering avviene solo durante la preparazione delle risorse.

Il file sorgente dello scrigno è in `blender/Forziere-0261.blend`. La posa di riposo del coperchio è chiusa. Il nodo Coperchio ruota di −1,7 radianti sull'asse X locale. Conservare il perno e i nodi separati durante l'esportazione. Il GLB del gioco deve essere privo delle animazioni della timeline, perché l'apertura viene sincronizzata dal visore con l'assegnazione della ricompensa.

Le opzioni amministrative sono `funzioni.collezione_3d` e `funzioni.sculture_3d`. Spegnendo solo la seconda resta la consultazione manuale. Eco e protezione termica hanno precedenza. Su iOS il canale di sistema è `allusive/calore`. Il browser non misura la temperatura del telefono.

Prima del rilascio, sul dispositivo fisico verificare il caricamento a freddo, il ritorno dallo sfondo, il cambio di skin durante un caricamento, la leggibilità dei numeri in partita e la risposta dei tocchi sopra il visore. Confrontare in Instruments sessioni equivalenti con Eco e Standard. Controllare che il numero di viste native resti stabile entrando e uscendo da negozio, ruota e profilo.

## Regia e consumi

L'app controlla l'intestazione del GLB prima di consegnarlo al visore, che verifica anche il JSON e l'assenza di riferimenti esterni. Nel browser il modello passa come copia binaria trasferibile alla sola finestra della scena. Sul telefono la WebView riceve un blocco di 48 KiB alla volta, decodificato direttamente nel buffer finale. In pausa, il blocco successivo attende il primo layout al rientro. Se l'utente nel frattempo è uscito, la coda si interrompe. Sfogliando la galleria, il titolo e il disegno cambiano subito e il modello parte dopo 180 ms senza ulteriori cambi.

Con `node trasferimento.test.mjs` controllare l'identità byte per byte dei 160 modelli e il rifiuto di blocchi troncati e risorse esterne. Nel campione del 28/12/2026 il carico utile per una visita completa ai 160 modelli nel browser passa da 159.050.816 caratteri base64 a 119.287.964 byte binari. Nel canale mobile la stringa base64 più grande da mantenere passa da 1.226.944 a 65.536 caratteri. Si tratta delle dimensioni delle rappresentazioni dei dati. Non sono misure di memoria totale, temperatura, banda Internet o durata della batteria.

Il visore riceve soltanto il profilo di movimento ricavato dal catalogo locale, lo stile e (per le serie) la soglia associata al modello. `Stile3D.teca` aggiunge il piedistallo fisso. `Stile3D.ritratto` accetta `Reazione3D`. Cambiare `impulso` per ripetere lo stesso gesto. Si muove l'intero busto, senza simulare un rig facciale. Le scie sono un solo gruppo di punti. I modelli non ruotano a riposo.

La durata di entrata parte dal primo rendering. I profili Standard e superiori hanno rispettivamente 480 e 576 pixel massimi sul lato lungo per le scene decorative, 960 e 1152 per la galleria. Tre ritardi ravvicinati riducono la risoluzione e sospendono le scie fino alla chiusura della scena. Limiti indicativi di 24 o 30 fotogrammi al secondo, 15 in condizioni di ritardo, fino a 60 su gesto in galleria e 30 se rallentata. Il tempo dei fotogrammi non è una misura della temperatura.

Su iOS la riserva disabilita i visori quando il dispositivo scollegato scende al 15% di carica. Si esce dalla riserva collegando l'alimentazione o a partire dal 20%. Le altre protezioni hanno sempre precedenza. La preferenza grafica del giocatore resta invariata. Una notifica di pressione della memoria libera anche il visore interattivo.

Da questa cartella eseguire `node movimenti.test.mjs` per controllare pose finali, reazioni e scie. Dopo ogni modifica ai moduli JavaScript rigenerare il file HTML. Sul dispositivo verificare anche la risposta a scorrimenti rapidi nella mensola, l'avvio a freddo e il funzionamento con movimento ridotto.

## Regalo e scene di prova

Il modello 0259 ha il sorgente animato in `blender/Regalo-0259.blend`. Esportare la posa chiusa con la scatola ferma e il coperchio con il nastro sul nodo `Fiocco`. Conservare il perno, le tre texture e i nomi. Il movimento nel gioco viene applicato da `apriFiocco` e non richiede un video o una seconda scena. Per rigenerare l'anteprima chiusa usare `python3 miniature.py 0259`.

Dalla cartella `apps/gioco` si può compilare l'anteprima di verifica con `flutter build web --no-web-resources-cdn -t test/anteprima_scene.dart`. È un punto d'ingresso di prova con preferenze temporanee ed esempi simulati. Il gioco distribuito usa `lib/main.dart`. Il parametro `?scena=12` apre la sala, 5 il ritratto, 15 la visita a un amico, 16 la rimonta, 17 Battaglia, 18 il torneo, 19 la sfida a tempo, 20 il 2 contro 2 e 21 il regalo. Il pulsante di ripetizione ricrea la scena.

I controlli `funzioni.gesti_ritratto` e `funzioni.osservatorio_personale` si sommano alle opzioni della collezione. Con gesti disattivati il profilo conserva il disegno. Quando il visore perde la disponibilità, il tocco torna attivo soltanto al nuovo caricamento del modello.
