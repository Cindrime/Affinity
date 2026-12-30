import {scartaConfig} from "./cache_pubblica.js";
// Elenco unico degli interruttori di Allusive (13/12/2026, richiesta di Andrei: «tutte le cose che posso
// accendere e spegnere in un posto facile da trovare»). Il pannello admin («Impostazioni › Interruttori»)
// legge e cambia da qui OGNI funzione accendibile, dovunque sia salvata:
//   - "aspetto":  regole del manifesto (funzioni.<nome>, serie.notifiche…) lette dall'app all'avvio
//   - "utenti":   configurazioni nel Durable Object Utenti (fasce, eventi, badge, sfida, pubblicità, monete…)
//   - "raccolta": configurazioni nel Durable Object Raccolta (espansioni, Mira…)
//   - "ambiente": variabili del Worker su Cloudflare (solo lettura: si cambiano dalla dashboard)
// REGOLA (docs/INTERRUTTORI.md): chi aggiunge una funzione accendibile aggiunge qui la sua voce.
// Voci con `inArrivo`: la funzione è in una PR non ancora unita; il pannello la mostra spenta e bloccata.
// Chi unisce quella PR toglie `inArrivo` (e controlla chiave e campo).

import base_annuncio from "./annuncio_5a.json" with { type: "json" };
import {baseEventi, baseSfida} from './basi_interruttori_5a.js';
import {base_bentornato,base_silenzio} from "./config_giocatori_5a.js";
import {base_parola_settimana,base_modalita_settimana,base_enigma_consigliato} from './calendari_versionati_5a.js';
import {base_limiti_scritture,base_tentativi_recupero} from './limiti_versionati_5a.js';
import {base_manutenzione,base_versione_minima} from './avvisi_versionati_5a.js';

import * as cataloghi from './cataloghi_lotti_5a.js';

export const SEZIONI = [
  { id: "gioco", nome: "Modalità di gioco", nota: "Carte delle modalità: spenta = la carta sparisce per tutti al prossimo avvio dell'app." },
  { id: "giocatori", nome: "Nuovi giocatori e serie", nota: "Prima partita guidata, salvaserie e promemoria." },
  { id: "eventi", nome: "Eventi e tornei", nota: "Calendario, tornei, badge e sfide." },
  { id: "guadagni", nome: "Monete, guadagni e pubblicità", nota: "Tutto ciò che tocca monete e soldi veri. Le voci delicate chiedono conferma." },
  { id: "contenuti", nome: "Contenuti e Mira", nota: "Espansioni nello Shop e servizi di Mira per i giocatori." },
  { id: "tecnico", nome: "Avanzate", nota: "Impostazioni tecniche del server." },
];

// pannello = sezione admin con le impostazioni di dettaglio (stesso nome della voce nella home admin)
const carta = (nome, titolo, cosa) => ({
  id: "funzioni." + nome, sezione: "gioco", nome: titolo, cosa, dove: "aspetto", chiave: "funzioni." + nome, predefinito: true,
});

export const INTERRUTTORI = [
  { id: "pagine-utenti", sezione: "giocatori", nome: "Pagine elenco utenti", cosa: "Permette di richiedere da 1 a 200 profili per pagina nel pannello.", dove: "utenti", chiave: "cfg:pagine-utenti:v1", campo: "attivo", base: { version: 1 }, predefinito: true },
  { id: "esito-detective", sezione: "giocatori", nome: "Verifica casi Detective", cosa: "Per i badge conta solo le risposte controllate sui casi approvati.", dove: "utenti", chiave: "cfg:esito-detective:v1", campo: "attivo", base: { version: 1 }, predefinito: true },
  ...["daily","classifica","eventi"].map(nome => ({ id: "cache5a-"+nome, sezione: "giocatori", nome: "Cache "+(nome==="daily"?"Daily":nome), cosa: "Riutilizza per pochi secondi i dati condivisi.", dove: nome==="daily"?"raccolta":"utenti", chiave: "cache5a:"+nome, campo: "attivo", base: { version: 1, secondi: 15 }, predefinito: true })),
  { id: "reset-regole", sezione: "giocatori", nome: "Ripristino regole", cosa: "Permette agli amministratori di ripristinare le regole iniziali.", dove: "utenti", chiave: "cfg:reset-regole:v1", campo: "attivo", base: { version: 1 }, predefinito: true },
  { id: "posta-daily", sezione: "giocatori", nome: "Promemoria Daily in posta", cosa: "Avvisa una volta al giorno chi ha saltato il Daily di ieri, senza premi.", dove: "utenti", chiave: "cfg:posta-daily:v1", campo: "attivo", base: { version: 1 }, predefinito: true },
  { id: "filtro-nick", sezione: "giocatori", nome: "Elenco nickname offensivi", cosa: "Controlla i nomi interi con la lista breve scelta nel pannello.", dove: "utenti", chiave: "cfg:filtro-nick:v1", campo: "attivo", base: { version: 1 }, predefinito: true },
  { id: "retro-badge", sezione: "giocatori", nome: "Assegnazione badge precedenti", cosa: "Abilita il pulsante per assegnare i badge già maturati, con conferma.", dove: "utenti", chiave: "cfg:retro-badge:v1", campo: "attivo", base: { version: 1 }, predefinito: true, delicato: true },
  { id: "sfida-giorno", sezione: "giocatori", nome: "Sfida del giorno", cosa: "Un anagramma con un premio in monete al giorno per giocatore.", dove: "utenti", chiave: "cfg:sfida-giorno:v1", campo: "attivo", base: { version: 1 }, predefinito: true, delicato: true },
  { id: "frase-giorno", sezione: "giocatori", nome: "Frase del giorno", cosa: "Pubblica una frase al giorno a mezzanotte di Roma.", dove: "utenti", chiave: "cfg:frase-giorno:v1", campo: "attivo", base: { version: 1 }, predefinito: true },
  { id: "registro-backup", sezione: "giocatori", nome: "Registro dei backup", cosa: "Mostra gli ultimi 30 esiti agli amministratori e segnala ritardi oltre 36 ore.", dove: "utenti", chiave: "cfg:registro-backup:v1", campo: "attivo", base: { version: 1 }, predefinito: true },
  { id: "rapporto-badge", sezione: "giocatori", nome: "Controllo badge", cosa: "Confronta requisiti e badge assegnati senza correggerli.", dove: "utenti", chiave: "cfg:rapporto-badge:v1", campo: "attivo", base:{version:1}, predefinito:true, delicato:true },
  { id: "attivi-csv", sezione: "giocatori", nome: "Attivi giornalieri", cosa: "Mostra agli admin quanti giocatori hanno disputato partite registrate negli ultimi 30 giorni, con esportazione CSV.", dove: "utenti", chiave: "cfg:attivi-csv:v1", campo: "attivo", base: { version: 1 }, predefinito: true },
  { id: "rapporto-classifiche", sezione: "giocatori", nome: "Controllo classifiche", cosa: "Mostra agli admin gli scarti nei punti settimanali e mensili senza cambiare le classifiche.", dove: "utenti", chiave: "cfg:rapporto-classifiche:v1", campo: "attivo", base: { version: 1 }, predefinito: true },
  { id: "velocita-rotte", sezione: "giocatori", nome: "Scritture al minuto", cosa: "Limita le scritture per giocatore e indirizzo IP sulle rotte account e sulle altre scritture del gioco.", dove: "utenti", chiave: "cfg:velocita-rotte:v1", campo: "attivo", base: { version: 1 }, predefinito: true, delicato:true },
  { id: "export-cataloghi", sezione: "tecnico", nome: "Esporta cataloghi", cosa: "Permette agli admin di scaricare i tredici cataloghi di base del pannello.", dove: "utenti", chiave: "cfg:export-cataloghi:v1", campo: "attivo", base:{version:1}, predefinito:true },
  { id: "coerenza-monete", sezione: "giocatori", nome: "Controllo saldi monete", cosa: "Mostra agli amministratori le differenze tra saldo e movimenti senza correggerle.", dove: "utenti", chiave: "cfg:coerenza-monete:v1", campo: "attivo", base: { version: 1 }, predefinito: true, delicato: true },
  // ---------------------------------------------------------------- modalità (carte di modalita_hub.dart)
  carta("bivio", "Il bivio", "Tra i minigiochi, indovina partendo da un indizio condiviso e scegli quali piste seguire."),
  carta("testimone_bugiardo", "Il testimone bugiardo", "Casi speciali in Detective. Ricostruisci la parola e identifica chi mente."),
  carta("atlante_illustrato", "Atlante illustrato", "Disegni per tema, ricordi interattivi e incontri fra costellazioni."),
  carta("sfera_evolutiva", "Sfera evolutiva", "Mostra le scoperte e le figure conquistate nel vetro della Home."),
  carta("prologo_solo", "La stanza delle dieci parole", "Svela gli oggetti trovati nel percorso iniziale e apre il portale finale."),
  carta("vittorie_astrali", "Vittorie astrali", "Effetti brevi legati al modo in cui si risolve un enigma."),
  carta("mondi_vivi", "Mondi vivi", "Il paesaggio cambia con le tappe e i boss di Avventura."),
  carta("tavolo_indagini", "Tavolo delle indagini", "Collegamenti e deduzioni nelle storie Detective."),
  carta("musica_dinamica", "Musica dinamica", "Adatta il sottofondo al ritmo della partita."),
  carta("replay_sfide", "Replay delle sfide", "Mostra i progressi a fine duello e i contributi di squadra."),
  carta("ritmo_personale", "Ritmo personale", "Adatta la scelta degli enigmi nelle partite individuali libere in base alle prove recenti."),
  carta("mira_personale", "Mira nelle partite personali", "Commenti legati alle partite recenti. In italiano si può ascoltare la voce di Mira."),
  { ...carta("recupero_premi", "Recupero dei premi", "Accantona le quote delle prime soluzioni oltre il tetto e le recupera con le vittorie successive entro i limiti giornalieri."), delicato: true },
  carta("varieta_party", "Varietà nelle rivincite Party", "Nelle nuove stanze distribuisce i ruoli segreti e ricorda i testi recenti fino alla chiusura della stanza."),
  carta("ritmo_party", "Ritmo Party TV", "Nelle nuove serate adatta le pause ai testi e ai sorpassi. I tempi per giocare e votare restano invariati."),
  carta("party_palco", "Party TV · Mira e musica", "Mira 3D, battute registrate e album Celestial nelle nuove sale. Spento mantiene il tabellone e la regia testuale."),
  carta("momenti_party", "Momenti della serata", "Racconta i momenti più divertenti prima del podio."),
  carta("osservatorio_club", "Osservatorio del club", "Mostra le scoperte accumulate insieme dal club."),
  carta("intesa_2v2", "Intesa · 2 contro 2", "Permette di creare stanze con indizi diversi per i due compagni e un suggerimento a testa per round."),
  carta("bluff_battaglia", "Bluff · Battaglia", "Permette di creare battaglie con dichiarazione segreta, rischio e risposta finale."),
  carta("daily_ieri", "Il Daily di ieri", "Mostra in Archivio le piste più comuni dopo la partita. Raccoglie solo tentativi del catalogo per statistiche aggregate degli account."),
  carta("detective", "Detective", "Carta «Detective»: i gialli di Mira."),
  carta("avventura", "Avventura", "Carta «Avventura»: mondi e costellazioni."),
  carta("categorie", "Categorie", "Carta «Categorie» in «Altri modi di giocare»."),
  carta("lampo", "Lampo", "Carta «Lampo»: 90 secondi con serie e bonus."),
  carta("allenamento", "Allenamento", "Carta «Allenamento» sui punti deboli."),
  carta("enigma_settimana", "Enigma della settimana", "Carta dell'enigma creato da un giocatore."),
  carta("al_contrario", "Al contrario", "Carta «Al contrario»: il giocatore dà gli indizi, Mira indovina."),
  carta("filo", "Filo", "Mostra la carta «Filo» per scoprire il tema nascosto."),
  carta("catena", "Catena", "Mostra la carta «Catena» per giocare in 60 secondi."),
  carta("intruso", "Intruso", "Mostra la carta «Intruso» per trovare chi non c’entra."),
  carta("ponte", "Ponte", "Mostra la carta «Ponte» per collegare due parole."),
  carta("ordina", "Ordina", "Mostra la carta «Ordina» per mettere in ordine le affinità."),
  carta("svela", "Svela", "Mostra la carta «Svela» per scoprire l’immagine nascosta."),
  carta("mappa", "Mappa", "Carta «Mappa» delle parole della community."),
  carta("raccolta", "Raccolta", "Carta «Raccolta»: stelle, temi e parole."),
  carta("bacheca", "Bacheca", "Carta «Bacheca»: premi e traguardi."),
  carta("diario", "Diario di Mira", "Carta «Diario di Mira»."),

  // ---------------------------------------------------------------- nuovi giocatori e serie (PR 203)
  { id: "promemoria-ospite", sezione: "giocatori", nome: "Promemoria per gli ospiti", cosa: "Suggerisce di creare un account alla soglia di partite prevista.", dove: "utenti", chiave: "promemoria-ospite:v1", campo: "attivo", base: cataloghi.promemoria_ospite_5a, predefinito: false },
  { id: "funzioni.primi_guidati", sezione: "giocatori", nome: "Prima partita guidata", cosa: "Chi installa l'app gioca una prima partita facile e accompagnata.", dove: "aspetto", chiave: "funzioni.primi_guidati", predefinito: true, pannello: "Aspetto, premi e negozio" },
  { id: "traguardi-posta", sezione: "giocatori", nome: "Traguardi in posta", cosa: "Invia un messaggio senza premi a 10, 50 e 100 partite.", dove: "utenti", chiave: "traguardi-posta:v1", campo: "attivo", base: cataloghi.traguardi_posta_5a, predefinito: false },
  { id: "consigli-caricamento", sezione: "giocatori", nome: "Consigli durante il caricamento", cosa: "Rende disponibili trenta consigli brevi in sei lingue.", dove: "utenti", chiave: "consigli-caricamento:v1", campo: "attivo", base: cataloghi.consigli_5a, predefinito: false },
  { id: "limite-amici", sezione: "giocatori", nome: "Numero massimo di amici", cosa: "Blocca nuove aggiunte oltre il limite senza rimuovere nessuno.", dove: "utenti", chiave: "limite-amici:v1", campo: "attivo", base: cataloghi.limite_amici_5a, predefinito: false, pannello: "Numero massimo di amici" },
  { id: "limite-club", sezione: "giocatori", nome: "Numero massimo di membri del Club", cosa: "Blocca nuove aggiunte oltre il limite senza rimuovere nessuno.", dove: "utenti", chiave: "limite-club:v1", campo: "attivo", base: cataloghi.limite_club_5a, predefinito: false, pannello: "Numero massimo di membri del Club" },
  { id: "stato-profilo", sezione: "giocatori", nome: "Frase di stato", cosa: "Consente di scegliere una frase tra venti frasi per il profilo.", dove: "utenti", chiave: "stato-profilo:v1", campo: "attivo", base: cataloghi.stato_profilo_5a, predefinito: false },
  { id: "reazioni-sfide", sezione: "giocatori", nome: "Reazioni dopo la sfida", cosa: "Permette una sola reazione predefinita per sfida conclusa tra amici.", dove: "utenti", chiave: "reazioni-sfide:v1", campo: "attivo", base: cataloghi.reazioni_sfide_5a, predefinito: false },
  { id: "benvenuto-posta", sezione: "giocatori", nome: "Benvenuto in posta", cosa: "Alla prima apertura del gioco con account mostra un saluto nella lingua del giocatore, senza premi.", dove: "utenti", chiave: "cfg:benvenuto-posta:v1", campo: "attivo", base:{version:1}, predefinito:true },
  { id: "premi-stagione", sezione: "guadagni", nome: "Premi della stagione mensile", cosa: "A fine mese monete e titoli ai primi 100 della classifica del mese (1° 1000, dal 2° al 10° 400, poi 100). Spento: il mese si chiude senza premi.", dove: "utenti", chiave: "cfg:stagione-premi:v1", campo: "attivo", base: { version: 1, campione: 1000, elite: 400, stella: 100, finoAElite: 10, finoA: 100 }, predefinito: true, delicato: true },
  { id: "ritorno-push", sezione: "giocatori", nome: "Notifica di ritorno", cosa: "A chi ha dato il consenso alle notifiche e manca da 3 giorni manda al massimo una notifica ogni 3 giorni, solo di giorno nel suo fuso.", dove: "utenti", chiave: "cfg:ritorno-push:v1", campo: "attivo", base: { version: 1, giorniAssenza: 3, giorniTraInvii: 3 }, predefinito: true },
  { id: "serie-rischio", sezione: "giocatori", nome: "Serie Daily a rischio", cosa: "Dalle 20 di Roma avvisa in posta se la serie è attiva e il Daily di oggi manca.", dove: "utenti", chiave: "cfg:serie-rischio:v1", campo: "attivo", base:{version:1}, predefinito:true },
  { id: "premi-daily", sezione: "giocatori", nome: "Badge mensili del Daily", cosa: "Chi risolve il Daily in 4, 12 o 24 giorni dello stesso mese riceve un badge in posta, una volta sola e senza monete.", dove: "utenti", chiave: "cfg:premi-daily:v1", campo: "attivo", base:{version:1}, predefinito:true },
  { id: "primi.consigli", sezione: "giocatori", nome: "Consigli di Mira nella prima partita", cosa: "Frasi brevi che spiegano cosa fare durante la prima partita.", dove: "aspetto", chiave: "primi.consigli", predefinito: true, pannello: "Aspetto, premi e negozio" },
  { id: "funzioni.salvaserie", sezione: "giocatori", nome: "Salvaserie", cosa: "Avviso nella Home e frase a fine Daily per non perdere la serie.", dove: "aspetto", chiave: "funzioni.salvaserie", predefinito: true, pannello: "Aspetto, premi e negozio" },
  { id: "funzioni.esporta_dati", sezione: "giocatori", nome: "Scarica i miei dati", cosa: "Mostra in Account il tasto per scaricare e condividere i propri dati in formato JSON.", dove: "aspetto", chiave: "funzioni.esporta_dati", predefinito: true, pannello: "Aspetto, premi e negozio" },
  { id: "funzioni.rimuovi_amico", sezione: "giocatori", nome: "Rimuovi amico", cosa: "Permette di rimuovere un amico dopo conferma, senza bloccarlo.", dove: "aspetto", chiave: "funzioni.rimuovi_amico", predefinito: true, pannello: "Aspetto, premi e negozio" },
  { id: "funzioni.scheda_daily", sezione: "gioco", nome: "Condivisione scheda Daily", cosa: "Aggiunge al risultato condiviso il link alla scheda del Daily senza mostrare la soluzione.", dove: "aspetto", chiave: "funzioni.scheda_daily", predefinito: true, pannello: "Aspetto, premi e negozio" },
  { id: "serie.notifiche", sezione: "giocatori", nome: "Serie nel promemoria serale", cosa: "La notifica della sera dice a che punto è la serie del giocatore.", dove: "aspetto", chiave: "serie.notifiche", predefinito: true, pannello: "Aspetto, premi e negozio" },
  { id: "funzioni.personaggi_adattivi", sezione: "giocatori", nome: "Coach personali (personaggi)", cosa: "Nova, Atlas, Loki, Nyx ed Echo commentano il momento del giocatore a inizio e fine partita; il giocatore sceglie il coach nel Profilo e il tono di Loki nelle Impostazioni. Spento = frasi fisse di prima.", dove: "aspetto", chiave: "funzioni.personaggi_adattivi", predefinito: true },
  { id: "conferma-email.premiValore", sezione: "giocatori", nome: "Premi di valore solo con email confermata", cosa: "Chi non ha confermato l'email non riceve i premi di valore.", dove: "utenti", chiave: "cfg:email-conferma", campo: "premiValore", predefinito: false, delicato: true },
  { id: "funzioni.domanda_eta", sezione: "giocatori", nome: "Domanda sull'età", cosa: "Dopo 3 partite il giocatore sceglie una volta la sua fascia d'età (serve per il tono dei coach); si cambia da Impostazioni.", dove: "aspetto", chiave: "funzioni.domanda_eta", predefinito: false },
  { id: "funzioni.avviso_genitori", sezione: "giocatori", nome: "Avviso genitori nella registrazione", cosa: "Chi dice di avere meno di 14 anni vede un avviso per chiedere a un genitore (non blocca nulla).", dove: "aspetto", chiave: "funzioni.avviso_genitori", predefinito: false },

  // ---------------------------------------------------------------- eventi e tornei (Codex 5A/6A, PR 209 e 216)
  { id: "orari-locali", sezione: "eventi", nome: "Orario locale dei tornei", cosa: "Aggiunge giorno e ora delle qualificazioni nel fuso del giocatore.", dove: "utenti", chiave: "cfg:orari-locali:v1", campo: "attivo", predefinito: true },
  { id: "tornei-catalogo", sezione: "eventi", nome: "Tornei pescano dal catalogo", cosa: "Se gli enigmi che hai riservato ai tornei con monete (qualificazioni, finali, mondiale, tornei dei giocatori) non bastano, il server completa da solo con enigmi approvati del catalogo, nelle lingue degli iscritti, evitando quelli usati da poco nei tornei. Prima usa sempre i tuoi riservati. Spento = senza riservati il torneo non parte.", dove: "raccolta", chiave: "cfg:tornei-catalogo:v1", campo: "attivo", base: { version: 1 }, predefinito: true },
  { id: "torneo-pieno", sezione: "eventi", nome: "Partenza a posti esauriti", cosa: "Avvia i tornei ordinari appena si riempiono. Le competizioni a orario fisso mantengono la loro data.", dove: "utenti", chiave: "cfg:torneo-pieno:v1", campo: "attivo", base:{version:1}, predefinito:true },
  { id: "regioni", sezione: "eventi", nome: "Classifica per regione", cosa: "Filtra i punteggi per fascia di fuso dichiarata durante la sessione.", dove: "utenti", chiave: "cfg:regioni:v1", campo: "attivo", base:{version:1}, predefinito:true },
  { id: "fasce", sezione: "eventi", nome: "Tornei per fuso orario", cosa: "Chi gioca dalle Americhe vede le qualificazioni nelle fasce Est, Ovest e Sud invece che all'ora di Roma.", dove: "utenti", chiave: "cfg:fasce:v1", campo: "attivo", base: { versione: 1 }, predefinito: false, delicato: true },
  { id: "posta-programmata", sezione: "eventi", nome: "Posta programmata", cosa: "Consegna i messaggi programmati senza premi alla prima apertura della posta.", dove: "utenti", chiave: "cfg:posta-programmata:v1", campo: "attivo", base: { version: 1 }, predefinito: true, delicato:true },
  { id: "annuncio-giorno", sezione: "eventi", nome: "Annuncio del giorno", cosa: "Non arriva al gioco: l'app non lo legge. Per i messaggi in Home usa «Avvisi in Home» (Allusive dal server).", dove: "utenti", chiave: "annuncio:v1", campo: "attivo", base: base_annuncio, predefinito: false, delicato: true, pannello: "Annuncio del giorno" },
  { id: "eventi", sezione: "eventi", nome: "Calendario eventi", cosa: "Mostra ai giocatori gli eventi programmati (ognuno va anche acceso nel calendario).", dove: "utenti", chiave: "eventi:v1", campo: "attivo", base: baseEventi, predefinito: false, delicato: true },
  { id: "badge", sezione: "eventi", nome: "Badge automatici", cosa: "Il server assegna da solo i badge (podi, tornei vinti, traguardi) quando si raggiungono.", dove: "utenti", chiave: "config:badge6", campo: "attivo", base: { version: 1 }, predefinito: false, delicato: true },
  { id: "sfida-diretta", sezione: "eventi", nome: "Sfida diretta dal link", cosa: "Chi apre un link di sfida da ospite gioca subito l'enigma, senza l'introduzione.", dove: "utenti", chiave: "config:sfida-diretta", campo: "attivo", base: baseSfida, predefinito: false },
  { id: "archivio-stagioni", sezione: "eventi", nome: "Archivio stagioni", cosa: "Mostra i primi dieci giocatori delle stagioni concluse.", dove: "utenti", chiave: "archivio-stagioni:v1", campo: "attivo", predefinito: false },
  { id: "caso-settimana", sezione: "eventi", nome: "Caso della settimana", cosa: "Mette in evidenza un caso Detective già approvato ogni lunedì.", dove: "utenti", chiave: "caso-settimana:v1", campo: "attivo", base: cataloghi.caso_settimana_5a, predefinito: false },

  // ---------------------------------------------------------------- monete, guadagni e pubblicità
  { id: "bonus-orario", sezione: "guadagni", nome: "Bonus monete a orario", cosa: "Moltiplica i premi delle partite nella finestra scelta, entro il tetto giornaliero.", dove: "utenti", chiave: "bonus-orario:v1", campo: "attivo", base: cataloghi.bonus_orario_5a, predefinito: false, delicato: true, pannello: "Bonus monete a orario" },
  { id: "monete.scritture", sezione: "guadagni", nome: "Operazioni con monete", cosa: "Guadagni e spese di monete registrati dal server. Spento = niente acquisti con monete, premi né regali.", dove: "utenti", chiave: "cfg:eco", campo: "scritture", predefinito: false, delicato: true },
  { id: "pubblicita.guadagni", sezione: "guadagni", nome: "Guadagni (interruttore generale)", cosa: "Pubblicità e acquisti in euro. Spento = tutto nascosto nell'app e rifiutato dal server.", dove: "utenti", chiave: "cfg:pubblicita", campo: "guadagni", predefinito: false, delicato: true, pannello: "Guadagni e pubblicità" },
  { id: "pagamenti", sezione: "guadagni", nome: "Acquisti con soldi veri", cosa: "Accetta gli acquisti dell'App Store. Funziona solo se anche «Guadagni» è acceso.", dove: "utenti", chiave: "cfg:pagamenti", campo: "attivi", predefinito: false, delicato: true },
  { id: "pubblicita.senzaPubblicita", sezione: "guadagni", nome: "Offerta «Togli pubblicità»", cosa: "L'offerta si vede nel negozio (serve «Guadagni» acceso).", dove: "utenti", chiave: "cfg:pubblicita", campo: "senzaPubblicita", predefinito: true, pannello: "Guadagni e pubblicità" },
  { id: "pubblicita.video", sezione: "guadagni", nome: "Video con premio", cosa: "Interruttore di tutti i video scelti dal giocatore in cambio di un premio.", dove: "utenti", chiave: "cfg:pubblicita", campo: "video", predefinito: true, pannello: "Guadagni e pubblicità" },
  { id: "pubblicita.premioIndizio", sezione: "guadagni", nome: "Video: indizio extra", cosa: "Un indizio in più in partita guardando un video (mai nel Daily).", dove: "utenti", chiave: "cfg:pubblicita", campo: "premioIndizio", predefinito: true, pannello: "Guadagni e pubblicità" },
  { id: "pubblicita.premioScudo", sezione: "guadagni", nome: "Video: scudo della serie", cosa: "Uno scudo serie al giorno guardando un video.", dove: "utenti", chiave: "cfg:pubblicita", campo: "premioScudo", predefinito: true, pannello: "Guadagni e pubblicità" },
  { id: "pubblicita.premioDoppioDaily", sezione: "guadagni", nome: "Video: doppio premio Daily", cosa: "Dopo il Daily vinto le monete raddoppiano con un video.", dove: "utenti", chiave: "cfg:pubblicita", campo: "premioDoppioDaily", predefinito: true, pannello: "Guadagni e pubblicità" },
  { id: "pubblicita.premioRuota", sezione: "guadagni", nome: "Video: giro della Ruota", cosa: "Un giro in più della Ruota delle stelle al giorno con un video.", dove: "utenti", chiave: "cfg:pubblicita", campo: "premioRuota", predefinito: true, pannello: "Guadagni e pubblicità" },
  { id: "pubblicita.interstiziali", sezione: "guadagni", nome: "Annunci tra una partita e l'altra", cosa: "Annunci a tutto schermo rari (regole di frequenza in «Guadagni e pubblicità»).", dove: "utenti", chiave: "cfg:pubblicita", campo: "interstiziali", predefinito: false, delicato: true, pannello: "Guadagni e pubblicità" },
  { id: "pubblicita.saltaDopoVideo", sezione: "guadagni", nome: "Niente annuncio dopo un video", cosa: "Se il giocatore ha appena visto un video con premio, il prossimo annuncio salta.", dove: "utenti", chiave: "cfg:pubblicita", campo: "saltaDopoVideo", predefinito: true, pannello: "Guadagni e pubblicità" },

  // ---------------------------------------------------------------- contenuti e Mira
  { id: "import-json", sezione: "contenuti", nome: "Importa file JSON (Enigmi e Casi Detective)", cosa: "Mostra nel pannello admin il tasto «Importa file JSON» per caricare enigmi e casi nella coda «Da approvare».", dove: "raccolta", chiave: "cfg:import-json:v1", campo: "attivo", base:{version:1}, predefinito:true },
  { id: "ricerca-enigmi", sezione: "contenuti", nome: "Crea enigmi con ricerca web", cosa: "Mostra nel pannello admin il tasto «Crea con ricerca»: il telefono cerca e apre le pagine, Mira sceglie da sola cosa leggere e scrive l'enigma solo con fatti trovati nelle fonti, nelle 6 lingue. Finisce nella coda «Da approvare» con le fonti.", dove: "raccolta", chiave: "cfg:ricerca-enigmi:v1", campo: "attivo", base:{version:1}, predefinito:true },
  { id: "traduzioni-enigmi", sezione: "contenuti", nome: "Traduzioni di Mira degli enigmi approvati", cosa: "Mira traduce in inglese, spagnolo, portoghese, francese e tedesco gli enigmi approvati che esistono solo in italiano (con revisora madrelingua e giocatore di prova) e le lingue che passano i controlli entrano subito nel gioco. Spento = Mira non riceve enigmi da tradurre e non può aggiungere lingue; quelle già aggiunte restano. Elenco e tasto «togli» nella pagina Traduzioni degli enigmi.", dove: "raccolta", chiave: "cfg:traduzioni-enigmi:v1", campo: "attivo", base:{version:1}, predefinito:true },
  { id: "diario-giovedi", sezione: "contenuti", nome: "Diario di Mira anche il giovedì", cosa: "Oltre alla pagina della domenica sera, il Diario di Mira ne scrive una anche il giovedì sera (dalle 18, ora italiana). Spento = una sola pagina a settimana.", dove: "raccolta", chiave: "cfg:diario-giovedi:v1", campo: "attivo", base:{version:1}, predefinito:true },
  { id: "partite-anonime", sezione: "contenuti", nome: "Partite anonime per Mira", cosa: "Il server salva da solo, senza nick né id, le partite (parole provate, affinità, indizi, esito) per migliorare Mira. Dopo 24 mesi toglie il nick dalle partite originali. Si scaricano dal pannello.", dove: "raccolta", chiave: "cfg:partite-anonime:v1", campo: "attivo", base:{version:1}, predefinito:true },
  { id: "archivio-partite", sezione: "contenuti", nome: "Archivio partite", cosa: "Permette di archiviare o ripristinare con conferma le partite oltre dodici mesi.", dove: "raccolta", chiave: "cfg:archivio-partite:v1", campo: "attivo", base:{version:1}, predefinito:true, delicato:true },
  { id: "espansioni.auto", sezione: "contenuti", nome: "Bozze automatiche delle espansioni", cosa: "Quando ci sono abbastanza enigmi il server prepara una bozza di espansione.", dove: "raccolta", chiave: "cfg:espansioni", campo: "auto", predefinito: false, pannello: "Espansioni" },
  { id: "espansioni.pubblicaDaSola", sezione: "contenuti", nome: "Espansioni nello Shop da sole", cosa: "Gli album completi vanno nello Shop senza la tua pubblicazione (le avventure no).", dove: "raccolta", chiave: "cfg:espansioni", campo: "pubblicaDaSola", predefinito: true, pannello: "Espansioni" },
  { id: "funzioni.grafica_server", sezione: "contenuti", nome: "Skin delle feste e copertine dipinte", cosa: "Il server carica da solo, una volta, le 15 skin dei personaggi (Natale e Capodanno per tutti nei giorni della festa, Leggendaria nello Studio a 1500 monete) e le copertine dipinte dei casi del Corvo e dei due misteri. Dopo si cambiano dal pannello Studio e da «Copertine dei casi». Spento = non importa più niente (quello già caricato resta).", dove: "aspetto", chiave: "funzioni.grafica_server", predefinito: true },
  { id: "funzioni.cornici_feste", sezione: "giocatori", nome: "Cornici delle feste", cosa: "Chi gioca una partita durante una festa (Natale, Capodanno, San Valentino, Carnevale, Pasqua, Ferragosto, Halloween) riceve la cornice della festa per sempre. Spento = non se ne danno di nuove.", dove: "aspetto", chiave: "funzioni.cornici_feste", predefinito: true },
  { id: "funzioni.benvenuto_scene", sezione: "giocatori", nome: "Scene della pagina di benvenuto", cosa: "Nella prima schermata (crea account / entra / ospite) lo sfondo passa piano tra le tre scene dipinte di Allusive. Spento = lo sfondo di sempre.", dove: "aspetto", chiave: "funzioni.benvenuto_scene", predefinito: true },
  { id: "funzioni.affinita_mira", sezione: "contenuti", nome: "Affinità di Mira", cosa: "Le percentuali delle parole vicine alla soluzione le dà Mira, con gli stessi numeri in tutte le 6 lingue (es. albero/pino = tree/pine). Le scaricano i telefoni dal server e le usano anche i tornei. Spento = in tutte le lingue le percentuali di prima.", dove: "aspetto", chiave: "funzioni.affinita_mira", predefinito: true },
  { id: "funzioni.affinita_r15", sezione: "contenuti", nome: "Affinità R15 dal PC", cosa: "Usa le stime R15 salvate dal PC per la lingua e la soluzione della partita. Mira ha la precedenza. Richiede Affinità stimate. Se spento o se R15 non risponde, restano le stime precedenti.", dove: "aspetto", chiave: "funzioni.affinita_r15", predefinito: true },
  { id: "funzioni.affinita_stime", sezione: "contenuti", nome: "Affinità stimate", cosa: "Per le parole che Mira non ha mai giudicato e per gli enigmi nuovi senza voti usa i voti calcolati in anticipo da un modello che ha imparato da Mira. Sono tabelle già pronte: usarle non costa niente. I voti di Mira vengono sempre prima. Spento = solo i voti di Mira.", dove: "aspetto", chiave: "funzioni.affinita_stime", predefinito: true },
  { id: "funzioni.parole_composte", sezione: "contenuti", nome: "Parole composte", cosa: "I tentativi di più parole («libero professionista») valgono come una parola sola, con lo spazio, attaccati o con il trattino, in tutte le modalità e in 6 lingue. Spento: si riconoscono solo le soluzioni composte.", dove: "aspetto", chiave: "funzioni.parole_composte", predefinito: true },
  { id: "funzioni.tutte_le_parole", sezione: "contenuti", nome: "Tutte le parole", cosa: "Quando un giocatore scrive una parola che il telefono non ha, il gioco la cerca fra le parole del server (milioni, in 6 lingue) e le dà la percentuale della parola più simile. Spento = si riconoscono solo le parole del telefono e le composte.", dove: "aspetto", chiave: "funzioni.tutte_le_parole", predefinito: true },
  { id: "funzioni.affinita_dal_server", sezione: "contenuti", nome: "Legami di affinità dal server", cosa: "A ogni partita il telefono chiede al server tutti i legami di Mira per quell'enigma, anche quelli deboli che non stanno nel file scaricato. Senza rete usa il file scaricato. Spento = solo il file scaricato.", dove: "aspetto", chiave: "funzioni.affinita_dal_server", predefinito: true },
  { id: "ospiti-online", sezione: "giocatori", nome: "Duello e Stanze online senza account", cosa: "Chi non ha un account (telefono o sito) può giocare il duello classico online (cerca un avversario o codice di 4 cifre) e le Stanze 2v2/Battaglia col codice, con un nome da ospite (es. @ospite_1234). Niente rating, classifiche, Classificata né monete o premi sul server per gli ospiti; vede la riga «Crea un account per salvare vittorie e classifica». Spento = per giocare online serve di nuovo l'account.", dove: "utenti", chiave: "cfg:ospiti-online:v1", campo: "attivo", base: { version: 1 }, predefinito: true },
  { id: "funzioni.pc_senza_percorso", sezione: "giocatori", nome: "PC: tutte le modalità subito", cosa: "Chi gioca dal sito su un computer (Windows, Mac, Linux; es. streamer) può giocare subito a tutte le modalità, senza finire prima i dieci enigmi di Solo. L'app iPhone e il sito aperto da telefono o tablet restano col percorso. Spento = anche dal PC servono i dieci enigmi di Solo.", dove: "aspetto", chiave: "funzioni.pc_senza_percorso", predefinito: true },
  { id: "funzioni.party_tv", sezione: "gioco", nome: "Allusive Party (serate con TV)", cosa: "Il sito cindrime.eu/party: la TV (o un PC) fa da tabellone e gli amici giocano dal telefono col QR, dal browser, senza app né account. Round e testi delle serate da party/formati.json. Spento = non si possono creare serate nuove (quelle già aperte finiscono).", dove: "aspetto", chiave: "funzioni.party_tv", predefinito: true },
  { id: "funzioni.party_asta", sezione: "gioco", nome: "Party TV · L’asta delle parole", cosa: "Due squadre, da 4 a 10 persone. I capitani offrono sempre meno parole per far indovinare il segreto. Spento = serata nascosta nelle nuove sale, le partite già aperte continuano.", dove: "aspetto", chiave: "funzioni.party_asta", predefinito: true },
  { id: "funzioni.pc_largo", sezione: "giocatori", nome: "PC: gioco a tutto schermo", cosa: "Chi gioca dal sito su un computer (Windows, Mac, Linux; es. streamer) con la finestra larga vede il gioco a tutto schermo: sfondo del tema dappertutto, tutto un po' più grande sugli schermi grandi, Home a due colonne con il menu in alto (niente barra da telefono), le altre schermate in una colonna centrale. L'app iPhone e il sito da telefono o tablet non cambiano. Spento = anche dal PC la colonna stretta da telefono di prima.", dove: "aspetto", chiave: "funzioni.pc_largo", predefinito: true },
  { id: "enigmi-lingue", sezione: "contenuti", nome: "Enigmi anche solo in alcune lingue", cosa: "Ogni enigma approvato compare solo nelle lingue che ha: se c'è in 4 lingue, si gioca in quelle 4. Vale anche online: duelli, 2v2, battaglie, sfide e tornei scelgono enigmi che ci sono nelle lingue di chi sta giocando. Il Daily, la Serale e il Weekend li giocano tutti insieme e restano con quelli in 6 lingue. Spento = nelle partite tra più giocatori solo gli enigmi completi in tutte e 6 le lingue, come prima.", dove: "raccolta", chiave: "cfg:enigmi-lingue:v1", campo: "attivo", base: { version: 1 }, predefinito: true },
  { id: "difficolta-giocatori", sezione: "contenuti", nome: "Difficoltà dai giocatori", cosa: "Dopo 30 partite la difficoltà di un enigma si aggiorna da sola guardando i giocatori veri: quanti lo indovinano, con quanti indizi, errori, rinunce, tempo e voti. Prima vale quella data dal solutore di Mira. Spento = resta sempre la difficoltà di partenza.", dove: "raccolta", chiave: "cfg:difficolta-giocatori:v1", campo: "attivo", base: { version: 1 }, predefinito: true },
  { id: "duelli-vari", sezione: "contenuti", nome: "Duelli senza ripetizioni", cosa: "Nei duelli 1v1 il server ricorda gli enigmi già usciti a ogni giocatore e ne sceglie uno nuovo per tutti e due. Finiti i nuovi, tornano solo quelli giocati da più tempo. Spento = vale l'enigma proposto dal telefono di chi apre la ricerca, come prima.", dove: "utenti", chiave: "cfg:duelli-vari:v1", campo: "attivo", base: { version: 1 }, predefinito: true },
  { id: "funzioni.classica_varia", sezione: "contenuti", nome: "Classica varia", cosa: "La Classica pesca anche da tutti gli enigmi approvati nella lingua di chi gioca (non solo dai 100 fissi), non ripropone quelli giocati di recente e fa contare poco la difficoltà, così escono sempre enigmi diversi. Spento = i 100 enigmi fissi di prima.", dove: "aspetto", chiave: "funzioni.classica_varia", predefinito: true, pannello: "Aspetto, premi e negozio" },
  { id: "funzioni.enigmi_v3", sezione: "contenuti", nome: "Enigmi v3 di Mira", cosa: "La produzione di enigmi di Mira sul pod usa la pipeline v3: 5 indizi con ruoli (contrasto, contesto, meccanismo, limite, chiusura), solutore cieco in ognuna delle 6 lingue (serve a dare la difficoltà: non scarta, ma se non indovina mai lo segnala in «Da approvare»). Se una regola boccia un indizio Mira riscrive solo quello; l'enigma si salva con le lingue riuscite, le altre restano fuori col motivo. Spento = pipeline v2 (scheda madre italiana con revisione per lingua).", dove: "aspetto", chiave: "funzioni.enigmi_v3", predefinito: true },
  { id: "funzioni.fatti_mira", sezione: "contenuti", nome: "Controllo dei fatti di Mira", cosa: "Finito un enigma, Mira lo rilegge in tutte le lingue e cerca gli indizi falsi, anche numeri e date. Quelli falsi li riscrive; se restano dubbi l'enigma arriva in «Da approvare» con l'avviso sull'indizio. Spento = nessuna seconda lettura (enigmi un po' più veloci).", dove: "aspetto", chiave: "funzioni.fatti_mira", predefinito: true },
  { id: "funzioni.motivi_mira", sezione: "contenuti", nome: "Mira impara dagli scarti", cosa: "Quando elimini un enigma scegli il motivo con un tocco («Troppo facile», «Sbagliato», «Brutto»): prima di scrivere gli enigmi nuovi Mira rilegge gli ultimi scartati con il motivo e cerca di non ripeterli. Spento = Mira scrive senza guardare gli scarti.", dove: "aspetto", chiave: "funzioni.motivi_mira", predefinito: true },
  { id: "funzioni.concetti_mira", sezione: "contenuti", nome: "Concetti pronti per Mira", cosa: "Per gli enigmi nuovi Mira prende la prossima parola libera dal catalogo di 15.000 concetti in 6 lingue, in ordine dal lotto 1, saltando quelle già nel gioco o in «Da approvare». Per ora usa solo le circa 2.600 fatte di una parola sola che il gioco conosce in tutte le lingue. Spento = l'elenco di prima e poi parole scelte da Mira.", dove: "aspetto", chiave: "funzioni.concetti_mira", predefinito: true },
  { id: "funzioni.episodi_mira", sezione: "contenuti", nome: "Episodi Detective di Mira", cosa: "Mira scrive da sola sul pod episodi Detective a 6 capitoli (prompt di Andrei): un «___» per capitolo, controlli del codice e di Mira (orari coerenti, una contraddizione verificabile, lingua pulita), indizi veri e falsi, traduzione nelle 6 lingue. Arrivano nella coda «Da approvare» dei casi; si fermano con tanti casi in coda quanti dice la regola casi.tetto_coda (20). Spento = nessun episodio nuovo.", dove: "aspetto", chiave: "funzioni.episodi_mira", predefinito: true },
  { id: "funzioni.aspetto_subito", sezione: "contenuti", nome: "Modifiche del pannello subito", cosa: "Le modifiche fatte nel pannello (regole, avvisi, pagine, ordine della Home, immagini, scritte) arrivano ai giocatori quando riaprono l'app dal multitasking e ogni 10 minuti mentre giocano (regola aspetto.minuti). Spento = arrivano solo quando l'app viene chiusa del tutto e riaperta.", dove: "aspetto", chiave: "funzioni.aspetto_subito", predefinito: true, pannello: "Aspetto, premi e negozio" },
  { id: "funzioni.avvisi_home", sezione: "contenuti", nome: "Avvisi in Home", cosa: "I riquadri creati in Aspetto › Home e avvisi compaiono in cima alla Home, nella lingua del giocatore, con il tasto che apre una parte del gioco o una pagina. Spento = nessun avviso in Home (restano salvati).", dove: "aspetto", chiave: "funzioni.avvisi_home", predefinito: true, pannello: "Aspetto, premi e negozio" },
  { id: "funzioni.pagine_server", sezione: "contenuti", nome: "Pagine create dal pannello", cosa: "Le pagine fatte in Aspetto › Home e avvisi › Pagine (titoli, testi, immagini, tasti) si aprono dai tasti degli avvisi. Spento = i tasti verso le pagine non fanno nulla.", dove: "aspetto", chiave: "funzioni.pagine_server", predefinito: true, pannello: "Aspetto, premi e negozio" },
  { id: "funzioni.risparmio_calore", sezione: "contenuti", nome: "Protezione dal calore", cosa: "Appena l'iPhone si intiepidisce la grafica passa da sola a Eco (animazioni ferme) e la Home chiede meno spesso al server; torna normale quando il telefono si raffredda. Spento = Eco solo quando il telefono è già caldo.", dove: "aspetto", chiave: "funzioni.risparmio_calore", predefinito: true },
  { id: "funzioni.osservatorio_personale", sezione: "contenuti", nome: "Osservatorio personale", cosa: "Sala personale dalla Bacheca con trofei, orbi e costellazioni. Le visite agli amici mostrano solo ritratto, grado e serie già pubblici. Richiede Collezione 3D.", dove: "aspetto", chiave: "funzioni.osservatorio_personale", predefinito: true },
  { id: "funzioni.gesti_ritratto", sezione: "contenuti", nome: "Gesti dei ritratti", cosa: "Gesti brevi dei ritratti nei duelli e nel profilo, nel rispetto delle impostazioni di movimento e risparmio.", dove: "aspetto", chiave: "funzioni.gesti_ritratto", predefinito: true },
  { id: "funzioni.sculture_3d", sezione: "contenuti", nome: "Modelli 3D nel gioco", cosa: "Mostra i modelli di Collezione 3D direttamente nelle schermate. Spegnilo per mantenere solo i dettagli dei singoli oggetti e la galleria interna. Con Eco o protezione termica attiva tornano le illustrazioni.", dove: "aspetto", chiave: "funzioni.sculture_3d", predefinito: true },
  { id: "funzioni.collezione_3d", sezione: "contenuti", nome: "Collezione 3D", cosa: "Mostra le sculture decorative nel gioco. La rotazione manuale è riservata agli amministratori nella Galleria 3D della Bacheca. Se disattivata restano le illustrazioni e le regole dei premi non cambiano.", dove: "aspetto", chiave: "funzioni.collezione_3d", predefinito: true },
  { id: "funzioni.animazioni_leggere", sezione: "contenuti", nome: "Animazioni leggere", cosa: "Contro il telefono bollente: le animazioni di sfondo (cielo, orbe, cornici, video del profilo) si muovono 20 volte al secondo invece di 30 e si fermano dopo 10 secondi senza tocchi; con la grafica Eco restano ferme del tutto. I numeri si cambiano con le regole grafica.fps_ambiente e grafica.riposo_secondi. Spento = come prima (30 al secondo, ferme dopo 15 secondi).", dove: "aspetto", chiave: "funzioni.animazioni_leggere", predefinito: true },
  { id: "funzioni.celestial", sezione: "contenuti", nome: "Edizione Celestial", cosa: "La Home come sala dell'osservatorio, con la sfera e la scelta Classica/Classificata dorata, e il benvenuto con Mira. Spento = Home e benvenuto di prima; le altre schermate restano nel nuovo stile.", dove: "aspetto", chiave: "funzioni.celestial", predefinito: true },
  { id: "funzioni.musica_server", sezione: "contenuti", nome: "Musica dal server", cosa: "Chi ha acceso «Musica ambient» sente i brani scaricati dal server (quelli di Natale solo fino al 6/1). Spento = la musica di prima, dentro l'app.", dove: "aspetto", chiave: "funzioni.musica_server", predefinito: true },
  { id: "surrexi.creazioni", sezione: "contenuti", nome: "Creazioni di Mira", cosa: "Enigma infinito e «Fai scrivere un caso» del Detective, visibili solo se Mira li sa fare.", dove: "raccolta", chiave: "cfg:surrexi-giocatori", campo: "creazioni", predefinito: false, pannello: "Mira" },
  { id: "surrexi.fuori", sezione: "contenuti", nome: "Mira fuori servizio", cosa: "Acceso = i giocatori vedono «Mira è fuori servizio» e i messaggi non si consumano.", dove: "raccolta", chiave: "cfg:aethra-fuori", campo: "fuori", predefinito: false, delicato: true, pannello: "Mira" },

  // ---------------------------------------------------------------- avanzate
  { id: "categorie-pareri", sezione: "tecnico", nome: "Categorie dei pareri", cosa: "Permette di filtrare i pareri per idea, errore, enigma o altro.", dove: "utenti", chiave: "categorie-pareri:v1", campo: "attivo", base: cataloghi.categorie_pareri_5a, predefinito: false },
  { id: "novita-app", sezione: "tecnico", nome: "Novità dell’app", cosa: "Pubblica le ultime cinque novità con la versione corrispondente.", dove: "utenti", chiave: "novita-app:v1", campo: "attivo", base: cataloghi.novita_app_5a, predefinito: false },
  { id: "allarme-errori", sezione: "tecnico", nome: "Allarme errori", cosa: "Avvisa nel pannello quando gli errori dell’app superano la soglia oraria.", dove: "raccolta", chiave: "allarme-errori:v1", campo: "attivo", base: cataloghi.allarme_errori_5a, predefinito: false },
  { id: "errori-aggregati", sezione: "tecnico", nome: "Rapporto errori app", cosa: "Raggruppa le segnalazioni per versione e tipo per 30 giorni.", dove: "raccolta", chiave: "cfg:errori-aggregati:v1", campo: "attivo", base:{version:1}, predefinito:true },
  // PR di Codex 5A lotti 1-2 (gruppo 14/12): le funzioni che avevano solo la loro pagina admin
  ...(base_bentornato ? [{ id: "bentornato", sezione: "giocatori", nome: "Bentornato dopo una pausa", cosa: "Dopo 14 giorni senza giocare manda un saluto nella lingua del giocatore, senza premi.", dove: "utenti", chiave: "cfg:bentornato", campo: "attivo", base: base_bentornato, predefinito: false }] : []),
  ...(base_limiti_scritture ? [{ id: "limiti-scritture", sezione: "giocatori", nome: "Limiti giornalieri per giocatore", cosa: "Massimo al giorno per pareri (5), segnalazioni (10), amicizie (20) e inviti ai Club (20).", dove: "utenti", chiave: "cfg:limiti-scritture", campo: "attivo", base: base_limiti_scritture, predefinito: false, delicato: true }] : []),
  ...(base_tentativi_recupero ? [{ id: "tentativi-recupero", sezione: "giocatori", nome: "Attesa per il recupero password", cosa: "Dopo 5 codici sbagliati fa aspettare sempre di più prima di riprovare.", dove: "utenti", chiave: "cfg:tentativi-recupero", campo: "attivo", base: base_tentativi_recupero, predefinito: false, delicato: true }] : []),
  ...(base_silenzio ? [{ id: "silenzio-notturno", sezione: "giocatori", nome: "Silenzio notturno delle notifiche", cosa: "Le notifiche mandate dal server partono solo tra le 8 e le 22.", dove: "utenti", chiave: "cfg:silenzio", campo: "attivo", base: base_silenzio, predefinito: false }] : []),
  ...(base_parola_settimana ? [{ id: "parola-settimana", sezione: "eventi", nome: "Parola della settimana", cosa: "Una parola diversa ogni lunedì, in sei lingue.", dove: "utenti", chiave: "cfg:parola-settimana", campo: "attivo", base: base_parola_settimana, predefinito: false }] : []),
  ...(base_modalita_settimana ? [{ id: "modalita-settimana", sezione: "eventi", nome: "Modalità della settimana", cosa: "Consiglia una modalità diversa ogni settimana, in sei lingue.", dove: "utenti", chiave: "cfg:modalita-settimana", campo: "attivo", base: base_modalita_settimana, predefinito: false }] : []),
  ...(base_enigma_consigliato ? [{ id: "enigma-consigliato", sezione: "eventi", nome: "Enigma consigliato del giorno", cosa: "Un enigma del catalogo al giorno, senza ripetizioni per 30 giorni.", dove: "utenti", chiave: "cfg:enigma-consigliato", campo: "attivo", base: base_enigma_consigliato, predefinito: false }] : []),
  { id: "manutenzione", sezione: "tecnico", nome: "Manutenzione programmata", cosa: "Nella finestra scelta sospende il gioco e mostra un avviso. Si accende solo quando serve.", dove: "utenti", chiave: "cfg:manutenzione", campo: "attivo", base: base_manutenzione, predefinito: false, delicato: true, pannello: "Manutenzione" },
  { id: "versione-minima", sezione: "tecnico", nome: "Versione minima dell’app", cosa: "Chiede di aggiornare a chi ha una versione più vecchia di quella scelta. Si accende solo quando serve.", dove: "utenti", chiave: "cfg:versione-minima", campo: "attivo", base: base_versione_minima, predefinito: false, delicato: true },
  { id: "sola-lettura", sezione: "tecnico", nome: "Sola lettura", cosa: "Sospende le richieste di modifica dei giocatori durante un’emergenza.", dove: "utenti", chiave: "sola-lettura:v1", campo: "attivo", predefinito: false, delicato:true },
  { id: "pagamenti.sandbox", sezione: "tecnico", nome: "Accetta acquisti di prova", cosa: "Acquisti di prova (TestFlight, sandbox Apple). Da tenere spento quando l'app è sullo store.", dove: "utenti", chiave: "cfg:pagamenti", campo: "sandbox", predefinito: false, delicato: true },
  { id: "ambiente.saghe", sezione: "tecnico", nome: "Saghe Detective in arrivo da sole", cosa: "Gli episodi delle saghe entrano da soli tra i casi da approvare. Si cambia su Cloudflare (SAGHE_SPENTE).", dove: "ambiente", variabile: "SAGHE_SPENTE", inverso: true, predefinito: true },
  { id: "ambiente.condivisione", sezione: "tecnico", nome: "Pagine di condivisione", cosa: "Pagine pubbliche per condividere risultati. Acceso dal 13/12 in wrangler.jsonc (ALLUSIVE_CONDIVISIONE_ATTIVA = 1).", dove: "ambiente", variabile: "ALLUSIVE_CONDIVISIONE_ATTIVA", uguale: "1", predefinito: true },
];

export const perId = new Map(INTERRUTTORI.map((x) => [x.id, x]));
const MESSAGGIO_FUORI = "Mira è fuori servizio per un po'. I tuoi messaggi non vengono consumati: riprova più tardi.";

// Regola del manifesto valida adesso (rispetta dal/al come AspettoRemoto nell'app)
function regolaAttiva(regole, chiave, ora) {
  const r = regole && regole[chiave];
  if (!r || typeof r !== "object") return null;
  if (r.dal && Date.parse(r.dal) > ora) return null;
  if (r.al && Date.parse(r.al) <= ora) return null;
  return r;
}

// ---------------------------------------------------------------- dentro un Durable Object (Utenti o Raccolta)
// GET  → { valori: { id: true|false|null } }   (null = mai impostato: vale il predefinito)
// POST { id, acceso, chi } → scrive solo il campo di quell'interruttore, senza toccare il resto
export async function nelDO(st, dove, req, b, ora = Date.now()) {
  const voci = INTERRUTTORI.filter((x) => x.dove === dove && !x.inArrivo);
  if (req.method === "POST") {
    const v = perId.get(String(b && b.id || ""));
    if (!v || v.dove !== dove || v.inArrivo) return Response.json({ errore: "Interruttore sconosciuto." }, { status: 400 });
    if (typeof b.acceso !== "boolean") return Response.json({ errore: "Serve acceso: true o false." }, { status: 400 });
    const prima = (await st.get(v.chiave)) || {};
    const dopo = { ...(v.base || {}), ...prima, [v.campo]: b.acceso };
    const quando = new Date(ora).toISOString(), chi = String(b.chi || "admin").slice(0, 40);
    // stessi registri delle rotte di prima: l'audit delle monete e «chi/quando» di Mira ed espansioni
    if (v.chiave === "cfg:eco") dopo.audit = [...(prima.audit || []), { t: quando, chi, scritture: b.acceso, nota: "Interruttori del pannello" }].slice(-50);
    if (v.chiave === "cfg:aethra-fuori") { dopo.messaggio = b.acceso ? prima.messaggio || MESSAGGIO_FUORI : ""; dopo.t = quando; dopo.chi = chi; }
    if (v.chiave === "cfg:surrexi-giocatori") { dopo.t = quando; dopo.chi = chi; }
    if (v.chiave === "cfg:espansioni") { dopo.da = chi; dopo.t = quando; }
    await st.put(v.chiave, dopo);
    if (v.chiave.startsWith("cache5a:")) scartaConfig(st,v.chiave.slice(8));
    const storia = (await st.get("interruttori:storia")) || {};
    storia[v.id] = { quando, chi };
    await st.put("interruttori:storia", storia);
  }
  const chiavi = [...new Set(voci.map((x) => x.chiave))];
  const letti = chiavi.length ? await st.get(chiavi) : new Map();
  const valori = {};
  for (const v of voci) {
    const c = letti.get(v.chiave);
    valori[v.id] = c && typeof c[v.campo] === "boolean" ? c[v.campo] : null;
  }
  return Response.json({ valori, storia: (await st.get("interruttori:storia")) || {} });
}

// ---------------------------------------------------------------- dal Worker (rotta /api/gestione/interruttori)
// fetchers = { utenti, raccolta, aspetto }: funzioni (percorso, opzioni) → Promise<Response> verso i Durable Object
export async function elenco(env, { utenti, raccolta, aspetto }, ora = Date.now()) {
  const leggi = async (p) => { try { const r = await p; return r.ok ? await r.json() : null; } catch (e) { return null; } };
  const [u, r, m] = await Promise.all([
    leggi(utenti("/api/acc/admin-interruttori")),
    leggi(raccolta("/api/eco-int/interruttori")),
    leggi(aspetto("/manifesto")),
  ]);
  const voci = INTERRUTTORI.map((v) => {
    let valore = null, quando = null, chi = null, letto = true;
    if (v.inArrivo) valore = null;
    else if (v.dove === "aspetto") {
      if (!m) letto = false;
      const r0 = regolaAttiva(m && m.regole, v.chiave, ora);
      if (r0 && typeof r0.valore === "boolean") { valore = r0.valore; quando = r0.quando || null; chi = r0.chi || null; }
    } else if (v.dove === "ambiente") {
      const x = env[v.variabile];
      valore = v.inverso ? !x : v.uguale != null ? x === v.uguale : !!x;
    } else {
      const fonte = v.dove === "utenti" ? u : r;
      if (!fonte) letto = false;
      valore = fonte && fonte.valori ? fonte.valori[v.id] ?? null : null;
      const s = fonte && fonte.storia && fonte.storia[v.id];
      if (s) { quando = s.quando; chi = s.chi; }
    }
    const acceso = valore == null ? v.predefinito : valore;
    return {
      id: v.id, sezione: v.sezione, nome: v.nome, cosa: v.cosa, acceso, predefinito: v.predefinito,
      cambiato: acceso !== v.predefinito, quando, chi, delicato: !!v.delicato,
      modificabile: !v.inArrivo && v.dove !== "ambiente" && letto,
      ...(v.inArrivo ? { inArrivo: v.inArrivo } : {}),
      ...(v.dove === "ambiente" ? { cloudflare: v.variabile } : {}),
      ...(!letto ? { nonLetto: true } : {}),
      ...(v.pannello ? { pannello: v.pannello } : {}),
    };
  });
  return { sezioni: SEZIONI, voci, aggiornato: new Date(ora).toISOString() };
}

export async function cambia(env, fetchers, b, chi, ora = Date.now()) {
  const v = perId.get(String(b && b.id || ""));
  if (!v) return { errore: "Interruttore sconosciuto.", status: 400 };
  if (typeof b.acceso !== "boolean") return { errore: "Serve acceso: true o false.", status: 400 };
  if (v.inArrivo) return { errore: "Questa funzione arriva con la " + v.inArrivo + ": non è ancora nel gioco.", status: 409 };
  if (v.dove === "ambiente") return { errore: "Si cambia dalla dashboard di Cloudflare (" + v.variabile + ").", status: 409 };
  const corpo = JSON.stringify({ id: v.id, acceso: b.acceso, chi });
  let r;
  if (v.dove === "aspetto") {
    r = await fetchers.aspetto("/approva-regola", { method: "POST", body: JSON.stringify({ tipo: "regola", chiave: v.chiave, valore: b.acceso, chi }) });
  } else {
    r = await (v.dove === "utenti" ? fetchers.utenti("/api/acc/admin-interruttori", { method: "POST", body: corpo })
      : fetchers.raccolta("/api/eco-int/interruttori", { method: "POST", body: corpo }));
  }
  if (!r.ok) return { errore: "Il server non ha salvato l'interruttore (" + r.status + ").", status: 502 };
  return { ok: true, voce: (await elenco(env, fetchers, ora)).voci.find((x) => x.id === v.id) };
}

// Frase del registro azioni
export const frase = (b) => {
  const v = perId.get(String(b && b.id || ""));
  return v && typeof b.acceso === "boolean" ? "interruttore «" + v.nome + "» " + (b.acceso ? "ACCESO" : "spento") : null;
};

// ---------------------------------------------------------------- accensione una tantum (13/12/2026)
// Andrei, 13/12 19:54: «solo quelli che mi costringono ad aprire iva spenti, tutto il resto lo voglio acceso».
// Le funzioni qui sotto si accendono UNA volta sola al primo avvio del server aggiornato; se poi l'admin
// le spegne dal pannello restano spente. Restano spente: Guadagni, acquisti in euro, annunci e acquisti
// di prova (partita IVA), Creazioni di Mira (serve Mira accesa per i giocatori), «Mira fuori servizio»
// (non è una funzione), «premi di valore solo con email confermata» (è un blocco, non una funzione).
export const ACCESE_13_12 = ["funzioni.domanda_eta", "funzioni.avviso_genitori", "fasce", "eventi", "badge", "sfida-diretta", "espansioni.auto"];
export const SEGNO_ACCESE = "interruttori:accese-20261213";
const CHI_ACCESE = "andrei (13/12: funzioni nuove accese)";

// dentro i Durable Object Utenti e Raccolta
export async function accendiUnaVolta(st, dove, ora = Date.now()) {
  if (await st.get(SEGNO_ACCESE)) return;
  await st.put(SEGNO_ACCESE, new Date(ora).toISOString());
  const quando = new Date(ora).toISOString();
  const storia = (await st.get("interruttori:storia")) || {};
  for (const v of INTERRUTTORI) {
    if (v.dove !== dove || v.inArrivo || !ACCESE_13_12.includes(v.id)) continue;
    const prima = (await st.get(v.chiave)) || {};
    const dopo = { ...(v.base || {}), ...prima, [v.campo]: true };
    if (v.chiave === "cfg:espansioni") { dopo.da = CHI_ACCESE; dopo.t = quando; }
    await st.put(v.chiave, dopo);
    if (v.chiave.startsWith("cache5a:")) scartaConfig(st,v.chiave.slice(8));
    storia[v.id] = { quando, chi: CHI_ACCESE };
  }
  await st.put("interruttori:storia", storia);
}

// Andrei 13/12 20:45 «VOGLIO TUTTO ACCESO»: secondo giro, una volta sola anche questo.
export const ACCESE_13_12_B = ["conferma-email.premiValore"];
export async function accendiUnaVoltaB(st, ora = Date.now()) {
  const segno = SEGNO_ACCESE + "-b";
  if (await st.get(segno)) return;
  await st.put(segno, new Date(ora).toISOString());
  const quando = new Date(ora).toISOString(), storia = (await st.get("interruttori:storia")) || {};
  for (const v of INTERRUTTORI) {
    if (v.dove !== "utenti" || v.inArrivo || !ACCESE_13_12_B.includes(v.id)) continue;
    await st.put(v.chiave, { ...(v.base || {}), ...((await st.get(v.chiave)) || {}), [v.campo]: true });
    storia[v.id] = { quando, chi: "andrei (13/12: tutto acceso)" };
  }
  await st.put("interruttori:storia", storia);
}

// Terzo giro (13/12 sera): funzioni dei lotti 3 e 4 di Codex, accese come chiesto da Andrei.
// «Sola lettura» resta spenta: è il freno d'emergenza, non una funzione.
export const ACCESE_13_12_C = ["promemoria-ospite", "traguardi-posta", "consigli-caricamento", "limite-amici", "limite-club", "stato-profilo",
  "reazioni-sfide", "annuncio-giorno", "archivio-stagioni", "caso-settimana", "bonus-orario", "categorie-pareri", "novita-app", "allarme-errori"];
export async function accendiUnaVoltaC(st, dove, ora = Date.now()) {
  const segno = SEGNO_ACCESE + "-c";
  if (await st.get(segno)) return;
  await st.put(segno, new Date(ora).toISOString());
  const quando = new Date(ora).toISOString(), storia = (await st.get("interruttori:storia")) || {};
  for (const v of INTERRUTTORI) {
    if (v.dove !== dove || v.inArrivo || !ACCESE_13_12_C.includes(v.id)) continue;
    await st.put(v.chiave, { ...(v.base || {}), ...((await st.get(v.chiave)) || {}), [v.campo]: true });
    storia[v.id] = { quando, chi: "andrei (13/12: tutto acceso)" };
  }
  await st.put("interruttori:storia", storia);
}

// Quarto giro una tantum (gruppo PR Codex 14/12, regola di Andrei: tutto acceso tranne partita IVA ed emergenze).
// Manutenzione e versione minima restano spente: si accendono solo quando servono, come «Sola lettura».
export const ACCESE_14_12_D = ["bentornato", "limiti-scritture", "tentativi-recupero", "silenzio-notturno", "parola-settimana", "modalita-settimana", "enigma-consigliato"];
export async function accendiUnaVoltaD(st, dove, ora = Date.now()) {
  const segno = SEGNO_ACCESE + "-d";
  if (await st.get(segno)) return;
  await st.put(segno, new Date(ora).toISOString());
  const quando = new Date(ora).toISOString(), storia = (await st.get("interruttori:storia")) || {};
  for (const v of INTERRUTTORI) {
    if (v.dove !== dove || v.inArrivo || !ACCESE_14_12_D.includes(v.id)) continue;
    await st.put(v.chiave, { ...(v.base || {}), ...((await st.get(v.chiave)) || {}), [v.campo]: true });
    storia[v.id] = { quando, chi: "andrei (14/12: tutto acceso)" };
  }
  await st.put("interruttori:storia", storia);
}

// regole del manifesto (Durable Object Aspetto): `approva` scrive una regola come «/approva-regola»
export async function accendiRegoleUnaVolta(st, approva) {
  if (await st.get(SEGNO_ACCESE)) return;
  await st.put(SEGNO_ACCESE, new Date().toISOString());
  for (const v of INTERRUTTORI) {
    if (v.dove !== "aspetto" || v.inArrivo || !ACCESE_13_12.includes(v.id)) continue;
    await approva({ tipo: "regola", chiave: v.chiave, valore: true, chi: CHI_ACCESE });
  }
}
