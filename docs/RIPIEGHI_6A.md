# File esterni

Il [motore lingue](../eco/motore_lingue.js#L9) rifiuta file vuoti o troncati, libera la copia non valida e riprova al prossimo uso. La percentuale assente rimane nulla. Per un file inesistente resta 404, per un errore temporaneo della rete 503.

Il [catalogo](../eco/percorsi.js#L1) viene importato prima delle richieste. Se manca un file necessario il modulo non parte. Mantenerlo obbligatorio per evitare partite con un catalogo vuoto. Il test locale controlla anche questi file.
