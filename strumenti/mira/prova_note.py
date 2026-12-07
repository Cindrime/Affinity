"""Prova (sola lettura sul server): Mira segue davvero la nota dell'admin quando rifà un solo indizio?
Prende 4 enigmi v2 dalla coda, ne fa una COPIA in memoria, applica 4 note diverse e confronta
il metodo vecchio (E.correggi) col nuovo (rifai_un_indizio). Non manda niente al server.
Uso: AFFINITY_TOKEN=... python3 prova_note.py  → prova_note.json"""
import json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import enigmi_v2 as E  # noqa: E402
import rifai_enigmi as R  # noqa: E402

NOTE = [(0, "troppo facile per essere il primo: rendilo più difficile e meno diretto"),
        (4, "troppo difficile per essere l'ultimo: rendilo molto più facile, deve farla indovinare a tutti"),
        (2, "cambia immagine: usa un'idea completamente diversa da quella di adesso"),
        (1, "troppo lungo e complicato: massimo 8 parole, parole semplici")]

tutti, da = [], 0
while True:
    d = R.api(f"/api/enigmi?tutti=1&da={da}")
    e = d.get("enigmi") or []
    tutti += e
    if not e or d.get("n", da) == da:
        break
    da = d["n"]
scelti, viste = [], set()
for x in tutti:
    if x.get("lingue") and len(x.get("indizi") or []) == 5 and x.get("parola") not in viste and x.get("stato") in ("nuovo", "ok", "approvato"):
        scelti.append(x); viste.add(x.get("parola"))
    if len(scelti) == len(NOTE):
        break
out = []
for (i, nota), e in zip(NOTE, scelti):
    p = R.parola_di(e)
    E.STATO["parole"][p.chiave] = {"versioni": {}}
    ind = list(e["indizi"])
    vecchio = E.correggi(p, "it", i, "l'admin ha segnalato questo indizio: " + nota, ind)
    v_ok, v_perche = R.segue_nota(p, nota, ind[i], vecchio)
    reg = []
    nuovo = R.rifai_un_indizio(p, ind, i, nota, reg)
    riga = {"parola": e["parola"], "id": e.get("id"), "indizio": i + 1, "nota": nota, "prima": ind[i],
            "metodo_vecchio": vecchio, "vecchio_segue": v_ok, "vecchio_perche": v_perche,
            "metodo_nuovo": nuovo, "tentativi_nuovo": reg, "altri_indizi_uguali": True}
    out.append(riga)
    E.log(f"PROVA {e['parola']} #{i + 1} nota «{nota}»\n  prima: {ind[i]}\n  vecchio: {vecchio} (segue={v_ok}: {v_perche})\n  nuovo: {nuovo} ({len(reg)} tentativi verificati)")
    json.dump(out, open("prova_note.json", "w"), ensure_ascii=False, indent=1)
E.log("prova note: fatto")
