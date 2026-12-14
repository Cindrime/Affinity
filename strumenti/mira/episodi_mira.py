#!/usr/bin/env python3
"""Episodi Detective di Mira (14/12/2026, prompt di Andrei): un caso a 6 capitoli con un «___» per capitolo,
controllato dal codice e da Mira, tradotto in 6 lingue e mandato nella coda «Da approvare» dei casi.

Tutti i testi li scrive Mira; qui ci sono solo istruzioni e controlli. Non tocca detective_* / casi_* esistenti.

Passi per un episodio:
 1. Mira scrive l'episodio con il prompt di Andrei (episodi_config.json, testo identico, solo i segnaposto sostituiti).
 2. Filtro nel codice: 6 capitoli, un solo «___» per capitolo, risposta mai nell'hint né nel testo, caratteri estranei
    o parole incollate, almeno 3 sospettati, colpevole tra i sospettati, lunghezze che il server accetta.
 3. Verifica di Mira: orari/luoghi incoerenti non voluti, parole fuori lingua, risposte sbagliate o non italiane,
    presenza di una contraddizione verificabile. Se trova un problema l'episodio è scartato.
 4. Mira scrive per ogni capitolo un indizio vero e uno falso, il movente vero, i moventi falsi e il finale.
 5. Traduzione nelle altre 5 lingue (stessi nomi, stesso colpevole, un «___» per capitolo), con i controlli del server.
 6. Solo se tutte e 6 le lingue passano: POST /api/casi (coda «Da approvare» dei casi) e /api/casi-lingua.
Report: episodi_scarti.jsonl (perché è scartato), episodi_inviati.jsonl (inviati).

Uso:
    python3 episodi_mira.py            un episodio
    python3 episodi_mira.py --servizio  ciclo continuo, comandato dal pannello (interruttore «Episodi Detective
                                        di Mira» = funzioni.episodi_mira, tetto della coda = regola casi.tetto_coda)
"""
import json, os, re, sys, time, unicodedata, urllib.parse, urllib.request

QUI = os.path.dirname(os.path.abspath(__file__))
SERVER = os.environ.get("AFFINITY_SERVER", "https://affinity.sascau1607.workers.dev").rstrip("/")
TOKEN = os.environ.get("AFFINITY_TOKEN", "")
UA = {"User-Agent": "AllusiveMira/1.0", "content-type": "application/json"}
CONFIG_URL = "https://raw.githubusercontent.com/Cindrime/Affinity/main/strumenti/mira/episodi_config.json"
LINGUE = ["it", "en", "es", "pt", "fr", "de"]
NOMI = {"it": "Italian", "en": "English", "es": "Spanish", "pt": "Portuguese (Brazil)", "fr": "French", "de": "German"}
LETTERE = {
    "it": set("abcdefghijklmnopqrstuvwxyzàèéìíòóùú"),
    "en": set("abcdefghijklmnopqrstuvwxyz"),
    "es": set("abcdefghijklmnopqrstuvwxyzáéíóúüñ"),
    "pt": set("abcdefghijklmnopqrstuvwxyzáâãàçéêíóôõú"),
    "fr": set("abcdefghijklmnopqrstuvwxyzàâæçéèêëîïôœùûüÿ"),
    "de": set("abcdefghijklmnopqrstuvwxyzäöüß"),
}
SEGNI = set(" .,;:!?'’‘\"“”«»„‚-–—()…¿¡/%€$°+&#\n0123456789")
SCARTI = os.path.join(QUI, "episodi_scarti.jsonl")
INVIATI = os.path.join(QUI, "episodi_inviati.jsonl")


def log(msg):
    print(time.strftime("%Y-%m-%d %H:%M:%S"), msg, flush=True)


def report(f, riga):
    with open(f, "a") as fh:
        fh.write(json.dumps(dict(riga, quando=time.strftime("%Y-%m-%d %H:%M:%S")), ensure_ascii=False) + "\n")


def config():
    f = os.path.join(QUI, "episodi_config.json")
    try:
        testo = urllib.request.urlopen(urllib.request.Request(CONFIG_URL + "?t=" + str(int(time.time())), headers=UA), timeout=30).read().decode()
        c = json.loads(testo)
        if isinstance(c.get("prompt_episodio"), list) and (not os.path.exists(f) or open(f).read() != testo):
            open(f + ".tmp", "w").write(testo)
            os.replace(f + ".tmp", f)
            log("configurazione episodi aggiornata da GitHub")
    except Exception:
        pass
    return json.load(open(f))


# ---------------------------------------------------------------- Mira
def mira(cfg, prompt, sistema=None, temperatura=None, max_token=None):
    msgs = ([{"role": "system", "content": sistema}] if sistema else []) + [{"role": "user", "content": prompt}]
    corpo = {"messages": msgs, "temperature": cfg.get("temperatura", 0.8) if temperatura is None else temperatura,
             "max_tokens": max_token or cfg.get("max_token", 8000)}
    if not cfg.get("ragionamento"):
        corpo["chat_template_kwargs"] = {"enable_thinking": False}
    if cfg.get("model_name"):
        corpo["model"] = cfg["model_name"]
    for i in range(3):
        try:
            req = urllib.request.Request(cfg["base_url"], data=json.dumps(corpo).encode(), headers={"content-type": "application/json"})
            r = json.load(urllib.request.urlopen(req, timeout=1500))
            ch = r["choices"][0]
            testo = re.sub(r"<think>.*?</think>", "", ch["message"].get("content") or "", flags=re.S).strip()
            if ch.get("finish_reason") == "length" or not testo:
                raise ValueError("risposta troncata o vuota")
            return json.JSONDecoder().raw_decode(testo[testo.find("{"):])[0]
        except Exception as ex:
            if i == 2:
                raise
            log(f"  risposta non valida ({ex}), riprovo")
            corpo["temperature"] = min(1.0, corpo["temperature"] + 0.1)


# ---------------------------------------------------------------- controlli nel codice
def senza_accenti(s):
    return "".join(c for c in unicodedata.normalize("NFD", s) if unicodedata.category(c) != "Mn")


def norm(s):
    return re.sub(r"[^a-z0-9 ]", "", senza_accenti(str(s).lower())).strip()


def radice(w):
    w = norm(w)
    # parole lunghe: radice più corta (impressione → impress, così prende anche «impressa»)
    return w if len(w) <= 5 else w[:max(5, len(w) - (4 if len(w) >= 10 else 2))]


def contiene(testo, parola):
    """La parola (o la sua radice) compare nel testo, come parola intera o come inizio di parola."""
    r = radice(parola)
    if not r:
        return False
    toks = norm(testo).split()
    return any(t == norm(parola) or (len(r) >= 4 and t.startswith(r)) for t in toks)


def problemi_testo(s, l):
    p = []
    strani = sorted({c for c in str(s) if not (c.lower() in LETTERE[l] or c in SEGNI)} - {"_"})
    if strani:
        p.append("caratteri estranei: " + " ".join(strani))
    # «cheFerretti», «di.denunciare»; i marchi con la maiuscola iniziale (WhatsApp) vanno bene
    incollate = [w for w in re.findall(r"\S+", str(s)) if re.search(r"^[a-zà-ù]\S*[a-zà-ù][A-Z]", w) or re.search(r"[a-zà-ù]\.[a-zà-ù]", w)]
    if incollate:
        p.append("parole incollate: " + ", ".join(incollate[:3]))
    if l == "it":
        # «e'», «pero'», «piu'» al posto di è, però, più («po'» è giusto)
        apo = [w for w in re.findall(r"\b(\w*[aeiou])['’](?=[\s.,;:!?)»\"]|$)", str(s)) if w.lower() != "po"]
        if apo:
            p.append("accenti scritti con l'apostrofo: " + ", ".join(sorted({w + "'" for w in apo})[:5]))
    if re.search(r"(?<!_)_(?!_)|_{4,}", str(s)):
        p.append("trattino basso fuori posto")
    return p


def finestra(v):
    """«18:00–18:15» → (1080, 1095) in minuti; None se manca o non è un intervallo netto e crescente."""
    o = re.findall(r"\b([01]?\d|2[0-3])[:.]([0-5]\d)\b", str(v or ""))
    if len(o) != 2:
        return None
    a, b = (int(h) * 60 + int(m) for h, m in o)
    return (a, b) if a < b else None


def filtro_episodio(e, l="it"):
    p = []
    cap = e.get("chapters") or []
    if len(cap) != 6:
        p.append(f"servono 6 capitoli, ne ha {len(cap)}")
    sosp = [s.get("name", "").strip() for s in (e.get("suspects") or []) if isinstance(s, dict)]
    if len(sosp) < 3:
        p.append("servono almeno 3 sospettati")
    colp = ((e.get("resolution") or {}).get("culprit") or "").strip()
    if colp not in sosp:
        p.append(f"il colpevole «{colp}» non è tra i sospettati")
    if any(len(n) > 40 for n in sosp):
        p.append("nome di sospettato troppo lungo")
    if not str(e.get("title") or "").strip() or len(str(e.get("title"))) > 80:
        p.append("titolo mancante o più lungo di 80 caratteri")
    if len(str(e.get("player_intro") or "")) > 800:
        p.append("introduzione più lunga di 800 caratteri")
    # prompt del 14/12 (versione 2): finestra temporale netta e alibi/azione dichiarata per ogni sospettato
    if "time_window" in e or "claimed_alibi_or_action" in json.dumps(e.get("suspects") or [], ensure_ascii=False):
        fin = finestra(e.get("time_window"))
        if not fin:
            p.append(f"finestra temporale mancante o non nel formato HH:MM–HH:MM: «{e.get('time_window')}»")
        senza = [s.get("name") for s in (e.get("suspects") or []) if isinstance(s, dict) and not str(s.get("claimed_alibi_or_action") or "").strip()]
        if senza:
            p.append("sospettati senza alibi o azione dichiarata: " + ", ".join(map(str, senza)))
    for c in cap:
        n, t, h, a = c.get("chapter"), str(c.get("text") or ""), str(c.get("hint") or ""), str(c.get("answer") or "").strip()
        if t.count("___") != 1:
            p.append(f"capitolo {n}: {t.count('___')} segnaposto «___» invece di 1")
        if not a or len(a.split()) > 2:
            p.append(f"capitolo {n}: risposta vuota o di più di due parole")
        elif contiene(h, a):
            p.append(f"capitolo {n}: la risposta «{a}» compare nell'hint")
        elif contiene(t.replace("___", " "), a):
            p.append(f"capitolo {n}: la risposta «{a}» compare nel testo")
        for alt in c.get("accepted_answers") or []:
            alt = str(alt).strip()
            if not alt or norm(alt) == norm(a):
                continue
            na = norm(alt)
            dentro = (f" {na} " in f" {norm(t.replace('___', ' '))} " or f" {na} " in f" {norm(h)} ") if " " in na \
                else (contiene(t.replace("___", " "), alt) or contiene(h, alt))
            if dentro:
                p.append(f"capitolo {n}: la risposta accettata «{alt}» compare nel testo o nell'hint")
        if a and not all(ch.lower() in LETTERE[l] or ch in " -'" for ch in a):
            p.append(f"capitolo {n}: risposta con caratteri non della lingua")
        if len(t) > 3000 or len(h) > 200:
            p.append(f"capitolo {n}: testo o hint troppo lunghi")
        for x in problemi_testo(t, l) + problemi_testo(h, l):
            p.append(f"capitolo {n}: {x}")
    for x in problemi_testo(e.get("player_intro") or "", l) + problemi_testo(e.get("title") or "", l):
        p.append("introduzione o titolo: " + x)
    for su in e.get("suspects") or []:
        if isinstance(su, dict):
            for x in problemi_testo(" ".join(str(su.get(k) or "") for k in ("name", "role", "role_or_trait", "claimed_alibi_or_action")), l):
                p.append(f"sospettato {su.get('name')}: {x}")
    ris = e.get("resolution") or {}
    testi_ris = [str(ris.get("motive") or "")] + [str(x) for k in ("proofs", "decisive_evidence", "red_herrings", "open_threads") for x in (ris.get(k) or [])]
    for x in problemi_testo(" ".join(testi_ris), l):
        p.append("risoluzione: " + x)
    return p


# ---------------------------------------------------------------- verifica e completamento (Mira)
VERIFICA = """You are the fact-checker of the detective episodes of the word game Allusive. The episode below is written in {lingua}.
Read it carefully and check, without rewriting anything:
1. "contraddizioni_non_volute": if the episode has a "time_window", the fact must happen inside it and every time given for the fact must agree with it (check also "player_intro", the suspects' claims and the resolution: e.g. a body found before the time of death); every proof in the resolution must be stated in the chapters; times, places, recordings, objects or statements that contradict each other WITHOUT being the intended clue that exposes the culprit (for example a suspect who is in two places at once, a time given differently in two chapters, an evidence in the resolution that is not in the chapters, physically impossible facts). List each in one sentence; empty list if none.
2. "contraddizione_verificabile": the intended, checkable contradiction or limit that breaks the version of a suspect, citing the chapters; empty string if there is none.
3. "parole_fuori_lingua": words that are not {lingua} (or are misspelled/garbled), excluding proper names and common technical loanwords; empty list if none.
4. "risposte_errate": for each chapter whose "answer" does not fit the blank "___" grammatically or in meaning, does not match its hint, or is not a {lingua} word: {{"chapter": n, "motivo": "..."}}; empty list if all are right.
5. "soluzione_logica": true only if the culprit follows logically from the decisive evidence in the chapters.
6. "incoerenze_personaggi": a suspect described with the wrong gender (pronouns, agreements, beard...), or with a role/title different from the one in "suspects" (e.g. a PhD student called "doctor"); empty list if none.
7. "prove_vaghe": proofs in the resolution based on intuition, coincidence, "compatible with" or facts not shown in the chapters, instead of objective data (times, recordings, documents, objects); empty list if none.
8. "depistaggio_reale": true only if at least one red herring really points at an innocent suspect in the chapters and is later explained; false if the case rests on a single convenient clue.
9. Times: compare EVERY number of minutes and time across chapters, contradiction and proofs (e.g. a stop of 3 minutes in one place and 12 in another, a badge at 21:10 against a claim of 21:15 that is never used): list mismatches in "contraddizioni_non_volute".
Reply ONLY with JSON: {{"contraddizioni_non_volute": [], "contraddizione_verificabile": "", "parole_fuori_lingua": [], "risposte_errate": [], "soluzione_logica": true, "incoerenze_personaggi": [], "prove_vaghe": [], "depistaggio_reale": true}}"""

COMPLETA = """You are Mira. For the detective episode below (in {lingua}) write, in {lingua}:
- "indizi": for each of the 6 chapters, exactly two short clues (max 25 words each) that the player must judge: one TRUE (a fact stated or implied by that chapter, useful for the deduction) and one FALSE (plausible but contradicted by the chapters or the resolution). Never write the chapter's answer word in them.
- "movente": the culprit's real motive in one sentence (max 40 words).
- "moventi_falsi": 2 plausible but false motives of other suspects, one sentence each.
- "ruoli": for each suspect, a short role (max 70 characters), same names.
- "finale": the final explanation shown to the player (max 450 characters): who did it and which evidence proves it.
Use only facts from the episode. Reply ONLY with JSON: {{"indizi": [{{"vero": "...", "falso": "..."}} x6], "movente": "...", "moventi_falsi": ["...", "..."], "ruoli": {{"Name": "..."}}, "finale": "..."}}"""

TRADUCI = """You are Mira. Translate this detective case of the word game Allusive from Italian into {lingua}, for native {lingua} players.
- Keep EXACTLY the same suspect names ("nome") and the same "colpevole", the same number of chapters and of clues, the same facts, times and places.
- In each chapter "testo" keep exactly ONE "___" placeholder; "parola" is the {lingua} word that fills it (one word, natural in the sentence); "aiuto" describes that word without naming it or using its root; the "parola" must never appear in "testo" or "aiuto".
- Clue truth values ("vero") stay the same.
- Only {lingua} words and characters (proper names stay as they are).
{problemi}Reply ONLY with JSON with the same structure: {{"titolo": "...", "intro": "...", "sospettati": [{{"nome": "...", "ruolo": "..."}}], "colpevole": "...", "movente": "...", "moventiFalsi": ["..."], "capitoli": [{{"testo": "...", "parola": "...", "aiuto": "...", "indizi": [{{"testo": "...", "vero": true}}]}}], "finale": "..."}}"""


RIPARA = """You are Mira. The detective episode below (JSON, written in {lingua}) breaks some rules of the game. Problems found by the automatic checks:
{problemi}
Fix ONLY what is needed to solve these problems and keep everything else (plot, names, times, culprit, structure, keys) identical. Rules: every chapter "text" has exactly ONE "___" in place of one concrete word (object, document, medium, place or furniture); "answer" is that word (one or two words, in {lingua}); the answer, its plural or words with the same root never appear in that chapter's "text" (outside the blank) or "hint"; the "hint" is a short objective definition of the answer; only {lingua} words and characters, a space between words.
Reply ONLY with the corrected JSON, same schema."""


def ripara(cfg, e, p, l="it"):
    """Mira corregge da sola i problemi del filtro (14/12): meno episodi buttati per un capitolo sbagliato."""
    for _ in range(int(cfg.get("riparazioni_filtro", 2))):
        if not p:
            break
        try:
            e2 = mira(cfg, json.dumps(e, ensure_ascii=False),
                      sistema=RIPARA.format(lingua=NOMI[l], problemi="\n".join("- " + x for x in p)), temperatura=0.3)
        except Exception as ex:
            log(f"riparazione non riuscita: {ex}")
            break
        if not isinstance(e2, dict) or not e2.get("chapters"):
            break
        p2 = filtro_episodio(e2, l)
        log(f"riparazione: problemi {len(p)} -> {len(p2)}")
        if len(p2) < len(p):
            e, p = e2, p2
        else:
            break
    return e, p


PERSONAGGI = """You check the characters of a detective episode of the word game Allusive (written in {lingua}). Work step by step, only on the text below.
For EACH suspect in "suspects": find every place in "player_intro", "chapters" and "resolution" where that person is mentioned, by name OR by role (e.g. "the night guard", "the student", "the gardener").
- "genere": is the person a man or a woman according to the name and to the words used? Report every mention that uses the other gender (articles, adjectives, pronouns, endings like custode/custodia, "he has a beard" for a woman...).
- "titolo": report every mention that gives the person a role or title different from "role" (e.g. a PhD student called "the doctor", a gardener called "the guard").
Then "indizio_unico": true if the culprit is exposed by essentially ONE convenient clue (e.g. an object with the culprit's name on it) and no red herring really points at another suspect in the chapters.
Reply ONLY with JSON: {{"errori": [{{"sospettato": "...", "tipo": "genere|titolo", "dove": "...", "spiegazione": "..."}}], "indizio_unico": false}}"""


def verifica(cfg, e, l="it"):
    r = mira(cfg, json.dumps(e, ensure_ascii=False), sistema=VERIFICA.format(lingua=NOMI[l]), temperatura=0.0, max_token=3000)
    p = [f"incoerenza: {x}" for x in (r.get("contraddizioni_non_volute") or []) if str(x).strip()]
    p += [f"parola fuori lingua: {x}" for x in (r.get("parole_fuori_lingua") or []) if str(x).strip()]
    p += [f"capitolo {x.get('chapter')}: risposta errata: {x.get('motivo')}" for x in (r.get("risposte_errate") or []) if isinstance(x, dict)]
    if not str(r.get("contraddizione_verificabile") or "").strip():
        p.append("manca una contraddizione verificabile")
    if r.get("soluzione_logica") is False:
        p.append("il colpevole non segue dalle prove")
    p += [f"personaggio: {x}" for x in (r.get("incoerenze_personaggi") or []) if str(x).strip()]
    p += [f"prova vaga: {x}" for x in (r.get("prove_vaghe") or []) if str(x).strip()]
    if r.get("depistaggio_reale") is False:
        p.append("nessun depistaggio vero: il caso si regge su un solo indizio comodo")
    # controllo mirato sui personaggi (genere e ruolo di ogni sospettato, menzione per menzione)
    try:
        q = mira(cfg, json.dumps(e, ensure_ascii=False), sistema=PERSONAGGI.format(lingua=NOMI[l]), temperatura=0.0, max_token=3000)
        r["personaggi"] = q
        p += [f"personaggio {x.get('sospettato')} ({x.get('tipo')}): {x.get('dove')} — {x.get('spiegazione')}"
              for x in (q.get("errori") or []) if isinstance(x, dict)]
        if q.get("indizio_unico") is True:
            p.append("un solo indizio comodo smaschera il colpevole, senza depistaggi veri")
    except Exception as ex:
        p.append(f"controllo personaggi non riuscito: {ex}")
    return p, r


def caso_di(e, comp):
    """Formato dei casi del gioco (Raccolta.pulisciCaso del Worker)."""
    ruoli = comp.get("ruoli") or {}
    capitoli = []
    for c, ind in zip(e["chapters"], comp["indizi"]):
        capitoli.append({"testo": c["text"], "parola": str(c["answer"]).strip().lower(), "aiuto": c["hint"],
                         "indizi": [{"testo": ind["vero"], "vero": True}, {"testo": ind["falso"], "vero": False}]})
    return {"titolo": e["title"], "intro": e["player_intro"], "tema": "episodio",
            "sospettati": [{"nome": s["name"], "ruolo": str(ruoli.get(s["name"]) or s.get("role") or s.get("role_or_trait") or "")[:80]} for s in e["suspects"]],
            "colpevole": e["resolution"]["culprit"], "movente": comp.get("movente", ""), "moventiFalsi": comp.get("moventi_falsi") or [],
            "capitoli": capitoli, "finale": comp.get("finale", ""), "origine": "mira-episodi", "episode_id": e.get("episode_id"),
            "accettate": {"it": [c.get("accepted_answers") for c in e["chapters"]]}}


def completa(cfg, e, l="it"):
    comp = mira(cfg, json.dumps(e, ensure_ascii=False), sistema=COMPLETA.format(lingua=NOMI[l]), temperatura=0.4, max_token=4000)
    ind = comp.get("indizi") or []
    p = []
    if len(ind) != 6 or not all(isinstance(x, dict) and str(x.get("vero", "")).strip() and str(x.get("falso", "")).strip() for x in ind):
        p.append("indizi veri/falsi mancanti")
    else:
        for c, x in zip(e["chapters"], ind):
            for k in ("vero", "falso"):
                if contiene(x[k], c["answer"]):
                    p.append(f"capitolo {c['chapter']}: la risposta compare nell'indizio {k}")
    if not str(comp.get("movente") or "").strip() or not str(comp.get("finale") or "").strip():
        p.append("movente o finale mancanti")
    if len(str(comp.get("finale") or "")) > 500:
        p.append("finale più lungo di 500 caratteri")
    return comp, p


def controlla_traduzione(base, tr, l):
    p = []
    nomi = lambda c: sorted(str(s.get("nome", "")).strip().lower() for s in c.get("sospettati") or [])
    if nomi(base) != nomi(tr):
        p.append("sospettati diversi dall'originale")
    if str(base["colpevole"]).strip().lower() != str(tr.get("colpevole", "")).strip().lower():
        p.append("colpevole diverso dall'originale")
    cb, ct = base["capitoli"], tr.get("capitoli") or []
    if len(cb) != len(ct):
        return p + ["numero di capitoli diverso"]
    for i, (a, b) in enumerate(zip(cb, ct)):
        t, w, h = str(b.get("testo", "")), str(b.get("parola", "")).strip(), str(b.get("aiuto", ""))
        if t.count("___") != 1:
            p.append(f"capitolo {i + 1}: serve un solo ___")
        if not w or len(w.split()) > 2 or not all(ch.lower() in LETTERE[l] or ch in " -'" for ch in w):
            p.append(f"capitolo {i + 1}: parola mancante o non della lingua")
        elif contiene(h, w) or contiene(t.replace("___", " "), w):
            p.append(f"capitolo {i + 1}: la parola «{w}» compare nell'aiuto o nel testo")
        if [x.get("vero") for x in a["indizi"]] != [x.get("vero") for x in (b.get("indizi") or [])]:
            p.append(f"capitolo {i + 1}: indizi diversi dall'originale")
        for x in problemi_testo(t, l) + problemi_testo(h, l):
            p.append(f"capitolo {i + 1}: {x}")
    for x in problemi_testo(tr.get("intro", ""), l) + problemi_testo(tr.get("titolo", ""), l):
        p.append("introduzione o titolo: " + x)
    return p


def traduci(cfg, caso, l):
    base = {k: caso[k] for k in ("titolo", "intro", "sospettati", "colpevole", "movente", "moventiFalsi", "capitoli", "finale")}
    problemi = []
    for t in range(int(cfg.get("riscritture_traduzione", 3))):
        extra = ("A previous translation had these problems, fix them: " + "; ".join(problemi)[:1500] + "\n") if problemi else ""
        try:
            tr = mira(cfg, json.dumps(base, ensure_ascii=False), sistema=TRADUCI.format(lingua=NOMI[l], problemi=extra),
                      temperatura=0.3 + 0.1 * t, max_token=8000)
        except Exception as ex:
            problemi = [f"risposta non valida: {ex}"]
            continue
        problemi = controlla_traduzione(base, tr, l)
        if not problemi:
            for c in tr["capitoli"]:
                c["parola"] = str(c["parola"]).strip().lower()
            return tr, None
    return None, "; ".join(problemi)[:600]


# ---------------------------------------------------------------- server
def server(metodo, percorso, corpo=None):
    url = SERVER + percorso + ("&" if "?" in percorso else "?") + "k=" + urllib.parse.quote(TOKEN)
    req = urllib.request.Request(url, data=None if corpo is None else json.dumps(corpo, ensure_ascii=False).encode(), method=metodo, headers=UA)
    return json.load(urllib.request.urlopen(req, timeout=60))


def regola(chiave, predefinito):
    try:
        v = (json.load(urllib.request.urlopen(urllib.request.Request(SERVER + "/api/aspetto", headers=UA), timeout=30)).get("regole") or {}).get(chiave)
        return v.get("valore") if isinstance(v, dict) and "valore" in v else predefinito
    except Exception:
        return predefinito


# ---------------------------------------------------------------- un episodio
def un_episodio(cfg, tentativo_globale=0):
    ep_id = "EP_" + time.strftime("%Y%m%d_%H%M%S")
    prompt = "\n".join(cfg["prompt_episodio"])
    for a, b in (("[EP_ID]", ep_id), ("[EN o IT]", cfg.get("lingua_pivot", "IT")),
                 ("[BREVE_RIASSUNTO_O_GANCIO_PRECEDENTE]", cfg.get("gancio_precedente", "nessuno")),
                 ("[FILO_CONDUTTORE_OPZIONALE]", cfg.get("filo_conduttore", "nessuno")),
                 ("[DESCRIZIONE_BREVE]", cfg.get("gancio_precedente", "nessuno")),
                 ("[MANDANTE_O_SAGA]", cfg.get("filo_conduttore", "nessuno"))):
        prompt = prompt.replace(a, b)
    l = "it"
    for t in range(int(cfg.get("tentativi_per_episodio", 4))):
        t0 = time.time()
        try:
            e = mira(cfg, prompt, temperatura=min(1.0, cfg.get("temperatura", 0.8) + 0.05 * t))
        except Exception as ex:
            report(SCARTI, {"episode_id": ep_id, "fase": "scrittura", "motivo": str(ex)[:300]})
            continue
        p = filtro_episodio(e, l)
        if p:
            e, p = ripara(cfg, e, p, l)
        fase = "filtro"
        if not p:
            fase = "verifica"
            try:
                p, ver = verifica(cfg, e, l)
            except Exception as ex:
                p, ver = [f"verifica non riuscita: {ex}"], {}
        if not p:
            fase = "indizi"
            try:
                comp, p = completa(cfg, e, l)
            except Exception as ex:
                comp, p = {}, [f"indizi non riusciti: {ex}"]
        if p:
            log(f"{ep_id} tentativo {t + 1}: scartato ({fase}): " + "; ".join(p)[:300])
            report(SCARTI, {"episode_id": ep_id, "titolo": e.get("title"), "fase": fase, "motivo": p, "minuti": round((time.time() - t0) / 60, 1)})
            continue
        caso = caso_di(e, comp)
        traduzioni, motivo = {}, None
        for lg in LINGUE[1:]:
            tr, motivo = traduci(cfg, caso, lg)
            if motivo:
                motivo = f"traduzione in {NOMI[lg]}: {motivo}"
                break
            traduzioni[lg] = tr
        if motivo:
            log(f"{ep_id} tentativo {t + 1}: scartato: {motivo[:300]}")
            report(SCARTI, {"episode_id": ep_id, "titolo": e.get("title"), "fase": "traduzione", "motivo": motivo})
            continue
        if not TOKEN:
            log(f"{ep_id}: pronto ma senza AFFINITY_TOKEN, non inviato")
            report(INVIATI, {"episode_id": ep_id, "caso": caso, "lingue": traduzioni, "invio": None})
            return caso
        r = server("POST", "/api/casi", [caso])
        if not r.get("salvati"):
            report(SCARTI, {"episode_id": ep_id, "titolo": caso["titolo"], "fase": "invio", "motivo": f"il server non l'ha salvato: {r}"})
            continue
        cid = "caso-" + str(r["n"])
        esiti = server("POST", "/api/casi-lingua", [dict(tr, id=cid, lingua=lg) for lg, tr in traduzioni.items()])
        log(f"{ep_id}: «{caso['titolo']}» in «Da approvare» come {cid}; lingue: {esiti}")
        report(INVIATI, {"episode_id": ep_id, "id": cid, "titolo": caso["titolo"], "conta": r.get("conta"), "lingue": esiti,
                         "verifica": ver, "minuti": round((time.time() - t0) / 60, 1)})
        return r
    return None


def main():
    if "--servizio" not in sys.argv:
        un_episodio(config())
        return
    log("episodi Detective di Mira: servizio avviato")
    nuovi = 0
    while True:
        cfg = config()
        if regola("funzioni.episodi_mira", True) is False:
            time.sleep(300)
            continue
        tetto = regola("casi.tetto_coda", 20)
        try:
            tetto = int(tetto)
        except Exception:
            tetto = 20
        if nuovi >= tetto:
            log(f"coda dei casi piena ({nuovi} da approvare, tetto {tetto}): aspetto")
            time.sleep(600)
            nuovi = 0  # si ricontrolla con il prossimo invio
            continue
        try:
            r = un_episodio(cfg)
            if isinstance(r, dict) and isinstance(r.get("conta"), dict):
                nuovi = int(r["conta"].get("nuovo", 0))
        except Exception as ex:
            log(f"errore: {ex}")
        time.sleep(int(cfg.get("attesa_tra_episodi_secondi", 30)))


if __name__ == "__main__":
    main()
