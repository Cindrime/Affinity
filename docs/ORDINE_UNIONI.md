# Quali modifiche possono entrare insieme?

13 dicembre 2026 · [81 proposte iniziali e 13 successive](PR_5B.md) · [Versione controllata](https://github.com/Cindrime/Affinity/commit/422f01489ced18adde3e199ae74c09f4f77a82bf)

**74 proposte si combinano senza conflitti di file** nell’ordine della tabella, dal numero più basso al più alto. È una simulazione locale. Prima dell’unica build, controllare che le bozze siano approvate e ripetere i test sul risultato complessivo. Nessuna unione o build eseguita.

1. Prima i controlli del server e le lingue. Per i badge Daily, inserire la #167 prima della #186. La #186 conserva i premi ma manca ancora il collegamento alla consegna.
2. Per l’affinità, chiedere ad Andrei se procedere con [#197](https://github.com/Cindrime/Affinity/pull/197) e poi [#200](https://github.com/Cindrime/Affinity/pull/200). Tenere spenti i nuovi pesi. La [#202](https://github.com/Cindrime/Affinity/pull/202) parte dalla #197 e contiene risultati provvisori.
3. Chiudere la sequenza con le restanti modifiche approvate. Provare su telefono il pulsante Riprova (#189) e i titoli ingranditi (#195).

La [#217](https://github.com/Cindrime/Affinity/pull/217), arrivata dopo il primo controllo, può seguire le 74 senza altri conflitti.

## Cosa rimane fuori

- [#20](https://github.com/Cindrime/Affinity/pull/20) si sovrappone a main e alle #136, #137 e #203 in `worker.js`.
- [#193](https://github.com/Cindrime/Affinity/pull/193) e #197, #200, #202 cambiano lo stesso calcolo in `eco/affinita.js`. Con #200 cambia anche `affinita.bin`. Serve scegliere il calcolo prima di aggiornare l’archivio.
- [#164](https://github.com/Cindrime/Affinity/pull/164) e #200 modificano la stessa parte di `eco/worker_avventure.js`. Va concordata una versione unica.
- #6, #73 e #192 restano escluse. Nessun ramo esistente aveva il prefisso autorizzato `codex-b/`. Nessuna cronologia riscritta.
