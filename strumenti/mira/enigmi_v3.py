#!/usr/bin/env python3
"""Enigmi v3 di Allusive (14/12/2026, specifica di Andrei): 5 indizi con 5 ruoli, inglese come lingua pivot,
filtro nel codice, SOLUTORE CIECO a temperatura 0, localizzazione in 6 lingue con risposte accettate.

Tutti i testi li scrive Mira (il modello locale); questo file contiene solo le istruzioni e i controlli.

Uso (stesso di enigmi_v2.py, così crea_ora_mira.py li lancia uguali):
    python3 enigmi_v3.py lavoro/x.json - lavoro/x_uscita.json
    lavoro/x.json = {"parole": [voce di strumenti/enigmi_nuovi/parole_nuove.json]}

Configurazione: enigmi_v3_config.json accanto a questo file (prompt di Andrei, base_url, model_name, temperature,
tentativi, limiti di parole/caratteri). Su GitHub (main) si modifica il file e il pod lo riscarica prima di ogni lotto.
Le variabili d'ambiente V3_* valgono solo per le voci che mancano nel file.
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

# Configurazione modificabile da Andrei: enigmi_v3_config.json (accanto a questo file, o V3_CONFIG).
# Su GitHub (main) si cambia il file e il pod lo riscarica da solo prima di ogni lotto (crea_ora_mira.py).
QUI = os.path.dirname(os.path.abspath(__file__))
try:
    CONFIG = json.load(open(os.environ.get("V3_CONFIG") or os.path.join(QUI, "enigmi_v3_config.json")))
except Exception:
    CONFIG = {}


def cfg(chiave, env, predefinito, tipo=float):
    if chiave in CONFIG and CONFIG[chiave] not in (None, ""):
        return tipo(CONFIG[chiave])
    return tipo(os.environ.get(env, predefinito))


TENTATIVI = cfg("tentativi_per_parola", "V3_TENTATIVI", "6", int)
TEMPERATURA = cfg("temperatura", "V3_TEMPERATURA", "0.8")
AUMENTO_TEMP = cfg("aumento_temperatura_per_tentativo", "V3_AUMENTO_TEMP", "0.05")
FEEDBACK = os.environ.get("V3_FEEDBACK") == "1"; FEEDBACK_N = int(os.environ.get("V3_FEEDBACK_N", "2"))
# V3_MAX_TOKEN_GEN: tetto della generazione (ragionamento + JSON). 12000 tronca molti ragionamenti lunghi («risposta troncata»).
MAX_TOKEN_GEN = int(os.environ.get("V3_MAX_TOKEN_GEN", "12000"))
SOLUTORE_TEMP = cfg("solutore_temperatura", "V3_SOLUTORE_TEMP", "0.0")
PROMOSSO_DA = cfg("promosso_da_indizio", "V3_PROMOSSO_DA", "3", int)
PROMOSSO_A = cfg("promosso_a_indizio", "V3_PROMOSSO_A", "5", int)
RESE = cfg("riscritture_per_lingua", "V3_RESE", "3", int)
MAX_PAROLE = cfg("max_parole", "V3_MAX_PAROLE", "12", int)
MAX_CARATTERI = cfg("max_caratteri", "V3_MAX_CARATTERI", "85", int)
SCARTI = os.environ.get("V3_SCARTI", "scarti_v3.jsonl")
VALIDATI = os.environ.get("V3_VALIDATI", "enigmi_v3.jsonl")
if CONFIG.get("base_url"):
    v2.URL = CONFIG["base_url"]
MODELLO = CONFIG.get("model_name") or os.environ.get("MIRA_MODELLO") or ""
# pronomi che si riferiscono alla soluzione e ne rivelano il genere grammaticale (prova UNIVERSE: lui, esso, él, dele, ihm)
PRONOMI = {"it": {"lui", "lei", "esso", "essa", "egli", "ella"}, "es": {"él", "ella"},
           "pt": {"ele", "ela", "dele", "dela", "nele", "nela"}, "fr": {"il", "elle"}, "de": {"er", "ihn", "ihm"}, "en": {"he", "she", "him", "her"}}
RUOLI = ["contrasto", "contesto", "meccanismo", "limite", "chiusura"]
# parole inglesi rimaste in una traduzione (contaminazione di lingua)
INGLESE = {"the", "and", "with", "which", "this", "that", "is", "are", "of", "it", "its", "you", "your", "can", "cannot", "but", "not"}

if MODELLO:
    _post_base = v2._post
    v2._post = lambda corpo, timeout=900: _post_base(dict(corpo, model=MODELLO), timeout)

# Prompt di Andrei (14/12/2026 03:39 Roma), IDENTICO: si sostituiscono solo [PAROLA_IN_INGLESE] e [CONCEPT_ID].
# Quello in uso è prompt_generazione di enigmi_v3_config.json; questa copia vale solo se il file manca.
GENERA_RIPIEGO = """Sei Mira, il motore di enigmi di Allusive. Devi generare un enigma a 5 indizi in 6 lingue (IT, EN, ES, PT, FR, DE) per la parola indicata, pensato anche per sfide 1v1 eque tra giocatori di lingue diverse.

Parola target (lingua pivot): [PAROLA_IN_INGLESE] (es. UNIVERSE)
Concept ID: [CONCEPT_ID] (es. OBJ_UNIVERSE)
Cross-lang safe: imposta true solo se l'enigma non dipende da giochi di parole, assonanze o idiomi intraducibili e regge in tutte e 6 le lingue.

Compila il JSON seguendo ESATTAMENTE questo ordine di campi:
1. "concept_id": stringa
2. "cross_lang_safe": booleano
3. "paradox_or_angle": una frase breve che esprime il contrasto o l'angolazione non banale della parola
4. "pivot_en":
   - "target_word": parola soluzione in inglese
   - "accepted_answers": lista di sinonimi/varianti accettate in inglese
   - "clues": lista di ESATTAMENTE 5 indizi brevi e secchi, uno per ruolo:
     * [1] Tensione / contrasto iniziale (mai frasi generiche come "è utile", "fa parte della vita quotidiana" o "è importante")
     * [2] Contesto o ambito preciso (immagine netta o collocazione non banale)
     * [3] Comportamento o meccanismo concreto (esclude categorie sbagliate)
     * [4] Limite o vincolo (cosa NON può fare/essere o qual è il limite logico/fisico)
     * [5] Chiusura a scatto (dettaglio netto o ribaltamento finale, MAI una definizione enciclopedica o elenco di parole da dizionario)
5. "translations": oggetto con chiavi "it", "es", "pt", "fr", "de". Per ciascuna lingua includi:
   - "target_word": soluzione tradotta
   - "accepted_answers": lista di sinonimi/varianti accettate in quella lingua
   - "clues": lista di ESATTAMENTE 5 indizi adattati con lo stesso senso, tono asciutto e lunghezza bilanciata (evitando traduzioni prolisse)

VINCOLI RIGIDI SU OGNI INDIZIO (IN TUTTE LE LINGUE):
- Massimo 12 parole e massimo 85 caratteri per singolo indizio.
- Una sola frase secca, senza incisi saggistici o spiegazioni lunghe.
- Non scrivere mai la parola target, le sue traduzioni, le parole in accepted_answers o le loro radici dentro gli indizi.
- Vietato creare acrostici con le lettere iniziali dei 5 indizi.
- Niente parole-spia ovvie o definizioni da enciclopedia nell'ultimo indizio.
- Nessun carattere spurio o parola fuori lingua.

Rispondi SOLO con il JSON valido."""
GENERA = "\n".join(CONFIG["prompt_generazione"]) if isinstance(CONFIG.get("prompt_generazione"), list) else (CONFIG.get("prompt_generazione") or GENERA_RIPIEGO)

SPIA = """Word game Allusive. For the hidden word given in each language, list the obvious "spy words": the encyclopedic or dictionary words that would give the answer away at once (typical parts, materials, places, famous associations), at most 8 per language, single words.
Reply ONLY with JSON: {"it": ["..."], "en": ["..."], "es": ["..."], "pt": ["..."], "fr": ["..."], "de": ["..."]}"""

SOLUTORE = """You are playing a word game in {lingua}. Guess the hidden word (a common noun) from the clues.
Reply ONLY with JSON: {{"answer": "..."}}: your single best guess in {lingua}, one word or compound noun, without article."""

LOCALIZZA = """You are Mira. Adapt this English riddle of the word game Allusive into {lingua}.
- Same 5 clues, same order, same roles (contrast, context, mechanism, limit, snap), same facts and same difficulty: natural sentences for a native speaker, not word for word.
- Each clue about as long as the English one, at most {max_parole} words and {max_caratteri} characters, ending with a period.
- In {lingua} the answer is «{parola}»: never use it, its forms ({forme}) or words with the same root.
- Grammatical gender must not give the answer away: no pronoun referring to the answer (he, she, lui, esso, él, dele, il, elle, ihm...); prefer impersonal sentences or generic subjects.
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
def filtro(p, l, clues, en=None, spia=None):
    """Problemi trovati dal codice: [(indice o None, problema)]. Stessi controlli del semaforo dell'admin
    (parola o radice negli indizi, numeri, nomi propri presto, caratteri, acrostico) più: al massimo MAX_PAROLE
    parole e MAX_CARATTERI caratteri, pronomi che rivelano il genere, parole-spia nell'indizio 5,
    lunghezza equilibrata con l'inglese, nessuna parola inglese rimasta."""
    if len(clues) != 5 or not all(isinstance(c, str) and c.strip() for c in clues):
        return [(None, f"servono esattamente 5 indizi, ne ha {len(clues)}")]
    per_indizio, generali = v2.controlli_auto(p, l, clues)
    out = [(i, x) for i, xs in sorted(per_indizio.items()) for x in xs] + [(None, g) for g in generali]
    out = [(i, x) for i, x in out if not str(x).startswith("troppo lungo")]  # qui vale il limite più stretto
    for i, c in enumerate(clues):
        if n_parole(c) > MAX_PAROLE or len(c) > MAX_CARATTERI:
            out.append((i, f"troppo lungo: {n_parole(c)} parole e {len(c)} caratteri (massimo {MAX_PAROLE} e {MAX_CARATTERI})"))
        parole = {w.lower() for w in v2.parole_di(c)}
        if l == "fr":  # in francese «il» è anche impersonale (il faut, il y a): conta solo all'inizio, già nel semaforo
            parole.discard("il")
        pron = sorted(parole & PRONOMI.get(l, set()))
        if pron:
            out.append((i, "pronome che rivela il genere della soluzione: " + ", ".join(pron) + " (usa una frase impersonale)"))
    if spia:
        radici = {v2.radice(w) for w in spia if len(v2.norm(w)) > 3} | {v2.norm(w) for w in spia if v2.norm(w)}
        trovate = sorted({w for w in v2.parole_di(clues[4]) if v2.norm(w) in radici or any(v2.norm(w).startswith(r) for r in radici if len(r) >= 5)})
        if trovate:
            out.append((4, "parola-spia da enciclopedia nell'ultimo indizio: " + ", ".join(trovate)))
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
def concept_id(p):
    if getattr(p, "id_catalogo", None):
        return p.id_catalogo
    return (re.sub(r"[^A-Z0-9]+", "_", v2.senza_accenti(p.per_lingua[PIVOT]["parola"]).upper()).strip("_") or "X")


def chiama_utente(prompt, temperatura):
    """Come nella prova di Andrei: un solo messaggio utente (nessun messaggio di sistema), ragionamento acceso."""
    for i in range(3):
        try:
            r = v2._post({"messages": [{"role": "user", "content": prompt}], "temperature": temperatura, "max_tokens": MAX_TOKEN_GEN})
            ch = r["choices"][0]
            testo = (ch["message"].get("content") or "").strip()
            if ch.get("finish_reason") == "length" or not testo:
                raise ValueError("risposta troncata o vuota")
            return v2._estrai(testo)
        except ValueError as ex:
            if i == 2:
                raise
            log(f"  risposta illeggibile ({ex}), riprovo")


def genera(p, temperatura, rifiuti):
    """Prompt di Andrei (14/12) con il senso in coda solo per le schede che lo specificano.
    I tentativi successivi cambiano solo la temperatura (il testo del prompt non si tocca)."""
    prompt = GENERA.replace("[PAROLA_IN_INGLESE]", p.per_lingua[PIVOT]["parola"].upper()).replace("[CONCEPT_ID]", concept_id(p))
    if getattr(p, "significato", None):
        # Solo le nuove schede forniscono il senso per disambiguare l'inglese.
        # Il solutore cieco continua a ricevere esclusivamente gli indizi.
        parole = {l: p.per_lingua[l]["parola"] for l in LINGUE}
        prompt += "\nMantieni questo significato e le soluzioni indicate in ciascuna lingua. " + json.dumps(
            {"significato": p.significato, "parole": parole}, ensure_ascii=False)
    # V3_FEEDBACK=1 (prova B300 14/12): ai tentativi successivi Mira vede perché i precedenti sono stati scartati
    # (prima cambiava solo la temperatura e ripeteva gli stessi errori). Il prompt di Andrei resta identico, si aggiunge in coda.
    if FEEDBACK and rifiuti:
        prompt += "\n\nTENTATIVI PRECEDENTI SCARTATI DAI CONTROLLI (scrivi un enigma nuovo che non ripeta questi errori):\n" + "\n".join(
            f"- indizi: {json.dumps(x.get('clues_en'), ensure_ascii=False)} → scartato perché: {x.get('motivo')}" for x in rifiuti[-FEEDBACK_N:])
    r = chiama_utente(prompt, temperatura)
    if not isinstance(r, dict) or not isinstance(r.get("pivot_en"), dict):
        raise ValueError("JSON senza pivot_en")
    c = {"concept_id": r.get("concept_id"), "cross_lang_safe": r.get("cross_lang_safe"), "paradox_or_angle": r.get("paradox_or_angle"),
         "target_word": r["pivot_en"].get("target_word"), "clues": r["pivot_en"].get("clues") or [], "lingue": {}}
    tr = r.get("translations") if isinstance(r.get("translations"), dict) else {}
    for l in LINGUE:
        x = r["pivot_en"] if l == PIVOT else (tr.get(l) or {})
        if not isinstance(x, dict):
            x = {}
        if getattr(p, "id_catalogo", None) and c["cross_lang_safe"] is True:
            # Una nuova scheda ha sei soluzioni vincolate. Non autorizzare il modello
            # a cambiare concetto o a sostituire una delle sei risposte in silenzio.
            target = str(x.get("target_word") or "").strip().casefold().replace("’", "'")
            if target != p.per_lingua[l]["parola"].casefold().replace("’", "'"):
                raise ValueError(f"soluzione diversa dal catalogo in {l}")
        c["lingue"][l] = {"clues": [str(y).strip() for y in (x.get("clues") or [])],
                          "accepted_answers": [str(y).strip() for y in (x.get("accepted_answers") or []) if str(y).strip()],
                          "spy_words": list(p.spia.get(l, []))}
    return c


def parole_spia(p):
    """Parole-spia da enciclopedia per lingua, scritte da Mira una volta per parola: il filtro le vieta nell'indizio 5."""
    try:
        r = v2.chiama(SPIA, json.dumps({l: p.per_lingua[l]["parola"] for l in LINGUE}, ensure_ascii=False), temperatura=0.1)
        return {l: [str(w).strip() for w in (r.get(l) or []) if str(w).strip() and " " not in str(w).strip()][:8] for l in LINGUE}
    except Exception as ex:
        log(f"  parole-spia non trovate ({ex})")
        return {}


def accetta_risposte(p, l, lista):
    """Le risposte accettate scritte da Mira (una parola, alfabeto della lingua) si aggiungono alle forme."""
    extra = [w for w in lista if " " not in w and v2.alfabeto_ok(w, l)][:6]
    p.per_lingua[l]["accettate"] = sorted(set(p.per_lingua[l]["accettate"]) | set(extra))


def gate(p, chiave, c):
    """None se promosso (e scrive c["solutore"]), altrimenti il motivo dello scarto."""
    clues = [str(x).strip() for x in (c.get("clues") or [])]
    c["clues"] = clues
    if c.get("cross_lang_safe") is not True:
        return "cross_lang_safe falso: dipende da giochi di parole o idiomi"
    prob = filtro(p, PIVOT, clues, spia=(c.get("lingue") or {}).get(PIVOT, {}).get("spy_words"))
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
            r = v2.chiama(LOCALIZZA.format(lingua=NOMI_EN[l], parola=p.per_lingua[l]["parola"], forme=", ".join(p.accettate(l)),
                                           max_parole=MAX_PAROLE, max_caratteri=MAX_CARATTERI),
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
    p.significato = voce.get("significato")
    p.id_catalogo = str(voce["id"]) if p.significato and voce.get("id") else None
    rec = {"pipeline": "v3", "parole_per_lingua": None, "candidati": [], **extra}
    avanz["parole"][chiave] = rec
    if not p.per_lingua[PIVOT]["parola"]:
        rec.update(scartata=True, motivo="manca la parola inglese (lingua pivot)")
        return chiave, rec
    p.spia = parole_spia(p)
    rec["parole_spia"] = p.spia
    # Per le nuove schede le risposte aggiunte appartengono al singolo tentativo.
    base = {l: list(p.accettate(l)) for l in LINGUE} if p.id_catalogo else {}
    rifiuti = []
    for t in range(TENTATIVI):
        log(f"{chiave}: Mira scrive l'enigma in 6 lingue (tentativo {t + 1})")
        try:
            c = genera(p, min(1.0, TEMPERATURA + AUMENTO_TEMP * t), rifiuti)
        except Exception as ex:
            log(f"  generazione fallita: {ex}")
            report(SCARTI, {"parola": chiave, "fase": "generazione", "motivo": str(ex)[:300]})
            if str(ex).startswith("soluzione diversa"):  # Mira ha risposto, ma con un'altra parola: è uno scarto vero, non un guasto
                rifiuti.append({"clues_en": None, "motivo": str(ex)[:300]})
            continue
        for l in LINGUE:
            accetta_risposte(p, l, c["lingue"][l]["accepted_answers"])
        motivo = gate(p, chiave, c)
        if not motivo:
            versioni = {PIVOT: c["clues"]}
            for l in LINGUE:
                if l == PIVOT:
                    continue
                clues = c["lingue"][l]["clues"]
                prob = filtro(p, l, clues, c["clues"], spia=c["lingue"][l]["spy_words"])
                if prob:  # la lingua che non passa la riscrive Mira dall'inglese, coi problemi trovati
                    log(f"  {v2.NOMI[l]}: " + "; ".join(x for _, x in prob)[:160] + " → riscrivo")
                    if p.id_catalogo:
                        p.per_lingua[l]["accettate"] = list(base[l])
                    clues, m = localizza(p, l, c["clues"])
                    if m:
                        motivo = f"localizzazione in {v2.NOMI[l]}: {m}"
                        break
                versioni[l] = clues
        rec["candidati"].append({"tentativo": t + 1, **{k: v for k, v in c.items() if k != "lingue"}, "motivo": motivo})
        if motivo:
            for l, forme in base.items():
                p.per_lingua[l]["accettate"] = list(forme)
            log(f"  scartato: {motivo[:200]}")
            rifiuti.append({"clues_en": c.get("clues"), "motivo": motivo[:300]})
            report(SCARTI, {"parola": chiave, "concept_id": c.get("concept_id"), "fase": "localizzazione" if motivo.startswith("localizzazione") else "gate",
                            "motivo": motivo, "clues": c.get("clues")})
            continue
        k = c["solutore"]["indovina_a"]
        log(f"  PROMOSSO: il solutore indovina all'indizio {k}")
        if p.id_catalogo:
            # L'app mostra la prima risposta. Le varianti non devono scalzare quella del catalogo.
            for x in p.per_lingua.values():
                x["accettate"] = list(dict.fromkeys([x["parola"], *x["accettate"]]))
        rec.update(scartata=False, completo=True, portata="internazionale",
                   motivoPortata="v3: solutore cieco promosso, 6 lingue senza problemi del filtro",
                   concept_id=p.id_catalogo or c.get("concept_id") or concept_id(p), target_word=c.get("target_word"), cross_lang_safe=True,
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
               motivo=f"nessun enigma valido dopo {TENTATIVI} tentativi: " + "; ".join(r["motivo"][:80] for r in rifiuti[-3:]))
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
