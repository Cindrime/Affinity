#!/usr/bin/env python3
"""Controlli automatici sugli enigmi rivisti (stesse regole di strumenti/mira/enigmi_v2.py).

Controlla, per ogni lingua: 5 indizi, al massimo 18 parole, punto finale, niente cifre o
numeri scritti in lettere, solo lettere ammesse per quella lingua, niente parola nascosta,
sue forme, radice o traduzioni nelle altre lingue.
Non controlla (serve una persona): verità dei fatti, scala di rivelazione, genere grammaticale.

Uso: python3 controlla.py lotti/*.json
"""
import json, re, sys, unicodedata

LINGUE = ["it", "en", "es", "pt", "fr", "de"]
LETTERE = {
    "it": set("abcdefghijklmnopqrstuvwxyz") | set("àèéìíòóùú"),
    "en": set("abcdefghijklmnopqrstuvwxyz"),
    "es": set("abcdefghijklmnopqrstuvwxyz") | set("áéíóúüñ"),
    "pt": set("abcdefghijklmnopqrstuvwxyz") | set("áâãàçéêíóôõú"),
    "fr": set("abcdefghijklmnopqrstuvwxyz") | set("àâæçéèêëîïôœùûüÿ"),
    "de": set("abcdefghijklmnopqrstuvwxyz") | set("äöüß"),
}
PUNT = set(" .,;:!?'’‘\"“”«»„‚-–—()…¿¡")
NUMERI = {
    "it": "due tre quattro cinque sei sette otto nove dieci cento mille milione milioni miliardi",
    "en": "two three four five six seven eight nine ten hundred thousand million millions billion",
    "es": "dos tres cuatro cinco seis siete ocho nueve diez cien mil millón millones",
    "pt": "dois duas três quatro cinco seis sete oito nove dez cem mil milhão milhões",
    "fr": "deux trois quatre cinq six sept huit neuf dix cent mille million millions",
    "de": "zwei drei vier fünf sechs sieben acht neun zehn hundert tausend million millionen",
}
ARTICOLI = r"^(il|lo|la|i|gli|le|l'|un|uno|una|un'|the|a|an|el|los|las|o|os|as|um|uma|les|une|der|die|das|ein|eine)\s+"


def norm(s):
    s = "".join(c for c in unicodedata.normalize("NFD", s.lower().strip()) if unicodedata.category(c) != "Mn")
    s = re.sub(ARTICOLI, "", s.replace("’", "'"))
    return re.sub(r"[^a-z' -]", "", s).strip()


def parole(s):
    return re.findall(r"[^\W\d_]+(?:['’-][^\W\d_]+)*", s)


def radice(w):
    w = norm(w)
    return w if len(w) <= 5 else w[:max(5, len(w) - 2)]


# Formule e simboli chimici (H2O, CO2, Fe) sono ammessi su richiesta di Andrei (2026-12-06):
# vanno solo negli ultimi indizi e mai se sono la radice della parola (Fe per ferro).
FORMULA = re.compile(r"\b(?:[A-Z][a-z]?\d*){1,4}\b")


def senza_formule(s):
    def via(m):
        g = m.group()
        if g in ("I", "A", "O", "E", "Y", "U"):  # pronomi e congiunzioni di una lettera, non simboli
            return g
        return "" if re.search(r"\d", g) or (len(g) <= 2 and m.start() > 0) else g
    return FORMULA.sub(via, s)


def controlla(e):
    prob = []
    if e["esito"] == "scartato":
        return prob
    tutte = {l: [w for a in e["lingue"][l]["accettate"] for w in [a]] for l in LINGUE}
    traduzioni = {norm(w) for l in LINGUE for w in tutte[l] if " " not in w}
    for l in LINGUE:
        ind = e["lingue"][l]["indizi"]
        if len(ind) != 5:
            prob.append(f"{l}: {len(ind)} indizi")
            continue
        proprie = [w for w in tutte[l]]
        radici = {radice(p) for w in proprie for p in w.split() if len(norm(p)) > 3}
        corte = {norm(w) for w in proprie}
        for i, s0 in enumerate(ind, 1):
            s = senza_formule(s0)
            if s != s0 and i < 4:
                prob.append(f"{l}{i}: formula o simbolo chimico troppo presto (ammessi solo negli indizi 4 e 5)")
            toks = [norm(t) for t in parole(s)]
            if len(parole(s)) > 18:
                prob.append(f"{l}{i}: {len(parole(s))} parole")
            if not s.rstrip().endswith((".", "?", "!")):
                prob.append(f"{l}{i}: manca il punto finale")
            if re.search(r"\d", s) or any(t in NUMERI[l].split() for t in toks):
                prob.append(f"{l}{i}: contiene un numero")
            if not all(c.lower() in LETTERE[l] or c in PUNT for c in s):
                prob.append(f"{l}{i}: caratteri non ammessi")
            if any(t in corte or any(t.startswith(r) or (l == "de" and r in t) for r in radici) for t in toks):
                prob.append(f"{l}{i}: contiene la parola nascosta o la sua radice: {s}")
            elif any(t in traduzioni for t in toks):
                prob.append(f"{l}{i}: contiene una traduzione della parola nascosta: {s}")
    return prob


def main():
    tot = 0
    for f in sys.argv[1:]:
        for e in json.load(open(f)):
            for p in controlla(e):
                print(f"{e['parola']}: {p}")
                tot += 1
    print(f"problemi trovati: {tot}")
    sys.exit(1 if tot else 0)


if __name__ == "__main__":
    main()
