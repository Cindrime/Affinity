# Scadenza delle stagioni

La data comunicata dal server ora coincide con il cambio effettivo di stagione. Prima cadeva una o due ore più tardi. Durata e premi restano invariati.

| Stagione | Ultimo giorno a Roma | Fine esclusiva UTC | Honolulu | Kiritimati |
|---|---|---|---|---|
| 1 | 27 dicembre 2026 | 27 dicembre, 23:00 | 27 dicembre, 13:00 | 28 dicembre, 13:00 |
| 5 | 18 aprile 2027 | 18 aprile, 22:00 | 18 aprile, 12:00 | 19 aprile, 12:00 |

La [prova](../test/scadenze_stagione_5a.test.mjs) controlla anche la visibilità di un premio simbolico di un giorno. Compare all’inizio dell’ultimo giorno e sparisce a mezzanotte italiana. Il calendario eventi non accredita monete.
