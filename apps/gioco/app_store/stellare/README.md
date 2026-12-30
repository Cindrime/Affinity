# Allusive · Materiali per App Store

Ogni lingua ha dieci JPEG verticali sRGB da 1320 × 2868 per iPhone da 6,9″ e un’anteprima di 20 secondi. Video H.264 High 4.1 da 886 × 1920, 30 fps costanti, audio AAC stereo a 48 kHz. Per visualizzare l’MP4 su GitHub può essere necessario scegliere **Download raw file**.

| Lingua | Immagini | Anteprima |
| --- | --- | --- |
| Italiano | [10 schermate](screenshots/it) | [Video](anteprime/it.mp4) |
| English | [10 screenshots](screenshots/en-US) | [Video](anteprime/en-US.mp4) |
| Deutsch | [10 Screenshots](screenshots/de-DE) | [Video](anteprime/de-DE.mp4) |
| Español | [10 capturas](screenshots/es-ES) | [Vídeo](anteprime/es-ES.mp4) |
| Français | [10 captures](screenshots/fr-FR) | [Vidéo](anteprime/fr-FR.mp4) |
| Português do Brasil | [10 capturas](screenshots/pt-BR) | [Vídeo](anteprime/pt-BR.mp4) |

## Schermate italiane

| 01 · Indizi | 02 · Record |
| --- | --- |
| [![Indizi](screenshots/it/01_indizi.jpg)](screenshots/it/01_indizi.jpg) | [![Record](screenshots/it/02_record.jpg)](screenshots/it/02_record.jpg) |
| **03 · Costellazioni** | **04 · Detective** |
| [![Costellazioni](screenshots/it/03_costellazioni.jpg)](screenshots/it/03_costellazioni.jpg) | [![Detective](screenshots/it/04_detective.jpg)](screenshots/it/04_detective.jpg) |
| **05 · Avventura** | **06 · Duello 1 contro 1** |
| [![Avventura](screenshots/it/05_avventura.jpg)](screenshots/it/05_avventura.jpg) | [![Duello 1 contro 1](screenshots/it/06_duello.jpg)](screenshots/it/06_duello.jpg) |
| **07 · Due contro due** | **08 · Battaglia** |
| [![Squadre](screenshots/it/07_squadre.jpg)](screenshots/it/07_squadre.jpg) | [![Battaglia](screenshots/it/08_battaglia.jpg)](screenshots/it/08_battaglia.jpg) |
| **09 · Party** | **10 · Daily** |
| [![Party](screenshots/it/09_party.jpg)](screenshots/it/09_party.jpg) | [![Daily](screenshots/it/10_daily.jpg)](screenshots/it/10_daily.jpg) |

## Caricamento della scheda

- Il workflow [pubblica-store](../../../../.github/workflows/pubblica-store.yml) legge direttamente questa cartella. Per le istruzioni vedere [Pubblicazione](../PUBBLICAZIONE.md#screenshot-e-video-di-anteprima). I materiali en-US valgono anche per en-GB e quelli es-ES per es-MX. I testi sono distinti per tutte e otto le localizzazioni.
- Da questa cartella eseguire `shasum -a 256 -c SHA256SUMS`. Per una verifica offline completa usare `verifica_scheda`. Le immagini passano in una cartella nuova a ogni esecuzione. Il file 06 deve essere `06_duello.jpg`.
- Solo con una bozza modificabile e le credenziali Apple configurate si possono usare `scheda` o `solo_video`. Le anteprime diverse vengono mantenute. Se sono già tre e manca il nuovo filmato, oppure se Apple ha rifiutato una prenotazione, controllare manualmente prima di riprovare. Dopo la conversione il nuovo video passa al primo posto. Verificare la copertina su Apple, ad esempio al secondo 10,5 dopo l’arrivo delle stelle.
- Controllare la corrispondenza con la build iPhone effettiva, con gli interruttori, i requisiti d’accesso e le eventuali funzioni a pagamento. Collaudare su iPhone l’aggiornamento della versione distribuita, i ripristini StoreKit, la musica con la voce di Mira, la chiamata e lo scollegamento delle cuffie. Questa consegna non include una compilazione iOS né l’invio ad Apple.

## Origine dei contenuti

Catture dei widget di Allusive tramite Flutter Test su Linux, con tema iOS, profili e stanze locali dimostrative. Le immagini aggiungono marchio, titoli e illustrazioni del gioco attorno alle schermate. Il record e la prima schermata sono due partite distinte. Detective usa il catalogo del Corvo con un esempio di selezione settimanale. Nessuna soluzione del Daily è visibile.

L’anteprima registra 600 fotogrammi per lingua. Nella Classica il giocatore inserisce una prima ipotesi, richiede un indizio, risolve e riceve il risultato. Al secondo 11,33 tocca il forziere del giorno. Il premio è quello estratto dall’app per la partita dimostrativa e può variare. Seguono la mappa di Avventura e la Home. La vista del catalogo è riservata agli amministratori ed è esclusa dai materiali. Il montaggio sincronizza i suoni locali con i tocchi e usa le tracce ambientali incluse nel gioco.

Il duello è una partita ripresa con un avversario simulato e ipotesi valutate dal motore di ciascuna lingua. La cattura Flutter su Linux non include la WebView nativa. Per lo scrigno e la ricompensa, `scrigno.cjs` riproduce il visore WebGL di Allusive con i GLB distribuiti e registra le pose. Il test le inserisce nella superficie della scultura, mentre Flutter gestisce il dialogo, il volo del premio e il saldo. Confrontare la sequenza con iPhone prima dell’invio.

## Rigenerazione facoltativa

Dalla cartella `apps/gioco` con le dipendenze Flutter installate, l’intero catalogo locale, i vettori delle sei lingue, la saga e le copertine del Corvo disponibili. Servono anche Bash, Node, Playwright, Chromium, Python 3 e FFmpeg con libx264 e ffprobe. I file intermedi sono in `build/celestial`. Si può specificare `PARALLELI=1` per limitare il carico.

```sh
bash tool/store/cattura_serie.sh
CHROMIUM=/usr/bin/chromium node tool/store/stellare.cjs
CHROMIUM=/usr/bin/chromium node tool/store/scrigno.cjs
ALLUSIVE_FILMATO=1 bash tool/store/cattura_serie.sh
python3 tool/store/audio_stellare.py
```

Per aggiornare solo la sesta schermata, anteporre `ALLUSIVE_DUELLO=1` ai primi due comandi e fermarsi lì. Dopo una nuova cattura, rivedere le immagini, i filmati e le somme di controllo. Testi dei suggerimenti e animazioni possono cambiare.
