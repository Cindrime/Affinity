# Testi di privacy, termini e supporto di Allusive nelle 6 lingue.
# Segnaposti: {NOME} {INDIRIZZO} {EMAIL} {DATA} (da strumenti/legale/dati.json).
# Una sezione = (titolo, html). Le tabelle sono righe di celle.
# La versione italiana è quella di riferimento: in caso di dubbio vale l'italiano.

PRIVACY = {}
TERMINI = {}
SUPPORTO = {}
ETICHETTE = {}

# ------------------------------------------------------------------ italiano
ETICHETTE['it'] = dict(privacy='Informativa privacy', termini="Termini d'uso", supporto='Supporto',
                       aggiornato='Ultimo aggiornamento', lingue='Lingue', riferimento='')
PRIVACY['it'] = [
    (None, "<p>Allusive è un gioco di parole di {NOME}. Raccogliamo solo i dati che servono per giocare, salvare i progressi e far funzionare le funzioni online. <b>Non vendiamo i tuoi dati a nessuno.</b></p>"),
    ('Titolare del trattamento', "<p>{NOME}, {INDIRIZZO}. Email: <a href=\"mailto:{EMAIL}\">{EMAIL}</a>.</p>"),
    ('Quali dati e perché', 'TABELLA', [
        ['Dati', 'A cosa servono', 'Base giuridica (GDPR art. 6)', 'Per quanto tempo'],
        ['Email, password (solo cifrata), nickname, nome, codice AFF-…; se accedi con Apple o Google, l’identificativo e l’email che ci passano (Apple può nascondere la tua email vera)', 'Creare e proteggere l’account, recuperare la password', 'Contratto (6.1.b)', 'Finché l’account esiste'],
        ['Progressi: livello, monete, parole trovate, ultime 150 partite, oggetti, impostazioni', 'Salvare il gioco e ritrovarlo su un altro telefono', 'Contratto', 'Finché l’account esiste'],
        ['Classifiche, leghe, tornei, duelli, stanze, club, amici, regali', 'Funzioni online e social', 'Contratto', 'Classifiche 12 mesi; il resto finché l’account esiste'],
        ['Tentativi, voti, segnalazioni, enigmi proposti', 'Migliorare enigmi e difficoltà', 'Interesse legittimo (6.1.f)', 'Fino a 24 mesi, poi solo in forma aggregata'],
        ['Messaggi scritti a Surrexi e le sue risposte (se la funzione è attiva)', 'Far rispondere Surrexi e, se non ti opponi, migliorarla', 'Contratto; interesse legittimo con diritto di opposizione', 'Fino a 12 mesi'],
        ['Acquisti: identificativo della transazione, prodotto, data (il pagamento lo gestisce Apple: non vediamo i dati della tua carta)', 'Consegnare monete e abbonamenti, evitare doppi addebiti', 'Contratto; obbligo di legge per i dati fiscali', '10 anni (obbligo fiscale)'],
        ['Segnali anti-trucchi (tempi, numero di partite)', 'Classifiche corrette', 'Interesse legittimo', '12 mesi'],
        ['Dati tecnici: indirizzo IP, modello di telefono, errori dell’app', 'Sicurezza e funzionamento', 'Interesse legittimo', 'Registri del server 30 giorni'],
        ['Identificativo pubblicitario e dati degli annunci', 'Video con premio, solo se scegli di guardarli (Google AdMob)', 'Consenso (richiesta di Apple e modulo di Google)', 'Gestiti da Google'],
        ['Voce, solo mentre tieni premuto il microfono', 'Trasformare in testo la parola dettata', 'Contratto', 'Non la salviamo: la trascrive il riconoscimento vocale del telefono'],
    ]),
    (None, "<p>I backup notturni del server tengono una copia dei dati per 7 giorni, per ripristinarli in caso di guasto. Il widget sulla Home e le notifiche promemoria usano solo dati salvati sul telefono.</p>"),
    ('A chi li affidiamo', 'TABELLA', [
        ['Fornitore', 'Ruolo', 'Dove'],
        ['Cloudflare (Workers, Durable Objects)', 'Server del gioco e archivio dei dati', 'UE e USA, clausole contrattuali tipo'],
        ['RunPod, Thunder Compute', 'Server con scheda grafica dove gira Surrexi, la nostra IA (i messaggi non vanno ad altre aziende di IA)', 'USA, clausole contrattuali tipo'],
        ['Apple', 'Accedi con Apple, pagamenti dell’App Store, riconoscimento vocale', 'Secondo l’informativa di Apple'],
        ['Google', 'Accedi con Google, annunci AdMob', 'UE e USA'],
        ['Resend', 'Email per recuperare la password', 'USA, clausole contrattuali tipo'],
    ]),
    ('Pubblicità e tracciamento', "<p>Gli annunci compaiono solo se scegli di guardare un video per avere un premio. Prima del primo video l’iPhone ti chiede se Allusive può usare l’identificativo pubblicitario: se dici no, i video restano non personalizzati e il gioco funziona uguale. Nell’Unione Europea Google ti mostra anche il suo modulo di consenso, che puoi cambiare da Impostazioni.</p>"),
    ('I tuoi diritti', "<p>Puoi chiedere di vedere, correggere, cancellare o portare via i tuoi dati, limitarne l’uso e opporti all’uso per migliorare Surrexi. Scrivi a <a href=\"mailto:{EMAIL}\">{EMAIL}</a>: rispondiamo entro 30 giorni. Puoi anche presentare reclamo al Garante per la protezione dei dati personali (garanteprivacy.it) o all’autorità del tuo paese.</p>"),
    ('Eliminare l’account', "<p>Da <b>Impostazioni → Account → Elimina account</b> cancelli in ogni momento account e progressi dal server. Restano solo i dati che la legge ci obbliga a tenere (per esempio quelli fiscali degli acquisti) e, per massimo 7 giorni, la copia nei backup. Gli abbonamenti si annullano dalle impostazioni dell’App Store.</p>"),
    ('Minori', "<p>Per creare un account servono almeno 14 anni; sotto i 14 anni serve il consenso di un genitore. Si può giocare come ospite senza account.</p>"),
    ('Sicurezza', "<p>Connessioni cifrate (HTTPS), password mai salvate in chiaro, accesso ai dati solo per chi gestisce il gioco.</p>"),
    ('Modifiche', "<p>Se cambiamo questa informativa aggiorniamo la data in alto e, per i cambiamenti importanti, lo diciamo nell’app.</p>"),
]
TERMINI['it'] = [
    (None, "<p>Giocando ad Allusive accetti queste regole. Allusive è gratuito; alcune cose si possono comprare con soldi veri tramite l’App Store.</p>"),
    ('Il servizio', "<p>Allusive è il gioco di associazioni di parole di {NOME}. Surrexi è la guida del gioco, basata su un’intelligenza artificiale. Il gioco può cambiare, fermarsi per manutenzione o chiudere: in caso di chiusura avvisiamo almeno 30 giorni prima.</p>"),
    ('Account', "<p>Uno per persona, con dati veri. Sei responsabile di ciò che succede con il tuo account. Il nickname non può imitare altre persone né essere offensivo: possiamo cambiarlo.</p>"),
    ('Età', "<p>Almeno 14 anni, oppure il consenso di un genitore.</p>"),
    ('Comportamento', "<p>È vietato barare (programmi, più account, partite truccate), insultare o molestare altri giocatori, usare nickname, nomi di club o enigmi offensivi, cercare di forzare il server. Puoi segnalare un giocatore o un contenuto dal gioco o scrivendo a <a href=\"mailto:{EMAIL}\">{EMAIL}</a>: interveniamo entro 24 ore sui contenuti offensivi. I risultati sospetti possono essere annullati.</p>"),
    ('Monete, gettoni, oggetti e titoli', "<p>Sono virtuali e servono solo dentro il gioco: non sono denaro, non si convertono in denaro e non si vendono. Si possono regalare solo agli amici nel gioco, entro i limiti previsti. Se un errore assegna premi non dovuti, possiamo correggerli.</p>"),
    ('Acquisti e abbonamenti', "<p>Monete e Allusive Plus si comprano con l’App Store e il pagamento lo gestisce Apple, alle condizioni di Apple. Allusive Plus è un abbonamento mensile che si rinnova da solo finché non lo annulli dalle impostazioni dell’App Store, almeno 24 ore prima della scadenza. Per i rimborsi vale la procedura di Apple (reportaproblem.apple.com). Comprando contenuti digitali che ricevi subito accetti che il diritto di recesso di 14 giorni non si applichi, nei limiti di legge.</p>"),
    ('Ruota della fortuna', "<p>Le probabilità di ogni premio sono scritte sotto la ruota. I premi sono solo oggetti del gioco.</p>"),
    ('Enigmi proposti dai giocatori', "<p>Chi propone un enigma garantisce che è suo e ci dà il permesso gratuito e senza scadenza di pubblicarlo, modificarlo e usarlo per migliorare Surrexi. L’autore resta citato con il nickname.</p>"),
    ('Contenuti creati con l’IA', "<p>Alcuni testi, casi Detective, immagini e animazioni del gioco sono creati con l’intelligenza artificiale e rivisti da noi. Surrexi può sbagliare o rispondere in modo inatteso: non usarla per decisioni importanti e non scriverle dati personali o sensibili. Se trovi una risposta inadatta, segnalala.</p>"),
    ('Avversari simulati', "<p>Quando non ci sono abbastanza giocatori collegati, nei duelli, nelle stanze e nei tornei alcune partite possono essere contro avversari simulati dal gioco, che compaiono anche nelle classifiche. Non ricevono mai premi: se uno di loro arriva in una posizione premiata, il premio va al giocatore che lo segue.</p>"),
    ('Pubblicità', "<p>Alcuni premi si ottengono guardando un video, solo se lo scegli (Google AdMob).</p>"),
    ('Sospensione', "<p>Chi viola queste regole può essere bloccato, con o senza preavviso secondo la gravità. Puoi chiedere spiegazioni a <a href=\"mailto:{EMAIL}\">{EMAIL}</a>.</p>"),
    ('Responsabilità', "<p>Il gioco è fornito «così com’è». Non rispondiamo di perdite di progressi dovute a guasti, salvo dolo o colpa grave. Restano salvi i diritti del consumatore previsti dalla legge.</p>"),
    ('Modifiche', "<p>Se cambiamo questi termini lo diciamo nell’app almeno 15 giorni prima. Continuando a giocare li accetti.</p>"),
    ('Legge e foro', "<p>Legge italiana. Per i consumatori è competente il giudice del luogo in cui risiedono; restano salve le norme a tutela dei consumatori del paese di residenza.</p>"),
    ('Apple', "<p>Queste regole sono tra te e {NOME}, non con Apple. Per l’app scaricata dall’App Store valgono anche i termini standard di Apple (EULA): <a href=\"https://www.apple.com/legal/internet-services/itunes/dev/stdeula/\">apple.com/legal/…/stdeula</a>.</p>"),
    (None, "<p>Titolare: {NOME}, {INDIRIZZO}, <a href=\"mailto:{EMAIL}\">{EMAIL}</a>.</p>"),
]
SUPPORTO['it'] = [
    (None, "<p>Hai un problema con Allusive o un’idea? Scrivici a <a href=\"mailto:{EMAIL}\">{EMAIL}</a>: rispondiamo di solito entro 2 giorni lavorativi. Dal gioco puoi anche usare <b>Impostazioni → Segnala un problema</b>.</p>"),
    ('Domande frequenti', "<p><b>Ho cambiato telefono: come ritrovo i progressi?</b> Entra con lo stesso account (email, Apple o Google): i progressi sono salvati sul server.</p>"
                           "<p><b>Ho comprato monete ma non sono arrivate.</b> Apri il Negozio con la connessione attiva: l’acquisto viene verificato e accreditato. Se non basta, scrivici con la data dell’acquisto.</p>"
                           "<p><b>Come annullo Allusive Plus?</b> Impostazioni dell’iPhone → il tuo nome → Abbonamenti → Allusive.</p>"
                           "<p><b>Come elimino l’account?</b> Nel gioco: Impostazioni → Account → Elimina account.</p>"
                           "<p><b>Rimborsi</b>: li gestisce Apple su reportaproblem.apple.com.</p>"),
]

# ------------------------------------------------------------------ English
ETICHETTE['en'] = dict(privacy='Privacy policy', termini='Terms of use', supporto='Support',
                       aggiornato='Last updated', lingue='Languages', riferimento='This is a translation: if in doubt, the Italian version prevails.')
PRIVACY['en'] = [
    (None, "<p>Allusive is a word game by {NOME}. We only collect the data needed to play, save your progress and run the online features. <b>We never sell your data.</b></p>"),
    ('Data controller', "<p>{NOME}, {INDIRIZZO}. Email: <a href=\"mailto:{EMAIL}\">{EMAIL}</a>.</p>"),
    ('What data and why', 'TABELLA', [
        ['Data', 'Purpose', 'Legal basis (GDPR art. 6)', 'How long'],
        ['Email, password (hashed only), nickname, name, AFF-… code; if you sign in with Apple or Google, the identifier and email they send us (Apple can hide your real email)', 'Create and protect your account, recover your password', 'Contract (6.1.b)', 'As long as the account exists'],
        ['Progress: level, coins, words found, last 150 games, items, settings', 'Save the game and restore it on another phone', 'Contract', 'As long as the account exists'],
        ['Leaderboards, leagues, tournaments, duels, rooms, clubs, friends, gifts', 'Online and social features', 'Contract', 'Leaderboards 12 months; the rest as long as the account exists'],
        ['Guesses, votes, reports, submitted puzzles', 'Improve puzzles and difficulty', 'Legitimate interest (6.1.f)', 'Up to 24 months, then aggregated only'],
        ['Messages to Surrexi and its replies (when the feature is on)', 'Let Surrexi answer and, unless you object, improve it', 'Contract; legitimate interest with right to object', 'Up to 12 months'],
        ['Purchases: transaction ID, product, date (Apple handles payment: we never see your card details)', 'Deliver coins and subscriptions, avoid double charges', 'Contract; legal obligation for tax records', '10 years (tax law)'],
        ['Anti-cheat signals (timing, number of games)', 'Fair leaderboards', 'Legitimate interest', '12 months'],
        ['Technical data: IP address, phone model, app errors', 'Security and operation', 'Legitimate interest', 'Server logs 30 days'],
        ['Advertising identifier and ad data', 'Rewarded videos, only if you choose to watch them (Google AdMob)', 'Consent (Apple prompt and Google form)', 'Handled by Google'],
        ['Voice, only while you hold the microphone button', 'Turn the dictated word into text', 'Contract', 'Not stored: transcribed by the phone’s speech recognition'],
    ]),
    (None, "<p>Nightly server backups keep a copy of the data for 7 days to recover from failures. The Home Screen widget and reminder notifications only use data stored on your phone.</p>"),
    ('Who we share it with', 'TABELLA', [
        ['Provider', 'Role', 'Where'],
        ['Cloudflare (Workers, Durable Objects)', 'Game server and data storage', 'EU and USA, standard contractual clauses'],
        ['RunPod, Thunder Compute', 'GPU servers running Surrexi, our own AI (messages are not sent to other AI companies)', 'USA, standard contractual clauses'],
        ['Apple', 'Sign in with Apple, App Store payments, speech recognition', 'Under Apple’s privacy policy'],
        ['Google', 'Sign in with Google, AdMob ads', 'EU and USA'],
        ['Resend', 'Password recovery emails', 'USA, standard contractual clauses'],
    ]),
    ('Ads and tracking', "<p>Ads only appear if you choose to watch a video for a reward. Before the first video your iPhone asks whether Allusive may use the advertising identifier: if you say no, videos stay non-personalised and the game works the same. In the European Union Google also shows its consent form, which you can change in Settings.</p>"),
    ('Your rights', "<p>You can ask to access, correct, delete or export your data, restrict its use and object to its use for improving Surrexi. Write to <a href=\"mailto:{EMAIL}\">{EMAIL}</a>: we reply within 30 days. You can also complain to the Italian Data Protection Authority (garanteprivacy.it) or to the authority in your country.</p>"),
    ('Deleting your account', "<p>In <b>Settings → Account → Delete account</b> you can delete your account and progress from the server at any time. We only keep what the law requires (such as tax records of purchases) and, for up to 7 days, the backup copy. Subscriptions are cancelled in your App Store settings.</p>"),
    ('Children', "<p>You must be at least 14 to create an account; under 14 you need a parent’s consent. You can play as a guest without an account.</p>"),
    ('Security', "<p>Encrypted connections (HTTPS), passwords never stored in clear text, data accessible only to the people who run the game.</p>"),
    ('Changes', "<p>If we change this policy we update the date at the top and, for important changes, we tell you in the app.</p>"),
]
TERMINI['en'] = [
    (None, "<p>By playing Allusive you accept these rules. Allusive is free to play; some items can be bought with real money through the App Store.</p>"),
    ('The service', "<p>Allusive is a word association game by {NOME}. Surrexi is the game’s guide, powered by artificial intelligence. The game may change, pause for maintenance or close: if it closes we will give at least 30 days’ notice.</p>"),
    ('Account', "<p>One per person, with real details. You are responsible for what happens with your account. Nicknames may not impersonate others or be offensive: we may change them.</p>"),
    ('Age', "<p>At least 14 years old, or with a parent’s consent.</p>"),
    ('Conduct', "<p>No cheating (tools, multiple accounts, rigged games), insulting or harassing other players, offensive nicknames, club names or puzzles, or attempts to attack the server. You can report a player or content in the game or by writing to <a href=\"mailto:{EMAIL}\">{EMAIL}</a>: we act on offensive content within 24 hours. Suspicious results may be cancelled.</p>"),
    ('Coins, tokens, items and titles', "<p>They are virtual and only usable in the game: they are not money, cannot be exchanged for money and cannot be sold. They can only be gifted to in-game friends within the set limits. If an error grants rewards by mistake, we may correct them.</p>"),
    ('Purchases and subscriptions', "<p>Coins and Allusive Plus are bought through the App Store and payment is handled by Apple under Apple’s terms. Allusive Plus is a monthly subscription that renews automatically until you cancel it in your App Store settings at least 24 hours before it ends. Refunds follow Apple’s process (reportaproblem.apple.com). By buying digital content delivered immediately you agree that the 14-day right of withdrawal does not apply, as permitted by law.</p>"),
    ('Wheel of fortune', "<p>The odds of each prize are shown under the wheel. Prizes are in-game items only.</p>"),
    ('Player-submitted puzzles', "<p>If you submit a puzzle you confirm it is yours and give us a free, perpetual permission to publish, edit and use it to improve Surrexi. You stay credited by nickname.</p>"),
    ('AI-generated content', "<p>Some texts, Detective cases, images and animations in the game are created with artificial intelligence and reviewed by us. Surrexi can make mistakes or reply unexpectedly: do not rely on it for important decisions and do not share personal or sensitive data with it. If you find an inappropriate reply, report it.</p>"),
    ('Simulated opponents', "<p>When not enough players are online, some duels, rooms and tournaments may include opponents simulated by the game, who also appear in leaderboards. They never receive rewards: if one finishes in a prize position, the prize goes to the next player.</p>"),
    ('Advertising', "<p>Some rewards can be earned by watching a video, only if you choose to (Google AdMob).</p>"),
    ('Suspension', "<p>Players who break these rules may be blocked, with or without notice depending on severity. You can ask for an explanation at <a href=\"mailto:{EMAIL}\">{EMAIL}</a>.</p>"),
    ('Liability', "<p>The game is provided “as is”. We are not liable for lost progress caused by failures, except in cases of wilful misconduct or gross negligence. Your statutory consumer rights are not affected.</p>"),
    ('Changes', "<p>If we change these terms we will tell you in the app at least 15 days in advance. By continuing to play you accept them.</p>"),
    ('Law and jurisdiction', "<p>Italian law. Consumers may bring claims in the courts where they live, and keep the protections of their country of residence.</p>"),
    ('Apple', "<p>These terms are between you and {NOME}, not Apple. For the app downloaded from the App Store, Apple’s standard Licensed Application End User License Agreement also applies: <a href=\"https://www.apple.com/legal/internet-services/itunes/dev/stdeula/\">apple.com/legal/…/stdeula</a>.</p>"),
    (None, "<p>Provider: {NOME}, {INDIRIZZO}, <a href=\"mailto:{EMAIL}\">{EMAIL}</a>.</p>"),
]
SUPPORTO['en'] = [
    (None, "<p>Having trouble with Allusive, or got an idea? Write to <a href=\"mailto:{EMAIL}\">{EMAIL}</a>: we usually reply within 2 working days. In the game you can also use <b>Settings → Report a problem</b>.</p>"),
    ('FAQ', "<p><b>I changed phone: how do I get my progress back?</b> Sign in with the same account (email, Apple or Google): progress is saved on the server.</p>"
            "<p><b>I bought coins but they did not arrive.</b> Open the Shop while online: the purchase is verified and credited. If that does not help, write to us with the purchase date.</p>"
            "<p><b>How do I cancel Allusive Plus?</b> iPhone Settings → your name → Subscriptions → Allusive.</p>"
            "<p><b>How do I delete my account?</b> In the game: Settings → Account → Delete account.</p>"
            "<p><b>Refunds</b> are handled by Apple at reportaproblem.apple.com.</p>"),
]

# ------------------------------------------------------------------ español
ETICHETTE['es'] = dict(privacy='Política de privacidad', termini='Términos de uso', supporto='Soporte',
                       aggiornato='Última actualización', lingue='Idiomas', riferimento='Esto es una traducción: en caso de duda prevalece la versión italiana.')
PRIVACY['es'] = [
    (None, "<p>Allusive es un juego de palabras de {NOME}. Solo recogemos los datos necesarios para jugar, guardar tu progreso y hacer funcionar las funciones en línea. <b>Nunca vendemos tus datos.</b></p>"),
    ('Responsable del tratamiento', "<p>{NOME}, {INDIRIZZO}. Correo: <a href=\"mailto:{EMAIL}\">{EMAIL}</a>.</p>"),
    ('Qué datos y para qué', 'TABELLA', [
        ['Datos', 'Para qué', 'Base jurídica (RGPD art. 6)', 'Cuánto tiempo'],
        ['Correo, contraseña (solo cifrada), apodo, nombre, código AFF-…; si entras con Apple o Google, el identificador y el correo que nos envían (Apple puede ocultar tu correo real)', 'Crear y proteger la cuenta, recuperar la contraseña', 'Contrato (6.1.b)', 'Mientras exista la cuenta'],
        ['Progreso: nivel, monedas, palabras encontradas, últimas 150 partidas, objetos, ajustes', 'Guardar el juego y recuperarlo en otro teléfono', 'Contrato', 'Mientras exista la cuenta'],
        ['Clasificaciones, ligas, torneos, duelos, salas, clubes, amigos, regalos', 'Funciones en línea y sociales', 'Contrato', 'Clasificaciones 12 meses; el resto mientras exista la cuenta'],
        ['Intentos, votos, reportes, acertijos propuestos', 'Mejorar los acertijos y la dificultad', 'Interés legítimo (6.1.f)', 'Hasta 24 meses, luego solo agregados'],
        ['Mensajes a Surrexi y sus respuestas (si la función está activa)', 'Que Surrexi responda y, si no te opones, mejorarla', 'Contrato; interés legítimo con derecho de oposición', 'Hasta 12 meses'],
        ['Compras: identificador de la transacción, producto, fecha (el pago lo gestiona Apple: no vemos los datos de tu tarjeta)', 'Entregar monedas y suscripciones, evitar cobros dobles', 'Contrato; obligación legal fiscal', '10 años (ley fiscal)'],
        ['Señales antitrampas (tiempos, número de partidas)', 'Clasificaciones justas', 'Interés legítimo', '12 meses'],
        ['Datos técnicos: dirección IP, modelo de teléfono, errores de la app', 'Seguridad y funcionamiento', 'Interés legítimo', 'Registros del servidor 30 días'],
        ['Identificador publicitario y datos de anuncios', 'Vídeos con premio, solo si eliges verlos (Google AdMob)', 'Consentimiento (aviso de Apple y formulario de Google)', 'Gestionados por Google'],
        ['Voz, solo mientras mantienes pulsado el micrófono', 'Convertir en texto la palabra dictada', 'Contrato', 'No se guarda: la transcribe el reconocimiento de voz del teléfono'],
    ]),
    (None, "<p>Las copias de seguridad nocturnas guardan los datos durante 7 días para recuperarlos en caso de avería. El widget de la pantalla de inicio y los recordatorios usan solo datos guardados en el teléfono.</p>"),
    ('Con quién los compartimos', 'TABELLA', [
        ['Proveedor', 'Función', 'Dónde'],
        ['Cloudflare (Workers, Durable Objects)', 'Servidor del juego y almacenamiento de datos', 'UE y EE. UU., cláusulas contractuales tipo'],
        ['RunPod, Thunder Compute', 'Servidores con GPU donde funciona Surrexi, nuestra propia IA (los mensajes no se envían a otras empresas de IA)', 'EE. UU., cláusulas contractuales tipo'],
        ['Apple', 'Iniciar sesión con Apple, pagos del App Store, reconocimiento de voz', 'Según la política de Apple'],
        ['Google', 'Iniciar sesión con Google, anuncios AdMob', 'UE y EE. UU.'],
        ['Resend', 'Correos para recuperar la contraseña', 'EE. UU., cláusulas contractuales tipo'],
    ]),
    ('Publicidad y seguimiento', "<p>Los anuncios solo aparecen si eliges ver un vídeo a cambio de un premio. Antes del primer vídeo el iPhone te pregunta si Allusive puede usar el identificador publicitario: si dices que no, los vídeos no se personalizan y el juego funciona igual. En la Unión Europea Google también muestra su formulario de consentimiento, que puedes cambiar en Ajustes.</p>"),
    ('Tus derechos', "<p>Puedes pedir acceder, corregir, borrar o exportar tus datos, limitar su uso y oponerte a su uso para mejorar Surrexi. Escribe a <a href=\"mailto:{EMAIL}\">{EMAIL}</a>: respondemos en 30 días. También puedes reclamar ante la autoridad italiana de protección de datos (garanteprivacy.it) o la de tu país.</p>"),
    ('Eliminar la cuenta', "<p>En <b>Ajustes → Cuenta → Eliminar cuenta</b> borras en cualquier momento la cuenta y el progreso del servidor. Solo conservamos lo que exige la ley (como los datos fiscales de las compras) y, hasta 7 días, la copia de seguridad. Las suscripciones se cancelan en los ajustes del App Store.</p>"),
    ('Menores', "<p>Para crear una cuenta hay que tener al menos 14 años; por debajo de 14 se necesita el consentimiento de un progenitor. Se puede jugar como invitado sin cuenta.</p>"),
    ('Seguridad', "<p>Conexiones cifradas (HTTPS), contraseñas nunca guardadas en claro, acceso a los datos solo para quien gestiona el juego.</p>"),
    ('Cambios', "<p>Si cambiamos esta política actualizamos la fecha de arriba y, si el cambio es importante, lo avisamos en la app.</p>"),
]
TERMINI['es'] = [
    (None, "<p>Al jugar a Allusive aceptas estas reglas. Allusive es gratuito; algunas cosas se pueden comprar con dinero real a través del App Store.</p>"),
    ('El servicio', "<p>Allusive es el juego de asociación de palabras de {NOME}. Surrexi es la guía del juego, basada en inteligencia artificial. El juego puede cambiar, pararse por mantenimiento o cerrar: si cierra, avisaremos con al menos 30 días de antelación.</p>"),
    ('Cuenta', "<p>Una por persona, con datos reales. Eres responsable de lo que ocurra con tu cuenta. El apodo no puede suplantar a otras personas ni ser ofensivo: podemos cambiarlo.</p>"),
    ('Edad', "<p>Al menos 14 años o con el consentimiento de un progenitor.</p>"),
    ('Comportamiento', "<p>Está prohibido hacer trampas (programas, varias cuentas, partidas amañadas), insultar o acosar a otros jugadores, usar apodos, nombres de club o acertijos ofensivos e intentar atacar el servidor. Puedes reportar a un jugador o un contenido desde el juego o escribiendo a <a href=\"mailto:{EMAIL}\">{EMAIL}</a>: actuamos sobre el contenido ofensivo en 24 horas. Los resultados sospechosos pueden anularse.</p>"),
    ('Monedas, fichas, objetos y títulos', "<p>Son virtuales y solo sirven dentro del juego: no son dinero, no se cambian por dinero y no se venden. Solo se pueden regalar a amigos del juego dentro de los límites previstos. Si un error da premios indebidos, podemos corregirlos.</p>"),
    ('Compras y suscripciones', "<p>Las monedas y Allusive Plus se compran en el App Store y el pago lo gestiona Apple, con sus condiciones. Allusive Plus es una suscripción mensual que se renueva sola hasta que la canceles en los ajustes del App Store, al menos 24 horas antes de que termine. Los reembolsos siguen el proceso de Apple (reportaproblem.apple.com). Al comprar contenido digital que recibes al instante aceptas que no se aplique el derecho de desistimiento de 14 días, dentro de lo que permite la ley.</p>"),
    ('Ruleta de la suerte', "<p>Las probabilidades de cada premio aparecen debajo de la ruleta. Los premios son solo objetos del juego.</p>"),
    ('Acertijos propuestos por los jugadores', "<p>Quien propone un acertijo garantiza que es suyo y nos da permiso gratuito y sin plazo para publicarlo, modificarlo y usarlo para mejorar Surrexi. El autor sigue citado con su apodo.</p>"),
    ('Contenido creado con IA', "<p>Algunos textos, casos de Detective, imágenes y animaciones del juego se crean con inteligencia artificial y los revisamos nosotros. Surrexi puede equivocarse o responder de forma inesperada: no la uses para decisiones importantes ni le escribas datos personales o sensibles. Si encuentras una respuesta inadecuada, repórtala.</p>"),
    ('Rivales simulados', "<p>Cuando no hay suficientes jugadores conectados, algunos duelos, salas y torneos pueden incluir rivales simulados por el juego, que también aparecen en las clasificaciones. Nunca reciben premios: si uno queda en una posición premiada, el premio pasa al jugador siguiente.</p>"),
    ('Publicidad', "<p>Algunos premios se obtienen viendo un vídeo, solo si lo eliges (Google AdMob).</p>"),
    ('Suspensión', "<p>Quien incumpla estas reglas puede ser bloqueado, con o sin aviso según la gravedad. Puedes pedir explicaciones en <a href=\"mailto:{EMAIL}\">{EMAIL}</a>.</p>"),
    ('Responsabilidad', "<p>El juego se ofrece «tal cual». No respondemos de pérdidas de progreso por averías, salvo dolo o culpa grave. Se mantienen tus derechos legales como consumidor.</p>"),
    ('Cambios', "<p>Si cambiamos estos términos lo avisaremos en la app con al menos 15 días de antelación. Si sigues jugando, los aceptas.</p>"),
    ('Ley y jurisdicción', "<p>Ley italiana. Los consumidores pueden acudir a los tribunales de su lugar de residencia y conservan las protecciones de su país.</p>"),
    ('Apple', "<p>Estos términos son entre tú y {NOME}, no Apple. Para la app descargada del App Store también se aplica el contrato de licencia estándar de Apple: <a href=\"https://www.apple.com/legal/internet-services/itunes/dev/stdeula/\">apple.com/legal/…/stdeula</a>.</p>"),
    (None, "<p>Responsable: {NOME}, {INDIRIZZO}, <a href=\"mailto:{EMAIL}\">{EMAIL}</a>.</p>"),
]
SUPPORTO['es'] = [
    (None, "<p>¿Tienes un problema con Allusive o una idea? Escríbenos a <a href=\"mailto:{EMAIL}\">{EMAIL}</a>: solemos responder en 2 días laborables. En el juego también puedes usar <b>Ajustes → Reportar un problema</b>.</p>"),
    ('Preguntas frecuentes', "<p><b>He cambiado de teléfono: ¿cómo recupero el progreso?</b> Entra con la misma cuenta (correo, Apple o Google): el progreso está guardado en el servidor.</p>"
                             "<p><b>Compré monedas y no han llegado.</b> Abre la Tienda con conexión: la compra se verifica y se acredita. Si no basta, escríbenos con la fecha de compra.</p>"
                             "<p><b>¿Cómo cancelo Allusive Plus?</b> Ajustes del iPhone → tu nombre → Suscripciones → Allusive.</p>"
                             "<p><b>¿Cómo elimino la cuenta?</b> En el juego: Ajustes → Cuenta → Eliminar cuenta.</p>"
                             "<p><b>Reembolsos</b>: los gestiona Apple en reportaproblem.apple.com.</p>"),
]

# ------------------------------------------------------------------ português (Brasil)
ETICHETTE['pt'] = dict(privacy='Política de privacidade', termini='Termos de uso', supporto='Suporte',
                       aggiornato='Última atualização', lingue='Idiomas', riferimento='Esta é uma tradução: em caso de dúvida, prevalece a versão italiana.')
PRIVACY['pt'] = [
    (None, "<p>Allusive é um jogo de palavras de {NOME}. Coletamos só os dados necessários para jogar, salvar o seu progresso e fazer funcionar os recursos online. <b>Nunca vendemos os seus dados.</b></p>"),
    ('Controlador dos dados', "<p>{NOME}, {INDIRIZZO}. E-mail: <a href=\"mailto:{EMAIL}\">{EMAIL}</a>.</p>"),
    ('Quais dados e por quê', 'TABELLA', [
        ['Dados', 'Para que servem', 'Base legal (GDPR art. 6 / LGPD art. 7)', 'Por quanto tempo'],
        ['E-mail, senha (só criptografada), apelido, nome, código AFF-…; se você entrar com Apple ou Google, o identificador e o e-mail que eles nos enviam (a Apple pode ocultar o seu e-mail real)', 'Criar e proteger a conta, recuperar a senha', 'Contrato', 'Enquanto a conta existir'],
        ['Progresso: nível, moedas, palavras encontradas, últimas 150 partidas, itens, configurações', 'Salvar o jogo e recuperá-lo em outro celular', 'Contrato', 'Enquanto a conta existir'],
        ['Rankings, ligas, torneios, duelos, salas, clubes, amigos, presentes', 'Recursos online e sociais', 'Contrato', 'Rankings 12 meses; o resto enquanto a conta existir'],
        ['Tentativas, votos, denúncias, enigmas sugeridos', 'Melhorar os enigmas e a dificuldade', 'Interesse legítimo', 'Até 24 meses, depois só de forma agregada'],
        ['Mensagens para a Surrexi e as respostas dela (se o recurso estiver ativo)', 'Fazer a Surrexi responder e, se você não se opuser, melhorá-la', 'Contrato; interesse legítimo com direito de oposição', 'Até 12 meses'],
        ['Compras: identificador da transação, produto, data (o pagamento é feito pela Apple: não vemos os dados do seu cartão)', 'Entregar moedas e assinaturas, evitar cobranças duplas', 'Contrato; obrigação legal fiscal', '10 anos (lei fiscal)'],
        ['Sinais antitrapaça (tempos, número de partidas)', 'Rankings justos', 'Interesse legítimo', '12 meses'],
        ['Dados técnicos: endereço IP, modelo do celular, erros do app', 'Segurança e funcionamento', 'Interesse legítimo', 'Registros do servidor 30 dias'],
        ['Identificador de publicidade e dados de anúncios', 'Vídeos com prêmio, só se você escolher assistir (Google AdMob)', 'Consentimento (aviso da Apple e formulário do Google)', 'Gerenciados pelo Google'],
        ['Voz, só enquanto você segura o microfone', 'Transformar em texto a palavra ditada', 'Contrato', 'Não é salva: é transcrita pelo reconhecimento de voz do celular'],
    ]),
    (None, "<p>Os backups noturnos do servidor guardam uma cópia dos dados por 7 dias, para recuperação em caso de falha. O widget da Tela de Início e os lembretes usam só dados salvos no celular.</p>"),
    ('Com quem compartilhamos', 'TABELLA', [
        ['Fornecedor', 'Função', 'Onde'],
        ['Cloudflare (Workers, Durable Objects)', 'Servidor do jogo e armazenamento dos dados', 'UE e EUA, cláusulas contratuais padrão'],
        ['RunPod, Thunder Compute', 'Servidores com GPU onde roda a Surrexi, a nossa própria IA (as mensagens não vão para outras empresas de IA)', 'EUA, cláusulas contratuais padrão'],
        ['Apple', 'Entrar com a Apple, pagamentos da App Store, reconhecimento de voz', 'Conforme a política da Apple'],
        ['Google', 'Entrar com o Google, anúncios AdMob', 'UE e EUA'],
        ['Resend', 'E-mails de recuperação de senha', 'EUA, cláusulas contratuais padrão'],
    ]),
    ('Publicidade e rastreamento', "<p>Os anúncios só aparecem se você escolher assistir a um vídeo em troca de um prêmio. Antes do primeiro vídeo o iPhone pergunta se o Allusive pode usar o identificador de publicidade: se você disser não, os vídeos não são personalizados e o jogo funciona do mesmo jeito. Na União Europeia o Google também mostra o formulário de consentimento dele, que você pode mudar nas Configurações.</p>"),
    ('Seus direitos', "<p>Você pode pedir para acessar, corrigir, apagar ou exportar os seus dados, limitar o uso e se opor ao uso para melhorar a Surrexi. Escreva para <a href=\"mailto:{EMAIL}\">{EMAIL}</a>: respondemos em até 30 dias. Você também pode reclamar à autoridade italiana de proteção de dados (garanteprivacy.it) ou à ANPD.</p>"),
    ('Excluir a conta', "<p>Em <b>Configurações → Conta → Excluir conta</b> você apaga a conta e o progresso do servidor a qualquer momento. Guardamos só o que a lei exige (como os dados fiscais das compras) e, por até 7 dias, a cópia de backup. As assinaturas são canceladas nos ajustes da App Store.</p>"),
    ('Menores', "<p>Para criar uma conta é preciso ter pelo menos 14 anos; abaixo de 14 é necessário o consentimento de um responsável. É possível jogar como convidado sem conta.</p>"),
    ('Segurança', "<p>Conexões criptografadas (HTTPS), senhas nunca salvas em texto puro, acesso aos dados só para quem administra o jogo.</p>"),
    ('Alterações', "<p>Se mudarmos esta política, atualizamos a data no topo e, se a mudança for importante, avisamos no app.</p>"),
]
TERMINI['pt'] = [
    (None, "<p>Ao jogar Allusive você aceita estas regras. O Allusive é gratuito; algumas coisas podem ser compradas com dinheiro real pela App Store.</p>"),
    ('O serviço', "<p>Allusive é o jogo de associação de palavras de {NOME}. A Surrexi é a guia do jogo, baseada em inteligência artificial. O jogo pode mudar, parar para manutenção ou ser encerrado: nesse caso avisaremos com pelo menos 30 dias de antecedência.</p>"),
    ('Conta', "<p>Uma por pessoa, com dados verdadeiros. Você é responsável pelo que acontece com a sua conta. O apelido não pode imitar outras pessoas nem ser ofensivo: podemos alterá-lo.</p>"),
    ('Idade', "<p>Pelo menos 14 anos, ou com o consentimento de um responsável.</p>"),
    ('Comportamento', "<p>É proibido trapacear (programas, várias contas, partidas combinadas), insultar ou assediar outros jogadores, usar apelidos, nomes de clube ou enigmas ofensivos e tentar atacar o servidor. Você pode denunciar um jogador ou conteúdo no jogo ou escrevendo para <a href=\"mailto:{EMAIL}\">{EMAIL}</a>: agimos sobre conteúdo ofensivo em até 24 horas. Resultados suspeitos podem ser anulados.</p>"),
    ('Moedas, fichas, itens e títulos', "<p>São virtuais e só servem dentro do jogo: não são dinheiro, não podem ser trocados por dinheiro nem vendidos. Só podem ser dados de presente a amigos no jogo, dentro dos limites previstos. Se um erro der prêmios indevidos, podemos corrigi-los.</p>"),
    ('Compras e assinaturas', "<p>As moedas e o Allusive Plus são comprados pela App Store e o pagamento é feito pela Apple, nas condições da Apple. O Allusive Plus é uma assinatura mensal que se renova sozinha até você cancelar nos ajustes da App Store, pelo menos 24 horas antes do fim. Reembolsos seguem o processo da Apple (reportaproblem.apple.com). Ao comprar conteúdo digital entregue na hora, você concorda que o direito de arrependimento não se aplica, nos limites da lei.</p>"),
    ('Roleta da sorte', "<p>As probabilidades de cada prêmio aparecem embaixo da roleta. Os prêmios são só itens do jogo.</p>"),
    ('Enigmas sugeridos pelos jogadores', "<p>Quem sugere um enigma garante que ele é seu e nos dá permissão gratuita e sem prazo para publicá-lo, editá-lo e usá-lo para melhorar a Surrexi. O autor continua citado pelo apelido.</p>"),
    ('Conteúdo criado com IA', "<p>Alguns textos, casos de Detective, imagens e animações do jogo são criados com inteligência artificial e revisados por nós. A Surrexi pode errar ou responder de forma inesperada: não a use para decisões importantes e não escreva dados pessoais ou sensíveis para ela. Se encontrar uma resposta inadequada, denuncie.</p>"),
    ('Adversários simulados', "<p>Quando não há jogadores suficientes online, alguns duelos, salas e torneios podem ter adversários simulados pelo jogo, que também aparecem nos rankings. Eles nunca recebem prêmios: se um deles chegar a uma posição premiada, o prêmio vai para o jogador seguinte.</p>"),
    ('Publicidade', "<p>Alguns prêmios são obtidos assistindo a um vídeo, só se você escolher (Google AdMob).</p>"),
    ('Suspensão', "<p>Quem violar estas regras pode ser bloqueado, com ou sem aviso conforme a gravidade. Você pode pedir explicações em <a href=\"mailto:{EMAIL}\">{EMAIL}</a>.</p>"),
    ('Responsabilidade', "<p>O jogo é oferecido “como está”. Não respondemos por perdas de progresso causadas por falhas, salvo dolo ou culpa grave. Os seus direitos de consumidor previstos em lei continuam valendo.</p>"),
    ('Alterações', "<p>Se mudarmos estes termos, avisaremos no app com pelo menos 15 dias de antecedência. Continuando a jogar, você os aceita.</p>"),
    ('Lei e foro', "<p>Lei italiana. Consumidores podem recorrer aos tribunais do lugar onde moram e mantêm as proteções do seu país.</p>"),
    ('Apple', "<p>Estes termos são entre você e {NOME}, não a Apple. Para o app baixado da App Store também vale o contrato de licença padrão da Apple: <a href=\"https://www.apple.com/legal/internet-services/itunes/dev/stdeula/\">apple.com/legal/…/stdeula</a>.</p>"),
    (None, "<p>Responsável: {NOME}, {INDIRIZZO}, <a href=\"mailto:{EMAIL}\">{EMAIL}</a>.</p>"),
]
SUPPORTO['pt'] = [
    (None, "<p>Algum problema com o Allusive ou uma ideia? Escreva para <a href=\"mailto:{EMAIL}\">{EMAIL}</a>: costumamos responder em 2 dias úteis. No jogo você também pode usar <b>Configurações → Relatar um problema</b>.</p>"),
    ('Perguntas frequentes', "<p><b>Troquei de celular: como recupero o progresso?</b> Entre com a mesma conta (e-mail, Apple ou Google): o progresso fica salvo no servidor.</p>"
                             "<p><b>Comprei moedas e não chegaram.</b> Abra a Loja com internet: a compra é verificada e creditada. Se não resolver, escreva para nós com a data da compra.</p>"
                             "<p><b>Como cancelo o Allusive Plus?</b> Ajustes do iPhone → seu nome → Assinaturas → Allusive.</p>"
                             "<p><b>Como excluo a conta?</b> No jogo: Configurações → Conta → Excluir conta.</p>"
                             "<p><b>Reembolsos</b>: a Apple cuida deles em reportaproblem.apple.com.</p>"),
]

# ------------------------------------------------------------------ français
ETICHETTE['fr'] = dict(privacy='Politique de confidentialité', termini="Conditions d'utilisation", supporto='Assistance',
                       aggiornato='Dernière mise à jour', lingue='Langues', riferimento='Ceci est une traduction : en cas de doute, la version italienne prévaut.')
PRIVACY['fr'] = [
    (None, "<p>Allusive est un jeu de mots de {NOME}. Nous ne collectons que les données nécessaires pour jouer, sauvegarder ta progression et faire fonctionner les fonctions en ligne. <b>Nous ne vendons jamais tes données.</b></p>"),
    ('Responsable du traitement', "<p>{NOME}, {INDIRIZZO}. E-mail : <a href=\"mailto:{EMAIL}\">{EMAIL}</a>.</p>"),
    ('Quelles données et pourquoi', 'TABELLA', [
        ['Données', 'À quoi elles servent', 'Base légale (RGPD art. 6)', 'Durée'],
        ['E-mail, mot de passe (chiffré uniquement), pseudo, nom, code AFF-… ; si tu te connectes avec Apple ou Google, l’identifiant et l’e-mail qu’ils nous transmettent (Apple peut masquer ton vrai e-mail)', 'Créer et protéger le compte, récupérer le mot de passe', 'Contrat (6.1.b)', 'Tant que le compte existe'],
        ['Progression : niveau, pièces, mots trouvés, 150 dernières parties, objets, réglages', 'Sauvegarder le jeu et le retrouver sur un autre téléphone', 'Contrat', 'Tant que le compte existe'],
        ['Classements, ligues, tournois, duels, salons, clubs, amis, cadeaux', 'Fonctions en ligne et sociales', 'Contrat', 'Classements 12 mois ; le reste tant que le compte existe'],
        ['Essais, votes, signalements, énigmes proposées', 'Améliorer les énigmes et la difficulté', 'Intérêt légitime (6.1.f)', 'Jusqu’à 24 mois, puis seulement agrégées'],
        ['Messages envoyés à Surrexi et ses réponses (si la fonction est active)', 'Faire répondre Surrexi et, sauf opposition, l’améliorer', 'Contrat ; intérêt légitime avec droit d’opposition', 'Jusqu’à 12 mois'],
        ['Achats : identifiant de transaction, produit, date (le paiement est géré par Apple : nous ne voyons pas ta carte)', 'Livrer pièces et abonnements, éviter les doubles débits', 'Contrat ; obligation légale fiscale', '10 ans (loi fiscale)'],
        ['Signaux anti-triche (temps, nombre de parties)', 'Classements équitables', 'Intérêt légitime', '12 mois'],
        ['Données techniques : adresse IP, modèle de téléphone, erreurs de l’app', 'Sécurité et fonctionnement', 'Intérêt légitime', 'Journaux du serveur 30 jours'],
        ['Identifiant publicitaire et données des annonces', 'Vidéos récompensées, seulement si tu choisis de les regarder (Google AdMob)', 'Consentement (demande d’Apple et formulaire de Google)', 'Gérées par Google'],
        ['Voix, seulement pendant que tu appuies sur le micro', 'Transformer en texte le mot dicté', 'Contrat', 'Non conservée : transcrite par la reconnaissance vocale du téléphone'],
    ]),
    (None, "<p>Les sauvegardes nocturnes du serveur gardent une copie des données pendant 7 jours en cas de panne. Le widget de l’écran d’accueil et les rappels n’utilisent que des données stockées sur ton téléphone.</p>"),
    ('Avec qui nous les partageons', 'TABELLA', [
        ['Prestataire', 'Rôle', 'Où'],
        ['Cloudflare (Workers, Durable Objects)', 'Serveur du jeu et stockage des données', 'UE et États-Unis, clauses contractuelles types'],
        ['RunPod, Thunder Compute', 'Serveurs avec GPU où tourne Surrexi, notre propre IA (les messages ne vont pas à d’autres entreprises d’IA)', 'États-Unis, clauses contractuelles types'],
        ['Apple', 'Connexion avec Apple, paiements App Store, reconnaissance vocale', 'Selon la politique d’Apple'],
        ['Google', 'Connexion avec Google, annonces AdMob', 'UE et États-Unis'],
        ['Resend', 'E-mails de récupération du mot de passe', 'États-Unis, clauses contractuelles types'],
    ]),
    ('Publicité et suivi', "<p>Les annonces n’apparaissent que si tu choisis de regarder une vidéo contre une récompense. Avant la première vidéo, l’iPhone te demande si Allusive peut utiliser l’identifiant publicitaire : si tu refuses, les vidéos ne sont pas personnalisées et le jeu fonctionne pareil. Dans l’Union européenne, Google affiche aussi son formulaire de consentement, modifiable dans les Réglages.</p>"),
    ('Tes droits', "<p>Tu peux demander à accéder à tes données, les corriger, les effacer ou les exporter, limiter leur usage et t’opposer à leur usage pour améliorer Surrexi. Écris à <a href=\"mailto:{EMAIL}\">{EMAIL}</a> : nous répondons sous 30 jours. Tu peux aussi saisir l’autorité italienne de protection des données (garanteprivacy.it) ou la CNIL.</p>"),
    ('Supprimer le compte', "<p>Dans <b>Réglages → Compte → Supprimer le compte</b>, tu effaces à tout moment ton compte et ta progression du serveur. Nous ne gardons que ce que la loi impose (par exemple les données fiscales des achats) et, pendant 7 jours au plus, la copie de sauvegarde. Les abonnements se résilient dans les réglages de l’App Store.</p>"),
    ('Mineurs', "<p>Il faut avoir au moins 14 ans pour créer un compte (15 ans en France sans accord parental) ; en dessous, l’accord d’un parent est nécessaire. On peut jouer en invité sans compte.</p>"),
    ('Sécurité', "<p>Connexions chiffrées (HTTPS), mots de passe jamais stockés en clair, accès aux données réservé à ceux qui gèrent le jeu.</p>"),
    ('Modifications', "<p>Si nous modifions cette politique, nous mettons à jour la date en haut et, pour les changements importants, nous le signalons dans l’app.</p>"),
]
TERMINI['fr'] = [
    (None, "<p>En jouant à Allusive, tu acceptes ces règles. Allusive est gratuit ; certains éléments peuvent être achetés avec de l’argent réel via l’App Store.</p>"),
    ('Le service', "<p>Allusive est le jeu d’association de mots de {NOME}. Surrexi est la guide du jeu, basée sur l’intelligence artificielle. Le jeu peut évoluer, s’arrêter pour maintenance ou fermer : en cas de fermeture, nous préviendrons au moins 30 jours à l’avance.</p>"),
    ('Compte', "<p>Un par personne, avec de vraies informations. Tu es responsable de ce qui se passe avec ton compte. Le pseudo ne peut pas imiter d’autres personnes ni être offensant : nous pouvons le changer.</p>"),
    ('Âge', "<p>Au moins 14 ans, ou avec l’accord d’un parent.</p>"),
    ('Comportement', "<p>Il est interdit de tricher (logiciels, comptes multiples, parties arrangées), d’insulter ou harceler d’autres joueurs, d’utiliser des pseudos, noms de club ou énigmes offensants et de tenter d’attaquer le serveur. Tu peux signaler un joueur ou un contenu depuis le jeu ou en écrivant à <a href=\"mailto:{EMAIL}\">{EMAIL}</a> : nous traitons les contenus offensants sous 24 heures. Les résultats suspects peuvent être annulés.</p>"),
    ('Pièces, jetons, objets et titres', "<p>Ils sont virtuels et ne servent que dans le jeu : ce n’est pas de l’argent, ils ne s’échangent pas contre de l’argent et ne se vendent pas. On peut seulement les offrir à des amis du jeu, dans les limites prévues. Si une erreur attribue des récompenses indues, nous pouvons les corriger.</p>"),
    ('Achats et abonnements', "<p>Les pièces et Allusive Plus s’achètent via l’App Store et le paiement est géré par Apple, selon ses conditions. Allusive Plus est un abonnement mensuel renouvelé automatiquement jusqu’à sa résiliation dans les réglages de l’App Store, au moins 24 heures avant la fin. Les remboursements suivent la procédure d’Apple (reportaproblem.apple.com). En achetant un contenu numérique fourni immédiatement, tu acceptes que le droit de rétractation de 14 jours ne s’applique pas, dans les limites de la loi.</p>"),
    ('Roue de la fortune', "<p>Les probabilités de chaque lot sont indiquées sous la roue. Les lots sont uniquement des objets du jeu.</p>"),
    ('Énigmes proposées par les joueurs', "<p>En proposant une énigme, tu garantis qu’elle est de toi et tu nous donnes l’autorisation gratuite et sans limite de durée de la publier, la modifier et l’utiliser pour améliorer Surrexi. Tu restes cité par ton pseudo.</p>"),
    ('Contenus créés par IA', "<p>Certains textes, enquêtes Detective, images et animations du jeu sont créés avec l’intelligence artificielle et relus par nous. Surrexi peut se tromper ou répondre de façon inattendue : ne t’en sers pas pour des décisions importantes et ne lui écris pas de données personnelles ou sensibles. Si tu trouves une réponse inadaptée, signale-la.</p>"),
    ('Adversaires simulés', "<p>Quand il n’y a pas assez de joueurs connectés, certains duels, salons et tournois peuvent inclure des adversaires simulés par le jeu, visibles aussi dans les classements. Ils ne reçoivent jamais de récompenses : si l’un d’eux finit à une place récompensée, la récompense va au joueur suivant.</p>"),
    ('Publicité', "<p>Certaines récompenses s’obtiennent en regardant une vidéo, seulement si tu le choisis (Google AdMob).</p>"),
    ('Suspension', "<p>Les joueurs qui enfreignent ces règles peuvent être bloqués, avec ou sans préavis selon la gravité. Tu peux demander des explications à <a href=\"mailto:{EMAIL}\">{EMAIL}</a>.</p>"),
    ('Responsabilité', "<p>Le jeu est fourni « tel quel ». Nous ne sommes pas responsables des pertes de progression dues à des pannes, sauf faute intentionnelle ou lourde. Tes droits légaux de consommateur restent garantis.</p>"),
    ('Modifications', "<p>Si nous modifions ces conditions, nous le signalerons dans l’app au moins 15 jours à l’avance. En continuant à jouer, tu les acceptes.</p>"),
    ('Droit applicable', "<p>Droit italien. Les consommateurs peuvent saisir les tribunaux de leur lieu de résidence et conservent les protections de leur pays.</p>"),
    ('Apple', "<p>Ces conditions sont conclues entre toi et {NOME}, et non avec Apple. Pour l’app téléchargée sur l’App Store, le contrat de licence standard d’Apple s’applique aussi : <a href=\"https://www.apple.com/legal/internet-services/itunes/dev/stdeula/\">apple.com/legal/…/stdeula</a>.</p>"),
    (None, "<p>Éditeur : {NOME}, {INDIRIZZO}, <a href=\"mailto:{EMAIL}\">{EMAIL}</a>.</p>"),
]
SUPPORTO['fr'] = [
    (None, "<p>Un problème avec Allusive ou une idée ? Écris-nous à <a href=\"mailto:{EMAIL}\">{EMAIL}</a> : nous répondons en général sous 2 jours ouvrés. Dans le jeu, tu peux aussi utiliser <b>Réglages → Signaler un problème</b>.</p>"),
    ('Questions fréquentes', "<p><b>J’ai changé de téléphone : comment retrouver ma progression ?</b> Connecte-toi avec le même compte (e-mail, Apple ou Google) : la progression est sauvegardée sur le serveur.</p>"
                             "<p><b>J’ai acheté des pièces mais elles ne sont pas arrivées.</b> Ouvre la Boutique avec une connexion : l’achat est vérifié puis crédité. Sinon, écris-nous avec la date d’achat.</p>"
                             "<p><b>Comment résilier Allusive Plus ?</b> Réglages de l’iPhone → ton nom → Abonnements → Allusive.</p>"
                             "<p><b>Comment supprimer mon compte ?</b> Dans le jeu : Réglages → Compte → Supprimer le compte.</p>"
                             "<p><b>Remboursements</b> : gérés par Apple sur reportaproblem.apple.com.</p>"),
]

# ------------------------------------------------------------------ Deutsch
ETICHETTE['de'] = dict(privacy='Datenschutzerklärung', termini='Nutzungsbedingungen', supporto='Support',
                       aggiornato='Zuletzt aktualisiert', lingue='Sprachen', riferimento='Dies ist eine Übersetzung: Im Zweifel gilt die italienische Fassung.')
PRIVACY['de'] = [
    (None, "<p>Allusive ist ein Wortspiel von {NOME}. Wir erheben nur die Daten, die zum Spielen, Speichern deines Fortschritts und für die Online-Funktionen nötig sind. <b>Wir verkaufen deine Daten niemals.</b></p>"),
    ('Verantwortlicher', "<p>{NOME}, {INDIRIZZO}. E-Mail: <a href=\"mailto:{EMAIL}\">{EMAIL}</a>.</p>"),
    ('Welche Daten und wozu', 'TABELLA', [
        ['Daten', 'Zweck', 'Rechtsgrundlage (DSGVO Art. 6)', 'Speicherdauer'],
        ['E-Mail, Passwort (nur verschlüsselt), Spitzname, Name, AFF-…-Code; bei Anmeldung mit Apple oder Google die Kennung und E-Mail, die sie uns schicken (Apple kann deine echte E-Mail verbergen)', 'Konto erstellen und schützen, Passwort wiederherstellen', 'Vertrag (6.1.b)', 'Solange das Konto besteht'],
        ['Fortschritt: Level, Münzen, gefundene Wörter, letzte 150 Spiele, Gegenstände, Einstellungen', 'Spielstand speichern und auf einem anderen Handy wiederherstellen', 'Vertrag', 'Solange das Konto besteht'],
        ['Ranglisten, Ligen, Turniere, Duelle, Räume, Clubs, Freunde, Geschenke', 'Online- und Social-Funktionen', 'Vertrag', 'Ranglisten 12 Monate; der Rest solange das Konto besteht'],
        ['Versuche, Bewertungen, Meldungen, eingereichte Rätsel', 'Rätsel und Schwierigkeit verbessern', 'Berechtigtes Interesse (6.1.f)', 'Bis zu 24 Monate, danach nur zusammengefasst'],
        ['Nachrichten an Surrexi und ihre Antworten (wenn die Funktion aktiv ist)', 'Surrexi antworten lassen und, ohne deinen Widerspruch, verbessern', 'Vertrag; berechtigtes Interesse mit Widerspruchsrecht', 'Bis zu 12 Monate'],
        ['Käufe: Transaktions-ID, Produkt, Datum (die Zahlung wickelt Apple ab: wir sehen keine Kartendaten)', 'Münzen und Abos liefern, doppelte Abbuchungen vermeiden', 'Vertrag; gesetzliche Aufbewahrungspflicht', '10 Jahre (Steuerrecht)'],
        ['Anti-Cheat-Signale (Zeiten, Anzahl der Spiele)', 'Faire Ranglisten', 'Berechtigtes Interesse', '12 Monate'],
        ['Technische Daten: IP-Adresse, Handymodell, App-Fehler', 'Sicherheit und Betrieb', 'Berechtigtes Interesse', 'Server-Logs 30 Tage'],
        ['Werbe-ID und Anzeigendaten', 'Belohnungsvideos, nur wenn du sie ansehen willst (Google AdMob)', 'Einwilligung (Abfrage von Apple und Formular von Google)', 'Von Google verwaltet'],
        ['Stimme, nur solange du die Mikrofontaste hältst', 'Das diktierte Wort in Text umwandeln', 'Vertrag', 'Wird nicht gespeichert: die Spracherkennung des Handys schreibt sie um'],
    ]),
    (None, "<p>Nächtliche Server-Backups bewahren eine Kopie der Daten 7 Tage lang für den Fall eines Ausfalls auf. Das Home-Bildschirm-Widget und Erinnerungen nutzen nur Daten auf deinem Handy.</p>"),
    ('An wen wir sie weitergeben', 'TABELLA', [
        ['Anbieter', 'Aufgabe', 'Wo'],
        ['Cloudflare (Workers, Durable Objects)', 'Spielserver und Datenspeicher', 'EU und USA, Standardvertragsklauseln'],
        ['RunPod, Thunder Compute', 'GPU-Server, auf denen Surrexi läuft, unsere eigene KI (Nachrichten gehen nicht an andere KI-Firmen)', 'USA, Standardvertragsklauseln'],
        ['Apple', 'Mit Apple anmelden, App-Store-Zahlungen, Spracherkennung', 'Gemäß Apples Datenschutzrichtlinie'],
        ['Google', 'Mit Google anmelden, AdMob-Werbung', 'EU und USA'],
        ['Resend', 'E-Mails zur Passwort-Wiederherstellung', 'USA, Standardvertragsklauseln'],
    ]),
    ('Werbung und Tracking', "<p>Werbung erscheint nur, wenn du für eine Belohnung ein Video ansehen willst. Vor dem ersten Video fragt das iPhone, ob Allusive die Werbe-ID nutzen darf: Wenn du ablehnst, sind die Videos nicht personalisiert und das Spiel funktioniert genauso. In der EU zeigt Google außerdem sein Einwilligungsformular, das du in den Einstellungen ändern kannst.</p>"),
    ('Deine Rechte', "<p>Du kannst Auskunft, Berichtigung, Löschung oder Übertragung deiner Daten verlangen, ihre Nutzung einschränken und der Nutzung zur Verbesserung von Surrexi widersprechen. Schreib an <a href=\"mailto:{EMAIL}\">{EMAIL}</a>: wir antworten innerhalb von 30 Tagen. Du kannst dich auch bei der italienischen Datenschutzbehörde (garanteprivacy.it) oder der Behörde deines Landes beschweren.</p>"),
    ('Konto löschen', "<p>Unter <b>Einstellungen → Konto → Konto löschen</b> löschst du jederzeit dein Konto und deinen Fortschritt vom Server. Wir behalten nur, was das Gesetz verlangt (z. B. steuerliche Daten zu Käufen) und höchstens 7 Tage die Backup-Kopie. Abos kündigst du in den App-Store-Einstellungen.</p>"),
    ('Minderjährige', "<p>Für ein Konto musst du mindestens 14 Jahre alt sein (in Deutschland 16 ohne Zustimmung der Eltern); darunter braucht es die Zustimmung eines Elternteils. Als Gast kann man ohne Konto spielen.</p>"),
    ('Sicherheit', "<p>Verschlüsselte Verbindungen (HTTPS), Passwörter nie im Klartext gespeichert, Datenzugriff nur für die Betreiber des Spiels.</p>"),
    ('Änderungen', "<p>Wenn wir diese Erklärung ändern, aktualisieren wir das Datum oben und weisen bei wichtigen Änderungen in der App darauf hin.</p>"),
]
TERMINI['de'] = [
    (None, "<p>Wenn du Allusive spielst, akzeptierst du diese Regeln. Allusive ist kostenlos; manches kann mit echtem Geld über den App Store gekauft werden.</p>"),
    ('Der Dienst', "<p>Allusive ist das Wortassoziationsspiel von {NOME}. Surrexi ist die Spielführerin und beruht auf künstlicher Intelligenz. Das Spiel kann sich ändern, für Wartung pausieren oder eingestellt werden: In diesem Fall informieren wir mindestens 30 Tage vorher.</p>"),
    ('Konto', "<p>Eins pro Person, mit echten Angaben. Du bist für alles verantwortlich, was mit deinem Konto geschieht. Spitznamen dürfen niemanden nachahmen und nicht beleidigend sein: wir können sie ändern.</p>"),
    ('Alter', "<p>Mindestens 14 Jahre oder mit Zustimmung eines Elternteils.</p>"),
    ('Verhalten', "<p>Verboten sind Schummeln (Programme, mehrere Konten, abgesprochene Spiele), Beleidigungen oder Belästigung anderer Spieler, anstößige Spitznamen, Clubnamen oder Rätsel und Angriffe auf den Server. Du kannst Spieler oder Inhalte im Spiel melden oder an <a href=\"mailto:{EMAIL}\">{EMAIL}</a> schreiben: gegen anstößige Inhalte gehen wir innerhalb von 24 Stunden vor. Verdächtige Ergebnisse können annulliert werden.</p>"),
    ('Münzen, Marken, Gegenstände und Titel', "<p>Sie sind virtuell und nur im Spiel nutzbar: Sie sind kein Geld, lassen sich nicht in Geld umtauschen und nicht verkaufen. Sie können nur Freunden im Spiel geschenkt werden, im Rahmen der Grenzen. Wenn ein Fehler unberechtigte Belohnungen vergibt, können wir sie korrigieren.</p>"),
    ('Käufe und Abos', "<p>Münzen und Allusive Plus kauft man über den App Store; die Zahlung wickelt Apple zu Apples Bedingungen ab. Allusive Plus ist ein Monatsabo, das sich automatisch verlängert, bis du es mindestens 24 Stunden vor Ablauf in den App-Store-Einstellungen kündigst. Erstattungen laufen über Apple (reportaproblem.apple.com). Beim Kauf sofort gelieferter digitaler Inhalte stimmst du zu, dass das 14-tägige Widerrufsrecht im gesetzlich zulässigen Rahmen erlischt.</p>"),
    ('Glücksrad', "<p>Die Wahrscheinlichkeit jedes Preises steht unter dem Rad. Die Preise sind nur Gegenstände im Spiel.</p>"),
    ('Von Spielern eingereichte Rätsel', "<p>Wer ein Rätsel einreicht, bestätigt, dass es von ihm stammt, und erlaubt uns kostenlos und unbefristet, es zu veröffentlichen, zu bearbeiten und zur Verbesserung von Surrexi zu nutzen. Der Autor wird mit Spitznamen genannt.</p>"),
    ('KI-generierte Inhalte', "<p>Einige Texte, Detective-Fälle, Bilder und Animationen im Spiel werden mit künstlicher Intelligenz erstellt und von uns geprüft. Surrexi kann sich irren oder unerwartet antworten: Verlass dich bei wichtigen Entscheidungen nicht auf sie und teile ihr keine persönlichen oder sensiblen Daten mit. Wenn du eine unpassende Antwort findest, melde sie.</p>"),
    ('Simulierte Gegner', "<p>Wenn nicht genug Spieler online sind, können in Duellen, Räumen und Turnieren vom Spiel simulierte Gegner antreten, die auch in Ranglisten erscheinen. Sie erhalten nie Preise: Landet einer auf einem Preisplatz, geht der Preis an den nächsten Spieler.</p>"),
    ('Werbung', "<p>Manche Belohnungen gibt es für ein Video, nur wenn du es willst (Google AdMob).</p>"),
    ('Sperrung', "<p>Wer gegen diese Regeln verstößt, kann je nach Schwere mit oder ohne Vorwarnung gesperrt werden. Erklärungen bekommst du unter <a href=\"mailto:{EMAIL}\">{EMAIL}</a>.</p>"),
    ('Haftung', "<p>Das Spiel wird „wie besehen“ bereitgestellt. Für Fortschrittsverluste durch Ausfälle haften wir nicht, außer bei Vorsatz oder grober Fahrlässigkeit. Deine gesetzlichen Verbraucherrechte bleiben unberührt.</p>"),
    ('Änderungen', "<p>Ändern wir diese Bedingungen, kündigen wir das mindestens 15 Tage vorher in der App an. Wenn du weiterspielst, akzeptierst du sie.</p>"),
    ('Recht und Gerichtsstand', "<p>Italienisches Recht. Verbraucher können an ihrem Wohnsitz klagen und behalten den Schutz ihres Landes.</p>"),
    ('Apple', "<p>Diese Bedingungen gelten zwischen dir und {NOME}, nicht Apple. Für die aus dem App Store geladene App gilt zusätzlich Apples Standard-Lizenzvertrag: <a href=\"https://www.apple.com/legal/internet-services/itunes/dev/stdeula/\">apple.com/legal/…/stdeula</a>.</p>"),
    (None, "<p>Anbieter: {NOME}, {INDIRIZZO}, <a href=\"mailto:{EMAIL}\">{EMAIL}</a>.</p>"),
]
SUPPORTO['de'] = [
    (None, "<p>Ein Problem mit Allusive oder eine Idee? Schreib uns an <a href=\"mailto:{EMAIL}\">{EMAIL}</a>: wir antworten meist innerhalb von 2 Werktagen. Im Spiel kannst du auch <b>Einstellungen → Problem melden</b> nutzen.</p>"),
    ('Häufige Fragen', "<p><b>Neues Handy: Wie bekomme ich meinen Fortschritt zurück?</b> Melde dich mit demselben Konto an (E-Mail, Apple oder Google): der Fortschritt liegt auf dem Server.</p>"
                       "<p><b>Ich habe Münzen gekauft, aber sie sind nicht angekommen.</b> Öffne den Shop mit Internetverbindung: der Kauf wird geprüft und gutgeschrieben. Sonst schreib uns mit dem Kaufdatum.</p>"
                       "<p><b>Wie kündige ich Allusive Plus?</b> iPhone-Einstellungen → dein Name → Abonnements → Allusive.</p>"
                       "<p><b>Wie lösche ich mein Konto?</b> Im Spiel: Einstellungen → Konto → Konto löschen.</p>"
                       "<p><b>Erstattungen</b> laufen über Apple auf reportaproblem.apple.com.</p>"),
]
