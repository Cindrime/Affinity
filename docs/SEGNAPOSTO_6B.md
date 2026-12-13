# Segnaposto nei cataloghi

`node tool/segnaposto_6b.mjs` controlla 738 chiavi con parametri. Confronta gli insiemi di nomi tra graffe, ammettendo ripetizioni e cambi di ordine. Restituisce codice 1 per qualsiasi divergenza. Su f94b6e3 le cinque differenze riguardano la stessa chiave tecnica inattiva, `Bearer {token}`, con valore vuoto in ogni lingua. Nessun valore di autenticazione è incluso.

`node --test test/segnaposto_6b.test.mjs` controlla le regressioni sulle altre chiavi e verifica il rilevamento di omissioni e sostituzioni su dati sintetici. La pulizia della chiave obsoleta va coordinata con chi sta lavorando sui dizionari.
