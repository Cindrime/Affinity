# Posta dopo il ripristino da backup

Il 14 dicembre 2026 la prova locale sul codice della PR #504 ha superato
tutti e sei i test selezionati. Due account fittizi hanno ricevuto lo stesso
regalo di benvenuto. Dopo il backup, il test ha ripristinato i dati in
due archivi vuoti e ha letto profilo e regali per ciascun account.

| Account | Cancellazione prima del backup | Risultato dopo il ripristino |
| --- | --- | --- |
| Primo | Regalo di benvenuto | Il regalo resta assente. Solo il regalo figura tra le cancellazioni. |
| Secondo | Lettera settimanale | Il regalo resta disponibile. Solo la lettera figura tra le cancellazioni. |

Il profilo e la posta restituiscono lo stesso elenco per ciascun account.
La prova riguarda il server simulato. Non verifica la memoria del telefono.

## Ripetere la prova dalla radice del repository

```sh
node --import ./test/registra.mjs --test test/ripristino_posta_5b.test.mjs test/posta_cancellate.test.mjs test/ripristino_6b.test.mjs test/backup*.test.mjs
```
