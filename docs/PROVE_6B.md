# Come provare il server in locale

Servono Git, Node.js 24 e accesso al repository. Apri un terminale in una cartella libera. Questi comandi creano una copia locale della bozza di riserva. Non servono chiavi del server o dati dei giocatori.

## 1. Scarica la copia e controlla la versione

```sh
git clone --branch codex-b/riserva-6b https://github.com/Cindrime/Affinity.git allusive-prove-6b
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

Il primo comando elenca le impostazioni. Il secondo prova il [piccolo esempio](ESEMPI_6B.json) e il ripristino in memoria. L’ultimo mostra due righe con «DIFFERENZA» sui premi del secondo giorno. È il problema descritto nel [rapporto](RISERVA_6B.md). Non cambiare i premi per far sparire l’avviso.

## 4. Prova separatamente le percentuali della #200

La [bozza dei test](https://github.com/Cindrime/Affinity/pull/232) contiene i file dell’archivio che mancano su main. Usa una seconda cartella per tenere separate le due verifiche.

```sh
cd ..
git clone --branch codex-b/test-6b https://github.com/Cindrime/Affinity.git allusive-archivio-6b
cd allusive-archivio-6b
node --import ./test/registra.mjs --test test/passaggi_6b.test.mjs test/archivio_6b.test.mjs
npm test
```

La prova mirata deve mostrare sette successi. In caso di errore annota nome del test e prima riga del messaggio. Evita di condividere nomi, indirizzi e codici personali.
