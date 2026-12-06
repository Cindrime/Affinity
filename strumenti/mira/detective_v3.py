#!/usr/bin/env python3
"""Casi Detective a strati (v3: prompt di Andrei, frammenti incrociati, piste false per ogni innocente): ossatura logica controllata -> parole nascoste -> storia capitolo per capitolo
-> revisora con correzioni mirate -> investigatori -> inglese capitolo per capitolo.
Mira scrive da zero: nessun dato CC BY-SA in input.
Uso: python3 detective_v2.py parole_comuni_tutte.json uscita.json "tema 1" "tema 2" ...
"""
import json, os, random, re, sys, time, urllib.request

MIRA = os.environ.get("MIRA_URL", "http://127.0.0.1:8086/v1/chat/completions")
SOGLIA_CIECO = 60
AVANZAMENTO = "detective_v3_avanzamento.json"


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


OSSATURA = """Sei un autore di gialli deduttivi per la piattaforma Surrexi (gioco Allusive). Genera UN SOLO oggetto JSON valido
(nessun testo prima o dopo) con l'OSSATURA di un caso detective impegnativo (la storia verrà scritta dopo).

LOGICA DI DIFFICOLTÀ:
1. Il colpevole NON deve essere ovvio né nominato direttamente negli indizi. Nessun indizio vero contiene il nome di un sospettato.
2. Gli indizi veri sono frammenti: ciascuno, preso da solo, è ambiguo o parziale (può sembrare una coincidenza, un dettaglio neutro
   o adattarsi a più persone) e diventa risolutivo solo se incrociato con altri indizi e con la cronologia. Per questo ogni indizio
   vero che esclude qualcuno indica in "si_incrocia_con" gli altri indizi veri con cui va combinato; "esclude_ids" vale solo dopo l'incrocio.
3. I falsi indizi sono credibili quanto quelli veri: moventi plausibili, testimonianze o tracce coerenti in apparenza, che reggono
   finché non vengono smontati da un'incompatibilità concreta con i fatti accertati. Almeno una pista falsa contro OGNI innocente;
   nessuna pista falsa contro il colpevole. L'indizio vero che smonta una pista falsa compare in un capitolo SUCCESSIVO a quella pista.
4. La vittima non è mai tra i sospettati e non agisce dopo l'aggressione. Ogni ID ("colpevole_id", "esclude_ids", "punta_a_id",
   "smentito_da", "si_incrocia_con") deve esistere. Dopo tutte le esclusioni resta solo il colpevole; il colpevole non è mai escluso.
5. Numeri fissi: 4 sospettati, almeno 6 indizi veri, almeno 4 indizi falsi, 4 capitoli; ogni indizio usato in un solo capitolo,
   nessun capitolo senza indizi.
6. Cronologia precisa: orari coerenti in ambientazione, indizi e spiegazione.
7. Italiano naturale e corretto: niente refusi, parole fuse, caratteri non latini o parole di altre lingue. Adatto a tutti:
   niente violenza esplicita, persone reali o marchi, niente giochi di parole legati a una lingua.

STRUTTURA JSON RICHIESTA:
{"titolo":"","ambientazione":"luogo, contesto e orario/giorno","vittima":{"nome":"","ruolo":""},
"sospettati":[{"id":"stringa_minuscola","nome":"","ruolo":"","descrizione":""}],
"colpevole_id":"","movente":"",
"indizi_veri":[{"id":"V1","orario":"HH:MM o fascia","fatto":"frammento ambiguo da solo","si_incrocia_con":["V2"],"esclude_ids":["id"],"deduzione":"come si incastra"}],
"indizi_falsi":[{"id":"F1","fatto":"pista falsa credibile","punta_a_id":"id","smentito_da":"V3"}],
"capitoli":[{"numero":1,"titolo":"","sintesi":"","indizi":["V1","F1"]}],
"spiegazione_finale":"ricostruzione che unisce i frammenti e spiega perché le piste false non reggono"}"""

PAROLE = """Per ogni capitolo del giallo scegli dall'elenco la parola più legata a quello che succede nel capitolo
(un oggetto o una cosa presente nella scena). Parole tutte diverse. Elenco: %s
Rispondi SOLO con JSON: {"parole": ["", "", "", ""]}"""

INTRO = """Scrivi l'introduzione del giallo (4-6 frasi, massimo 700 caratteri) in italiano corretto: luogo, vittima, i 4 sospettati
con il loro ruolo. Non rivelare nulla sul colpevole. Rispondi solo con il testo."""

CAPITOLO = """Scrivi il capitolo %d del giallo in italiano corretto e scorrevole: 8-12 frasi, massimo 2800 caratteri.
Racconta la sintesi del capitolo e fai emergere in modo naturale SOLO questi indizi (senza dire se sono veri o falsi): %s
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

CORREGGI_FRASE = """Correggi SOLO il valore testuale indicato qui sotto, mantenendo intatto il significato e la struttura del caso.
Non inserire parole di altre lingue o caratteri estranei non richiesti. Non aggiungere informazioni nuove e mantieni una lunghezza simile.
Restituisci SOLO la stringa corretta, senza virgolette esterne né commenti.
Lingua attesa: it
Problema rilevato: %s"""

STRANI = re.compile(r"[^\x00-\x7FÀ-ÿ«»’‘“”–—…°]")

INV_OSS = """Sei un investigatore. Ricevi solo i sospettati e un elenco di indizi: alcuni veri e altri falsi, non sai quali.
Indica il sospettato più probabile e quanto sei sicuro (0-100). Rispondi SOLO con JSON: {"colpevole":"nome","sicurezza":0-100}"""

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
    sosp = o.get("sospettati", [])
    ids = [x.get("id") for x in sosp]
    nomi = [x.get("nome", "") for x in sosp]
    vit = (o.get("vittima") or {}).get("nome", "")
    if len(set(ids)) != 4 or len(set(nomi)) != 4:
        prob.append("servono 4 sospettati diversi con id diversi")
    if vit and (vit in nomi or any(vit.split()[-1] in n for n in nomi)):
        prob.append("la vittima è tra i sospettati")
    c = o.get("colpevole_id")
    if c not in ids:
        prob.append("colpevole_id non è l'id di un sospettato")
    veri, falsi = o.get("indizi_veri", []), o.get("indizi_falsi", [])
    vid = {v.get("id") for v in veri}
    esclusi = set()
    for v in veri:
        ex = set(v.get("esclude_ids") or [])
        esclusi |= ex
        if ex - set(ids):
            prob.append(f"{v.get('id')}: esclude_ids con id inesistenti")
        inc = v.get("si_incrocia_con") or []
        if ex and not inc:
            prob.append(f"{v.get('id')} esclude qualcuno da solo: deve essere un frammento da incrociare (si_incrocia_con)")
        if set(inc) - vid:
            prob.append(f"{v.get('id')}: si_incrocia_con con id inesistenti")
        for n in nomi:
            if any(parte in v.get("fatto", "") for parte in n.split() if len(parte) > 2):
                prob.append(f"l'indizio vero {v.get('id')} contiene il nome {n}")
    if c in esclusi:
        prob.append("un indizio vero esclude il colpevole")
    if set(ids) - esclusi != {c}:
        prob.append("dopo le esclusioni non resta solo il colpevole (restano: %s)" % ", ".join(sorted(map(str, set(ids) - esclusi))))
    if len(veri) < 6 or len(falsi) < 4:
        prob.append("servono almeno 6 indizi veri e 4 falsi")
    cap_di = {}
    for k, cap in enumerate(o.get("capitoli", [])):
        if not cap.get("indizi"):
            prob.append(f"il capitolo {k + 1} non ha indizi")
        for i in cap.get("indizi", []):
            cap_di.setdefault(i, []).append(k)
    tutti = vid | {f.get("id") for f in falsi}
    if len(o.get("capitoli", [])) != 4 or set(cap_di) != tutti or any(len(x) > 1 for x in cap_di.values()):
        prob.append("i 4 capitoli devono usare tutti gli indizi, una volta sola")
    puntati = set()
    for f in falsi:
        p = f.get("punta_a_id")
        puntati.add(p)
        if p == c:
            prob.append(f"l'indizio falso {f.get('id')} punta al colpevole")
        elif p not in ids:
            prob.append(f"{f.get('id')}: punta_a_id inesistente")
        s = f.get("smentito_da")
        if s not in vid:
            prob.append(f"{f.get('id')}: smentito_da non è un indizio vero esistente")
        elif cap_di.get(s) and cap_di.get(f.get("id")) and cap_di[s][0] <= cap_di[f.get("id")][0]:
            prob.append(f"{f.get('id')} viene smontato da {s} nello stesso capitolo o prima: la smentita deve arrivare dopo")
    for i in set(ids) - {c}:
        if i not in puntati:
            prob.append(f"nessuna pista falsa contro l'innocente {i}")
    if STRANI.search(json.dumps(o, ensure_ascii=False)):
        prob.append("caratteri non latini nel testo: %s" % "".join(sorted(set(STRANI.findall(json.dumps(o, ensure_ascii=False)))))[:20])
    return prob


def nome_di(o, i):
    return next((x["nome"] for x in o["sospettati"] if x["id"] == i), i)


def testi_indizi(o):
    t = {v["id"]: v["fatto"] for v in o.get("indizi_veri", [])}
    t.update({f["id"]: f["fatto"] for f in o.get("indizi_falsi", [])})
    return t


def pulisci(testo):
    """Corregge solo le frasi con caratteri non latini (prompt di correzione mirata)."""
    for frase in re.split(r"(?<=[.!?…])\s+", testo):
        if STRANI.search(frase):
            for _ in range(3):
                nuova = mira(CORREGGI_FRASE % "caratteri non latini", frase, testo=True)
                if not STRANI.search(nuova):
                    testo = testo.replace(frase, nuova)
                    break
    return testo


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
        o = mira(OSSATURA, "Tema richiesto: " + tema + ("\nCorreggi questi problemi della versione precedente: " + "; ".join(log.get("ultimi_problemi", [])) if log.get("ultimi_problemi") else ""), pensa=True)
        prob = controlla_ossatura(o)
        rec["ossatura"], rec["problemi_ossatura"] = o, prob
        rec["tempi"]["ossatura"] = round(time.time() - t0)
        salva(log)
        if not prob:
            indizi = list(testi_indizi(o).values())
            random.shuffle(indizi)
            pre = mira(INV_OSS, json.dumps({"sospettati": o["sospettati"], "indizi": indizi}, ensure_ascii=False), pensa=True)
            rec["prova_difficolta_ossatura"] = pre
            if pre.get("colpevole") == nome_di(o, o["colpevole_id"]) and (pre.get("sicurezza") or 0) > SOGLIA_CIECO:
                prob.append("troppo facile: con i soli indizi si indovina il colpevole al %s%%; rendi gli indizi veri più ambigui e le piste false più forti" % pre.get("sicurezza"))
            rec["problemi_ossatura"] = prob
        if prob:
            log["ultimi_problemi"] = prob
            continue
        elenco = random.sample(buone, min(150, len(buone)))
        pw = mira(PAROLE % ", ".join(elenco), json.dumps(o["capitoli"], ensure_ascii=False)).get("parole", [])
        pw = [p if p in parole else random.choice(elenco) for p in (pw + elenco)[:4]]
        rec["parole"] = pw
        ti = testi_indizi(o)
        intro = pulisci(mira(INTRO, json.dumps({k: o[k] for k in ("titolo", "ambientazione", "vittima", "sospettati")}, ensure_ascii=False), testo=True))
        capitoli = []
        for n, cap in enumerate(o["capitoli"], 1):
            elenco_ind = "; ".join(ti[i] for i in cap["indizi"])
            forme = parole[pw[n - 1]]["it"].get("forme", [])
            testo = ""
            for _ in range(3):
                testo = mira(CAPITOLO % (n, elenco_ind, pw[n - 1], pw[n - 1]),
                             json.dumps({"ossatura": o, "capitolo": cap, "capitoli_precedenti": capitoli}, ensure_ascii=False), testo=True)
                if not contiene(testo, pw[n - 1], forme):
                    break
            capitoli.append(pulisci(testo))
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
                    intro = pulisci(mira(CORREGGI % desc, intro, testo=True))
                elif dove.strip().isdigit() and 1 <= int(dove) <= 4:
                    k = int(dove) - 1
                    nuovo = pulisci(mira(CORREGGI % desc, capitoli[k], testo=True))
                    if not contiene(nuovo, pw[k], parole[pw[k]]["it"].get("forme", [])):
                        capitoli[k] = nuovo
        rec["tempi"]["revisione"] = round(time.time() - t0)
        salva(log)
        rev_ok = rec.get("revisione_2", rec.get("revisione_1", {})).get("ok")
        base = {"introduzione": intro, "capitoli": capitoli, "sospettati": o["sospettati"]}
        veri = [ti[v["id"]] for v in o["indizi_veri"]]
        tutti = list(ti.values())
        random.shuffle(tutti)
        a = mira(INV_A, json.dumps(dict(base, indizi_certi=veri), ensure_ascii=False), pensa=True)
        b = mira(INV_B, json.dumps(dict(base, indizi=tutti), ensure_ascii=False), pensa=True)
        rec["investigatore_A"] = dict(a, giusto=a.get("colpevole") == nome_di(o, o["colpevole_id"]))
        rec["investigatore_cieco"] = dict(b, troppo_facile=b.get("colpevole") == nome_di(o, o["colpevole_id"]) and (b.get("sicurezza") or 0) > SOGLIA_CIECO)
        rec["tempi"]["investigatori"] = round(time.time() - t0)
        salva(log)
        rec["controlli_auto"] = [f"capitolo {k + 1}: parola nascosta nel testo" for k in range(4)
                                 if contiene(capitoli[k], pw[k], parole[pw[k]]["it"].get("forme", []))]
        rec["controlli_auto"] += ["caratteri non latini nel testo"] if STRANI.search(intro + "".join(capitoli)) else []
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
        veri_en = [dati_en.get("indizi", {}).get(v["id"], "") for v in o["indizi_veri"]]
        a_en = mira(INV_A, json.dumps({"introduzione": intro_en, "capitoli": cap_en, "sospettati": dati_en.get("sospettati"), "indizi_certi": veri_en}, ensure_ascii=False), pensa=True)
        rec["investigatore_A_en"] = dict(a_en, giusto=a_en.get("colpevole") == nome_di(o, o["colpevole_id"]))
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
