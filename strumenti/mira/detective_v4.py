#!/usr/bin/env python3
"""Casi Detective v4: lo SCHEMA LOGICO lo costruisce il programma (sempre corretto), Mira riempie un pezzo alla volta
e ogni pezzo viene provato subito da un investigatore finto.

Schema (colpevole C, innocenti I1, I2, I3 scelti a caso):
  cap 1: F1 (contro I1), F2 (contro I2), V1 (frammento A di I1)
  cap 2: V2 (frammento B di I1: con V1 scagiona I1 e smonta F1), V3 (frammento A di I2), F3 (contro I3)
  cap 3: V4 (frammento B di I2: con V3 scagiona I2 e smonta F2), V5 (frammento A di I3), F4 (seconda pista contro I3)
  cap 4: V6 (frammento B di I3: con V5 scagiona I3 e smonta F3 e F4), V7 (fatto sul movente, senza nomi)
  fine : grande indizio che porta al colpevole.
Ogni frammento da solo non deve scagionare nessuno; la coppia deve scagionare l'innocente giusto e mai il colpevole.
Poi storia, revisione, investigatori e inglese come nella v3.
Uso: python3 detective_v4.py parole_comuni_tutte.json uscita.json "tema"
"""
import json, os, random, sys, time
import detective_v3 as v3
from detective_v3 import mira, contiene, pulisci, STRANI, SOGLIA_CIECO

v3.AVANZAMENTO = "detective_v4_avanzamento.json"
CORRENTE = {"log": None}


def salva():
    v3.salva(CORRENTE["log"])


def pulisci_tutto(x):
    if isinstance(x, str):
        return pulisci(x)
    if isinstance(x, list):
        return [pulisci_tutto(i) for i in x]
    if isinstance(x, dict):
        return {k: pulisci_tutto(v) for k, v in x.items()}
    return x

BASE = """Sei un autore di gialli deduttivi per il gioco Allusive (piattaforma Surrexi). Prepara la BASE di un caso (niente indizi ancora).
Tema richiesto: %s
Regole: una vittima (aggredita, derubata o messa fuori gioco, niente violenza esplicita) che NON è tra i sospettati;
4 sospettati con nomi italiani diversi, ruoli diversi, e per ognuno: un'abitudine o un oggetto che lo caratterizza, dove dice di essere stato
all'ora del fatto (alibi dichiarato) e un movente apparente credibile. Cronologia con orari precisi (HH:MM) di quella notte/giornata.
Luoghi concreti del posto (almeno 5, con nome). Italiano corretto, nessuna parola straniera, nessuna persona reale o marchio.
Rispondi SOLO con JSON:
{"titolo":"","ambientazione":"luogo, contesto, giorno e ora","fatto":"cosa è successo, dove e in che fascia oraria",
"vittima":{"nome":"","ruolo":""},"luoghi":[""],"cronologia":[{"orario":"HH:MM","evento":""}],
"sospettati":[{"id":"minuscolo_senza_spazi","nome":"","ruolo":"","descrizione":"aspetto, abitudine, oggetto tipico","alibi_dichiarato":"","movente_apparente":""}]}"""

SEGRETO = """Il colpevole è %s. Decidi il movente vero (proporzionato, credibile) e come ha agito (ora, luogo, modo), coerente con la cronologia.
Il suo alibi dichiarato deve reggere a prima vista ma essere falso. Rispondi SOLO con JSON:
{"movente":"","come_ha_agito":"","perche_alibi_falso":""}"""

COPPIA = """Devi scrivere DUE frammenti di indizio veri che, messi insieme, dimostrano che %s (id %s) NON può essere il colpevole.
Regole:
- Ogni frammento è un fatto concreto e verificabile (orario, traccia, registro, oggetto, testimone senza nome) di massimo 2 frasi.
- Preso DA SOLO, ogni frammento deve sembrare un dettaglio neutro o una coincidenza: non deve scagionare né accusare nessuno.
- INSIEME devono rendere impossibile che %s abbia commesso il fatto (es. il frammento A colloca un oggetto o un mezzo legato a lui
  in un posto a una certa ora; il frammento B mostra che a quell'ora il fatto avveniva altrove; il collegamento con la persona
  si ricava da ruolo, abitudine o oggetto descritti nella scheda).
- Vietati i NOMI dei sospettati e la parola "colpevole". Ruoli e oggetti sì, ma il ruolo da solo non deve bastare.
- Non devono scagionare il colpevole %s e non devono contraddire la cronologia né il segreto del caso.
%s
Esempio di stile (altro caso): A: «Alle 5:40 il carrello elevatore rosso risultava agganciato alla colonnina di ricarica del molo nord.»
B: «Il carrello elevatore rosso si sblocca solo con il badge del responsabile del magazzino, e il furto è avvenuto nella cella frigo tra le 5:30 e le 5:50.»
Rispondi SOLO con JSON: {"A":"","B":"","orario":"fascia","spiegazione":"perché insieme scagionano"}"""

FALSO = """Scrivi una PISTA FALSA contro %s (id %s): un fatto vero in apparenza (testimonianza, traccia, oggetto, comportamento sospetto)
credibile quanto un indizio vero, che fa pensare che sia stato lui/lei. Massimo 2 frasi, senza la parola "colpevole".
Più avanti sarà smontata da questi fatti: %s — quindi deve essere compatibile con la storia finché non si leggono, e poi crollare.
Non deve puntare a nessun altro sospettato. Puoi citare il suo nome.%s
Rispondi SOLO con JSON: {"fatto":"","perche_sembra_vero":"","come_viene_smontata":""}"""

ALIBI = """Scrivi un FALSO ALIBI per %s (id %s), il vero colpevole: un fatto che sembra vero (testimone, registro, scontrino, traccia)
e che fa credere che all'ora del fatto fosse altrove o occupato. Deve essere credibile quanto un indizio vero e coerente con il suo
alibi dichiarato e con la cronologia pubblica. In realtà è falso o frainteso, per il motivo indicato nel segreto del caso: sarà smontato
SOLO dal grande indizio finale. Massimo 2 frasi, senza la parola "colpevole". Puoi citare il suo nome.%s
Rispondi SOLO con JSON: {"fatto":"","perche_sembra_vero":"","come_viene_smontato":""}"""

SUPPORTO = """Scrivi un fatto vero (massimo 2 frasi) legato al movente vero del colpevole, ma senza nomi di sospettati e senza ruoli
che lo identifichino da solo: da solo deve poter riguardare almeno due sospettati. Rispondi SOLO con JSON: {"fatto":""}"""

GRANDE = """Scrivi il GRANDE INDIZIO finale (2-3 frasi): la prova che, unita agli indizi veri, inchioda il colpevole e smonta il suo alibi
dichiarato e il falso alibi indicato (spiega perché quel falso alibi non regge). Qui il nome si può fare. Rispondi SOLO con JSON: {"grande_indizio":"","spiegazione_finale":"ricostruzione completa con orari"}"""

PIANO = """Per ogni capitolo del giallo scrivi titolo (massimo 6 parole) e sintesi (2-3 frasi: dove si svolge, chi si interroga, cosa
si scopre) che faccia emergere in modo naturale ESATTAMENTE gli indizi indicati, nell'ordine. Il colpevole non viene rivelato.
Rispondi SOLO con JSON: {"capitoli":[{"titolo":"","sintesi":""}]}"""

SCAGIONA = """Sei un investigatore rigoroso. Ricevi la scheda del caso (sospettati, luoghi, cronologia pubblica) e alcuni FATTI CERTI.
Basandoti SOLO su questi fatti (e sulla scheda), quali sospettati sono SCAGIONATI CON CERTEZZA? Se nessuno, lista vuota.
Non scagionare per semplice probabilità. Rispondi SOLO con JSON: {"scagionati":["id"],"perche":""}"""

SOSPETTO = """Sei un investigatore. Ricevi la scheda del caso e un indizio. Quanto fa sospettare di ciascun sospettato (0-100)?
Rispondi SOLO con JSON: {"sospetto":{"id":0}}"""


def scheda_pubblica(b):
    return {"fatto": b["fatto"], "luoghi": b.get("luoghi"), "cronologia": b.get("cronologia"),
            "sospettati": [{k: s.get(k) for k in ("id", "nome", "ruolo", "descrizione", "alibi_dichiarato")} for s in b["sospettati"]]}


def scagionati(b, fatti):
    r = mira(SCAGIONA, json.dumps({"scheda": scheda_pubblica(b), "fatti_certi": fatti}, ensure_ascii=False), pensa=True)
    return set(r.get("scagionati") or []), r.get("perche", "")


def nomi_in(testo, b):
    return [s["nome"] for s in b["sospettati"] if any(p in testo for p in s["nome"].split() if len(p) > 2)]


def fai_coppia(b, segreto, inn, colp, rec):
    nota = ""
    for t in range(4):
        s_inn = next(s for s in b["sospettati"] if s["id"] == inn)
        s_col = next(s for s in b["sospettati"] if s["id"] == colp)
        c = mira(COPPIA % (s_inn["nome"], inn, s_inn["nome"], s_col["nome"], nota),
                 json.dumps({"scheda": b, "segreto": segreto}, ensure_ascii=False), pensa=True)
        A, B = pulisci(c.get("A", "")), pulisci(c.get("B", ""))
        prob = [f"il frammento contiene il nome {n}" for n in nomi_in(A + " " + B, b)]
        prob += ["caratteri non latini"] if STRANI.search(A + B) else []
        prova = {}
        if not prob:
            sa, _ = scagionati(b, [A])
            sb, _ = scagionati(b, [B])
            sab, perche = scagionati(b, [A, B])
            prova = {"solo_A": sorted(sa), "solo_B": sorted(sb), "insieme": sorted(sab), "perche": perche}
            if sa:
                prob.append("il frammento A da solo scagiona già qualcuno: rendilo più neutro")
            if sb:
                prob.append("il frammento B da solo scagiona già qualcuno: rendilo più neutro")
            if inn not in sab:
                prob.append(f"insieme i due frammenti NON scagionano {s_inn['nome']}: il collegamento deve essere certo")
            if colp in sab:
                prob.append("i frammenti scagionano il colpevole: non devono riguardarlo")
        rec.setdefault("coppie", {}).setdefault(inn, []).append({"A": A, "B": B, "prova": prova, "problemi": prob})
        salva()
        if not prob:
            return A, B, c.get("orario", "")
        nota = "ATTENZIONE, versione precedente scartata: " + "; ".join(prob) + "\nVersione precedente: A: " + A + " B: " + B
    return None


def fai_falso(b, bersaglio, smontato_da, rec):
    nota = ""
    s = next(x for x in b["sospettati"] if x["id"] == bersaglio)
    for t in range(3):
        f = mira(FALSO % (s["nome"], bersaglio, " / ".join(smontato_da), nota), json.dumps(scheda_pubblica(b), ensure_ascii=False))
        testo = pulisci(f.get("fatto", ""))
        grezzo = mira(SOSPETTO, json.dumps({"scheda": scheda_pubblica(b), "indizio": testo}, ensure_ascii=False)).get("sospetto", {}) or {}
        sosp = {}
        for k, v in (grezzo.items() if isinstance(grezzo, dict) else []):
            try:
                sosp[k] = float(str(v).strip().rstrip("%"))
            except ValueError:
                sosp[k] = 0
        top = max(sosp, key=lambda k: sosp.get(k) or 0) if sosp else None
        prob = [] if (top == bersaglio and (sosp.get(bersaglio) or 0) >= 50) else ["la pista non fa sospettare abbastanza di %s (%s)" % (s["nome"], sosp)]
        prob += ["caratteri non latini"] if STRANI.search(testo) else []
        rec.setdefault("falsi_prove", []).append({"bersaglio": bersaglio, "fatto": testo, "sospetto": sosp, "problemi": prob})
        if not prob:
            return testo
        nota = "\nVersione precedente scartata: " + "; ".join(prob) + " — " + testo
    return testo  # la migliore disponibile: lo decide poi la prova finale


def fai_alibi(b, segreto, colp, rec):
    nota = ""
    s = next(x for x in b["sospettati"] if x["id"] == colp)
    testo, come = "", ""
    for t in range(3):
        f = mira(ALIBI % (s["nome"], colp, nota), json.dumps({"scheda": b, "segreto": segreto}, ensure_ascii=False), pensa=True)
        testo, come = pulisci(f.get("fatto", "")), f.get("come_viene_smontato", "")
        sc, perche = scagionati(b, [testo])
        prob = [] if colp in sc else ["il falso alibi non convince: deve sembrare che %s fosse davvero altrove" % s["nome"]]
        prob += ["caratteri non latini"] if STRANI.search(testo) else []
        rec.setdefault("alibi_prove", []).append({"fatto": testo, "scagionati": sorted(sc), "problemi": prob})
        salva()
        if not prob:
            break
        nota = "\nVersione precedente scartata: " + "; ".join(prob) + " — " + testo
    return testo, come


def ossatura(tema, rec, prima=None):
    if prima and prima.get("base") and prima.get("segreto") and prima.get("colpevole_id"):
        return ossatura_da(prima["base"], prima["segreto"], prima["colpevole_id"], rec, prima.get("coppie", {}))
    b = pulisci_tutto(mira(BASE % tema, "Prepara la base del caso.", pensa=True))
    rec["base"] = b
    ids = [s.get("id") for s in b.get("sospettati", [])]
    if len(set(ids)) != 4 or len({s.get("nome") for s in b["sospettati"]}) != 4:
        return None, ["base non valida: servono 4 sospettati con id diversi"]
    vit = b.get("vittima", {}).get("nome", "")
    if vit and any(vit.split()[-1] in s["nome"] for s in b["sospettati"]):
        return None, ["la vittima è tra i sospettati"]
    colp = random.choice(ids)
    inn = [i for i in ids if i != colp]
    random.shuffle(inn)
    nome_c = next(s["nome"] for s in b["sospettati"] if s["id"] == colp)
    segreto = pulisci_tutto(mira(SEGRETO % nome_c, json.dumps(b, ensure_ascii=False), pensa=True))
    return ossatura_da(b, segreto, colp, rec, {})


def testi(o):
    t = v3.testi_indizi(o)
    if o.get("falso_alibi"):
        t["F5"] = o["falso_alibi"]["fatto"]
    return t


def ossatura_da(b, segreto, colp, rec, gia):
    rec["base"], rec["segreto"], rec["colpevole_id"] = b, segreto, colp
    ids = [s["id"] for s in b["sospettati"]]
    inn = [i for i in ids if i != colp]
    buone = {i: v[-1] for i, v in gia.items() if v and not v[-1].get("problemi")}
    inn.sort(key=lambda i: (i not in buone, random.random()))
    salva()
    coppie = []
    for i in inn:
        if i in buone:
            rec.setdefault("coppie", {})[i] = gia[i]
            coppie.append((buone[i]["A"], buone[i]["B"], ""))
            continue
        c = fai_coppia(b, segreto, i, colp, rec)
        if not c:
            return None, [f"impossibile costruire i frammenti per {i}"]
        coppie.append(c)
    (v1, v2, o1), (v3_, v4, o2), (v5, v6, o3) = coppie
    f1 = fai_falso(b, inn[0], [v1, v2], rec)
    f2 = fai_falso(b, inn[1], [v3_, v4], rec)
    f3 = fai_falso(b, inn[2], [v5, v6], rec)
    f4 = fai_falso(b, inn[2], [v5, v6], rec)
    f5, come5 = fai_alibi(b, segreto, colp, rec)
    sup = ""
    for _ in range(3):
        sup = pulisci(mira(SUPPORTO, json.dumps({"scheda": b, "segreto": segreto}, ensure_ascii=False)).get("fatto", ""))
        if not nomi_in(sup, b):
            break
    o = {"titolo": b["titolo"], "ambientazione": b["ambientazione"], "vittima": b["vittima"],
         "sospettati": [{k: s[k] for k in ("id", "nome", "ruolo", "descrizione")} for s in b["sospettati"]],
         "colpevole_id": colp, "movente": segreto.get("movente", ""),
         "indizi_veri": [
             {"id": "V1", "orario": o1, "fatto": v1, "si_incrocia_con": ["V2"], "esclude_ids": [inn[0]], "deduzione": ""},
             {"id": "V2", "orario": o1, "fatto": v2, "si_incrocia_con": ["V1"], "esclude_ids": [inn[0]], "deduzione": ""},
             {"id": "V3", "orario": o2, "fatto": v3_, "si_incrocia_con": ["V4"], "esclude_ids": [inn[1]], "deduzione": ""},
             {"id": "V4", "orario": o2, "fatto": v4, "si_incrocia_con": ["V3"], "esclude_ids": [inn[1]], "deduzione": ""},
             {"id": "V5", "orario": o3, "fatto": v5, "si_incrocia_con": ["V6"], "esclude_ids": [inn[2]], "deduzione": ""},
             {"id": "V6", "orario": o3, "fatto": v6, "si_incrocia_con": ["V5"], "esclude_ids": [inn[2]], "deduzione": ""},
             {"id": "V7", "orario": "", "fatto": sup, "si_incrocia_con": [], "esclude_ids": [], "deduzione": "movente"}],
         "indizi_falsi": [
             {"id": "F1", "fatto": f1, "punta_a_id": inn[0], "smentito_da": "V2"},
             {"id": "F2", "fatto": f2, "punta_a_id": inn[1], "smentito_da": "V4"},
             {"id": "F3", "fatto": f3, "punta_a_id": inn[2], "smentito_da": "V6"},
             {"id": "F4", "fatto": f4, "punta_a_id": inn[2], "smentito_da": "V6"}],
         "falso_alibi": {"id": "F5", "fatto": f5, "scagiona_id": colp, "smentito_da": "grande_indizio", "come": come5},
         "capitoli": [{"numero": 1, "indizi": ["F1", "F2", "V1"]}, {"numero": 2, "indizi": ["V2", "V3", "F3", "F5"]},
                      {"numero": 3, "indizi": ["V4", "V5", "F4"]}, {"numero": 4, "indizi": ["V6", "V7"]}]}
    g = mira(GRANDE, json.dumps({"ossatura": o, "segreto": segreto, "cronologia": b.get("cronologia"), "falso_alibi_da_smontare": o["falso_alibi"]}, ensure_ascii=False), pensa=True)
    o["grande_indizio"] = pulisci(g.get("grande_indizio", ""))
    o["spiegazione_finale"] = pulisci(g.get("spiegazione_finale", ""))
    ti = testi(o)
    piano = mira(PIANO, json.dumps({"base": b, "capitoli": [[ti[i] for i in c["indizi"]] for c in o["capitoli"]]}, ensure_ascii=False)).get("capitoli", [])
    for c, p in zip(o["capitoli"], piano + [{}] * 4):
        c["titolo"], c["sintesi"] = pulisci(p.get("titolo", "")), pulisci(p.get("sintesi", ""))
    # le moventi «falsi» sono quelli apparenti degli innocenti
    o["moventi_apparenti"] = {s["id"]: s.get("movente_apparente", "") for s in b["sospettati"]}
    o["luoghi"], o["cronologia"] = b.get("luoghi"), b.get("cronologia")
    copia = json.loads(json.dumps(o))
    for c in copia["capitoli"]:
        c["indizi"] = [i for i in c["indizi"] if i != "F5"]
    prob = v3.controlla_ossatura(copia)
    if not o["falso_alibi"]["fatto"] or nomi_in(o["falso_alibi"]["fatto"], b) != [v3.nome_di(o, colp)]:
        prob.append("il falso alibi deve nominare solo il colpevole")
    return o, prob


def un_caso(tema, parole, buone):
    log = {"tema": tema, "tentativi": []}
    CORRENTE["log"] = log
    for tentativo in range(2):
        t0 = time.time()
        rec = {"tempi": {}}
        log["tentativi"].append(rec)
        prima = None
        if tentativo == 0 and os.environ.get("RIPRENDI"):
            try:
                prima = json.load(open(os.environ["RIPRENDI"]))["tentativi"][-1]
            except Exception:
                prima = None
        o, prob = ossatura(tema, rec, prima)
        rec["tempi"]["ossatura"] = round(time.time() - t0)
        rec["ossatura"], rec["problemi_ossatura"] = o, prob
        if o and not prob:
            ind = list(testi(o).values())
            random.shuffle(ind)
            rec["prova_difficolta_ossatura"] = mira(v3.INV_OSS, json.dumps({"sospettati": o["sospettati"], "indizi": ind}, ensure_ascii=False), pensa=True)
        salva()
        if prob or not o:
            continue
        esito = storia(o, parole, buone, rec, t0)
        salva()
        if esito:
            log["esito"] = esito
            return log
    log["esito"] = "scartato"
    return log


def storia(o, parole, buone, rec, t0):
    """Parole nascoste, introduzione, capitoli, revisora, investigatori (come v3)."""
    elenco = random.sample(buone, min(150, len(buone)))
    pw = mira(v3.PAROLE % ", ".join(elenco), json.dumps(o["capitoli"], ensure_ascii=False)).get("parole", [])
    pw = [p if p in parole else random.choice(elenco) for p in (pw + elenco)[:4]]
    ti = testi(o)
    # la parola nascosta non può stare negli indizi del suo capitolo (che finiscono per forza nel testo)
    for k, cap in enumerate(o["capitoli"]):
        testo_ind = " ".join(ti[i] for i in cap["indizi"])
        if contiene(testo_ind, pw[k], parole[pw[k]]["it"].get("forme", [])):
            for alt in elenco:
                if alt not in pw and not contiene(testo_ind, alt, parole[alt]["it"].get("forme", [])):
                    pw[k] = alt
                    break
    rec["parole"] = pw
    intro = pulisci(mira(v3.INTRO, json.dumps({k: o[k] for k in ("titolo", "ambientazione", "vittima", "sospettati")}, ensure_ascii=False), testo=True))
    capitoli = []
    for n, cap in enumerate(o["capitoli"], 1):
        elenco_ind = "; ".join(ti[i] for i in cap["indizi"])
        forme = parole[pw[n - 1]]["it"].get("forme", [])
        testo = ""
        for _ in range(3):
            testo = mira(v3.CAPITOLO % (n, elenco_ind, pw[n - 1], pw[n - 1]),
                         json.dumps({"ossatura": {k: v for k, v in o.items() if k not in ("colpevole_id", "movente", "spiegazione_finale", "grande_indizio")},
                                     "capitolo": cap, "capitoli_precedenti": capitoli}, ensure_ascii=False), testo=True)
            if not contiene(testo, pw[n - 1], forme):
                break
        capitoli.append(pulisci(testo))
    rec["tempi"]["storia"] = round(time.time() - t0)
    salva()
    for giro in range(2):
        rev = mira(v3.REVISORA, json.dumps({"ossatura": o, "parole_nascoste": pw, "introduzione": intro, "capitoli": capitoli}, ensure_ascii=False), pensa=True)
        rec[f"revisione_{giro + 1}"] = rev
        if rev.get("ok") or not rev.get("problemi"):
            break
        for dove in {str(p.get("dove")) for p in rev["problemi"]}:
            desc = "; ".join(p["descrizione"] for p in rev["problemi"] if str(p.get("dove")) == dove)
            if dove.lower().startswith("intro"):
                intro = pulisci(mira(v3.CORREGGI % desc, intro, testo=True))
            elif dove.strip().isdigit() and 1 <= int(dove) <= 4:
                k = int(dove) - 1
                nuovo = pulisci(mira(v3.CORREGGI % desc, capitoli[k], testo=True))
                if not contiene(nuovo, pw[k], parole[pw[k]]["it"].get("forme", [])):
                    capitoli[k] = nuovo
    rec["tempi"]["revisione"] = round(time.time() - t0)
    ultima = rec.get("revisione_2", rec.get("revisione_1", {}))
    # i problemi «ossatura» qui non si riscrivono: la logica è garantita dal programma; si registrano
    rev_ok = ultima.get("ok") or not [p for p in ultima.get("problemi", []) if str(p.get("dove")).lower() != "ossatura"]
    nome_c = v3.nome_di(o, o["colpevole_id"])
    base = {"introduzione": intro, "capitoli": capitoli, "sospettati": o["sospettati"]}
    veri = [ti[v["id"]] for v in o["indizi_veri"]]
    tutti = list(ti.values())
    random.shuffle(tutti)
    a = mira(v3.INV_A, json.dumps(dict(base, indizi_certi=veri, grande_indizio=o["grande_indizio"]), ensure_ascii=False), pensa=True)
    b = mira(v3.INV_B, json.dumps(dict(base, indizi=tutti), ensure_ascii=False), pensa=True)
    rec["investigatore_A"] = dict(a, giusto=a.get("colpevole") == nome_c)
    rec["investigatore_cieco"] = dict(b, troppo_facile=b.get("colpevole") == nome_c and (b.get("sicurezza") or 0) > SOGLIA_CIECO)
    rec["controlli_auto"] = [f"capitolo {k + 1}: parola nascosta nel testo" for k in range(4)
                             if contiene(capitoli[k], pw[k], parole[pw[k]]["it"].get("forme", []))]
    rec["controlli_auto"] += ["caratteri non latini nel testo"] if STRANI.search(intro + "".join(capitoli)) else []
    rec["caso_it"] = {"ossatura": o, "parole": pw, "introduzione": intro, "capitoli": capitoli}
    rec["tempi"]["investigatori"] = round(time.time() - t0)
    promosso = rev_ok and rec["investigatore_A"]["giusto"] and not rec["investigatore_cieco"]["troppo_facile"] and not rec["controlli_auto"]
    rec["promosso_it"] = bool(promosso)
    return "promosso in italiano" if promosso else None


def main():
    parole = json.load(open(sys.argv[1]))
    uscita, temi = sys.argv[2], sys.argv[3:]
    buone = [k for k, v in parole.items() if not v.get("errore") and v.get("internazionale")]
    risultati = []
    for tema in temi:
        try:
            risultati.append(un_caso(tema, parole, buone))
        except Exception as ex:
            import traceback
            risultati.append({"tema": tema, "errore": repr(ex), "traccia": traceback.format_exc()})
        json.dump(risultati, open(uscita, "w"), ensure_ascii=False, indent=1, default=str)
    open(uscita + ".fatto", "w").write("ok")


if __name__ == "__main__":
    main()
