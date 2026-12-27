# Modelli in gioco

Il dettaglio interattivo della galleria e le scene decorative condividono il visore locale. La galleria permette i gesti. Nel gioco i gesti restano ai controlli Flutter e una sola scultura visibile per volta può occupare la vista nativa. Se più soggetti competono vince la priorità maggiore. Per gli elenchi usare `Miniatura3D`. Un nuovo modello richiede una voce in `lib/servizi/catalogo_3d.dart`, un GLB autonomo e una miniatura corrispondente. Non inserire risorse o collegamenti esterni nel file.

Per rigenerare il visore, da questa cartella eseguire `npm install` e `node compila.cjs`. Versionare anche il file HTML risultante, che incorpora la licenza Three.js. Per le miniature occorrono Python, Playwright e Chromium. Eseguire `python3 miniature.py` per tutta la serie o `python3 miniature.py 0261` per un singolo ID. Impostare la variabile CHROMIUM se l'eseguibile è diverso da /usr/bin/chromium. Il rendering avviene solo durante la preparazione delle risorse.

Il file sorgente dello scrigno è in `blender/Forziere-0261.blend`. La posa di riposo del coperchio è chiusa. Il nodo Coperchio ruota di −1,7 radianti sull'asse X locale. Conservare il perno e i nodi separati durante l'esportazione. Il GLB del gioco deve essere privo delle animazioni della timeline, perché l'apertura viene sincronizzata dal visore con l'assegnazione della ricompensa.

Le opzioni amministrative sono `funzioni.collezione_3d` e `funzioni.sculture_3d`. Spegnendo solo la seconda resta la consultazione manuale. Eco e protezione termica hanno precedenza. Su iOS il canale di sistema è `allusive/calore`. Il browser non misura la temperatura del telefono.

Prima del rilascio, sul dispositivo fisico verificare il caricamento a freddo, il ritorno dallo sfondo, il cambio di skin durante un caricamento, la leggibilità dei numeri in partita e la risposta dei tocchi sopra il visore. Confrontare in Instruments sessioni equivalenti con Eco e Standard. Controllare che il numero di viste native resti stabile entrando e uscendo da negozio, ruota e profilo.
