# File JSON di dati e configurazione

Inventario statico di main 8d925c0. Esclusi materiali di build, grafica e ambiti non assegnati. Il lettore indica un riferimento nel codice oppure il gruppo funzionale per i percorsi dinamici. La colonna modifica distingue la manutenzione dei file dai valori salvati a runtime. Nessun proprietario personale dedotto. Gli otto frammenti p01–p05 delle due raccolte in data non sono JSON autonomi. La versione del singolo frammento non è valutabile.

|File|Scopo|Lettore|Modifica|Versione interna o indice|
|---|---|---|---|---|
|[apps/gioco/app_store/prodotti_in_app.json](../apps/gioco/app_store/prodotti_in_app.json)|prodotti in app|App|Revisione nel repository|—|
|[apps/gioco/assets/dati/categorie.json](../apps/gioco/assets/dati/categorie.json)|categorie|[apps/gioco/lib/servizi/categorie.dart](../apps/gioco/lib/servizi/categorie.dart), [apps/gioco/lib/servizi/categorie_nomi.dart](../apps/gioco/lib/servizi/categorie_nomi.dart)|Revisione nel repository|1|
|[apps/gioco/assets/dati/coach_frasi.json](../apps/gioco/assets/dati/coach_frasi.json)|coach frasi|[apps/gioco/lib/servizi/coach.dart](../apps/gioco/lib/servizi/coach.dart), [test/versioni_client_5a.test.mjs](../test/versioni_client_5a.test.mjs)|Revisione nel repository|1|
|[apps/gioco/assets/dati/enigmi.json](../apps/gioco/assets/dati/enigmi.json)|enigmi|[apps/gioco/lib/servizi/dati.dart](../apps/gioco/lib/servizi/dati.dart), [eco/percorsi.js](../eco/percorsi.js)|Revisione nel repository|indice 1|
|[apps/gioco/assets/dati/enigmi_lingue.json](../apps/gioco/assets/dati/enigmi_lingue.json)|enigmi lingue|[apps/gioco/lib/servizi/dati.dart](../apps/gioco/lib/servizi/dati.dart), [eco/percorsi.js](../eco/percorsi.js)|Revisione nel repository|indice 1|
|[apps/gioco/assets/dati/plurali.json](../apps/gioco/assets/dati/plurali.json)|plurali|[apps/gioco/lib/servizi/dati.dart](../apps/gioco/lib/servizi/dati.dart), [strumenti/lingue/forme_it.py](../strumenti/lingue/forme_it.py)|Revisione nel repository|indice 1|
|[apps/gioco/assets/dati/relazioni.json](../apps/gioco/assets/dati/relazioni.json)|relazioni|[eco/rivali.js](../eco/rivali.js), [strumenti/prepara_dati_gioco.py](../strumenti/prepara_dati_gioco.py)|Revisione nel repository|—|
|[apps/gioco/assets/dati/sinonimi.json](../apps/gioco/assets/dati/sinonimi.json)|sinonimi|[apps/gioco/lib/servizi/dati.dart](../apps/gioco/lib/servizi/dati.dart), [strumenti/lingue/forme_it.py](../strumenti/lingue/forme_it.py)|Revisione nel repository|indice 1|
|[apps/gioco/assets/dati/stagioni.json](../apps/gioco/assets/dati/stagioni.json)|stagioni|[apps/gioco/lib/servizi/stagioni.dart](../apps/gioco/lib/servizi/stagioni.dart)|Revisione nel repository|1|
|[apps/gioco/assets/dati/temi.json](../apps/gioco/assets/dati/temi.json)|temi|[apps/gioco/lib/servizi/categorie_nomi.dart](../apps/gioco/lib/servizi/categorie_nomi.dart), [apps/gioco/lib/servizi/dati.dart](../apps/gioco/lib/servizi/dati.dart)|Revisione nel repository|indice 1|
|[apps/gioco/assets/dati/versioni_cataloghi.json](../apps/gioco/assets/dati/versioni_cataloghi.json)|versioni cataloghi|[apps/gioco/lib/servizi/dati.dart](../apps/gioco/lib/servizi/dati.dart), [test/versioni_client_5a.test.mjs](../test/versioni_client_5a.test.mjs)|Revisione nel repository|1|
|[apps/gioco/assets/lingue/de.json](../apps/gioco/assets/lingue/de.json)|Traduzioni de|App|Revisione nel repository|—|
|[apps/gioco/assets/lingue/en.json](../apps/gioco/assets/lingue/en.json)|Traduzioni en|[apps/gioco/lib/servizi/lingua.dart](../apps/gioco/lib/servizi/lingua.dart)|Revisione nel repository|—|
|[apps/gioco/assets/lingue/es.json](../apps/gioco/assets/lingue/es.json)|Traduzioni es|App|Revisione nel repository|—|
|[apps/gioco/assets/lingue/fr.json](../apps/gioco/assets/lingue/fr.json)|Traduzioni fr|App|Revisione nel repository|—|
|[apps/gioco/assets/lingue/pt.json](../apps/gioco/assets/lingue/pt.json)|Traduzioni pt|App|Revisione nel repository|—|
|[apps/gioco/test/dati/imbuto_prova.json](../apps/gioco/test/dati/imbuto_prova.json)|imbuto prova|App|Revisione nel repository|—|
|[apps/gioco/test/dati/interruttori_prova.json](../apps/gioco/test/dati/interruttori_prova.json)|interruttori prova|App|Revisione nel repository|—|
|[contenuti/beachclash_lezioni.json](../contenuti/beachclash_lezioni.json)|beachclash lezioni|[worker.js](../worker.js)|Manutenzione del catalogo|—|
|[contenuti/casi-lingue.json](../contenuti/casi-lingue.json)|casi lingue|[eco/casi_lingue.js](../eco/casi_lingue.js), [test/casi_lingue.test.mjs](../test/casi_lingue.test.mjs)|Manutenzione del catalogo|—|
|[contenuti/categorie.json](../contenuti/categorie.json)|categorie|[apps/gioco/lib/servizi/categorie.dart](../apps/gioco/lib/servizi/categorie.dart), [apps/gioco/lib/servizi/categorie_nomi.dart](../apps/gioco/lib/servizi/categorie_nomi.dart)|Manutenzione del catalogo|1|
|[contenuti/difficolta_analisi.json](../contenuti/difficolta_analisi.json)|difficolta analisi|[strumenti/analisi_difficolta.py](../strumenti/analisi_difficolta.py), [worker.js](../worker.js)|Manutenzione del catalogo|1|
|[contenuti/lezioni.json](../contenuti/lezioni.json)|lezioni|Contenuti|Manutenzione del catalogo|—|
|[contenuti/nlm.json](../contenuti/nlm.json)|nlm|Contenuti|Manutenzione del catalogo|—|
|[data/affinita/extra.json](../data/affinita/extra.json)|extra|[eco/affinita.js](../eco/affinita.js), [strumenti/prepara_evidenze_affinita.py](../strumenti/prepara_evidenze_affinita.py)|Manutenzione del catalogo|—|
|[data/affinita/versione.json](../data/affinita/versione.json)|versione|[eco/affinita.js](../eco/affinita.js), [strumenti/prepara_evidenze_affinita.py](../strumenti/prepara_evidenze_affinita.py)|Manutenzione del catalogo|—|
|[data/affinity-morph-full-v27.p01.json](../data/affinity-morph-full-v27.p01.json)|affinity morph full v27.p01|Dati linguistici|Manutenzione del catalogo|—|
|[data/affinity-morph-full-v27.p02.json](../data/affinity-morph-full-v27.p02.json)|affinity morph full v27.p02|Dati linguistici|Manutenzione del catalogo|—|
|[data/affinity-morph-full-v27.p03.json](../data/affinity-morph-full-v27.p03.json)|affinity morph full v27.p03|Dati linguistici|Manutenzione del catalogo|—|
|[data/affinity-recovery-6621.json](../data/affinity-recovery-6621.json)|affinity recovery 6621|Dati linguistici|Manutenzione del catalogo|—|
|[data/affinityBotRiddleSeeds-v29.json](../data/affinityBotRiddleSeeds-v29.json)|affinityBotRiddleSeeds v29|Dati linguistici|Manutenzione del catalogo|—|
|[data/data.json](../data/data.json)|data|[strumenti/prepara_dati_gioco.py](../strumenti/prepara_dati_gioco.py)|Manutenzione del catalogo|—|
|[data/knowledge.p01.json](../data/knowledge.p01.json)|knowledge.p01|Dati linguistici|Manutenzione del catalogo|—|
|[data/knowledge.p02.json](../data/knowledge.p02.json)|knowledge.p02|Dati linguistici|Manutenzione del catalogo|—|
|[data/knowledge.p03.json](../data/knowledge.p03.json)|knowledge.p03|Dati linguistici|Manutenzione del catalogo|—|
|[data/knowledge.p04.json](../data/knowledge.p04.json)|knowledge.p04|Dati linguistici|Manutenzione del catalogo|—|
|[data/knowledge.p05.json](../data/knowledge.p05.json)|knowledge.p05|Dati linguistici|Manutenzione del catalogo|—|
|[data/speech-data.json](../data/speech-data.json)|speech data|Dati linguistici|Manutenzione del catalogo|—|
|[diz/__.json](../diz/__.json)|Parole per prefisso __|Dizionario|Manutenzione del catalogo|—|
|[diz/a_.json](../diz/a_.json)|Parole per prefisso a_|Dizionario|Manutenzione del catalogo|—|
|[diz/aa.json](../diz/aa.json)|Parole per prefisso aa|Dizionario|Manutenzione del catalogo|—|
|[diz/ab.json](../diz/ab.json)|Parole per prefisso ab|Dizionario|Manutenzione del catalogo|—|
|[diz/ac.json](../diz/ac.json)|Parole per prefisso ac|Dizionario|Manutenzione del catalogo|—|
|[diz/ad.json](../diz/ad.json)|Parole per prefisso ad|Dizionario|Manutenzione del catalogo|—|
|[diz/ae.json](../diz/ae.json)|Parole per prefisso ae|Dizionario|Manutenzione del catalogo|—|
|[diz/af.json](../diz/af.json)|Parole per prefisso af|Dizionario|Manutenzione del catalogo|—|
|[diz/ag.json](../diz/ag.json)|Parole per prefisso ag|Dizionario|Manutenzione del catalogo|—|
|[diz/ah.json](../diz/ah.json)|Parole per prefisso ah|Dizionario|Manutenzione del catalogo|—|
|[diz/ai.json](../diz/ai.json)|Parole per prefisso ai|Dizionario|Manutenzione del catalogo|—|
|[diz/aj.json](../diz/aj.json)|Parole per prefisso aj|Dizionario|Manutenzione del catalogo|—|
|[diz/ak.json](../diz/ak.json)|Parole per prefisso ak|Dizionario|Manutenzione del catalogo|—|
|[diz/al.json](../diz/al.json)|Parole per prefisso al|Dizionario|Manutenzione del catalogo|—|
|[diz/am.json](../diz/am.json)|Parole per prefisso am|Dizionario|Manutenzione del catalogo|—|
|[diz/an.json](../diz/an.json)|Parole per prefisso an|Dizionario|Manutenzione del catalogo|—|
|[diz/ao.json](../diz/ao.json)|Parole per prefisso ao|Dizionario|Manutenzione del catalogo|—|
|[diz/ap.json](../diz/ap.json)|Parole per prefisso ap|Dizionario|Manutenzione del catalogo|—|
|[diz/aq.json](../diz/aq.json)|Parole per prefisso aq|Dizionario|Manutenzione del catalogo|—|
|[diz/ar.json](../diz/ar.json)|Parole per prefisso ar|Dizionario|Manutenzione del catalogo|—|
|[diz/as.json](../diz/as.json)|Parole per prefisso as|Dizionario|Manutenzione del catalogo|—|
|[diz/at.json](../diz/at.json)|Parole per prefisso at|Dizionario|Manutenzione del catalogo|—|
|[diz/au.json](../diz/au.json)|Parole per prefisso au|Dizionario|Manutenzione del catalogo|—|
|[diz/av.json](../diz/av.json)|Parole per prefisso av|Dizionario|Manutenzione del catalogo|—|
|[diz/ax.json](../diz/ax.json)|Parole per prefisso ax|Dizionario|Manutenzione del catalogo|—|
|[diz/ay.json](../diz/ay.json)|Parole per prefisso ay|Dizionario|Manutenzione del catalogo|—|
|[diz/az.json](../diz/az.json)|Parole per prefisso az|Dizionario|Manutenzione del catalogo|—|
|[diz/b_.json](../diz/b_.json)|Parole per prefisso b_|Dizionario|Manutenzione del catalogo|—|
|[diz/ba.json](../diz/ba.json)|Parole per prefisso ba|Dizionario|Manutenzione del catalogo|—|
|[diz/be.json](../diz/be.json)|Parole per prefisso be|Dizionario|Manutenzione del catalogo|—|
|[diz/bh.json](../diz/bh.json)|Parole per prefisso bh|Dizionario|Manutenzione del catalogo|—|
|[diz/bi.json](../diz/bi.json)|Parole per prefisso bi|Dizionario|Manutenzione del catalogo|—|
|[diz/bj.json](../diz/bj.json)|Parole per prefisso bj|Dizionario|Manutenzione del catalogo|—|
|[diz/bl.json](../diz/bl.json)|Parole per prefisso bl|Dizionario|Manutenzione del catalogo|—|
|[diz/bm.json](../diz/bm.json)|Parole per prefisso bm|Dizionario|Manutenzione del catalogo|—|
|[diz/bo.json](../diz/bo.json)|Parole per prefisso bo|Dizionario|Manutenzione del catalogo|—|
|[diz/br.json](../diz/br.json)|Parole per prefisso br|Dizionario|Manutenzione del catalogo|—|
|[diz/bu.json](../diz/bu.json)|Parole per prefisso bu|Dizionario|Manutenzione del catalogo|—|
|[diz/by.json](../diz/by.json)|Parole per prefisso by|Dizionario|Manutenzione del catalogo|—|
|[diz/c_.json](../diz/c_.json)|Parole per prefisso c_|Dizionario|Manutenzione del catalogo|—|
|[diz/ca.json](../diz/ca.json)|Parole per prefisso ca|Dizionario|Manutenzione del catalogo|—|
|[diz/cd.json](../diz/cd.json)|Parole per prefisso cd|Dizionario|Manutenzione del catalogo|—|
|[diz/ce.json](../diz/ce.json)|Parole per prefisso ce|Dizionario|Manutenzione del catalogo|—|
|[diz/ch.json](../diz/ch.json)|Parole per prefisso ch|Dizionario|Manutenzione del catalogo|—|
|[diz/ci.json](../diz/ci.json)|Parole per prefisso ci|Dizionario|Manutenzione del catalogo|—|
|[diz/cl.json](../diz/cl.json)|Parole per prefisso cl|Dizionario|Manutenzione del catalogo|—|
|[diz/cn.json](../diz/cn.json)|Parole per prefisso cn|Dizionario|Manutenzione del catalogo|—|
|[diz/co.json](../diz/co.json)|Parole per prefisso co|Dizionario|Manutenzione del catalogo|—|
|[diz/cr.json](../diz/cr.json)|Parole per prefisso cr|Dizionario|Manutenzione del catalogo|—|
|[diz/ct.json](../diz/ct.json)|Parole per prefisso ct|Dizionario|Manutenzione del catalogo|—|
|[diz/cu.json](../diz/cu.json)|Parole per prefisso cu|Dizionario|Manutenzione del catalogo|—|
|[diz/cy.json](../diz/cy.json)|Parole per prefisso cy|Dizionario|Manutenzione del catalogo|—|
|[diz/d_.json](../diz/d_.json)|Parole per prefisso d_|Dizionario|Manutenzione del catalogo|—|
|[diz/da.json](../diz/da.json)|Parole per prefisso da|Dizionario|Manutenzione del catalogo|—|
|[diz/de.json](../diz/de.json)|Parole per prefisso de|Dizionario|Manutenzione del catalogo|—|
|[diz/dh.json](../diz/dh.json)|Parole per prefisso dh|Dizionario|Manutenzione del catalogo|—|
|[diz/di.json](../diz/di.json)|Parole per prefisso di|Dizionario|Manutenzione del catalogo|—|
|[diz/dj.json](../diz/dj.json)|Parole per prefisso dj|Dizionario|Manutenzione del catalogo|—|
|[diz/do.json](../diz/do.json)|Parole per prefisso do|Dizionario|Manutenzione del catalogo|—|
|[diz/dr.json](../diz/dr.json)|Parole per prefisso dr|Dizionario|Manutenzione del catalogo|—|
|[diz/du.json](../diz/du.json)|Parole per prefisso du|Dizionario|Manutenzione del catalogo|—|
|[diz/dv.json](../diz/dv.json)|Parole per prefisso dv|Dizionario|Manutenzione del catalogo|—|
|[diz/dy.json](../diz/dy.json)|Parole per prefisso dy|Dizionario|Manutenzione del catalogo|—|
|[diz/eb.json](../diz/eb.json)|Parole per prefisso eb|Dizionario|Manutenzione del catalogo|—|
|[diz/ec.json](../diz/ec.json)|Parole per prefisso ec|Dizionario|Manutenzione del catalogo|—|
|[diz/ed.json](../diz/ed.json)|Parole per prefisso ed|Dizionario|Manutenzione del catalogo|—|
|[diz/ef.json](../diz/ef.json)|Parole per prefisso ef|Dizionario|Manutenzione del catalogo|—|
|[diz/eg.json](../diz/eg.json)|Parole per prefisso eg|Dizionario|Manutenzione del catalogo|—|
|[diz/ei.json](../diz/ei.json)|Parole per prefisso ei|Dizionario|Manutenzione del catalogo|—|
|[diz/el.json](../diz/el.json)|Parole per prefisso el|Dizionario|Manutenzione del catalogo|—|
|[diz/em.json](../diz/em.json)|Parole per prefisso em|Dizionario|Manutenzione del catalogo|—|
|[diz/en.json](../diz/en.json)|Parole per prefisso en|[apps/gioco/lib/servizi/lingua.dart](../apps/gioco/lib/servizi/lingua.dart)|Manutenzione del catalogo|—|
|[diz/eo.json](../diz/eo.json)|Parole per prefisso eo|Dizionario|Manutenzione del catalogo|—|
|[diz/ep.json](../diz/ep.json)|Parole per prefisso ep|Dizionario|Manutenzione del catalogo|—|
|[diz/eq.json](../diz/eq.json)|Parole per prefisso eq|Dizionario|Manutenzione del catalogo|—|
|[diz/er.json](../diz/er.json)|Parole per prefisso er|Dizionario|Manutenzione del catalogo|—|
|[diz/es.json](../diz/es.json)|Parole per prefisso es|Dizionario|Manutenzione del catalogo|—|
|[diz/et.json](../diz/et.json)|Parole per prefisso et|Dizionario|Manutenzione del catalogo|—|
|[diz/eu.json](../diz/eu.json)|Parole per prefisso eu|Dizionario|Manutenzione del catalogo|—|
|[diz/ev.json](../diz/ev.json)|Parole per prefisso ev|Dizionario|Manutenzione del catalogo|—|
|[diz/ew.json](../diz/ew.json)|Parole per prefisso ew|Dizionario|Manutenzione del catalogo|—|
|[diz/ex.json](../diz/ex.json)|Parole per prefisso ex|Dizionario|Manutenzione del catalogo|—|
|[diz/ez.json](../diz/ez.json)|Parole per prefisso ez|Dizionario|Manutenzione del catalogo|—|
|[diz/f_.json](../diz/f_.json)|Parole per prefisso f_|Dizionario|Manutenzione del catalogo|—|
|[diz/fa.json](../diz/fa.json)|Parole per prefisso fa|Dizionario|Manutenzione del catalogo|—|
|[diz/fe.json](../diz/fe.json)|Parole per prefisso fe|Dizionario|Manutenzione del catalogo|—|
|[diz/fi.json](../diz/fi.json)|Parole per prefisso fi|Dizionario|Manutenzione del catalogo|—|
|[diz/fl.json](../diz/fl.json)|Parole per prefisso fl|Dizionario|Manutenzione del catalogo|—|
|[diz/fo.json](../diz/fo.json)|Parole per prefisso fo|Dizionario|Manutenzione del catalogo|—|
|[diz/fr.json](../diz/fr.json)|Parole per prefisso fr|Dizionario|Manutenzione del catalogo|—|
|[diz/ft.json](../diz/ft.json)|Parole per prefisso ft|Dizionario|Manutenzione del catalogo|—|
|[diz/fu.json](../diz/fu.json)|Parole per prefisso fu|Dizionario|Manutenzione del catalogo|—|
|[diz/ga.json](../diz/ga.json)|Parole per prefisso ga|Dizionario|Manutenzione del catalogo|—|
|[diz/ge.json](../diz/ge.json)|Parole per prefisso ge|Dizionario|Manutenzione del catalogo|—|
|[diz/gh.json](../diz/gh.json)|Parole per prefisso gh|Dizionario|Manutenzione del catalogo|—|
|[diz/gi.json](../diz/gi.json)|Parole per prefisso gi|Dizionario|Manutenzione del catalogo|—|
|[diz/gl.json](../diz/gl.json)|Parole per prefisso gl|Dizionario|Manutenzione del catalogo|—|
|[diz/gn.json](../diz/gn.json)|Parole per prefisso gn|Dizionario|Manutenzione del catalogo|—|
|[diz/go.json](../diz/go.json)|Parole per prefisso go|Dizionario|Manutenzione del catalogo|—|
|[diz/gr.json](../diz/gr.json)|Parole per prefisso gr|Dizionario|Manutenzione del catalogo|—|
|[diz/gu.json](../diz/gu.json)|Parole per prefisso gu|Dizionario|Manutenzione del catalogo|—|
|[diz/ha.json](../diz/ha.json)|Parole per prefisso ha|Dizionario|Manutenzione del catalogo|—|
|[diz/he.json](../diz/he.json)|Parole per prefisso he|Dizionario|Manutenzione del catalogo|—|
|[diz/hi.json](../diz/hi.json)|Parole per prefisso hi|Dizionario|Manutenzione del catalogo|—|
|[diz/ho.json](../diz/ho.json)|Parole per prefisso ho|Dizionario|Manutenzione del catalogo|—|
|[diz/ht.json](../diz/ht.json)|Parole per prefisso ht|Dizionario|Manutenzione del catalogo|—|
|[diz/hu.json](../diz/hu.json)|Parole per prefisso hu|Dizionario|Manutenzione del catalogo|—|
|[diz/hy.json](../diz/hy.json)|Parole per prefisso hy|Dizionario|Manutenzione del catalogo|—|
|[diz/i_.json](../diz/i_.json)|Parole per prefisso i_|Dizionario|Manutenzione del catalogo|—|
|[diz/ia.json](../diz/ia.json)|Parole per prefisso ia|Dizionario|Manutenzione del catalogo|—|
|[diz/ib.json](../diz/ib.json)|Parole per prefisso ib|Dizionario|Manutenzione del catalogo|—|
|[diz/ic.json](../diz/ic.json)|Parole per prefisso ic|Dizionario|Manutenzione del catalogo|—|
|[diz/id.json](../diz/id.json)|Parole per prefisso id|Dizionario|Manutenzione del catalogo|—|
|[diz/ie.json](../diz/ie.json)|Parole per prefisso ie|Dizionario|Manutenzione del catalogo|—|
|[diz/if.json](../diz/if.json)|Parole per prefisso if|Dizionario|Manutenzione del catalogo|—|
|[diz/ig.json](../diz/ig.json)|Parole per prefisso ig|Dizionario|Manutenzione del catalogo|—|
|[diz/ik.json](../diz/ik.json)|Parole per prefisso ik|Dizionario|Manutenzione del catalogo|—|
|[diz/il.json](../diz/il.json)|Parole per prefisso il|Dizionario|Manutenzione del catalogo|—|
|[diz/im.json](../diz/im.json)|Parole per prefisso im|Dizionario|Manutenzione del catalogo|—|
|[diz/in.json](../diz/in.json)|Parole per prefisso in|Dizionario|Manutenzione del catalogo|—|
|[diz/index.json](../diz/index.json)|Parole per prefisso index|Dizionario|Manutenzione del catalogo|—|
|[diz/io.json](../diz/io.json)|Parole per prefisso io|Dizionario|Manutenzione del catalogo|—|
|[diz/ip.json](../diz/ip.json)|Parole per prefisso ip|Dizionario|Manutenzione del catalogo|—|
|[diz/ir.json](../diz/ir.json)|Parole per prefisso ir|Dizionario|Manutenzione del catalogo|—|
|[diz/is.json](../diz/is.json)|Parole per prefisso is|Dizionario|Manutenzione del catalogo|—|
|[diz/it.json](../diz/it.json)|Parole per prefisso it|Dizionario|Manutenzione del catalogo|—|
|[diz/iu.json](../diz/iu.json)|Parole per prefisso iu|Dizionario|Manutenzione del catalogo|—|
|[diz/iv.json](../diz/iv.json)|Parole per prefisso iv|Dizionario|Manutenzione del catalogo|—|
|[diz/iz.json](../diz/iz.json)|Parole per prefisso iz|Dizionario|Manutenzione del catalogo|—|
|[diz/ja.json](../diz/ja.json)|Parole per prefisso ja|Dizionario|Manutenzione del catalogo|—|
|[diz/je.json](../diz/je.json)|Parole per prefisso je|Dizionario|Manutenzione del catalogo|—|
|[diz/ji.json](../diz/ji.json)|Parole per prefisso ji|Dizionario|Manutenzione del catalogo|—|
|[diz/jo.json](../diz/jo.json)|Parole per prefisso jo|Dizionario|Manutenzione del catalogo|—|
|[diz/js.json](../diz/js.json)|Parole per prefisso js|Dizionario|Manutenzione del catalogo|—|
|[diz/ju.json](../diz/ju.json)|Parole per prefisso ju|Dizionario|Manutenzione del catalogo|—|
|[diz/ka.json](../diz/ka.json)|Parole per prefisso ka|Dizionario|Manutenzione del catalogo|—|
|[diz/ke.json](../diz/ke.json)|Parole per prefisso ke|Dizionario|Manutenzione del catalogo|—|
|[diz/kh.json](../diz/kh.json)|Parole per prefisso kh|Dizionario|Manutenzione del catalogo|—|
|[diz/ki.json](../diz/ki.json)|Parole per prefisso ki|Dizionario|Manutenzione del catalogo|—|
|[diz/kl.json](../diz/kl.json)|Parole per prefisso kl|Dizionario|Manutenzione del catalogo|—|
|[diz/kn.json](../diz/kn.json)|Parole per prefisso kn|Dizionario|Manutenzione del catalogo|—|
|[diz/ko.json](../diz/ko.json)|Parole per prefisso ko|Dizionario|Manutenzione del catalogo|—|
|[diz/kr.json](../diz/kr.json)|Parole per prefisso kr|Dizionario|Manutenzione del catalogo|—|
|[diz/ku.json](../diz/ku.json)|Parole per prefisso ku|Dizionario|Manutenzione del catalogo|—|
|[diz/kv.json](../diz/kv.json)|Parole per prefisso kv|Dizionario|Manutenzione del catalogo|—|
|[diz/kw.json](../diz/kw.json)|Parole per prefisso kw|Dizionario|Manutenzione del catalogo|—|
|[diz/ky.json](../diz/ky.json)|Parole per prefisso ky|Dizionario|Manutenzione del catalogo|—|
|[diz/l_.json](../diz/l_.json)|Parole per prefisso l_|Dizionario|Manutenzione del catalogo|—|
|[diz/la.json](../diz/la.json)|Parole per prefisso la|Dizionario|Manutenzione del catalogo|—|
|[diz/le.json](../diz/le.json)|Parole per prefisso le|Dizionario|Manutenzione del catalogo|—|
|[diz/li.json](../diz/li.json)|Parole per prefisso li|Dizionario|Manutenzione del catalogo|—|
|[diz/lj.json](../diz/lj.json)|Parole per prefisso lj|Dizionario|Manutenzione del catalogo|—|
|[diz/lo.json](../diz/lo.json)|Parole per prefisso lo|Dizionario|Manutenzione del catalogo|—|
|[diz/lu.json](../diz/lu.json)|Parole per prefisso lu|Dizionario|Manutenzione del catalogo|—|
|[diz/ly.json](../diz/ly.json)|Parole per prefisso ly|Dizionario|Manutenzione del catalogo|—|
|[diz/m_.json](../diz/m_.json)|Parole per prefisso m_|Dizionario|Manutenzione del catalogo|—|
|[diz/ma.json](../diz/ma.json)|Parole per prefisso ma|Dizionario|Manutenzione del catalogo|—|
|[diz/me.json](../diz/me.json)|Parole per prefisso me|Dizionario|Manutenzione del catalogo|—|
|[diz/mi.json](../diz/mi.json)|Parole per prefisso mi|Dizionario|Manutenzione del catalogo|—|
|[diz/mm.json](../diz/mm.json)|Parole per prefisso mm|Dizionario|Manutenzione del catalogo|—|
|[diz/mn.json](../diz/mn.json)|Parole per prefisso mn|Dizionario|Manutenzione del catalogo|—|
|[diz/mo.json](../diz/mo.json)|Parole per prefisso mo|Dizionario|Manutenzione del catalogo|—|
|[diz/mp.json](../diz/mp.json)|Parole per prefisso mp|Dizionario|Manutenzione del catalogo|—|
|[diz/mu.json](../diz/mu.json)|Parole per prefisso mu|Dizionario|Manutenzione del catalogo|—|
|[diz/my.json](../diz/my.json)|Parole per prefisso my|Dizionario|Manutenzione del catalogo|—|
|[diz/na.json](../diz/na.json)|Parole per prefisso na|Dizionario|Manutenzione del catalogo|—|
|[diz/ne.json](../diz/ne.json)|Parole per prefisso ne|Dizionario|Manutenzione del catalogo|—|
|[diz/ni.json](../diz/ni.json)|Parole per prefisso ni|Dizionario|Manutenzione del catalogo|—|
|[diz/no.json](../diz/no.json)|Parole per prefisso no|Dizionario|Manutenzione del catalogo|—|
|[diz/nu.json](../diz/nu.json)|Parole per prefisso nu|Dizionario|Manutenzione del catalogo|—|
|[diz/ny.json](../diz/ny.json)|Parole per prefisso ny|Dizionario|Manutenzione del catalogo|—|
|[diz/oa.json](../diz/oa.json)|Parole per prefisso oa|Dizionario|Manutenzione del catalogo|—|
|[diz/ob.json](../diz/ob.json)|Parole per prefisso ob|Dizionario|Manutenzione del catalogo|—|
|[diz/oc.json](../diz/oc.json)|Parole per prefisso oc|Dizionario|Manutenzione del catalogo|—|
|[diz/od.json](../diz/od.json)|Parole per prefisso od|Dizionario|Manutenzione del catalogo|—|
|[diz/oe.json](../diz/oe.json)|Parole per prefisso oe|Dizionario|Manutenzione del catalogo|—|
|[diz/of.json](../diz/of.json)|Parole per prefisso of|Dizionario|Manutenzione del catalogo|—|
|[diz/og.json](../diz/og.json)|Parole per prefisso og|Dizionario|Manutenzione del catalogo|—|
|[diz/oh.json](../diz/oh.json)|Parole per prefisso oh|Dizionario|Manutenzione del catalogo|—|
|[diz/oj.json](../diz/oj.json)|Parole per prefisso oj|Dizionario|Manutenzione del catalogo|—|
|[diz/ok.json](../diz/ok.json)|Parole per prefisso ok|Dizionario|Manutenzione del catalogo|—|
|[diz/ol.json](../diz/ol.json)|Parole per prefisso ol|Dizionario|Manutenzione del catalogo|—|
|[diz/om.json](../diz/om.json)|Parole per prefisso om|Dizionario|Manutenzione del catalogo|—|
|[diz/on.json](../diz/on.json)|Parole per prefisso on|Dizionario|Manutenzione del catalogo|—|
|[diz/oo.json](../diz/oo.json)|Parole per prefisso oo|Dizionario|Manutenzione del catalogo|—|
|[diz/op.json](../diz/op.json)|Parole per prefisso op|Dizionario|Manutenzione del catalogo|—|
|[diz/or.json](../diz/or.json)|Parole per prefisso or|Dizionario|Manutenzione del catalogo|—|
|[diz/os.json](../diz/os.json)|Parole per prefisso os|Dizionario|Manutenzione del catalogo|—|
|[diz/ot.json](../diz/ot.json)|Parole per prefisso ot|Dizionario|Manutenzione del catalogo|—|
|[diz/ou.json](../diz/ou.json)|Parole per prefisso ou|Dizionario|Manutenzione del catalogo|—|
|[diz/ov.json](../diz/ov.json)|Parole per prefisso ov|Dizionario|Manutenzione del catalogo|—|
|[diz/ox.json](../diz/ox.json)|Parole per prefisso ox|Dizionario|Manutenzione del catalogo|—|
|[diz/oz.json](../diz/oz.json)|Parole per prefisso oz|Dizionario|Manutenzione del catalogo|—|
|[diz/p_.json](../diz/p_.json)|Parole per prefisso p_|Dizionario|Manutenzione del catalogo|—|
|[diz/pa.json](../diz/pa.json)|Parole per prefisso pa|Dizionario|Manutenzione del catalogo|—|
|[diz/pe.json](../diz/pe.json)|Parole per prefisso pe|Dizionario|Manutenzione del catalogo|—|
|[diz/ph.json](../diz/ph.json)|Parole per prefisso ph|Dizionario|Manutenzione del catalogo|—|
|[diz/pi.json](../diz/pi.json)|Parole per prefisso pi|Dizionario|Manutenzione del catalogo|—|
|[diz/pl.json](../diz/pl.json)|Parole per prefisso pl|Dizionario|Manutenzione del catalogo|—|
|[diz/pn.json](../diz/pn.json)|Parole per prefisso pn|Dizionario|Manutenzione del catalogo|—|
|[diz/po.json](../diz/po.json)|Parole per prefisso po|Dizionario|Manutenzione del catalogo|—|
|[diz/pr.json](../diz/pr.json)|Parole per prefisso pr|Dizionario|Manutenzione del catalogo|—|
|[diz/ps.json](../diz/ps.json)|Parole per prefisso ps|Dizionario|Manutenzione del catalogo|—|
|[diz/pt.json](../diz/pt.json)|Parole per prefisso pt|Dizionario|Manutenzione del catalogo|—|
|[diz/pu.json](../diz/pu.json)|Parole per prefisso pu|Dizionario|Manutenzione del catalogo|—|
|[diz/py.json](../diz/py.json)|Parole per prefisso py|Dizionario|Manutenzione del catalogo|—|
|[diz/q_.json](../diz/q_.json)|Parole per prefisso q_|Dizionario|Manutenzione del catalogo|—|
|[diz/qa.json](../diz/qa.json)|Parole per prefisso qa|Dizionario|Manutenzione del catalogo|—|
|[diz/qu.json](../diz/qu.json)|Parole per prefisso qu|Dizionario|Manutenzione del catalogo|—|
|[diz/r_.json](../diz/r_.json)|Parole per prefisso r_|Dizionario|Manutenzione del catalogo|—|
|[diz/ra.json](../diz/ra.json)|Parole per prefisso ra|Dizionario|Manutenzione del catalogo|—|
|[diz/re.json](../diz/re.json)|Parole per prefisso re|Dizionario|Manutenzione del catalogo|—|
|[diz/rh.json](../diz/rh.json)|Parole per prefisso rh|Dizionario|Manutenzione del catalogo|—|
|[diz/ri.json](../diz/ri.json)|Parole per prefisso ri|Dizionario|Manutenzione del catalogo|—|
|[diz/ro.json](../diz/ro.json)|Parole per prefisso ro|Dizionario|Manutenzione del catalogo|—|
|[diz/rr.json](../diz/rr.json)|Parole per prefisso rr|Dizionario|Manutenzione del catalogo|—|
|[diz/rs.json](../diz/rs.json)|Parole per prefisso rs|Dizionario|Manutenzione del catalogo|—|
|[diz/ru.json](../diz/ru.json)|Parole per prefisso ru|Dizionario|Manutenzione del catalogo|—|
|[diz/s_.json](../diz/s_.json)|Parole per prefisso s_|Dizionario|Manutenzione del catalogo|—|
|[diz/sa.json](../diz/sa.json)|Parole per prefisso sa|Dizionario|Manutenzione del catalogo|—|
|[diz/sb.json](../diz/sb.json)|Parole per prefisso sb|Dizionario|Manutenzione del catalogo|—|
|[diz/sc.json](../diz/sc.json)|Parole per prefisso sc|Dizionario|Manutenzione del catalogo|—|
|[diz/sd.json](../diz/sd.json)|Parole per prefisso sd|Dizionario|Manutenzione del catalogo|—|
|[diz/se.json](../diz/se.json)|Parole per prefisso se|Dizionario|Manutenzione del catalogo|—|
|[diz/sf.json](../diz/sf.json)|Parole per prefisso sf|Dizionario|Manutenzione del catalogo|—|
|[diz/sg.json](../diz/sg.json)|Parole per prefisso sg|Dizionario|Manutenzione del catalogo|—|
|[diz/sh.json](../diz/sh.json)|Parole per prefisso sh|Dizionario|Manutenzione del catalogo|—|
|[diz/si.json](../diz/si.json)|Parole per prefisso si|Dizionario|Manutenzione del catalogo|—|
|[diz/sk.json](../diz/sk.json)|Parole per prefisso sk|Dizionario|Manutenzione del catalogo|—|
|[diz/sl.json](../diz/sl.json)|Parole per prefisso sl|Dizionario|Manutenzione del catalogo|—|
|[diz/sm.json](../diz/sm.json)|Parole per prefisso sm|Dizionario|Manutenzione del catalogo|—|
|[diz/sn.json](../diz/sn.json)|Parole per prefisso sn|Dizionario|Manutenzione del catalogo|—|
|[diz/so.json](../diz/so.json)|Parole per prefisso so|Dizionario|Manutenzione del catalogo|—|
|[diz/sp.json](../diz/sp.json)|Parole per prefisso sp|Dizionario|Manutenzione del catalogo|—|
|[diz/sq.json](../diz/sq.json)|Parole per prefisso sq|Dizionario|Manutenzione del catalogo|—|
|[diz/sr.json](../diz/sr.json)|Parole per prefisso sr|Dizionario|Manutenzione del catalogo|—|
|[diz/st.json](../diz/st.json)|Parole per prefisso st|Dizionario|Manutenzione del catalogo|—|
|[diz/su.json](../diz/su.json)|Parole per prefisso su|Dizionario|Manutenzione del catalogo|—|
|[diz/sv.json](../diz/sv.json)|Parole per prefisso sv|Dizionario|Manutenzione del catalogo|—|
|[diz/sw.json](../diz/sw.json)|Parole per prefisso sw|Dizionario|Manutenzione del catalogo|—|
|[diz/sy.json](../diz/sy.json)|Parole per prefisso sy|Dizionario|Manutenzione del catalogo|—|
|[diz/t_.json](../diz/t_.json)|Parole per prefisso t_|Dizionario|Manutenzione del catalogo|—|
|[diz/ta.json](../diz/ta.json)|Parole per prefisso ta|Dizionario|Manutenzione del catalogo|—|
|[diz/tb.json](../diz/tb.json)|Parole per prefisso tb|Dizionario|Manutenzione del catalogo|—|
|[diz/te.json](../diz/te.json)|Parole per prefisso te|Dizionario|Manutenzione del catalogo|—|
|[diz/th.json](../diz/th.json)|Parole per prefisso th|Dizionario|Manutenzione del catalogo|—|
|[diz/ti.json](../diz/ti.json)|Parole per prefisso ti|Dizionario|Manutenzione del catalogo|—|
|[diz/to.json](../diz/to.json)|Parole per prefisso to|Dizionario|Manutenzione del catalogo|—|
|[diz/tr.json](../diz/tr.json)|Parole per prefisso tr|Dizionario|Manutenzione del catalogo|—|
|[diz/ts.json](../diz/ts.json)|Parole per prefisso ts|Dizionario|Manutenzione del catalogo|—|
|[diz/tu.json](../diz/tu.json)|Parole per prefisso tu|Dizionario|Manutenzione del catalogo|—|
|[diz/tw.json](../diz/tw.json)|Parole per prefisso tw|Dizionario|Manutenzione del catalogo|—|
|[diz/ty.json](../diz/ty.json)|Parole per prefisso ty|Dizionario|Manutenzione del catalogo|—|
|[diz/u_.json](../diz/u_.json)|Parole per prefisso u_|Dizionario|Manutenzione del catalogo|—|
|[diz/ub.json](../diz/ub.json)|Parole per prefisso ub|Dizionario|Manutenzione del catalogo|—|
|[diz/uc.json](../diz/uc.json)|Parole per prefisso uc|Dizionario|Manutenzione del catalogo|—|
|[diz/ud.json](../diz/ud.json)|Parole per prefisso ud|Dizionario|Manutenzione del catalogo|—|
|[diz/uf.json](../diz/uf.json)|Parole per prefisso uf|Dizionario|Manutenzione del catalogo|—|
|[diz/ug.json](../diz/ug.json)|Parole per prefisso ug|Dizionario|Manutenzione del catalogo|—|
|[diz/ui.json](../diz/ui.json)|Parole per prefisso ui|Dizionario|Manutenzione del catalogo|—|
|[diz/uk.json](../diz/uk.json)|Parole per prefisso uk|Dizionario|Manutenzione del catalogo|—|
|[diz/ul.json](../diz/ul.json)|Parole per prefisso ul|Dizionario|Manutenzione del catalogo|—|
|[diz/um.json](../diz/um.json)|Parole per prefisso um|Dizionario|Manutenzione del catalogo|—|
|[diz/un.json](../diz/un.json)|Parole per prefisso un|Dizionario|Manutenzione del catalogo|—|
|[diz/uo.json](../diz/uo.json)|Parole per prefisso uo|Dizionario|Manutenzione del catalogo|—|
|[diz/up.json](../diz/up.json)|Parole per prefisso up|Dizionario|Manutenzione del catalogo|—|
|[diz/ur.json](../diz/ur.json)|Parole per prefisso ur|Dizionario|Manutenzione del catalogo|—|
|[diz/us.json](../diz/us.json)|Parole per prefisso us|Dizionario|Manutenzione del catalogo|—|
|[diz/ut.json](../diz/ut.json)|Parole per prefisso ut|Dizionario|Manutenzione del catalogo|—|
|[diz/uv.json](../diz/uv.json)|Parole per prefisso uv|Dizionario|Manutenzione del catalogo|—|
|[diz/ux.json](../diz/ux.json)|Parole per prefisso ux|Dizionario|Manutenzione del catalogo|—|
|[diz/uz.json](../diz/uz.json)|Parole per prefisso uz|Dizionario|Manutenzione del catalogo|—|
|[diz/v_.json](../diz/v_.json)|Parole per prefisso v_|Dizionario|Manutenzione del catalogo|—|
|[diz/va.json](../diz/va.json)|Parole per prefisso va|Dizionario|Manutenzione del catalogo|—|
|[diz/ve.json](../diz/ve.json)|Parole per prefisso ve|Dizionario|Manutenzione del catalogo|—|
|[diz/vi.json](../diz/vi.json)|Parole per prefisso vi|Dizionario|Manutenzione del catalogo|—|
|[diz/vl.json](../diz/vl.json)|Parole per prefisso vl|Dizionario|Manutenzione del catalogo|—|
|[diz/vo.json](../diz/vo.json)|Parole per prefisso vo|Dizionario|Manutenzione del catalogo|—|
|[diz/vu.json](../diz/vu.json)|Parole per prefisso vu|Dizionario|Manutenzione del catalogo|—|
|[diz/wa.json](../diz/wa.json)|Parole per prefisso wa|Dizionario|Manutenzione del catalogo|—|
|[diz/we.json](../diz/we.json)|Parole per prefisso we|Dizionario|Manutenzione del catalogo|—|
|[diz/wh.json](../diz/wh.json)|Parole per prefisso wh|Dizionario|Manutenzione del catalogo|—|
|[diz/wi.json](../diz/wi.json)|Parole per prefisso wi|Dizionario|Manutenzione del catalogo|—|
|[diz/wo.json](../diz/wo.json)|Parole per prefisso wo|Dizionario|Manutenzione del catalogo|—|
|[diz/wr.json](../diz/wr.json)|Parole per prefisso wr|Dizionario|Manutenzione del catalogo|—|
|[diz/ws.json](../diz/ws.json)|Parole per prefisso ws|Dizionario|Manutenzione del catalogo|—|
|[diz/wy.json](../diz/wy.json)|Parole per prefisso wy|Dizionario|Manutenzione del catalogo|—|
|[diz/x_.json](../diz/x_.json)|Parole per prefisso x_|Dizionario|Manutenzione del catalogo|—|
|[diz/xa.json](../diz/xa.json)|Parole per prefisso xa|Dizionario|Manutenzione del catalogo|—|
|[diz/xe.json](../diz/xe.json)|Parole per prefisso xe|Dizionario|Manutenzione del catalogo|—|
|[diz/xh.json](../diz/xh.json)|Parole per prefisso xh|Dizionario|Manutenzione del catalogo|—|
|[diz/xi.json](../diz/xi.json)|Parole per prefisso xi|Dizionario|Manutenzione del catalogo|—|
|[diz/ya.json](../diz/ya.json)|Parole per prefisso ya|Dizionario|Manutenzione del catalogo|—|
|[diz/ye.json](../diz/ye.json)|Parole per prefisso ye|Dizionario|Manutenzione del catalogo|—|
|[diz/yi.json](../diz/yi.json)|Parole per prefisso yi|Dizionario|Manutenzione del catalogo|—|
|[diz/yo.json](../diz/yo.json)|Parole per prefisso yo|Dizionario|Manutenzione del catalogo|—|
|[diz/yp.json](../diz/yp.json)|Parole per prefisso yp|Dizionario|Manutenzione del catalogo|—|
|[diz/yu.json](../diz/yu.json)|Parole per prefisso yu|Dizionario|Manutenzione del catalogo|—|
|[diz/za.json](../diz/za.json)|Parole per prefisso za|Dizionario|Manutenzione del catalogo|—|
|[diz/ze.json](../diz/ze.json)|Parole per prefisso ze|Dizionario|Manutenzione del catalogo|—|
|[diz/zi.json](../diz/zi.json)|Parole per prefisso zi|Dizionario|Manutenzione del catalogo|—|
|[diz/zl.json](../diz/zl.json)|Parole per prefisso zl|Dizionario|Manutenzione del catalogo|—|
|[diz/zo.json](../diz/zo.json)|Parole per prefisso zo|Dizionario|Manutenzione del catalogo|—|
|[diz/zu.json](../diz/zu.json)|Parole per prefisso zu|Dizionario|Manutenzione del catalogo|—|
|[diz/zw.json](../diz/zw.json)|Parole per prefisso zw|Dizionario|Manutenzione del catalogo|—|
|[docs/ESEMPI_6B.json](../docs/ESEMPI_6B.json)|ESEMPI 6B|[test/esempi_6b.test.mjs](../test/esempi_6b.test.mjs)|Manutenzione del catalogo|1|
|[eco/allarme_errori_5a.json](../eco/allarme_errori_5a.json)|allarme errori |[eco/allarme_errori_5a.js](../eco/allarme_errori_5a.js), [eco/interruttori.js](../eco/interruttori.js)|Revisione nel repository|1|
|[eco/annuncio_5a.json](../eco/annuncio_5a.json)|annuncio |[eco/annuncio_5a.js](../eco/annuncio_5a.js), [eco/interruttori.js](../eco/interruttori.js)|Revisione nel repository|1|
|[eco/badge_6a.json](../eco/badge_6a.json)|badge 6a|[eco/badge_6a.js](../eco/badge_6a.js)|Revisione nel repository|1|
|[eco/bonus_orario_5a.json](../eco/bonus_orario_5a.json)|bonus orario |[eco/bonus_orario_5a.js](../eco/bonus_orario_5a.js), [eco/interruttori.js](../eco/interruttori.js)|Revisione nel repository|1|
|[eco/cache_pubblica.json](../eco/cache_pubblica.json)|cache pubblica|[eco/cache_pubblica.js](../eco/cache_pubblica.js)|Revisione nel repository|1|
|[eco/caso_settimana_5a.json](../eco/caso_settimana_5a.json)|caso settimana |[eco/caso_settimana_5a.js](../eco/caso_settimana_5a.js), [eco/interruttori.js](../eco/interruttori.js)|Revisione nel repository|1|
|[eco/categorie_pareri_5a.json](../eco/categorie_pareri_5a.json)|categorie pareri |[eco/categorie_pareri_5a.js](../eco/categorie_pareri_5a.js), [eco/interruttori.js](../eco/interruttori.js)|Revisione nel repository|1|
|[eco/consigli_5a.json](../eco/consigli_5a.json)|consigli |[eco/consigli_5a.js](../eco/consigli_5a.js), [eco/interruttori.js](../eco/interruttori.js)|Revisione nel repository|1|
|[eco/copertura_enigmi_5a.json](../eco/copertura_enigmi_5a.json)|copertura enigmi |[eco/copertura_enigmi_5a.js](../eco/copertura_enigmi_5a.js)|Revisione nel repository|1|
|[eco/crescita_primi_giorni.v1.json](../eco/crescita_primi_giorni.v1.json)|crescita primi giorni.v1|[test/crescita_primi_giorni.test.mjs](../test/crescita_primi_giorni.test.mjs)|Revisione nel repository|1|
|[eco/eventi_5a.json](../eco/eventi_5a.json)|eventi |[eco/eventi_5a.js](../eco/eventi_5a.js), [eco/interruttori.js](../eco/interruttori.js)|Revisione nel repository|1|
|[eco/filtro_nick_5a.json](../eco/filtro_nick_5a.json)|filtro nick |[eco/filtro_nick_5a.js](../eco/filtro_nick_5a.js)|Revisione nel repository|1|
|[eco/frase_giorno_5a.json](../eco/frase_giorno_5a.json)|frase giorno |[eco/frase_giorno_5a.js](../eco/frase_giorno_5a.js), [test/frase_giorno_5a.test.mjs](../test/frase_giorno_5a.test.mjs)|Revisione nel repository|1|
|[eco/legami_editoriali.json](../eco/legami_editoriali.json)|legami editoriali|[strumenti/prepara_evidenze_affinita.py](../strumenti/prepara_evidenze_affinita.py), [test/eco.test.mjs](../test/eco.test.mjs)|Revisione nel repository|—|
|[eco/lessico_rivali.json](../eco/lessico_rivali.json)|lessico rivali|[eco/rivali.js](../eco/rivali.js), [strumenti/prepara_lessico_rivali.py](../strumenti/prepara_lessico_rivali.py)|Revisione nel repository|—|
|[eco/limite_amici_5a.json](../eco/limite_amici_5a.json)|limite amici |[eco/interruttori.js](../eco/interruttori.js), [eco/limite_amici_5a.js](../eco/limite_amici_5a.js)|Revisione nel repository|1|
|[eco/limite_club_5a.json](../eco/limite_club_5a.json)|limite club |[eco/interruttori.js](../eco/interruttori.js), [eco/limite_club_5a.js](../eco/limite_club_5a.js)|Revisione nel repository|1|
|[eco/novita_app_5a.json](../eco/novita_app_5a.json)|novita app |[eco/interruttori.js](../eco/interruttori.js), [eco/novita_app_5a.js](../eco/novita_app_5a.js)|Revisione nel repository|1|
|[eco/nuovi.json](../eco/nuovi.json)|nuovi|[eco/nuovi.js](../eco/nuovi.js), [test/nuovi.test.mjs](../test/nuovi.test.mjs)|Revisione nel repository|1|
|[eco/promemoria_daily_5a.json](../eco/promemoria_daily_5a.json)|promemoria daily |[eco/promemoria_daily_5a.js](../eco/promemoria_daily_5a.js), [test/promemoria_daily_5a.test.mjs](../test/promemoria_daily_5a.test.mjs)|Revisione nel repository|1|
|[eco/promemoria_ospite_5a.json](../eco/promemoria_ospite_5a.json)|promemoria ospite |[eco/interruttori.js](../eco/interruttori.js), [eco/promemoria_ospite_5a.js](../eco/promemoria_ospite_5a.js)|Revisione nel repository|1|
|[eco/reazioni_sfide_5a.json](../eco/reazioni_sfide_5a.json)|reazioni sfide |[eco/interruttori.js](../eco/interruttori.js), [eco/reazioni_sfide_5a.js](../eco/reazioni_sfide_5a.js)|Revisione nel repository|1|
|[eco/revisione_catalogo.json](../eco/revisione_catalogo.json)|revisione catalogo|[eco/percorsi.js](../eco/percorsi.js), [strumenti/prepara_evidenze_affinita.py](../strumenti/prepara_evidenze_affinita.py)|Revisione nel repository|—|
|[eco/saghe/eredita-del-corvo.json](../eco/saghe/eredita-del-corvo.json)|eredita del corvo|[eco/saghe.js](../eco/saghe.js), [test/qa_partite_complete.test.mjs](../test/qa_partite_complete.test.mjs)|Revisione nel repository|—|
|[eco/saghe/misteri-dicembre.json](../eco/saghe/misteri-dicembre.json)|misteri dicembre|[eco/saghe.js](../eco/saghe.js)|Revisione nel repository|—|
|[eco/sfida_diretta.json](../eco/sfida_diretta.json)|sfida diretta|[eco/interruttori.js](../eco/interruttori.js), [eco/sfida_diretta.js](../eco/sfida_diretta.js)|Revisione nel repository|1|
|[eco/sola_lettura_5a.json](../eco/sola_lettura_5a.json)|sola lettura |[eco/sola_lettura_5a.js](../eco/sola_lettura_5a.js), [test/sola_lettura_5a.test.mjs](../test/sola_lettura_5a.test.mjs)|Revisione nel repository|1|
|[eco/stato_profilo_5a.json](../eco/stato_profilo_5a.json)|stato profilo |[eco/interruttori.js](../eco/interruttori.js), [eco/stato_profilo_5a.js](../eco/stato_profilo_5a.js)|Revisione nel repository|1|
|[eco/temi_feste_lingue.json](../eco/temi_feste_lingue.json)|temi feste lingue|[eco/temi_feste.js](../eco/temi_feste.js), [test/temi_feste.test.mjs](../test/temi_feste.test.mjs)|Revisione nel repository|—|
|[eco/traguardi_posta_5a.json](../eco/traguardi_posta_5a.json)|traguardi posta |[eco/interruttori.js](../eco/interruttori.js), [eco/traguardi_posta_5a.js](../eco/traguardi_posta_5a.js)|Revisione nel repository|1|
|[lezioni_informatica.json](../lezioni_informatica.json)|lezioni informatica|Lezioni|Manutenzione del catalogo|—|
|[lezioni_informatica_pratica.json](../lezioni_informatica_pratica.json)|lezioni informatica pratica|Lezioni|Manutenzione del catalogo|—|
|[lezioni_storia_cultura.json](../lezioni_storia_cultura.json)|lezioni storia cultura|Lezioni|Manutenzione del catalogo|—|
|[neural/affinity-atlas.json](../neural/affinity-atlas.json)|affinity atlas|Archivi linguistici|Manutenzione del catalogo|—|
|[neural/affinity-autore-base.json](../neural/affinity-autore-base.json)|affinity autore base|Archivi linguistici|Manutenzione del catalogo|—|
|[neural/affinity-base-net.json](../neural/affinity-base-net.json)|affinity base net|Archivi linguistici|Manutenzione del catalogo|—|
|[neural/affinity-base-teach.ex1.json](../neural/affinity-base-teach.ex1.json)|affinity base teach.ex1|Archivi linguistici|Manutenzione del catalogo|—|
|[neural/affinity-base-teach.ex2.json](../neural/affinity-base-teach.ex2.json)|affinity base teach.ex2|Archivi linguistici|Manutenzione del catalogo|—|
|[neural/affinity-base-teach.ex3.json](../neural/affinity-base-teach.ex3.json)|affinity base teach.ex3|Archivi linguistici|Manutenzione del catalogo|—|
|[neural/affinity-base-teach.json](../neural/affinity-base-teach.json)|affinity base teach|Archivi linguistici|Manutenzione del catalogo|—|
|[neural/affinity-codice.json](../neural/affinity-codice.json)|affinity codice|Archivi linguistici|Manutenzione del catalogo|—|
|[neural/affinity-costruttore.json](../neural/affinity-costruttore.json)|affinity costruttore|Archivi linguistici|Manutenzione del catalogo|—|
|[neural/affinity-grammatica.json](../neural/affinity-grammatica.json)|affinity grammatica|Archivi linguistici|Manutenzione del catalogo|—|
|[neural/affinity-lingua.json](../neural/affinity-lingua.json)|affinity lingua|Archivi linguistici|Manutenzione del catalogo|—|
|[neural/affinity-neural-meta.json](../neural/affinity-neural-meta.json)|affinity neural meta|[strumenti/prepara_evidenze_affinita.py](../strumenti/prepara_evidenze_affinita.py)|Manutenzione del catalogo|1.0.0|
|[neural/affinity-neural-words.json](../neural/affinity-neural-words.json)|affinity neural words|[strumenti/prepara_evidenze_affinita.py](../strumenti/prepara_evidenze_affinita.py)|Manutenzione del catalogo|—|
|[neural/affinity-nlm.json](../neural/affinity-nlm.json)|affinity nlm|Archivi linguistici|Manutenzione del catalogo|—|
|[neural/affinity-sapere.json](../neural/affinity-sapere.json)|affinity sapere|Archivi linguistici|Manutenzione del catalogo|—|
|[neural/affinity-sinonimi.json](../neural/affinity-sinonimi.json)|affinity sinonimi|[strumenti/prepara_dati_gioco.py](../strumenti/prepara_dati_gioco.py)|Manutenzione del catalogo|—|
|[neural/affinity-tatoeba.1.json](../neural/affinity-tatoeba.1.json)|affinity tatoeba.1|Archivi linguistici|Manutenzione del catalogo|—|
|[neural/affinity-tatoeba.10.json](../neural/affinity-tatoeba.10.json)|affinity tatoeba.10|Archivi linguistici|Manutenzione del catalogo|—|
|[neural/affinity-tatoeba.11.json](../neural/affinity-tatoeba.11.json)|affinity tatoeba.11|Archivi linguistici|Manutenzione del catalogo|—|
|[neural/affinity-tatoeba.12.json](../neural/affinity-tatoeba.12.json)|affinity tatoeba.12|Archivi linguistici|Manutenzione del catalogo|—|
|[neural/affinity-tatoeba.13.json](../neural/affinity-tatoeba.13.json)|affinity tatoeba.13|Archivi linguistici|Manutenzione del catalogo|—|
|[neural/affinity-tatoeba.14.json](../neural/affinity-tatoeba.14.json)|affinity tatoeba.14|Archivi linguistici|Manutenzione del catalogo|—|
|[neural/affinity-tatoeba.15.json](../neural/affinity-tatoeba.15.json)|affinity tatoeba.15|Archivi linguistici|Manutenzione del catalogo|—|
|[neural/affinity-tatoeba.16.json](../neural/affinity-tatoeba.16.json)|affinity tatoeba.16|Archivi linguistici|Manutenzione del catalogo|—|
|[neural/affinity-tatoeba.17.json](../neural/affinity-tatoeba.17.json)|affinity tatoeba.17|Archivi linguistici|Manutenzione del catalogo|—|
|[neural/affinity-tatoeba.18.json](../neural/affinity-tatoeba.18.json)|affinity tatoeba.18|Archivi linguistici|Manutenzione del catalogo|—|
|[neural/affinity-tatoeba.19.json](../neural/affinity-tatoeba.19.json)|affinity tatoeba.19|Archivi linguistici|Manutenzione del catalogo|—|
|[neural/affinity-tatoeba.2.json](../neural/affinity-tatoeba.2.json)|affinity tatoeba.2|Archivi linguistici|Manutenzione del catalogo|—|
|[neural/affinity-tatoeba.20.json](../neural/affinity-tatoeba.20.json)|affinity tatoeba.20|Archivi linguistici|Manutenzione del catalogo|—|
|[neural/affinity-tatoeba.21.json](../neural/affinity-tatoeba.21.json)|affinity tatoeba.21|Archivi linguistici|Manutenzione del catalogo|—|
|[neural/affinity-tatoeba.22.json](../neural/affinity-tatoeba.22.json)|affinity tatoeba.22|Archivi linguistici|Manutenzione del catalogo|—|
|[neural/affinity-tatoeba.23.json](../neural/affinity-tatoeba.23.json)|affinity tatoeba.23|Archivi linguistici|Manutenzione del catalogo|—|
|[neural/affinity-tatoeba.3.json](../neural/affinity-tatoeba.3.json)|affinity tatoeba.3|Archivi linguistici|Manutenzione del catalogo|—|
|[neural/affinity-tatoeba.4.json](../neural/affinity-tatoeba.4.json)|affinity tatoeba.4|Archivi linguistici|Manutenzione del catalogo|—|
|[neural/affinity-tatoeba.5.json](../neural/affinity-tatoeba.5.json)|affinity tatoeba.5|Archivi linguistici|Manutenzione del catalogo|—|
|[neural/affinity-tatoeba.6.json](../neural/affinity-tatoeba.6.json)|affinity tatoeba.6|Archivi linguistici|Manutenzione del catalogo|—|
|[neural/affinity-tatoeba.7.json](../neural/affinity-tatoeba.7.json)|affinity tatoeba.7|Archivi linguistici|Manutenzione del catalogo|—|
|[neural/affinity-tatoeba.8.json](../neural/affinity-tatoeba.8.json)|affinity tatoeba.8|Archivi linguistici|Manutenzione del catalogo|—|
|[neural/affinity-tatoeba.9.json](../neural/affinity-tatoeba.9.json)|affinity tatoeba.9|Archivi linguistici|Manutenzione del catalogo|—|
|[neural/affinity-tatoeba.json](../neural/affinity-tatoeba.json)|affinity tatoeba|[strumenti/prepara_evidenze_affinita.py](../strumenti/prepara_evidenze_affinita.py)|Manutenzione del catalogo|—|
|[neural/affinity-wordnet-it.json](../neural/affinity-wordnet-it.json)|affinity wordnet it|Archivi linguistici|Manutenzione del catalogo|—|
|[neural/fonti.json](../neural/fonti.json)|fonti|Archivi linguistici|Manutenzione del catalogo|—|
|[strumenti/affinita_4pesi/esempi_documento.json](../strumenti/affinita_4pesi/esempi_documento.json)|Revisione esempi_documento|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/affinita_4pesi/soluzioni20.json](../strumenti/affinita_4pesi/soluzioni20.json)|Revisione soluzioni20|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/enigmi_nuovi/esempio.json](../strumenti/enigmi_nuovi/esempio.json)|Revisione esempio|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/enigmi_nuovi/parole_nuove.json](../strumenti/enigmi_nuovi/parole_nuove.json)|Revisione parole_nuove|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/legale/dati.json](../strumenti/legale/dati.json)|Revisione dati|[strumenti/legale/genera.py](../strumenti/legale/genera.py), [strumenti/legale/testi.py](../strumenti/legale/testi.py)|Manutenzione del catalogo|—|
|[strumenti/lingue/catalogo_extra.json](../strumenti/lingue/catalogo_extra.json)|Traduzioni catalogo_extra|[strumenti/lingue/catalogo_lingue.py](../strumenti/lingue/catalogo_lingue.py)|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/campione_revisionato.json](../strumenti/revisione_enigmi/campione_revisionato.json)|Revisione campione_revisionato|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c001.json](../strumenti/revisione_enigmi/lotti/c001.json)|Revisione c001|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c002.json](../strumenti/revisione_enigmi/lotti/c002.json)|Revisione c002|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c003.json](../strumenti/revisione_enigmi/lotti/c003.json)|Revisione c003|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c004.json](../strumenti/revisione_enigmi/lotti/c004.json)|Revisione c004|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c005.json](../strumenti/revisione_enigmi/lotti/c005.json)|Revisione c005|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c006.json](../strumenti/revisione_enigmi/lotti/c006.json)|Revisione c006|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c007.json](../strumenti/revisione_enigmi/lotti/c007.json)|Revisione c007|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c008.json](../strumenti/revisione_enigmi/lotti/c008.json)|Revisione c008|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c009.json](../strumenti/revisione_enigmi/lotti/c009.json)|Revisione c009|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c010.json](../strumenti/revisione_enigmi/lotti/c010.json)|Revisione c010|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c011.json](../strumenti/revisione_enigmi/lotti/c011.json)|Revisione c011|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c012.json](../strumenti/revisione_enigmi/lotti/c012.json)|Revisione c012|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c013.json](../strumenti/revisione_enigmi/lotti/c013.json)|Revisione c013|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c014.json](../strumenti/revisione_enigmi/lotti/c014.json)|Revisione c014|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c015.json](../strumenti/revisione_enigmi/lotti/c015.json)|Revisione c015|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c016.json](../strumenti/revisione_enigmi/lotti/c016.json)|Revisione c016|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c017.json](../strumenti/revisione_enigmi/lotti/c017.json)|Revisione c017|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c018.json](../strumenti/revisione_enigmi/lotti/c018.json)|Revisione c018|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c019.json](../strumenti/revisione_enigmi/lotti/c019.json)|Revisione c019|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c020.json](../strumenti/revisione_enigmi/lotti/c020.json)|Revisione c020|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c021.json](../strumenti/revisione_enigmi/lotti/c021.json)|Revisione c021|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c022.json](../strumenti/revisione_enigmi/lotti/c022.json)|Revisione c022|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c023.json](../strumenti/revisione_enigmi/lotti/c023.json)|Revisione c023|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c024.json](../strumenti/revisione_enigmi/lotti/c024.json)|Revisione c024|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c025.json](../strumenti/revisione_enigmi/lotti/c025.json)|Revisione c025|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c026.json](../strumenti/revisione_enigmi/lotti/c026.json)|Revisione c026|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c027.json](../strumenti/revisione_enigmi/lotti/c027.json)|Revisione c027|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c028.json](../strumenti/revisione_enigmi/lotti/c028.json)|Revisione c028|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c029.json](../strumenti/revisione_enigmi/lotti/c029.json)|Revisione c029|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c030.json](../strumenti/revisione_enigmi/lotti/c030.json)|Revisione c030|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c031.json](../strumenti/revisione_enigmi/lotti/c031.json)|Revisione c031|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c032.json](../strumenti/revisione_enigmi/lotti/c032.json)|Revisione c032|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c033.json](../strumenti/revisione_enigmi/lotti/c033.json)|Revisione c033|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c034.json](../strumenti/revisione_enigmi/lotti/c034.json)|Revisione c034|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c035.json](../strumenti/revisione_enigmi/lotti/c035.json)|Revisione c035|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c036.json](../strumenti/revisione_enigmi/lotti/c036.json)|Revisione c036|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c037.json](../strumenti/revisione_enigmi/lotti/c037.json)|Revisione c037|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c038.json](../strumenti/revisione_enigmi/lotti/c038.json)|Revisione c038|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c039.json](../strumenti/revisione_enigmi/lotti/c039.json)|Revisione c039|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c040.json](../strumenti/revisione_enigmi/lotti/c040.json)|Revisione c040|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c041.json](../strumenti/revisione_enigmi/lotti/c041.json)|Revisione c041|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c042.json](../strumenti/revisione_enigmi/lotti/c042.json)|Revisione c042|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c043.json](../strumenti/revisione_enigmi/lotti/c043.json)|Revisione c043|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c044.json](../strumenti/revisione_enigmi/lotti/c044.json)|Revisione c044|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c045.json](../strumenti/revisione_enigmi/lotti/c045.json)|Revisione c045|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c046.json](../strumenti/revisione_enigmi/lotti/c046.json)|Revisione c046|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c047.json](../strumenti/revisione_enigmi/lotti/c047.json)|Revisione c047|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c048.json](../strumenti/revisione_enigmi/lotti/c048.json)|Revisione c048|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c049.json](../strumenti/revisione_enigmi/lotti/c049.json)|Revisione c049|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c050.json](../strumenti/revisione_enigmi/lotti/c050.json)|Revisione c050|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c051.json](../strumenti/revisione_enigmi/lotti/c051.json)|Revisione c051|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c052.json](../strumenti/revisione_enigmi/lotti/c052.json)|Revisione c052|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c053.json](../strumenti/revisione_enigmi/lotti/c053.json)|Revisione c053|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c054.json](../strumenti/revisione_enigmi/lotti/c054.json)|Revisione c054|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c055.json](../strumenti/revisione_enigmi/lotti/c055.json)|Revisione c055|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c056.json](../strumenti/revisione_enigmi/lotti/c056.json)|Revisione c056|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c057.json](../strumenti/revisione_enigmi/lotti/c057.json)|Revisione c057|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c058.json](../strumenti/revisione_enigmi/lotti/c058.json)|Revisione c058|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c059.json](../strumenti/revisione_enigmi/lotti/c059.json)|Revisione c059|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c060.json](../strumenti/revisione_enigmi/lotti/c060.json)|Revisione c060|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c061.json](../strumenti/revisione_enigmi/lotti/c061.json)|Revisione c061|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c062.json](../strumenti/revisione_enigmi/lotti/c062.json)|Revisione c062|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c063.json](../strumenti/revisione_enigmi/lotti/c063.json)|Revisione c063|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c064.json](../strumenti/revisione_enigmi/lotti/c064.json)|Revisione c064|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c065.json](../strumenti/revisione_enigmi/lotti/c065.json)|Revisione c065|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c066.json](../strumenti/revisione_enigmi/lotti/c066.json)|Revisione c066|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c067.json](../strumenti/revisione_enigmi/lotti/c067.json)|Revisione c067|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c068.json](../strumenti/revisione_enigmi/lotti/c068.json)|Revisione c068|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c069.json](../strumenti/revisione_enigmi/lotti/c069.json)|Revisione c069|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c070.json](../strumenti/revisione_enigmi/lotti/c070.json)|Revisione c070|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c071.json](../strumenti/revisione_enigmi/lotti/c071.json)|Revisione c071|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c072.json](../strumenti/revisione_enigmi/lotti/c072.json)|Revisione c072|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c073.json](../strumenti/revisione_enigmi/lotti/c073.json)|Revisione c073|Strumenti editoriali|Manutenzione del catalogo|—|
|[strumenti/revisione_enigmi/lotti/c074.json](../strumenti/revisione_enigmi/lotti/c074.json)|Revisione c074|Strumenti editoriali|Manutenzione del catalogo|—|
|[test/dati/eventi_finti_5a.json](../test/dati/eventi_finti_5a.json)|eventi finti |[test/eventi_finti_5a.test.mjs](../test/eventi_finti_5a.test.mjs)|Revisione nel repository|1|
