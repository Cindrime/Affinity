#!/usr/bin/env python3
"""Traduzione inglese di un caso Detective già scritto in italiano (dopo detective_v4).
Mira traduce un pezzo alla volta; la parola nascosta inglese compare una sola volta e diventa ___;
ogni capitolo viene ritradotto in italiano e confrontato con l'originale; le parole inesistenti si correggono.
Uso: python3 detective_en.py detective_v4_avanzamento.json [indice_tentativo] > (scrive caso_en.json e caso_en.md)
"""
import json, re, sys
import detective_v3 as v3
from detective_v3 import mira, STRANI
try:
    import correttore as lt
except Exception:
    lt = None

TRAD = """Translate this passage of a detective game from Italian into natural, correct English for players. Same facts, same names,
same times, nothing added or removed. Keep people's names as they are.
GLOSSARY — always use exactly these English terms for these Italian terms (same spelling every time):
%s%s
Reply only with the translated text."""

TERMINI = """Elenca i termini ricorrenti di questo giallo che vanno tradotti sempre allo stesso modo: nomi di luoghi, edifici, barche,
ruoli e mestieri, oggetti chiave delle prove (massimo 30). Per ciascuno dai la traduzione inglese più naturale e corretta
(es. «battitore» d'asta = «auctioneer», non «batter»; un luogo con nome proprio si traduce in modo chiaro e sempre uguale).
I nomi delle persone non vanno nell'elenco. Rispondi SOLO con JSON: {"glossario": {"termine italiano": "English term"}}"""

CORREZIONI_EN = """You are a careful English proofreader. Find ONLY real errors: grammar, wrong words, misspellings, non-English words,
and glossary terms not used as required. Do not touch style or correct wording.
GLOSSARY to enforce: %s
For each error copy EXACTLY the wrong piece (2-6 words, identical to the text) and give the corrected piece.
If there are no errors return an empty list. Reply ONLY with JSON: {"corrections": [{"wrong": "", "right": ""}]}"""

PAROLA_EN = """The Italian hidden word of a chapter is «%s» (hint: «%s»), used in this sentence: «%s».
Give the single most common English noun for the same object in that context (singular, lowercase), and translate the hint
(max 6 words, it must not contain the word or its root). Reply ONLY with JSON: {"word":"","hint":""}"""

EQUIV = """Confronta il testo inglese con l'originale italiano. Ci sono differenze di contenuto (fatti, orari, nomi, indizi in più,
in meno o cambiati)? Ignora le differenze di stile. Rispondi SOLO con JSON: {"equivalenti": true/false, "differenze": ["..."]}"""

CORREGGI_EN = """Correct ONLY the problems listed below in this English passage, changing nothing else (same facts, same names).
Problems: %s
Reply only with the corrected text."""

LESSICO = set()
try:
    LESSICO.update(w.strip().lower() for w in open("lessico_eng.txt") if w.strip())
except OSError:
    pass


def strane(testo):
    if not LESSICO:
        return []
    out = []
    for m in re.finditer(r"[A-Za-z]+", testo):
        w = m.group(0)
        if w[0].isupper() or len(w) < 4:
            continue
        lw = w.lower()
        if lw not in LESSICO and lw.rstrip("s") not in LESSICO and lw.rstrip("ed") not in LESSICO and lw not in out:
            out.append(lw)
    return out


def conta(testo, w):
    t = testo.lower()
    es = len(re.findall(r"(?<![a-z])" + re.escape(w) + r"(?![a-z])", t))
    altre = len(re.findall(r"(?<![a-z])" + re.escape(w) + r"(s|es)(?![a-z])", t))
    return es, altre


GLOSSARIO = {}


def testo_glossario():
    return "\n".join("- %s = %s" % (k, v) for k, v in GLOSSARIO.items()) or "- (none)"


def lunghezza_ok(it, en):
    a, b = len(it), len(en)
    return b > 0 and (b <= 2.0 * a + 40) and (b >= 0.5 * a - 10) and "\n#" not in en and not en.startswith("#")


TOGLI_EN = """In this sentence replace the word "%s" (and its plural) with a natural synonym, pronoun or paraphrase,
changing nothing else and adding nothing. Reply only with the sentence."""


def una_volta_en(testo, word, indizi):
    if not word or conta(testo, word) == (1, 0):
        return testo
    frasi = re.split(r"(?<=[.!?])\s+", testo)
    con = [f for f in frasi if sum(conta(f, word)) > 0]
    if not con:
        return testo
    def vic(f):
        pf = set(re.findall(r"[a-z]{4,}", f.lower()))
        return max((len(pf & set(re.findall(r"[a-z]{4,}", i.lower()))) for i in indizi), default=0)
    chiave = max(con, key=vic)
    for f in con:
        if f != chiave:
            for _ in range(2):
                n = mira(TOGLI_EN % word, f, testo=True).strip()
                if sum(conta(n, word)) == 0 and 0.6 <= len(n) / max(1, len(f)) <= 1.6:
                    testo = testo.replace(f, n, 1)
                    break
    return testo


def traduci(testo, nota=""):
    out = ""
    for _ in range(3):
        out = mira(TRAD % (testo_glossario(), nota), testo, testo=True).strip()
        if lunghezza_ok(testo, out):
            return out
        nota = nota + " Translate ONLY the given text, nothing else, with a similar length."
    return out if lunghezza_ok(testo, out) else ""


def manca_glossario(it, en):
    """Termini del glossario presenti nell'italiano ma tradotti in modo diverso nell'inglese."""
    return [(k, v) for k, v in GLOSSARIO.items() if k.lower() in it.lower() and v.lower() not in en.lower()]


def rifinisci_en(testo, word, registro):
    """Correzioni minime in inglese: prima LanguageTool (se c'è), poi Mira; si cambia solo il pezzo sbagliato."""
    for giro in range(3):
        coppie = []
        if lt and lt.disponibile():
            for e in lt.controlla(testo, "en", ignora=list(GLOSSARIO.values())):
                if e["suggerimenti"]:
                    a = testo[e["offset"]:e["offset"] + e["lunghezza"]]
                    coppie.append((a, e["suggerimenti"][0], "LanguageTool: " + e["messaggio"]))
        r = mira(CORREZIONI_EN % testo_glossario(), testo, pensa=True).get("corrections", []) or []
        coppie += [(str(c.get("wrong", "")), str(c.get("right", "")), "Mira") for c in r]
        fatte = []
        termini = [v.lower() for v in GLOSSARIO.values()]
        for a, b, chi in coppie:
            if not a or not b or a == b or testo.count(a) != 1 or len(b.split()) > len(a.split()) + 3 or STRANI.search(b):
                continue
            if [t for t in termini if t in a.lower()] != [t for t in termini if t in b.lower()]:
                continue   # cambierebbe un termine fisso (es. «takings register» → «takings bag»)
            if word and re.search(r"(?i)(?<![a-z])" + re.escape(word) + r"(es|s)?(?![a-z])", b) and not re.search(r"(?i)(?<![a-z])" + re.escape(word) + r"(?![a-z])", a):
                continue
            testo = testo.replace(a, b)
            fatte.append([a, b, chi])
        registro.append({"giro": giro + 1, "correzioni": fatte})
        if not fatte:
            break
    return testo


def main():
    log = json.load(open(sys.argv[1]))
    rec = log["tentativi"][int(sys.argv[2]) if len(sys.argv) > 2 else -1]
    g = rec["caso_gioco"]
    tutto_it = " ".join([g["intro"]] + [c["testo"] for c in g["capitoli"]] + [i["testo"] for c in g["capitoli"] for i in c["indizi"]])
    base = rec.get("base", {})
    spunti = {"luoghi": base.get("luoghi"), "ruoli": [s.get("ruolo") for s in base.get("sospettati", [])] + [(base.get("vittima") or {}).get("ruolo")]}
    GLOSSARIO.update({k: v for k, v in (mira(TERMINI, json.dumps({"spunti": spunti, "testo": tutto_it[:12000]}, ensure_ascii=False), pensa=True).get("glossario", {}) or {}).items()
                      if isinstance(k, str) and isinstance(v, str) and k.strip() and v.strip()})
    if lt:
        lt.accendi()
    out = {"titolo": traduci(g["titolo"]) or g["titolo"], "intro": traduci(g["intro"]),
           "sospettati": [{"nome": s["nome"], "ruolo": traduci(s["ruolo"])} for s in g["sospettati"]],
           "colpevole": g["colpevole"], "movente": traduci(g["movente"]),
           "moventiFalsi": [traduci(m) for m in g["moventiFalsi"]], "finale": traduci(g["finale"]), "capitoli": []}
    esiti = []
    for k, cap in enumerate(g["capitoli"]):
        it_pieno = cap["testo"].replace("___", cap["parola"]) if cap.get("parola") else cap["testo"]
        word, hint = None, ""
        if cap.get("parola"):
            frase = next((f for f in re.split(r"(?<=[.!?…])\s+", cap["testo"]) if "___" in f), "").replace("___", cap["parola"])
            pe = mira(PAROLA_EN % (cap["parola"], cap.get("aiuto", ""), frase), "")
            word, hint = str(pe.get("word", "")).strip().lower(), str(pe.get("hint", "")).strip()
        testo, nota = "", ""
        for _ in range(3):
            regola = (' The English word "%s" must appear EXACTLY ONCE, where the Italian «%s» is, and nowhere else (not even in plural).' % (word, cap["parola"])) if word else ""
            testo = traduci(it_pieno, regola + nota)
            ok_parola = (not word) or conta(testo, word) == (1, 0)
            sbagli = strane(testo) + (["non-Latin characters"] if STRANI.search(testo) else [])
            if ok_parola and not sbagli:
                break
            if ok_parola and sbagli:
                testo2 = mira(CORREGGI_EN % ("non-existent or misspelled words: " + ", ".join(sbagli)), testo, testo=True).strip()
                if (not word) or conta(testo2, word) == (1, 0):
                    testo = testo2
                    break
            nota = " Previous attempt was wrong: " + ("the word appeared %s times. " % (conta(testo, word),) if word and not ok_parola else "") + ("misspelled: " + ", ".join(sbagli) if sbagli else "")
        mancanti = manca_glossario(it_pieno, testo)
        if mancanti:
            corr = mira(CORREGGI_EN % ("use the glossary terms: " + "; ".join("%s = %s" % m for m in mancanti)), testo, testo=True).strip()
            if (not word) or conta(corr, word) == (1, 0):
                testo = corr
        registro = []
        testo = rifinisci_en(testo, word, registro)
        testo = una_volta_en(testo, word, [traduci(i["testo"]) for i in cap["indizi"] if i.get("vero")] or [""])
        eq = mira(EQUIV, json.dumps({"italiano": it_pieno, "inglese": testo}, ensure_ascii=False), pensa=True)
        if not eq.get("equivalenti") and eq.get("differenze"):
            corr = mira(CORREGGI_EN % ("differences from the Italian original: " + "; ".join(eq["differenze"])), testo, testo=True).strip()
            corr = una_volta_en(corr, word, [""])
            if ((not word) or conta(corr, word) == (1, 0)) and lunghezza_ok(it_pieno, corr):
                testo = rifinisci_en(corr, word, registro)
                eq = mira(EQUIV, json.dumps({"italiano": it_pieno, "inglese": testo}, ensure_ascii=False), pensa=True)
        buco = re.sub(r"(?i)(?<![a-z])" + re.escape(word) + r"(?![a-z])", "___", testo, count=1) if word else testo
        out["capitoli"].append({"testo": buco, "parola": word, "aiuto": hint,
                                "indizi": [{"testo": traduci(i["testo"]), "vero": i["vero"]} for i in cap["indizi"]]})
        esiti.append({"capitolo": k + 1, "parola": word, "una_volta": (not word) or conta(testo, word) == (1, 0),
                      "parole_strane": strane(testo), "equivalenza": eq, "glossario_mancante": manca_glossario(it_pieno, testo),
                      "rifinitura": registro,
                      "errori_languagetool": [e["parola"] for e in lt.controlla(testo, "en", list(GLOSSARIO.values()))] if lt and lt.disponibile() else None})
    out["intro"] = rifinisci_en(out["intro"], None, [])
    out["intro_parole_strane"] = strane(out["intro"])
    out["glossario"] = GLOSSARIO
    if lt:
        lt.spegni()
    json.dump({"caso_en": out, "esiti": esiti}, open("caso_en.json", "w"), ensure_ascii=False, indent=1)
    L = ["# " + out["titolo"], "", out["intro"], "", "**Suspects:** " + "; ".join("%s (%s)" % (s["nome"], s["ruolo"]) for s in out["sospettati"]), ""]
    for k, c in enumerate(out["capitoli"]):
        L += ["## Chapter %d (hidden word: %s — hint: %s)" % (k + 1, c["parola"] or "none", c["aiuto"] or "-"), "", c["testo"], ""]
        L += ["- %s %s" % ("TRUE" if i["vero"] else "FALSE", i["testo"]) for i in c["indizi"]] + [""]
    L += ["## Solution", "", "**Culprit:** " + out["colpevole"], "", "**Motive:** " + out["movente"], "", "**Big clue:** " + out["finale"], "",
          "## Glossary", ""] + ["- %s = %s" % kv for kv in GLOSSARIO.items()] + ["", "## Checks", ""] + [
          "- Chapter %d: word once %s; unknown words %s; same content as Italian: %s %s; glossary missing: %s; LanguageTool left: %s; fixes: %s" % (
              e["capitolo"], "yes" if e["una_volta"] else "NO", e["parole_strane"] or "none", "yes" if e["equivalenza"].get("equivalenti") else "NO",
              "; ".join(e["equivalenza"].get("differenze") or []), e["glossario_mancante"] or "none", e["errori_languagetool"],
              "; ".join("%s → %s" % (a, b) for g in e["rifinitura"] for a, b, _ in g["correzioni"]) or "none") for e in esiti]
    open("caso_en.md", "w").write("\n".join(L))
    print(json.dumps(esiti, ensure_ascii=False)[:3000])


if __name__ == "__main__":
    main()
