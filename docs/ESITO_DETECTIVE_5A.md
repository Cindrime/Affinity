# Salvataggio Detective

Invia a `POST /api/acc/salva` il profilo con questo campo facoltativo.

```json
{"dati":{"nativa":{"casiDetective":[{"id":"caso-1","accusato":"Ada"}]}}}
```

Il server confronta il nome esatto con i sospettati del caso approvato.
Per un mistero usa il testo della spiegazione. Conta solo scelte univoche.
Esamina al massimo 100 voci per salvataggio e accetta fino a 1000 caratteri per scelta.
Se invii anche `risolto`, deve essere un booleano coerente con la risposta.

Senza elenco o con il solo esito precedente, il salvataggio continua.
Con la verifica attiva i casi senza prova non incrementano i badge.
Disattivando la verifica si torna al formato precedente con esito booleano obbligatorio.
