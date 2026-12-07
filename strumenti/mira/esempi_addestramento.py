"""Esempi «sbagliato → corretto» per un futuro modulo d'addestramento di Mira (LoRA). NIENTE addestramento qui.

Legge i file della produzione enigmi v2 nella cartella corrente (enigmi_v2_prod_*.json) e i registri di «Rifai»
(rifai_avanzamento_*.json) e scrive un JSONL (una riga per esempio, formato nel README del dataset privato
Kokkob/mira-esempi-addestramento). Uso: python3 esempi_addestramento.py uscita.jsonl
"""
import glob, json, sys, time


def esempi():
    out, visti = [], set()
    oggi = time.strftime("%Y-%m-%d")
    for f in sorted(glob.glob("enigmi_v2_prod_*.json")) + sorted(glob.glob("rifai_avanzamento_*.json")):
        if f.endswith("_lotto.json"):
            continue
        try:
            d = json.load(open(f))
        except Exception:
            continue
        parole = d.get("parole", d) if isinstance(d, dict) else {}
        for parola, v in parole.items():
            if not isinstance(v, dict):
                continue
            for l, x in (v.get("versioni") or {}).items():
                giri = x.get("giri") or []
                for gi, g in enumerate(giri):
                    prob = g.get("problemi") or {}
                    succ = giri[gi + 1] if gi + 1 < len(giri) else None
                    for c in g.get("correzioni") or []:
                        k = (parola, l, c.get("prima"), c.get("dopo"))
                        if k in visti or c.get("prima") == c.get("dopo"):
                            continue
                        visti.add(k)
                        i = str(c.get("indizio"))
                        out.append({"tipo": "correzione_indizio", "lingua": l,
                                    "parola": ((v.get("parole_per_lingua") or {}).get(l) or {}).get("parola", parola),
                                    "sbagliato": c.get("prima"), "corretto": c.get("dopo"),
                                    "motivo": "; ".join(prob.get(i, []))[:600],
                                    "contesto": {"indizio": int(i) if i.isdigit() else i, "altri_indizi": g.get("indizi"),
                                                 "problema_risolto": succ is not None and i not in (succ.get("problemi") or {})},
                                    "fonte": "rifai" if f.startswith("rifai") else "enigmi_v2", "data": oggi})
            mot = str(v.get("motivo") or "")
            if v.get("scartata") and mot.startswith("scheda madre"):
                it = (v.get("versioni") or {}).get("it") or {}
                k = (parola, "madre", mot[:80])
                if k not in visti:
                    visti.add(k)
                    out.append({"tipo": "scheda_scartata", "lingua": "it", "parola": parola,
                                "sbagliato": " | ".join(it.get("indizi") or []), "corretto": "", "motivo": mot[:800],
                                "fonte": "enigmi_v2", "data": oggi})
    return out


if __name__ == "__main__":
    ee = esempi()
    with open(sys.argv[1], "w") as f:
        for e in ee:
            f.write(json.dumps(e, ensure_ascii=False) + "\n")
    print(len(ee), "esempi")
