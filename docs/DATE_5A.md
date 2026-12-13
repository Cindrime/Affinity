# Quando cambia il giorno

[Inventario ripetibile](../tool/date_5a.mjs) · Eseguire `node tool/date_5a.mjs` dalla radice. La scansione di Worker e moduli eco trova 473 righe in 25 file. Include anche durate, commenti e registri. Le [prove](../test/date_5a.test.mjs) riguardano i confini più delicati.

| Orologio | Cosa succede |
|---|---|
| Roma | [Daily](../worker.js#L906), [weekend](../worker.js#L1032), [serale](../worker.js#L1052) e [feste](../eco/temi_feste.js#L98) seguono il calendario italiano. Il 29 marzo 2026 dura 23 ore, il 25 ottobre ne dura 25. |
| Settimana | Il [tema](../eco/tema_settimana.js#L39) cambia il lunedì italiano. Il [diario](../worker.js#L899) usa la settimana UTC. Nella prima ora del lunedì invernale, due in estate, possono indicare settimane diverse. |
| Fine anno | Il primo gennaio 2027 appartiene alla settimana iniziata il 28 dicembre 2026. La [qualificazione](../eco/qualificazioni.js#L13) mantiene quella prenotazione. |
| Statistiche | I [conteggi](../worker.js#L1815) e il [limite parole](../eco/parole.js#L18) usano UTC. Per confrontarli con il Daily conviene indicare il fuso nel pannello. |

Per contare giorni di calendario usare la mezzanotte locale successiva. Per un intervallo di 24 ore va bene il tempo trascorso. Prima di uniformare settimane e limiti occorre evitare doppi premi o un azzeramento anticipato.
