# Allusive sugli store: cosa va inserito e dove

Questa pagina raccoglie le risposte da copiare in App Store Connect e in Google Play Console.
Le pagine legali si generano con `python3 strumenti/legale/genera.py` (dati del titolare in `strumenti/legale/dati.json`).

## Stato della scheda iOS · 30 dicembre 2026

Il pacchetto [Stellare](stellare/README.md) è collegato al workflow manuale del candidato. La verifica locale è indipendente dai segreti Apple. Per un trasferimento servono `ASC_KEY_ID`, `ASC_ISSUER_ID` e `ASC_KEY_P8` configurati in Actions. Controllare le informazioni per i revisori direttamente in App Store Connect. Le pagine legali di riferimento sono [privacy](https://cindrime.eu/legale/privacy.html), [termini](https://cindrime.eu/legale/termini.html) e [supporto](https://cindrime.eu/legale/supporto.html).

## 1. Segreti e identificativi (una volta sola)

**Apple Developer (developer.apple.com → Certificates, Identifiers & Profiles)**
- App ID `com.affinityla.affinity`: Sign in with Apple, App Groups (`group.com.affinityla.affinity`), In-App Purchase.
- App ID `com.affinityla.affinity.daily` (widget): App Groups (stesso gruppo).
- Chiave API di App Store Connect (Users and Access → Integrations → App Store Connect API) con ruolo **Admin**: serve alla firma automatica nel cloud.

**Segreti GitHub di Cindrime/Affinity** (Settings → Secrets → Actions): `APPLE_TEAM_ID`, `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8`, `ADMOB_IOS_APP_ID`, `ADMOB_IOS_VIDEO`, `ADMOB_IOS_INTERSTIZIALE`; per Android `ANDROID_KEYSTORE_B64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`, `ADMOB_ANDROID_APP_ID`, `ADMOB_ANDROID_VIDEO`, `ADMOB_ANDROID_INTERSTIZIALE`, `PLAY_SERVICE_ACCOUNT_JSON` (facoltativo).

**Segreti Cloudflare del Worker** (per verificare gli acquisti): `APPLE_IAP_KEY_ID`, `APPLE_IAP_ISSUER_ID`, `APPLE_IAP_PRIVATE_KEY` (chiave In-App Purchase, .p8), `APPLE_BUNDLE_ID` = `com.affinityla.affinity`.
Poi, nel pannello admin, accendere i pagamenti (`cfg:pagamenti.attivi`) e **anche «sandbox» finché l'app è in revisione**: i revisori di Apple comprano in sandbox, e se il server rifiuta l'acquisto l'app viene respinta (regola 2.1). Dopo l'approvazione la sandbox si può spegnere.

## 2. App Store Connect

- I testi sono in `app_store/metadata/<lingua>/` per otto localizzazioni. Le sei serie di immagini e video sono in [Stellare](stellare/README.md).
- Ogni serie comprende dieci screenshot iPhone da 1320 × 2868 e un video con il forziere. La sesta schermata mostra il duello 1 contro 1.
- **Categoria**: Giochi → Parole (secondaria: Rompicapo).
- **Prezzo**: gratis. **Disponibilità**: tutti i paesi (oppure solo Italia per partire, vedi sotto).
- **Acquisti in-app**: `app_store/prodotti_in_app.json`. All'uscita solo i 4 pacchetti di monete.
- **Informazioni per la revisione**: compilate direttamente in App Store Connect (contatto e note in inglese). Non stanno più nel repository, così il job «scheda» non le sovrascrive.

### Classificazione per età (questionario 2026)
Tutte **No / Nessuno**, tranne:
- Contenuti generati dagli utenti: **Sì**, limitati (nickname, nomi dei club, enigmi proposti che controlliamo prima di pubblicarli). C'è Segnala/Blocca.
- Messaggi e chat tra utenti: **No** (non c'è una chat tra giocatori).
- Acquisti in-app: **Sì**.
- Contenuti con premi a caso (loot box): **Sì**, la Ruota si può girare con le monete. Le probabilità sono a schermo.
- Pubblicità: **Sì** (video con premio scelti dal giocatore e, dopo la prima settimana, rari annunci tra le partite; niente banner; acquisto «Togli pubblicità»).
- Accesso web libero: **No**.
- Chatbot/IA: **Sì** se Mira è accesa per i giocatori (oggi spenta).
Risultato atteso: **13+** (niente 18+: After Dark è stato tolto).

### Privacy dell'app («etichette nutrizionali»)
**Dati usati per tracciarti**: Identificativo del dispositivo (IDFA), solo se il giocatore dice sì alla richiesta ATT → Pubblicità di terze parti (Google AdMob).
**Dati collegati alla tua identità**:
- Informazioni di contatto: Email, Nome → Funzionalità dell'app.
- Identificativi: ID utente → Funzionalità dell'app.
- Acquisti: Cronologia acquisti → Funzionalità dell'app.
- Contenuti dell'utente: Altri contenuti (enigmi proposti, messaggi a Mira) → Funzionalità dell'app, Personalizzazione del prodotto.
- Utilizzo: Interazioni con il prodotto (partite, tentativi) → Funzionalità dell'app, Analisi.
**Dati non collegati alla tua identità**:
- Diagnostica: Dati sugli arresti anomali, Altri dati diagnostici → Funzionalità dell'app.
- Utilizzo / Dati pubblicitari (AdMob) → Pubblicità di terze parti.
- Audio: **non raccolto** (la dettatura passa dal riconoscimento vocale del telefono e non arriva a noi).

## 3. Google Play Console

- **Account personale nuovo**: test chiuso con **almeno 12 tester per 14 giorni di fila** prima di poter chiedere la produzione; poi Google controlla in circa 7 giorni.
- Scheda: `play_store/metadata/android/<lingua>/` (titolo, descrizione breve ≤80, descrizione completa). Grafica: icona 512×512, immagine in evidenza 1024×500, almeno 2 screenshot telefono.
- Il primo file `.aab` va caricato a mano (dal workflow `pubblica-store` con «android» acceso esce come artefatto).
- **Accedi con Google su Android**: aggiungere in Google Cloud il client OAuth Android con l'impronta SHA-1 della chiave di firma di Play (Play Console → Integrità app).
- **Pagamenti**: oggi i pacchetti di monete si comprano solo su iPhone; su Android il negozio mostra «Presto». Google Play Billing è un lavoro a parte.

### Sicurezza dei dati (Data safety)
- Dati raccolti: Email, Nome, ID utente; Attività nell'app (interazioni, contenuti generati); Cronologia acquisti (non su Android per ora); Diagnostica (arresti anomali); ID dispositivo o altri ID (AdMob).
- Condivisi con terze parti: ID dispositivo e dati pubblicitari con Google AdMob (pubblicità).
- Cifrati in transito: Sì. Si possono cancellare: Sì (in app + pagina `legale/privacy.html`).
- Richiesta di eliminazione dell'account via web: link alla pagina supporto (spiega come eliminarlo e l'email).

### Classificazione dei contenuti (IARC)
Categoria Gioco; violenza, paura, sesso, linguaggio volgare, droghe: No. Interazione tra utenti: Sì (limitata, senza chat). Acquisti digitali: Sì. Contenuti a caso acquistabili: Sì (Ruota). Risultato atteso: PEGI 7–12 / ESRB Everyone 10+ (dipende dalla Ruota).

## 4. Cose note da tenere d'occhio
- **Avversari simulati** nelle classifiche: sono spiegati nei Termini. Se un revisore lo considera ingannevole, si può aggiungere un'etichetta «bot» accanto al nome.
- **Contenuti nelle 6 lingue**: interfaccia, enigmi del catalogo e caldo/freddo sono localizzati. Le lingue disponibili per il Detective variano per caso. Diario e Avventure sono indicati come disponibili per ora in italiano. Per non avere recensioni negative si può uscire prima in Italia e poi aprire gli altri paesi.
- **Accedi con Apple e cancellazione dell'account**: Apple chiede anche di revocare il token con la sua API quando l'account si elimina. Serve una chiave «Sign in with Apple». Non è ancora fatto: si può aggiungere dopo l'uscita.

## Screenshot e video di anteprima

Nel workflow manuale `pubblica-store` selezionare il ramo con le modifiche. Lasciare disattivate le build iOS e Android per operare solo sulla scheda.

1. Con `verifica_scheda` si controllano offline le 66 impronte, la presenza dei testi e la preparazione delle otto serie. Questa opzione ha precedenza sugli invii e sulle build.
2. Prima di caricare preparare in App Store Connect la bozza iOS corrispondente alla versione di `pubspec.yaml`, con tutte le localizzazioni. Verificare che siano conservati gli originali delle schermate che si intende sostituire.
3. Per aggiornare la bozza scegliere solo `scheda`. Dopo la verifica della bozza, Fastlane sostituisce le schermate e aggiorna i testi. Lo script Python carica le anteprime e controlla la conversione. Nessun invio in revisione.
4. Per riprendere i soli filmati scegliere solo `solo_video`. Controllare su Apple il risultato in ogni lingua, compresi ordine e fotogramma di copertina. Le modifiche già trasferite ad Apple possono restare in bozza anche in caso di interruzione.

Dettagli e rigenerazione in [Stellare](stellare/README.md). Le vecchie cartelle stagionali non sono usate dal workflow.

## Da ricontrollare prima dell'invio
- Confrontare le lingue dichiarate nelle schede con quelle dei casi Detective disponibili.
