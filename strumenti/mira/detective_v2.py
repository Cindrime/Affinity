#!/usr/bin/env python3
"""Casi Detective a strati (v2): ossatura logica controllata -> parole nascoste -> storia capitolo per capitolo
-> revisora con correzioni mirate -> investigatori -> inglese capitolo per capitolo.
Mira scrive da zero: nessun dato CC BY-SA in input.
Uso: python3 detective_v2.py parole_comuni_tutte.json uscita.json "tema 1" "tema 2" ...
"""
import json, os, random, re, sys, time, urllib.request

MIRA = os.environ.get("MIRA_URL", "http://127.0.0.1:8086/v1/chat/completions")
SOGLIA_CIECO = 60
AVANZAMENTO = "detective_avanzamento.json"


def salva(log):
    json.dump(log, open(AVANZAMENTO, "w"), ensure_ascii=False, indent=1)


def _chiama(sistema, utente, pensa, max_tokens, testo=False):
    corpo = {"messages": [{"role": "system", "content": sistema}, {"role": "user", "content": utente}],
             "max_tokens": max_tokens, "temperature": 0.5}
    if not pensa:
        corpo["chat_template_kwargs"] = {"enable_thinking": False}
    r = json.load(urllib.request.urlopen(urllib.request.Request(MIRA, data=json.dumps(corpo).encode(),
                                                                 headers={"content-type": "application/json"}), timeout=1200))
    t = (r["choices"][0]["message"].get("content") or "").strip()
    if testo:
        if not t:
            raise ValueError("vuoto")
        return t
    return json.loads(t[t.find("{"):t.rfind("}") + 1])


def mira(sistema, utente, pensa=False, testo=False):
    if pensa:
        try:
            return _chiama(sistema, utente, True, 12000, testo)
        except (ValueError, KeyError):
            pass
    err = None
    for _ in range(3):
        try:
            return _chiama(sistema, utente, False, 6000, testo)
        except (ValueError, KeyError) as ex:
            err = ex
    raise err


OSSATURA = """Sei Mira e progetti l'OSSATURA LOGICA di un giallo del gioco Allusive (niente storia ancora).
Regole obbligatorie:
- Una vittima, che NON è tra i sospettati. 4 sospettati diversi dalla vittima, un solo colpevole.
- Movente vero del colpevole; 2 moventi falsi, ciascuno attribuito a un innocente diverso.
- Catena di deduzione di 3 passi: ogni passo è un FATTO osservabile (testo senza alcun nome di sospettato) e
  l'elenco dei sospettati che quel fatto esclude, con il perché. Dopo i 3 passi deve restare solo il colpevole;
  il colpevole non è mai escluso; ogni innocente è escluso almeno una volta.
- 2 fatti veri di supporto al movente (senza nomi di sospettati).
- 4 indizi falsi: ognuno punta a un innocente diverso o allo stesso con una pista diversa, è credibile, e indica
  quale fatto della catena lo smentisce.
- 4 capitoli: per ognuno un breve tema (dove e cosa succede) e gli indizi che contiene (2 o 3 per capitolo, tutti usati).
- Adatto a tutti: niente violenza esplicita, niente persone reali o marchi, niente giochi di parole legati a una lingua.
Rispondi SOLO con JSON:
{"titolo":"","ambientazione":"","vittima":{"nome":"","ruolo":""},
"sospettati":[{"nome":"","ruolo":"","descrizione":""}],"colpevole":"","movente":"",
"moventi_falsi":[{"sospettato":"","movente":""}],
"catena":[{"id":"V1","fatto":"","esclude":[""],"perche":""}],
"supporto":[{"id":"V4","fatto":""}],
"falsi":[{"id":"F1","testo":"","punta_a":"","smentito_da":"V1"}],
"capitoli":[{"tema":"","indizi":["V1","F1"]}]}"""

PAROLE = """Per ogni capitolo del giallo scegli dall'elenco la parola più legata a quello che succede nel capitolo
(un oggetto o una cosa presente nella scena). Parole tutte diverse. Elenco: %s
Rispondi SOLO con JSON: {"parole": ["", "", "", ""]}"""

INTRO = """Scrivi l'introduzione del giallo (4-6 frasi, massimo 700 caratteri) in italiano corretto: luogo, vittima, i 4 sospettati
con il loro ruolo. Non rivelare nulla sul colpevole. Rispondi solo con il testo."""

CAPITOLO = """Scrivi il capitolo %d del giallo in italiano corretto e scorrevole: 8-12 frasi, massimo 2800 caratteri.
Racconta il tema del capitolo e fai emergere in modo naturale SOLO questi indizi (senza dire se sono veri o falsi): %s
Non aggiungere altri fatti che cambino la logica del caso. Non rivelare il colpevole.
La cosa «%s» deve essere presente nella scena ma la parola «%s» (e plurale o stessa radice) NON deve mai comparire nel testo.
Nomi dei personaggi sempre uguali. Rispondi solo con il testo del capitolo."""

REVISORA = """Sei la revisora dei gialli di Allusive. Ricevi ossatura e testi. Regole: 1) un solo colpevole deducibile dagli indizi veri;
2) nessun indizio vero fa il nome del colpevole; 3) le piste false sono credibili e smentibili; 4) movente coerente;
5) colpevole non rivelato prima della fine; 6) parola nascosta mai nel testo del suo capitolo; 7) nessuna contraddizione di nomi, tempi o luoghi.
Per ogni problema indica dove: "ossatura", "introduzione" oppure il numero del capitolo (1-4).
Rispondi SOLO con JSON: {"ok": true/false, "problemi": [{"dove": "...", "descrizione": "..."}]}"""

CORREGGI = """Riscrivi questo testo del giallo correggendo SOLO i problemi indicati, senza cambiare altro (stessi fatti, stessi nomi).
Problemi: %s
Rispondi solo con il testo corretto."""

INV_A = """Sei un investigatore. Leggi introduzione, capitoli, sospettati e gli INDIZI CERTI (tutti veri). Chi è il colpevole e qual è il movente?
Rispondi SOLO con JSON: {"colpevole":"nome","movente":"breve","sicurezza":0-100}"""

INV_B = """Sei un investigatore. Leggi introduzione, capitoli, sospettati e gli indizi raccolti: alcuni sono veri e altri falsi, non sai quali.
Indica il sospettato più probabile e quanto sei sicuro (0-100). Rispondi SOLO con JSON: {"colpevole":"nome","sicurezza":0-100}"""

EN_TESTO = """Translate this passage of a mystery game into natural English for players. Same content, same facts, same names, nothing added
or removed. %sReply only with the translated text."""

EN_INDIZI = """Translate these clues and the case data into natural English, same meaning. Keep the same JSON structure and keys.
Reply ONLY with JSON."""

EQUIV = """Confronta il testo inglese con l'originale italiano. Ci sono differenze di contenuto (informazioni in più, in meno o cambiate)?
Rispondi SOLO con JSON: {"equivalenti": true/false, "differenze": ["..."]}"""


def controlla_ossatura(o):
    prob = []
    nomi = [s.get("nome") for s in o.get("sospettati", [])]
    vit = (o.get("vittima") or {}).get("nome", "")
    if len(set(nomi)) != 4:
        prob.append("servono 4 sospettati diversi")
    if vit in nomi or any(vit and vit.split()[-1] in n for n in nomi):
        prob.append("la vittima è tra i sospettati")
    c = o.get("colpevole")
    if c not in nomi:
        prob.append("il colpevole non è tra i sospettati")
    esclusi = set()
    for p in o.get("catena", []):
        esclusi |= set(p.get("esclude", []))
    if c in esclusi:
        prob.append("la catena esclude il colpevole")
    if set(nomi) - esclusi != {c}:
        prob.append("dopo la catena non resta solo il colpevole (restano: %s)" % ", ".join(sorted(set(nomi) - esclusi)))
    veri = o.get("catena", []) + o.get("supporto", [])
    for v in veri:
        for n in nomi:
            if n and any(parte in v.get("fatto", "") for parte in n.split() if len(parte) > 2):
                prob.append(f"l'indizio vero {v.get('id')} contiene il nome {n}")
    if len(veri) < 5 or len(o.get("falsi", [])) < 4:
        prob.append("servono almeno 5 indizi veri e 4 falsi")
    ids = {v.get("id") for v in veri} | {f.get("id") for f in o.get("falsi", [])}
    usati = [i for cap in o.get("capitoli", []) for i in cap.get("indizi", [])]
    if len(o.get("capitoli", [])) != 4 or set(usati) != ids:
        prob.append("i 4 capitoli devono usare tutti gli indizi, una volta sola")
    for f in o.get("falsi", []):
        if f.get("punta_a") == c:
            prob.append(f"l'indizio falso {f.get('id')} punta al colpevole")
    return prob


def testi_indizi(o):
    t = {v["id"]: v["fatto"] for v in o.get("catena", []) + o.get("supporto", [])}
    t.update({f["id"]: f["testo"] for f in o.get("falsi", [])})
    return t


def contiene(testo, parola, forme):
    for x in {parola, *forme}:
        if x and re.search(r"(?<![\wÀ-ÿ])" + re.escape(x.lower()) + r"(?![\wÀ-ÿ])", testo.lower()):
            return True
    return False


def un_caso(tema, parole, buone):
    log = {"tema": tema, "tentativi": []}
    for tentativo in range(3):
        t0, rec = time.time(), {"tempi": {}}
        log["tentativi"].append(rec)
        o = mira(OSSATURA, "Tema del caso: " + tema + ("\nCorreggi questi problemi della versione precedente: " + "; ".join(log.get("ultimi_problemi", [])) if log.get("ultimi_problemi") else ""))
        prob = controlla_ossatura(o)
        rec["ossatura"], rec["problemi_ossatura"] = o, prob
        rec["tempi"]["ossatura"] = round(time.time() - t0)
        salva(log)
        if prob:
            log["ultimi_problemi"] = prob
            continue
        elenco = random.sample(buone, min(150, len(buone)))
        pw = mira(PAROLE % ", ".join(elenco), json.dumps(o["capitoli"], ensure_ascii=False)).get("parole", [])
        pw = [p if p in parole else random.choice(elenco) for p in (pw + elenco)[:4]]
        rec["parole"] = pw
        ti = testi_indizi(o)
        intro = mira(INTRO, json.dumps(o, ensure_ascii=False), testo=True)
        capitoli = []
        for n, cap in enumerate(o["capitoli"], 1):
            elenco_ind = "; ".join(ti[i] for i in cap["indizi"])
            forme = parole[pw[n - 1]]["it"].get("forme", [])
            testo = ""
            for _ in range(3):
                testo = mira(CAPITOLO % (n, elenco_ind, pw[n - 1], pw[n - 1]),
                             json.dumps({"ossatura": o, "tema_capitolo": cap["tema"], "capitoli_precedenti": capitoli}, ensure_ascii=False), testo=True)
                if not contiene(testo, pw[n - 1], forme):
                    break
            capitoli.append(testo)
        rec["tempi"]["storia"] = round(time.time() - t0)
        salva(log)
        # revisora con correzioni mirate (al massimo 2 giri)
        for giro in range(2):
            rev = mira(REVISORA, json.dumps({"ossatura": o, "parole_nascoste": pw, "introduzione": intro, "capitoli": capitoli}, ensure_ascii=False), pensa=True)
            rec[f"revisione_{giro + 1}"] = rev
            if rev.get("ok") or not rev.get("problemi"):
                break
            if any(str(p.get("dove")).lower() == "ossatura" for p in rev["problemi"]):
                break
            for dove in {str(p.get("dove")) for p in rev["problemi"]}:
                desc = "; ".join(p["descrizione"] for p in rev["problemi"] if str(p.get("dove")) == dove)
                if dove.lower().startswith("intro"):
                    intro = mira(CORREGGI % desc, intro, testo=True)
                elif dove.strip().isdigit() and 1 <= int(dove) <= 4:
                    k = int(dove) - 1
                    nuovo = mira(CORREGGI % desc, capitoli[k], testo=True)
                    if not contiene(nuovo, pw[k], parole[pw[k]]["it"].get("forme", [])):
                        capitoli[k] = nuovo
        rec["tempi"]["revisione"] = round(time.time() - t0)
        salva(log)
        rev_ok = rec.get("revisione_2", rec.get("revisione_1", {})).get("ok")
        base = {"introduzione": intro, "capitoli": capitoli, "sospettati": o["sospettati"]}
        veri = [ti[v["id"]] for v in o["catena"] + o["supporto"]]
        tutti = list(ti.values())
        random.shuffle(tutti)
        a = mira(INV_A, json.dumps(dict(base, indizi_certi=veri), ensure_ascii=False), pensa=True)
        b = mira(INV_B, json.dumps(dict(base, indizi=tutti), ensure_ascii=False), pensa=True)
        rec["investigatore_A"] = dict(a, giusto=a.get("colpevole") == o["colpevole"])
        rec["investigatore_cieco"] = dict(b, troppo_facile=b.get("colpevole") == o["colpevole"] and (b.get("sicurezza") or 0) > SOGLIA_CIECO)
        rec["tempi"]["investigatori"] = round(time.time() - t0)
        salva(log)
        rec["controlli_auto"] = [f"capitolo {k + 1}: parola nascosta nel testo" for k in range(4)
                                 if contiene(capitoli[k], pw[k], parole[pw[k]]["it"].get("forme", []))]
        rec["caso_it"] = {"ossatura": o, "parole": pw, "introduzione": intro, "capitoli": capitoli}
        promosso = rev_ok and rec["investigatore_A"]["giusto"] and not rec["investigatore_cieco"]["troppo_facile"] and not rec["controlli_auto"]
        rec["promosso_it"] = bool(promosso)
        if not promosso:
            log["ultimi_problemi"] = ([p["descrizione"] for p in rec.get("revisione_2", rec.get("revisione_1", {})).get("problemi", [])][:5]
                                      + (["il caso è troppo facile: rafforza le piste false"] if rec["investigatore_cieco"]["troppo_facile"] else [])
                                      + (["l'investigatore non trova il colpevole con gli indizi veri"] if not rec["investigatore_A"]["giusto"] else []))
            continue
        # inglese capitolo per capitolo
        pw_en = [parole[p]["en"]["parola"] for p in pw]
        intro_en = mira(EN_TESTO % "", intro, testo=True)
        cap_en = [mira(EN_TESTO % f'The word "{pw_en[k]}" must not appear in the text. ', capitoli[k], testo=True) for k in range(4)]
        dati_en = mira(EN_INDIZI, json.dumps({"titolo": o["titolo"], "sospettati": o["sospettati"], "movente": o["movente"], "indizi": ti}, ensure_ascii=False))
        rec["equivalenza_en"] = [mira(EQUIV, json.dumps({"italiano": capitoli[k], "inglese": cap_en[k]}, ensure_ascii=False)) for k in range(4)]
        veri_en = [dati_en.get("indizi", {}).get(v["id"], "") for v in o["catena"] + o["supporto"]]
        a_en = mira(INV_A, json.dumps({"introduzione": intro_en, "capitoli": cap_en, "sospettati": dati_en.get("sospettati"), "indizi_certi": veri_en}, ensure_ascii=False), pensa=True)
        rec["investigatore_A_en"] = dict(a_en, giusto=a_en.get("colpevole") == o["colpevole"])
        rec["caso_en"] = {"dati": dati_en, "parole": pw_en, "introduzione": intro_en, "capitoli": cap_en}
        rec["promosso_en"] = rec["investigatore_A_en"]["giusto"] and all(e.get("equivalenti") for e in rec["equivalenza_en"])
        rec["tempi"]["totale"] = round(time.time() - t0)
        log["esito"] = "promosso" if rec["promosso_en"] else "promosso solo in italiano"
        return log
    log["esito"] = "scartato dopo 3 tentativi"
    return log


def main():
    parole = json.load(open(sys.argv[1]))
    uscita, temi = sys.argv[2], sys.argv[3:]
    buone = [k for k, v in parole.items() if not v.get("errore") and v.get("internazionale")]
    risultati = []
    for tema in temi:
        try:
            risultati.append(un_caso(tema, parole, buone))
        except Exception as ex:
            risultati.append({"tema": tema, "errore": str(ex)})
        json.dump(risultati, open(uscita, "w"), ensure_ascii=False, indent=1)
    open(uscita + ".fatto", "w").write("ok")


if __name__ == "__main__":
    main()
