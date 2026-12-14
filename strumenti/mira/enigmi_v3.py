#!/usr/bin/env python3
"""Enigmi v3 di Allusive (14/12/2026, specifica di Andrei): 5 indizi con 5 ruoli, inglese come lingua pivot,
filtro nel codice, SOLUTORE CIECO a temperatura 0, localizzazione in 6 lingue con risposte accettate.

Tutti i testi li scrive Mira (il modello locale); questo file contiene solo le istruzioni e i controlli.

Uso (stesso di enigmi_v2.py, così crea_ora_mira.py li lancia uguali):
    python3 enigmi_v3.py lavoro/x.json - lavoro/x_uscita.json
    lavoro/x.json = {"parole": [voce di strumenti/enigmi_nuovi/parole_nuove.json]}

Configurazione (variabili d'ambiente):
    MIRA_URL            endpoint OpenAI-compatibile (llama.cpp / vLLM)  [predefinito http://127.0.0.1:8086/v1/chat/completions]
    MIRA_MODELLO        model_name da mandare all'endpoint (llama.cpp lo ignora)
    V3_CANDIDATI        candidati generati per volta (5)
    V3_LOTTI            lotti di candidati al massimo per parola (3)
    V3_TEMPERATURA      temperatura della generazione (0.8; sale di 0.1 a ogni lotto)
    V3_SOLUTORE_TEMP    temperatura del solutore cieco (0.0)
    V3_PROMOSSO_DA/A    il solutore deve indovinare tra questi indizi (3..5)
    V3_RESE             tentativi di localizzazione per lingua (3)
    V3_SCARTI           report degli scarti, JSONL (scarti_v3.jsonl)
    V3_VALIDATI         enigmi validati, JSONL (enigmi_v3.jsonl)
    INVIA=1 + AFFINITY_TOKEN   manda gli enigmi completi nella coda «Da approvare» del pannello
"""
import json, os, re, sys, time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import enigmi_v2 as v2  # chiamata a Mira, forme, controlli del semaforo, spiegazioni, invio: gli stessi della produzione

LINGUE = v2.LINGUE
PIVOT = "en"
NOMI_EN = {"it": "Italian", "en": "English", "es": "Spanish", "pt": "Portuguese (Brazil)", "fr": "French", "de": "German"}
CANDIDATI = int(os.environ.get("V3_CANDIDATI", "5"))
LOTTI = int(os.environ.get("V3_LOTTI", "3"))
TEMPERATURA = float(os.environ.get("V3_TEMPERATURA", "0.8"))
SOLUTORE_TEMP = float(os.environ.get("V3_SOLUTORE_TEMP", "0.0"))
PROMOSSO_DA = int(os.environ.get("V3_PROMOSSO_DA", "3"))
PROMOSSO_A = int(os.environ.get("V3_PROMOSSO_A", "5"))
RESE = int(os.environ.get("V3_RESE", "3"))
SCARTI = os.environ.get("V3_SCARTI", "scarti_v3.jsonl")
VALIDATI = os.environ.get("V3_VALIDATI", "enigmi_v3.jsonl")
MAX_INIZIO = 14  # indizi 1-2 più corti: non devono essere prolissi rispetto alle altre lingue
RUOLI = ["contrasto", "contesto", "meccanismo", "limite", "chiusura"]
# parole inglesi rimaste in una traduzione (contaminazione di lingua)
INGLESE = {"the", "and", "with", "which", "this", "that", "is", "are", "of", "it", "its", "you", "your", "can", "cannot", "but", "not"}

if os.environ.get("MIRA_MODELLO"):
    _post_base = v2._post
    v2._post = lambda corpo, timeout=900: _post_base(dict(corpo, model=os.environ["MIRA_MODELLO"]), timeout)

GENERA = """You are Mira, the author of the riddles of the word game Allusive. The game is played in 6 languages (Italian, English, Spanish, Portuguese, French, German), also in 1v1 matches between players of different languages, so every riddle must be equally fair in all of them.
Write {n} DIFFERENT candidate riddles in English for the hidden word given by the user. Each riddle has EXACTLY 5 clues, each with a fixed role:
1. Contrast: an opening contrast or tension about the thing. Never generic phrases like "it is useful" or "it is part of everyday life". It must still fit many different answers.
2. Context: the precise setting or field where it is used or found.
3. Mechanism: a concrete behaviour or how it works, which rules out whole categories of wrong answers.
4. Limit: what it cannot do or cannot be; it narrows the field strongly.
5. Snap: a sharp, decisive detail or reversal that makes the answer click. Never a copy-paste encyclopedic definition.
A good player should find the answer between clue 3 and clue 5, not earlier. A blind solver reads the clues one at a time: if it already guesses the word after clue 1 or clue 2, the riddle is rejected. So clue 1 must be true for at least 20 different things and clue 2 for at least 10: never put in them the most typical feature, material, colour, sound, use or place of the thing. The decisive details go only in clues 4 and 5.
Rules:
- Complete, natural English sentences ending with a period. Clues 1 and 2: at most 14 words. Clues 3-5: at most 18 words.
- Never the hidden word, its forms, words with the same root or its translations (see forbidden_words).
- No numbers (not even written in words), dates, names of people, brands or works.
- Place names and chemical formulas only in clues 4 and 5.
- No puns, rhymes, sound effects or idioms that only work in English: every clue must translate cleanly into Italian, Spanish, Portuguese, French and German with the same meaning and difficulty.
- No acrostics, no labels followed by a colon, no "think of", no fill-in-the-blank.
- Only true, well-known facts.
- The candidates must differ in their angle, not only in their wording.
cross_lang_safe: true only if the riddle does not depend on wordplay, sounds or untranslatable idioms and holds in all 6 languages.
concept_id: canonical unique id in capitals, a category prefix plus the English word (format like "OBJ_COMPASS").
paradox_or_angle: the non-obvious contrast or angle the riddle is built on, in one short sentence.
If previous_rejections is given, those riddles were rejected for the reasons shown (with the solver's guesses after each clue): avoid the same problems; if they were too easy, make clues 1 and 2 much more general.
Reply ONLY with JSON: {{"candidates": [{{"concept_id": "...", "target_word": "...", "cross_lang_safe": true, "paradox_or_angle": "...", "clues": ["...", "...", "...", "...", "..."]}}]}}"""

SOLUTORE = """You are playing a word game in {lingua}. Guess the hidden word (a common noun) from the clues.
Reply ONLY with JSON: {{"answer": "..."}}: your single best guess in {lingua}, one word or compound noun, without article."""

LOCALIZZA = """You are Mira. Adapt this English riddle of the word game Allusive into {lingua}.
- Same 5 clues, same order, same roles (contrast, context, mechanism, limit, snap), same facts and same difficulty: natural sentences for a native speaker, not word for word.
- Each clue about as long as the English one, at most 18 words, ending with a period.
- In {lingua} the answer is «{parola}»: never use it, its forms ({forme}) or words with the same root.
- Grammatical gender must not give the answer away: prefer impersonal sentences or generic subjects.
- Only words and characters of {lingua}: no English or other foreign words, no numbers.
- accepted_answers: what a {lingua} player may type for the same concept: the word, its plural (for German also the case forms) and at most 3 strict synonyms in common use. No broader or different words.
If problems is given, a previous version had those problems: fix them.
Reply ONLY with JSON: {{"clues": ["...", "...", "...", "...", "..."], "accepted_answers": ["..."]}}"""


def log(msg):
    print(time.strftime("%H:%M:%S"), msg, flush=True)


v2.log = log


def report(f, riga):
    with open(f, "a") as fh:
        fh.write(json.dumps(dict(riga, quando=time.strftime("%Y-%m-%d %H:%M:%S")), ensure_ascii=False) + "\n")


def n_parole(s):
    return len(str(s).split())


# ---------------------------------------------------------------- filtro nel codice
def filtro(p, l, clues, en=None):
    """Problemi trovati dal codice: [(indice o None, problema)]. Stessi controlli del semaforo dell'admin
    (parola o radice negli indizi, numeri, nomi propri presto, caratteri, lunghezza, acrostico) più:
    indizi 1-2 non prolissi, lunghezza equilibrata con l'inglese, nessuna parola inglese rimasta."""
    if len(clues) != 5 or not all(isinstance(c, str) and c.strip() for c in clues):
        return [(None, f"servono esattamente 5 indizi, ne ha {len(clues)}")]
    per_indizio, generali = v2.controlli_auto(p, l, clues)
    out = [(i, x) for i, xs in sorted(per_indizio.items()) for x in xs] + [(None, g) for g in generali]
    for i in (0, 1):
        if n_parole(clues[i]) > MAX_INIZIO:
            out.append((i, f"indizio {i + 1} prolisso: {n_parole(clues[i])} parole (massimo {MAX_INIZIO})"))
    if en:
        for i in range(5):
            a, b = n_parole(clues[i]), n_parole(en[i])
            if a > b * 1.5 + 3:
                out.append((i, f"squilibrato: {a} parole contro {b} in inglese"))
        if l != PIVOT:
            for i, c in enumerate(clues):
                estranee = sorted({w for w in re.findall(r"[a-zA-Z']+", c) if w.lower() in INGLESE})
                if estranee:
                    out.append((i, "parole inglesi rimaste: " + ", ".join(estranee)))
    return out


# ---------------------------------------------------------------- solutore cieco
def solutore(p, l, clues):
    """Il modello vede solo gli indizi (mai la soluzione), uno in più alla volta, a temperatura 0.
    Restituisce (indizio a cui indovina o None, risposte date)."""
    ok = {v2.norm(w) for w in p.accettate(l)}
    risposte = []
    for k in range(1, 6):
        try:
            r = v2.chiama(SOLUTORE.format(lingua=NOMI_EN[l]), "\n".join(f"{i + 1}. {s}" for i, s in enumerate(clues[:k])),
                          temperatura=SOLUTORE_TEMP)
            a = str(r.get("answer") or "").strip()
        except Exception:
            a = ""
        risposte.append(a)
        if a and v2.norm(a) in ok:
            return k, risposte
    return None, risposte


# ---------------------------------------------------------------- generazione + gate
def genera(p, temperatura, rifiuti):
    utente = {"hidden_word": p.per_lingua[PIVOT]["parola"], "hidden_word_italian": p.per_lingua["it"]["parola"],
              "category": p.cat, "forbidden_words": sorted({w for l in LINGUE for w in p.accettate(l)})}
    if rifiuti:
        utente["previous_rejections"] = rifiuti[-6:]
    r = v2.chiama(GENERA.format(n=CANDIDATI), json.dumps(utente, ensure_ascii=False), pensa=True, temperatura=temperatura)
    cand = r.get("candidates") if isinstance(r, dict) else None
    return [c for c in (cand or []) if isinstance(c, dict)]


def gate(p, chiave, c):
    """None se promosso (e scrive c["solutore"]), altrimenti il motivo dello scarto."""
    clues = [str(x).strip() for x in (c.get("clues") or [])]
    c["clues"] = clues
    if c.get("cross_lang_safe") is not True:
        return "cross_lang_safe falso: dipende da giochi di parole o idiomi"
    prob = filtro(p, PIVOT, clues)
    if prob:
        return "filtro: " + "; ".join((f"indizio {i + 1}: " if i is not None else "") + x for i, x in prob)
    k, risposte = solutore(p, PIVOT, clues)
    c["solutore"] = {"indovina_a": k, "risposte": risposte}
    if k is None:
        return f"solutore: non indovina neanche con 5 indizi (risposte: {', '.join(risposte)})"
    if k < PROMOSSO_DA:
        return f"solutore: troppo facile, indovina all'indizio {k} (risposte: {', '.join(risposte)})"
    if k > PROMOSSO_A:
        return f"solutore: indovina solo all'indizio {k}"
    return None


# ---------------------------------------------------------------- localizzazione
def localizza(p, l, en):
    problemi = []
    for t in range(RESE):
        utente = {"english_clues": en, "problems": problemi} if problemi else {"english_clues": en}
        try:
            r = v2.chiama(LOCALIZZA.format(lingua=NOMI_EN[l], parola=p.per_lingua[l]["parola"], forme=", ".join(p.accettate(l))),
                          json.dumps(utente, ensure_ascii=False), temperatura=0.3 + 0.2 * t)
        except ValueError as ex:
            problemi = [f"risposta illeggibile: {ex}"]
            continue
        clues = [str(x).strip() for x in (r.get("clues") or [])]
        extra = [str(x).strip() for x in (r.get("accepted_answers") or [])
                 if str(x).strip() and " " not in str(x).strip() and v2.alfabeto_ok(str(x).strip(), l)][:6]
        prima = list(p.per_lingua[l]["accettate"])
        p.per_lingua[l]["accettate"] = sorted(set(prima) | set(extra))
        prob = filtro(p, l, clues, en)
        if not prob:
            return clues, None
        p.per_lingua[l]["accettate"] = prima
        problemi = [(f"clue {i + 1}: " if i is not None else "") + x for i, x in prob]
    return None, "; ".join(problemi)


# ---------------------------------------------------------------- una parola
def fai_parola(voce, avanz):
    chiave, rec_dati, extra = v2.da_elenco_nuovo(voce)  # forme accettate in 6 lingue (Mira)
    p = v2.Parola(chiave, rec_dati, extra.get("categoria") or "?")
    rec = {"pipeline": "v3", "parole_per_lingua": None, "candidati": [], **extra}
    avanz["parole"][chiave] = rec
    if not p.per_lingua[PIVOT]["parola"]:
        rec.update(scartata=True, motivo="manca la parola inglese (lingua pivot)")
        return chiave, rec
    rifiuti = []
    for lotto_n in range(LOTTI):
        log(f"{chiave}: genero {CANDIDATI} candidati (lotto {lotto_n + 1})")
        try:
            cands = genera(p, min(1.0, TEMPERATURA + 0.1 * lotto_n), rifiuti)
        except Exception as ex:
            log(f"  generazione fallita: {ex}")
            cands = []
        promossi = []
        for c in cands:
            motivo = gate(p, chiave, c)
            rec["candidati"].append({"lotto": lotto_n + 1, **c, "motivo": motivo})
            if motivo:
                log(f"  scartato: {motivo[:160]}")
                rifiuti.append({"clues": c.get("clues"), "reason": motivo[:300]})
                report(SCARTI, {"parola": chiave, "concept_id": c.get("concept_id"), "fase": "gate", "motivo": motivo, "clues": c.get("clues")})
            else:
                log(f"  PROMOSSO: il solutore indovina all'indizio {c['solutore']['indovina_a']}")
                promossi.append(c)
        promossi.sort(key=lambda c: -c["solutore"]["indovina_a"])  # prima i più difficili tra quelli validi
        for c in promossi:
            versioni, motivo = {PIVOT: c["clues"]}, None
            for l in LINGUE:
                if l == PIVOT:
                    continue
                clues, motivo = localizza(p, l, c["clues"])
                if motivo:
                    motivo = f"localizzazione in {v2.NOMI[l]}: {motivo}"
                    break
                versioni[l] = clues
            if motivo:
                log(f"  {motivo[:200]}")
                report(SCARTI, {"parola": chiave, "concept_id": c.get("concept_id"), "fase": "localizzazione", "motivo": motivo, "clues": c["clues"]})
                continue
            k = c["solutore"]["indovina_a"]
            rec.update(scartata=False, completo=True, portata="internazionale",
                       motivoPortata="v3: solutore cieco promosso, localizzato in 6 lingue senza problemi del filtro",
                       concept_id=c.get("concept_id"), target_word=c.get("target_word"), cross_lang_safe=True,
                       paradox_or_angle=c.get("paradox_or_angle"), indovina_a=k,
                       difficolta={3: "easy", 4: "normal"}.get(k, "hard"),
                       parole_per_lingua={l: p.per_lingua[l] for l in LINGUE},
                       versioni={l: {"indizi": versioni[l], "tipi": ["fatto"] * 5, "ruoli": RUOLI} for l in LINGUE})
            for l in LINGUE:
                try:
                    rec["versioni"][l]["spiegazioni"] = v2.spiegazioni(p, l, versioni[l], ["fatto"] * 5)
                except Exception as ex:
                    log(f"  spiegazioni {l}: {ex}")
            return chiave, rec
    rec.update(scartata=True, completo=False,
               motivo=f"nessun candidato valido dopo {LOTTI} lotti: " + "; ".join(r["reason"][:80] for r in rifiuti[-3:]))
    return chiave, rec


def per_la_coda(chiave, rec):
    """Formato della coda «Da approvare» (POST /api/enigmi-add), uguale a enigmi_v2 + campi della specifica v3."""
    lingue = {l: {"accettate": rec["parole_per_lingua"][l]["accettate"], "indizi": v["indizi"], "tipi": v["tipi"],
                  "ritraduzioni": [""] * 5, "spiegazioni": v.get("spiegazioni") or []}
              for l, v in rec["versioni"].items()}
    e = {"id": "mira-v3-" + chiave.replace(" ", "-"), "parola": chiave, "difficolta": rec["difficolta"], "difficolta_mira": rec["difficolta"],
         "categoria": rec.get("categoria") or "?", "temi": rec.get("temi") or [], "portata": "internazionale",
         "motivoPortata": rec["motivoPortata"], "origine": "mira-v2", "lingue": lingue}
    q = v2.per_la_coda(e)
    q.update(pipeline="v3", concept_id=rec.get("concept_id"), target_word=rec.get("target_word"), cross_lang_safe=True,
             paradox_or_angle=rec.get("paradox_or_angle"), ruoli=RUOLI, accepted_answers={l: x["accettate"] for l, x in lingue.items()})
    return q


def invia(chiave, rec):
    import urllib.parse, urllib.request
    url = "https://affinity.sascau1607.workers.dev/api/enigmi?k=" + urllib.parse.quote(os.environ["AFFINITY_TOKEN"])
    req = urllib.request.Request(url, data=json.dumps([per_la_coda(chiave, rec)], ensure_ascii=False).encode(), method="POST",
                                 headers={"content-type": "application/json", "User-Agent": "AllusiveMira/1.0"})
    return json.load(urllib.request.urlopen(req, timeout=60))


def main():
    sorgente, _, uscita = sys.argv[1], sys.argv[2], sys.argv[3]
    voci = json.load(open(sorgente))["parole"]
    avanz = {"inizio": time.strftime("%Y-%m-%d %H:%M:%S"), "pipeline": "v3", "parole": {}}
    risultati = {}
    for voce in voci:
        t0 = time.time()
        try:
            chiave, rec = fai_parola(voce, avanz)
        except Exception as ex:
            chiave = (voce.get("parole") or {}).get("it") or "?"
            rec = {"pipeline": "v3", "scartata": True, "motivo": f"errore: {ex}"}
            log(f"  errore: {ex}")
        rec["minuti"] = round((time.time() - t0) / 60, 1)
        if not rec.get("scartata"):
            report(VALIDATI, per_la_coda(chiave, rec))
            if os.environ.get("INVIA") == "1":
                try:
                    rec["invio"] = invia(chiave, rec)
                    log(f"  inviato nella coda dell'admin: {rec['invio']}")
                except Exception as ex:
                    rec["invio"] = {"errore": str(ex)}
                    log(f"  invio fallito: {ex}")
        else:
            report(SCARTI, {"parola": chiave, "fase": "parola", "motivo": rec.get("motivo")})
        risultati[chiave] = rec
        json.dump(risultati, open(uscita, "w"), ensure_ascii=False, indent=1)
        json.dump(avanz, open(v2.AVANZ, "w"), ensure_ascii=False, indent=1)
    log("fatto")


if __name__ == "__main__":
    main()
