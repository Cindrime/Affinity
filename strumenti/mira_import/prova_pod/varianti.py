#!/usr/bin/env python3
# Prova varianti del prompt di generazione enigmi (Andrei 14/12 22:09): stessi controlli, stesse parole, stesso vLLM.
# Crea /workspace/prova_varianti/<V>/ con il prompt modificato e lancia prova_enigmi.py per ognuna (N posti ciascuna).
import json, os, shutil, subprocess, sys
URL, MOD, N, LANCIO, TETTO, P = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4], sys.argv[5], sys.argv[6]
SRC = "/workspace/prova_enigmi"; DST = "/workspace/prova_varianti"
cfg = json.load(open(SRC + "/codice/enigmi_v3_config.json")); base = cfg["prompt_generazione"]
i = base.index("Rispondi SOLO con il JSON valido.")
R1 = ["- Niente cifre né numeri in nessun indizio, nemmeno scritti in lettere (dieci, cento, mille, primo, secondo).",
      "- Niente nomi propri (persone, luoghi, marchi, feste, opere) e niente parole con la maiuscola negli indizi 1, 2 e 3.",
      "- Niente pronomi o aggettivi che rivelano il genere grammaticale della soluzione: usa frasi impersonali."]
R2 = ["", "DIFFICOLTÀ (un solutore cieco legge gli indizi uno alla volta e prova a indovinare):",
      "- Con i soli indizi 1 e 2 devono restare plausibili almeno 5 parole diverse: niente dettagli che puntano a una sola cosa.",
      "- La soluzione deve diventare certa solo tra l'indizio 3 e il 5; il 5 la chiude senza nominarla.",
      "- Ogni indizio aggiunge un fatto vero e concreto che restringe il campo, mai un indovinello impossibile."]
R3 = ["- Prima di scrivere gli indizi aggiungi al JSON, subito dopo \"paradox_or_angle\", il campo \"decoys\": 5 parole diverse dalla soluzione",
      "  che i soli indizi 1 e 2 devono lasciare ancora possibili; poi scrivi indizi 1 e 2 compatibili con tutte e 5."]
var = {"V0_base": base, "V1_regole": base[:i] + R1 + [""] + base[i:], "V2_regole_difficolta": base[:i] + R1 + R2 + [""] + base[i:],
       "V3_regole_difficolta_esche": base[:i] + R1 + R2 + R3 + [""] + base[i:]}
ps = []
for nome, prompt in var.items():
    d = f"{DST}/{nome}"; shutil.rmtree(d, ignore_errors=True); os.makedirs(d)
    shutil.copytree(SRC + "/codice", d + "/codice", ignore=shutil.ignore_patterns("config_prova.json", "__pycache__"))
    shutil.copy(SRC + "/prova_enigmi.py", d); shutil.copy(SRC + "/stato.py", d)
    c = dict(cfg, prompt_generazione=prompt); json.dump(c, open(d + "/codice/enigmi_v3_config.json", "w"), ensure_ascii=False, indent=1)
    ps.append(subprocess.Popen(["python3", d + "/prova_enigmi.py", URL, MOD, N, LANCIO, TETTO, P], cwd=d, stdout=open(d + "/log.txt", "w"), stderr=subprocess.STDOUT))
    print("partita", nome, ps[-1].pid, flush=True)
