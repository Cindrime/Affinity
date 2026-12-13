# Come provare il server in locale

Servono Git, Node.js 24 e accesso al repository. Apri un terminale in una cartella libera. Questi comandi creano una copia locale di main. Non servono chiavi del server o dati dei giocatori.

## 1. Scarica la copia e controlla la versione

```sh
git clone --branch main https://github.com/Cindrime/Affinity.git allusive-prove-6b
cd allusive-prove-6b
node --version
```

La versione deve iniziare con `v24.`. Se la cartella esiste già, scegli un nome diverso nelle prime due righe.

## 2. Prova il server

```sh
npm test
```

In fondo cerca `fail 0`. Durante le simulazioni qualche servizio finto restituisce intenzionalmente un errore. Per vedere solo le prove della riserva, in un terminale Bash esegui il comando seguente.

```sh
node --import ./test/registra.mjs --test test/*_6b.test.mjs
```

## 3. Controlla esempi, interruttori e backup

```sh
node tool/interruttori_6b.mjs
node --import ./test/registra.mjs --test test/esempi_6b.test.mjs test/ripristino_6b.test.mjs
node --import ./test/registra.mjs tool/cambio_ora_6b.mjs
```

Il primo comando elenca le impostazioni. Il secondo prova il [piccolo esempio](ESEMPI_6B.json) e il ripristino in memoria. L’ultimo deve mostrare quattro righe con «OK». In marzo e ottobre il primo accesso vale 10 monete, il secondo 15. Se compare «DIFFERENZA», annota la data e i due importi.

## 4. Controlla ora legale, archivio e promemoria

La versione che include la [#242](https://github.com/Cindrime/Affinity/pull/242) contiene già l’archivio. Nella stessa cartella esegui il comando seguente.

```sh
node --import ./test/registra.mjs --test test/accesso_cambio_ora.test.mjs test/archivio_affinita.test.mjs test/promemoria_6b.test.mjs
```

Per una prova sul telefono controlla che il Daily segua l’ora locale dopo un viaggio. L’avviso del torneo resta alle 20:50 di Roma. Il comando sopra controlla il codice e i testi, ma non spedisce notifiche.

La [#232](https://github.com/Cindrime/Affinity/pull/232) contiene sette casi aggiuntivi. Per un errore annota nome del test e prima riga del messaggio. Evita di condividere nomi, indirizzi e codici personali.
