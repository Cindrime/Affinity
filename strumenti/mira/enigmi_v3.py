#!/usr/bin/env python3
"""Enigmi v3 di Allusive (14/12/2026, specifica di Andrei): 5 indizi con 5 ruoli, inglese come lingua pivot,
filtro nel codice, SOLUTORE CIECO a temperatura 0, localizzazione in 6 lingue con risposte accettate.

Ogni lingua è giudicata DA SOLA (Andrei 25/12/2026): filtro e solutore cieco in ciascuna delle 6, l'inglese non è più
un cancello. L'enigma si salva con le lingue che passano e nel gioco compare solo in quelle; le altre si dicono in
lingueScartate col motivo. Si tenta comunque di completarlo (riscritture e altri_tentativi_se_incompleto).

Se una regola boccia un indizio, Mira riscrive SOLO quell'indizio. Il solutore cieco non scarta: dà la difficoltà
(indovina all'indizio 1-3 facile, 4 normale, 5 difficile, mai esperto con avviso in «Da approvare»). Nessun limite di
lunghezza, numeri e date ammessi (Andrei 25/12/2026).
Alla fine una seconda lettura di Mira controlla i fatti (V3_FATTI=0 la spegne): gli indizi falsi si riscrivono, quelli che
restano dubbi si salvano con l'avviso. V3_SCARTATI = file con gli enigmi scartati dall'admin e il motivo, per non ripeterli.

Tutti i testi li scrive Mira (il modello locale); questo file contiene solo le istruzioni e i controlli.

Uso (stesso di enigmi_v2.py, così crea_ora_mira.py li lancia uguali):
    python3 enigmi_v3.py lavoro/x.json - lavoro/x_uscita.json
    lavoro/x.json = {"parole": [voce di strumenti/enigmi_nuovi/parole_nuove.json]}

Configurazione: enigmi_v3_config.json accanto a questo file (prompt di Andrei, base_url, model_name, temperature,
tentativi, eventuali limiti di parole/caratteri). Su GitHub (main) si modifica il file e il pod lo riscarica prima di ogni lotto.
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
RISCRITTURE = cfg("riscritture_per_indizio", "V3_RISCRITTURE", "3", int)
RESE = cfg("riscritture_per_lingua", "V3_RESE", "3", int)
# lingue che devono passare perché l'enigma si salvi, e tentativi in più per completarlo se ne passano meno di 6
MIN_LINGUE = max(1, cfg("minimo_lingue", "V3_MIN_LINGUE", "1", int))
ALTRI = cfg("altri_tentativi_se_incompleto", "V3_ALTRI_TENTATIVI", "1", int)
# 0 = nessun limite di lunghezza (il blocco a 12 parole e 85 caratteri scartava troppi enigmi)
MAX_PAROLE = cfg("max_parole", "V3_MAX_PAROLE", "0", int)
MAX_CARATTERI = cfg("max_caratteri", "V3_MAX_CARATTERI", "0", int)
FATTI = os.environ.get("V3_FATTI", "1") == "1"
SCARTATI = os.environ.get("V3_SCARTATI", "")
SCARTI = os.environ.get("V3_SCARTI", "scarti_v3.jsonl")
VALIDATI = os.environ.get("V3_VALIDATI", "enigmi_v3.jsonl")
if CONFIG.get("base_url"):
    v2.URL = CONFIG["base_url"]
MODELLO = CONFIG.get("model_name") or os.environ.get("MIRA_MODELLO") or ""
# pronomi che si riferiscono alla soluzione e ne rivelano il genere grammaticale (prova UNIVERSE: lui, esso, él, dele, ihm)
PRONOMI = {"it": {"lui", "lei", "esso", "essa", "egli", "ella"}, "es": {"él", "ella"},
           "pt": {"ele", "ela", "dele", "dela", "nele", "nela"}, "fr": {"il", "elle"}, "de": {"er", "ihn", "ihm"}, "en": {"he", "she", "him", "her"}}
RUOLI = ["contrasto", "contesto", "meccanismo", "limite", "chiusura"]
RUOLI_EN = ["contrast", "context", "mechanism", "limit", "final snap, never an encyclopedic definition"]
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

LOCALIZZA = """You are Mira. Adapt this {origine} riddle of the word game Allusive into {lingua}.
- Same 5 clues, same order, same roles (contrast, context, mechanism, limit, snap), same facts and same difficulty: natural sentences for a native speaker, not word for word.
- Each clue about as long as the {origine} one{limite}, ending with a period.
- In {lingua} the answer is «{parola}»: never use it, its forms ({forme}) or words with the same root.
- Grammatical gender must not give the answer away: no pronoun referring to the answer (he, she, lui, esso, él, dele, il, elle, ihm...); prefer impersonal sentences or generic subjects.
- Only words and characters of {lingua}: no {estranee} foreign words.
- accepted_answers: what a {lingua} player may type for the same concept: the word, its plural (for German also the case forms) and at most 3 strict synonyms in common use. No broader or different words.
If problems is given, a previous version had those problems: fix them.
Reply ONLY with JSON: {{"clues": ["...", "...", "...", "...", "..."], "accepted_answers": ["..."]}}"""

RISCRIVI = """You are Mira. In this {lingua} riddle of the word game Allusive one clue breaks the rules: rewrite ONLY that clue in {lingua}.
- The answer is «{parola}»: never use it, its forms ({forme}), its translations or words with the same root.
- Keep the role of the clue ({ruolo}) and the same difficulty. Keep its idea if you can, otherwise use another true fact that the other clues do not say.
- One natural sentence{limite}, ending with a period, only words and characters of {lingua}. Numbers and dates are allowed.
- Names of places or people and formulas only in clues 4 and 5. No pronoun or participle that reveals the grammatical gender of the answer.
{vietate}Fix every point listed in problems.
Reply ONLY with JSON: {{"clue": "..."}}"""

VERIFICA = """You are the fact checker of the word game Allusive. You receive the answer and the 5 clues of a riddle in several languages. Read every clue as a claim about the answer and check whether it is TRUE.
- Check numbers, dates, places, names, materials, functions and "never/always/only" statements with special care.
- A metaphor or an image is fine if it fits the answer. Vague clues are fine. Style, difficulty and grammar are not your job.
- Report a clue only if it is false, or if it contains a number or a date that you are not sure is right. Never report matters of taste.
Reply ONLY with JSON: {"false_clues": [{"lang": "it", "clue": 1, "reason": "what is wrong and the correct fact, one short sentence in Italian"}]}. If everything is true: {"false_clues": []}."""

# Cosa cambiare per ogni motivo con cui l'admin scarta un enigma in «Da approvare»
MOTIVI_SCARTO = {
    "facile": "TROPPO FACILI (i primi indizi facevano già capire la parola: tienili più larghi, veri per molte risposte)",
    "sbagliato": "SBAGLIATI (dicevano cose false o imprecise: usa solo fatti certi)",
    "brutto": "BRUTTI (frasi piatte, generiche o goffe: cerca immagini concrete, sorprendenti e ben scritte)",
    "altro": "SCARTATI PER ALTRI MOTIVI",
}


def limite():
    voci = ([f"{MAX_PAROLE} words"] if MAX_PAROLE else []) + ([f"{MAX_CARATTERI} characters"] if MAX_CARATTERI else [])
    return ", at most " + " and ".join(voci) if voci else ""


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
    (parola o radice negli indizi, nomi propri presto, caratteri, acrostico) più: eventuale limite di lunghezza
    della configurazione, pronomi che rivelano il genere, parole-spia nell'indizio 5,
    lunghezza equilibrata con la lingua di partenza (en), nessuna parola inglese rimasta."""
    if len(clues) != 5 or not all(isinstance(c, str) and c.strip() for c in clues):
        return [(None, f"servono esattamente 5 indizi, ne ha {len(clues)}")]
    per_indizio, generali = v2.controlli_auto(p, l, clues)
    out = [(i, x) for i, xs in sorted(per_indizio.items()) for x in xs] + [(None, g) for g in generali]
    out = [(i, x) for i, x in out if not str(x).startswith("troppo lungo")]  # qui vale solo il limite della configurazione
    for i, c in enumerate(clues):
        if (MAX_PAROLE and n_parole(c) > MAX_PAROLE) or (MAX_CARATTERI and len(c) > MAX_CARATTERI):
            out.append((i, f"troppo lungo: {n_parole(c)} parole e {len(c)} caratteri (massimo {MAX_PAROLE or 'libero'} e {MAX_CARATTERI or 'libero'})"))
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
                out.append((i, f"squilibrato: {a} parole contro {b} nella lingua di partenza"))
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
def parola_pivot(p):
    """La parola inglese; se il concetto in inglese non ha una parola, la prima lingua che ce l'ha."""
    return p.per_lingua[PIVOT]["parola"] or next(x["parola"] for x in p.per_lingua.values() if x["parola"])


def concept_id(p):
    if getattr(p, "id_catalogo", None):
        return p.id_catalogo
    return (re.sub(r"[^A-Z0-9]+", "_", v2.senza_accenti(parola_pivot(p)).upper()).strip("_") or "X")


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


def lezioni():
    """In coda al prompt, gli ultimi enigmi scartati dall'admin col motivo (due esempi per motivo): Mira non li ripete."""
    try:
        if not SCARTATI:
            return ""
        with open(SCARTATI) as fh:
            scartati = json.load(fh)
    except Exception:
        return ""
    righe = []
    for tipo, spiega in MOTIVI_SCARTO.items():
        simili = [x for x in scartati if x.get("tipo") == tipo and isinstance(x.get("indizi"), list)]
        if simili:
            righe.append(f"- {spiega}: {len(simili)} di recente. Esempi da non imitare: " + "; ".join(
                f"«{x.get('parola')}» " + json.dumps([str(i)[:200] for i in x["indizi"][:5]], ensure_ascii=False)
                + (f" (nota: {x['nota'][:150]})" if x.get("nota") else "") for x in simili[-2:]))
    return "\n\nENIGMI SCARTATI DI RECENTE DA CHI LI APPROVA (impara dal motivo, non riusarne gli indizi):\n" + "\n".join(righe) if righe else ""


def genera(p, temperatura, rifiuti):
    """Prompt di Andrei (14/12) con il senso in coda solo per le schede che lo specificano.
    I tentativi successivi cambiano solo la temperatura (il testo del prompt non si tocca)."""
    prompt = GENERA.replace("[PAROLA_IN_INGLESE]", parola_pivot(p).upper()).replace("[CONCEPT_ID]", concept_id(p))
    if getattr(p, "significato", None):
        # Solo le nuove schede forniscono il senso per disambiguare l'inglese.
        # Il solutore cieco continua a ricevere esclusivamente gli indizi.
        parole = {l: p.per_lingua[l]["parola"] for l in LINGUE if p.per_lingua[l]["parola"]}
        prompt += "\nMantieni questo significato e le soluzioni indicate in ciascuna lingua. " + json.dumps(
            {"significato": p.significato, "parole": parole}, ensure_ascii=False)
    # V3_FEEDBACK=1 (prova B300 14/12): ai tentativi successivi Mira vede perché i precedenti sono stati scartati
    # (prima cambiava solo la temperatura e ripeteva gli stessi errori). Il prompt di Andrei resta identico, si aggiunge in coda.
    if FEEDBACK and rifiuti:
        prompt += "\n\nTENTATIVI PRECEDENTI SCARTATI DAI CONTROLLI (scrivi un enigma nuovo che non ripeta questi errori):\n" + "\n".join(
            f"- indizi: {json.dumps(x.get('clues_en'), ensure_ascii=False)} → scartato perché: {x.get('motivo')}" for x in rifiuti[-FEEDBACK_N:])
    prompt += lezioni()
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
        diversa = False
        if getattr(p, "id_catalogo", None):
            # Una nuova scheda ha le soluzioni vincolate: se Mira cambia parola in una lingua, quella lingua non vale.
            target = str(x.get("target_word") or "").strip().casefold().replace("’", "'")
            diversa = target != p.per_lingua[l]["parola"].casefold().replace("’", "'")
        c["lingue"][l] = {"soluzione_diversa": diversa, "clues": [str(y).strip() for y in (x.get("clues") or [])],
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


def giudica(p, l, clues, partenza=None, spia=None):
    """Una lingua da sola: filtro (con riscrittura dei soli indizi bocciati), poi il solutore cieco, che misura la
    difficoltà e non scarta. Torna (indizi, None se passa o il motivo, esito del solutore)."""
    clues, prob = ripara(p, l, clues, partenza, spia)
    if prob:
        return clues, "filtro: " + in_parole(prob), None
    k, risposte = solutore(p, l, clues)
    return clues, None, {"indovina_a": k, "risposte": risposte}


def in_parole(prob):
    return "; ".join((f"indizio {i + 1}: " if i is not None else "") + x for i, x in prob)


def ripara(p, l, clues, partenza=None, spia=None):
    """Se una regola boccia un indizio, Mira riscrive solo quello (RISCRITTURE giri), gli altri restano identici.
    Torna (indizi, problemi rimasti)."""
    clues = list(clues)
    prob = filtro(p, l, clues, partenza, spia=spia)
    for giro in range(RISCRITTURE):
        if not prob or len(clues) != 5 or not all(isinstance(c, str) and c.strip() for c in clues):
            break
        per_indizio = {}
        for i, x in prob:
            if i is None:  # acrostico: basta cambiare l'indizio da cui comincia
                i = max(0, v2.norm("".join(c.strip()[:1] for c in clues)).find(v2.norm(p.per_lingua[l]["parola"])[:3]))
                x += ": fai cominciare l'indizio con un'altra lettera"
            per_indizio.setdefault(i, []).append(x)
        for i, problemi in sorted(per_indizio.items()):
            log(f"  {v2.NOMI[l]}: riscrivo solo l'indizio {i + 1} ({'; '.join(problemi)[:120]})")
            clues[i] = riscrivi(p, l, clues, i, problemi, spia, giro)
        prob = filtro(p, l, clues, partenza, spia=spia)
    return clues, prob


def riscrivi(p, l, clues, i, problemi, spia, giro):
    vietate = f"- In this last clue never use these words that give the answer away: {', '.join(spia)}.\n" if i == 4 and spia else ""
    sistema = RISCRIVI.format(lingua=NOMI_EN[l], parola=p.per_lingua[l]["parola"], forme=", ".join(p.accettate(l)),
                              ruolo=RUOLI_EN[i], limite=limite(), vietate=vietate)
    try:
        r = v2.chiama(sistema, json.dumps({"clues": clues, "rewrite_clue": i + 1, "problems": problemi}, ensure_ascii=False),
                      temperatura=0.4 + 0.2 * giro)
        nuovo = r.get("clue")
        return nuovo.strip() if isinstance(nuovo, str) and nuovo.strip() else clues[i]
    except ValueError as ex:
        log(f"  indizio {i + 1} illeggibile: {ex}")
        return clues[i]


def difficolta(esiti):
    """Dal solutore: indovina all'indizio 1-3 facile, 4 normale, 5 difficile, mai esperto. Con più lingue vale quella di mezzo."""
    k = sorted(x["indovina_a"] or 6 for x in esiti.values())[(len(esiti) - 1) // 2]
    return "easy" if k <= 3 else {4: "normal", 5: "hard"}.get(k, "expert")


def giudica_tutte(p, c, base):
    """Giudica ogni lingua di un tentativo. Quelle che non passano le riscrive Mira da una lingua buona (l'inglese se c'è)
    e si rigiudicano. Torna {"versioni": {l: indizi}, "solutore": {l: esito}, "scartate": {l: motivo}}."""
    versioni, esiti, scartate = {}, {}, {}
    ordine = [PIVOT] + [l for l in LINGUE if l != PIVOT]  # prima l'inglese: se passa fa da misura per le lunghezze
    for l in ordine:
        x = c["lingue"][l]
        if not p.per_lingua[l]["parola"]:
            scartate[l] = "manca la parola in questa lingua"
        elif x["soluzione_diversa"]:
            scartate[l] = "soluzione diversa dal catalogo"
        else:
            clues, m, esiti[l] = giudica(p, l, x["clues"], versioni.get(PIVOT) if l != PIVOT else None, x["spy_words"])
            if m:
                scartate[l] = m
            else:
                versioni[l] = clues
    if versioni:
        partenza = next(l for l in ordine if l in versioni)
        for l in [l for l in ordine if l in scartate and p.per_lingua[l]["parola"]]:
            log(f"  {v2.NOMI[l]}: {scartate[l][:160]} → riscrivo")
            prima = list(p.per_lingua[l]["accettate"])
            p.per_lingua[l]["accettate"] = list(base[l])
            clues, m = localizza(p, l, versioni[partenza], partenza, scartate[l])
            if not m:
                clues, m, esiti[l] = giudica(p, l, clues, versioni[partenza])
            if m:
                p.per_lingua[l]["accettate"] = prima
                scartate[l] = m
            else:
                versioni[l] = clues
                del scartate[l]
    return {"versioni": versioni, "solutore": {l: x for l, x in esiti.items() if x}, "scartate": scartate}


# ---------------------------------------------------------------- controllo dei fatti
def leggi_fatti(p, versioni):
    """Seconda lettura, con ragionamento: {lingua: {indice: perché è falso}}. Solleva l'errore se Mira non risponde."""
    r = v2.chiama(VERIFICA, json.dumps({l: {"answer": p.per_lingua[l]["parola"], "clues": c} for l, c in versioni.items()}, ensure_ascii=False),
                  pensa=True, temperatura=0.1)
    if not isinstance(r.get("false_clues"), list):
        raise ValueError("manca false_clues")
    falsi = {}
    for x in r["false_clues"]:
        try:
            l, i = str(x["lang"]).lower(), int(x["clue"]) - 1
        except (KeyError, TypeError, ValueError):
            continue
        if l in versioni and 0 <= i < 5:
            falsi.setdefault(l, {})[i] = str(x.get("reason") or "fatto da verificare")[:240]
    return falsi


def controlla_fatti(p, versioni, esiti):
    """Riscrive gli indizi falsi e rilegge; quelli ancora dubbi si segnalano in «Da approvare», non si butta niente.
    Cambia versioni ed esiti del solutore. Torna (fatti dubbi rimasti, controllo riuscito)."""
    falsi = {}
    try:
        for giro in range(3):
            falsi = leggi_fatti(p, versioni)
            if not falsi or giro == 2:
                break
            for l, voci in falsi.items():
                clues = list(versioni[l])
                for i, perche in voci.items():
                    log(f"  {v2.NOMI[l]}: indizio {i + 1} falso ({perche[:120]}), riscrivo")
                    clues[i] = riscrivi(p, l, clues, i, ["the clue is false: " + perche], p.spia.get(l), giro)
                clues, prob = ripara(p, l, clues, None, p.spia.get(l))
                if not prob and clues != versioni[l]:  # se la riscrittura rompe una regola resta il testo di prima, con l'avviso
                    k, risposte = solutore(p, l, clues)
                    versioni[l], esiti[l] = clues, {"indovina_a": k, "risposte": risposte}
        return falsi, True
    except Exception as ex:
        log(f"  controllo dei fatti non riuscito: {ex}")
        return falsi, False


# ---------------------------------------------------------------- localizzazione
def localizza(p, l, testi, partenza=PIVOT, motivo=None):
    """Riscrive in l gli indizi di una lingua già promossa. motivo = perché la prima versione in l non è passata."""
    problemi = [motivo] if motivo else []
    chiave = "english_clues" if partenza == PIVOT else "clues"
    for t in range(RESE):
        utente = {chiave: testi, **({"problems": problemi} if problemi else {})}
        try:
            r = v2.chiama(LOCALIZZA.format(lingua=NOMI_EN[l], origine=NOMI_EN[partenza],
                                           estranee="English or other" if l != PIVOT else "", parola=p.per_lingua[l]["parola"], forme=", ".join(p.accettate(l)),
                                           limite=limite()),
                          json.dumps(utente, ensure_ascii=False), temperatura=0.3 + 0.2 * t)
        except ValueError as ex:
            problemi = [f"risposta illeggibile: {ex}"]
            continue
        clues = [str(x).strip() for x in (r.get("clues") or [])]
        extra = [str(x).strip() for x in (r.get("accepted_answers") or [])
                 if str(x).strip() and " " not in str(x).strip() and v2.alfabeto_ok(str(x).strip(), l)][:6]
        prima = list(p.per_lingua[l]["accettate"])
        p.per_lingua[l]["accettate"] = sorted(set(prima) | set(extra))
        clues, prob = ripara(p, l, clues, testi)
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
    p.spia = parole_spia(p)
    rec["parole_spia"] = p.spia
    # Le risposte aggiunte da Mira appartengono al singolo tentativo.
    base = {l: list(p.accettate(l)) for l in LINGUE}
    possibili = [l for l in LINGUE if p.per_lingua[l]["parola"]]
    rifiuti, migliore, rimasti = [], None, TENTATIVI
    t = -1
    while rimasti > 0:
        t += 1; rimasti -= 1
        log(f"{chiave}: Mira scrive l'enigma in 6 lingue (tentativo {t + 1})")
        try:
            c = genera(p, min(1.0, TEMPERATURA + AUMENTO_TEMP * t), rifiuti)
        except Exception as ex:
            log(f"  generazione fallita: {ex}")
            report(SCARTI, {"parola": chiave, "fase": "generazione", "motivo": str(ex)[:300]})
            continue
        for l in LINGUE:
            p.per_lingua[l]["accettate"] = list(base[l])
        for l in possibili:
            if not c["lingue"][l]["soluzione_diversa"]:
                accetta_risposte(p, l, c["lingue"][l]["accepted_answers"])
        g = giudica_tutte(p, c, base)
        buone = [l for l in LINGUE if l in g["versioni"]]
        motivo = "; ".join(f"{v2.NOMI[l]}: {m}" for l, m in g["scartate"].items()) or None
        rec["candidati"].append({"tentativo": t + 1, **{k: v for k, v in c.items() if k != "lingue"}, "lingue": buone,
                                 "solutore": g["solutore"], "motivo": motivo})
        if motivo:
            log(f"  passa in {len(buone)} lingue ({', '.join(buone) or 'nessuna'}); fuori: {motivo[:200]}")
            rifiuti.append({"clues_en": c.get("clues"), "motivo": motivo[:300]})
            report(SCARTI, {"parola": chiave, "concept_id": c.get("concept_id"), "fase": "lingue", "passa": buone,
                            "motivo": motivo, "clues": c.get("clues")})
        if len(buone) >= MIN_LINGUE and (not migliore or len(buone) > len(migliore["versioni"])):
            migliore = {**g, "c": c, "parole": {l: {"parola": p.per_lingua[l]["parola"], "accettate": list(p.accettate(l))} for l in buone}}
        if migliore:
            if len(migliore["versioni"]) == len(possibili):
                break
            rimasti = min(rimasti, ALTRI - sum(1 for x in rec["candidati"] if len(x["lingue"]) >= MIN_LINGUE) + 1)
    if not migliore:
        rec.update(scartata=True, completo=False,
                   motivo=f"nessuna lingua valida dopo {TENTATIVI} tentativi: " + "; ".join(r["motivo"][:80] for r in rifiuti[-3:]))
        return chiave, rec
    c, buone = migliore["c"], [l for l in LINGUE if l in migliore["versioni"]]
    for l in buone:  # le risposte accettate del tentativo scelto servono alle riscritture
        p.per_lingua[l]["accettate"] = migliore["parole"][l]["accettate"]
    dubbi, letti = controlla_fatti(p, migliore["versioni"], migliore["solutore"]) if FATTI else ({}, None)
    solutore_a = {l: migliore["solutore"][l]["indovina_a"] for l in buone}
    livello = difficolta({l: migliore["solutore"][l] for l in buone})
    log(f"  PROMOSSO in {len(buone)} lingue su 6 ({', '.join(buone)}), difficoltà {livello}: indizio a cui il solutore indovina {solutore_a}")
    for l in buone:
        x = migliore["parole"][l]
        # L'app mostra la prima risposta. Le varianti (il plurale) non devono scalzare la parola giusta.
        x["accettate"] = list(dict.fromkeys([x["parola"], *x["accettate"]]))
    rec.update(scartata=False, completo=len(buone) == len(LINGUE), portata="internazionale",
               motivoPortata=f"v3: regole superate in {len(buone)} lingue su 6, ognuna giudicata da sola",
               concept_id=p.id_catalogo or c.get("concept_id") or concept_id(p), target_word=c.get("target_word"),
               cross_lang_safe=c.get("cross_lang_safe") is True, paradox_or_angle=c.get("paradox_or_angle"), solutore=solutore_a, fatti_dubbi=dubbi, fatti_letti=letti,
               difficolta=livello, parola_it=p.per_lingua["it"]["parola"],
               lingue_scartate={l: m[:300] for l, m in migliore["scartate"].items()}, parole_per_lingua=migliore["parole"],
               versioni={l: {"indizi": migliore["versioni"][l], "tipi": ["fatto"] * 5, "ruoli": RUOLI} for l in buone})
    for l in buone:
        try:
            rec["versioni"][l]["spiegazioni"] = v2.spiegazioni(p, l, migliore["versioni"][l], ["fatto"] * 5)
        except Exception as ex:
            log(f"  spiegazioni {l}: {ex}")
    return chiave, rec


def per_la_coda(chiave, rec):
    """Formato della coda «Da approvare» (POST /api/enigmi-add), uguale a enigmi_v2 + campi della specifica v3.
    solutore = {lingua: indizio a cui il solutore indovina, null se mai}: il pannello avvisa sui null (eco/semaforo.js)."""
    lingue = {l: {"accettate": rec["parole_per_lingua"][l]["accettate"], "indizi": v["indizi"], "tipi": v["tipi"],
                  "ritraduzioni": [""] * 5, "spiegazioni": v.get("spiegazioni") or []}
              for l, v in rec["versioni"].items()}
    e = {"id": "mira-v3-" + chiave.replace(" ", "-"), "parola": chiave, "difficolta": rec["difficolta"], "difficolta_mira": rec["difficolta"],
         "categoria": rec.get("categoria") or "?", "temi": rec.get("temi") or [], "portata": "internazionale",
         "motivoPortata": rec["motivoPortata"], "origine": "mira-v2", "lingue": lingue}
    base = next(l for l in LINGUE if l in lingue)  # l'italiano se c'è, altrimenti la prima lingua che è passata
    if base != "it":  # il gioco legge «lingua»: è quella in cui sono scritti parola e indizi in cima alla scheda
        e["parola"] = rec["parole_per_lingua"][base]["parola"].lower()
    q = v2.per_la_coda(e, base)
    if base != "it":
        q["lingua"] = base
        if rec.get("parola_it"):
            q["parolaIt"] = rec["parola_it"]
    if rec.get("lingue_scartate"):
        q["lingueScartate"] = rec["lingue_scartate"]
    if rec.get("fatti_dubbi"):
        q["fattiDubbi"] = rec["fatti_dubbi"]
    if rec.get("fatti_letti") is not None:
        q["fattiLetti"] = rec["fatti_letti"]
    q.update(pipeline="v3", concept_id=rec.get("concept_id"), target_word=rec.get("target_word"), cross_lang_safe=rec["cross_lang_safe"],
             paradox_or_angle=rec.get("paradox_or_angle"), ruoli=RUOLI, solutore=rec["solutore"], accepted_answers={l: x["accettate"] for l, x in lingue.items()})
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
