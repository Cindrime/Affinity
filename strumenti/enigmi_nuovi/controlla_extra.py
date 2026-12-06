#!/usr/bin/env python3
"""Controlli in più per gli enigmi di Allusive (dicembre 2026), da usare insieme a
strumenti/revisione_enigmi/controlla.py, che controlla già indizi, numeri, radici e genere.

Qui si controllano le regole nuove decise da Andrei:
  1. etichetta: "portata" = "internazionale" (parola comune e indizi validi in tutte e 6 le lingue)
     oppure il codice della sola lingua in cui vale; per le locali serve "motivoPortata";
  2. spiegazioni: una riga per indizio in ogni lingua, corta, senza la parola;
  3. indizi giocosi: "tipi" per lingua ("fatto", "immagine" o "gioco"). Un gioco di parole sta solo
     negli indizi 3 e 4, mai nel 5. Nelle altre lingue un gioco di parole non si traduce:
     va riscritto e deve avere la sua "ritraduzione" in italiano, che chi produce l'enigma confronta
     con il senso dell'indizio italiano (se non torna, l'indizio si riscrive);
  4. varietà dell'insieme: quota di enigmi difficili (obiettivo 20%) e categorie troppo piene.

Formato: lo stesso dei lotti della revisione (lista di enigmi con "lingue": {xx: {accettate, indizi, ...}}).

Uso: python3 controlla_extra.py file.json [altri.json ...]
Esce con codice 1 se trova errori; gli avvisi non bloccano.
"""
import collections, json, re, sys, unicodedata

LINGUE = ["it", "en", "es", "pt", "fr", "de"]
PORTATE = {"internazionale", *LINGUE}
TIPI = {"fatto", "immagine", "gioco"}
MAX_PAROLE_SPIEGAZIONE = 25
QUOTA_DIFFICILI = 0.20
DIFFICILI = {"hard", "expert", "legendary", "mythic", "impossible"}


def norm(s):
    s = "".join(c for c in unicodedata.normalize("NFD", s.lower()) if unicodedata.category(c) != "Mn")
    return re.sub(r"[^a-zß' -]", " ", s)


def contiene(testo, parole):
    t = " " + norm(testo) + " "
    for p in parole:
        p = norm(p).strip()
        if not p:
            continue
        radice = p if len(p) <= 5 else p[: max(5, len(p) - 2)]
        if re.search(r"\b" + re.escape(radice), t):
            return p
    return None


def lingue_attese(e):
    portata = e.get("portata")
    return LINGUE if portata in (None, "internazionale") else [portata]


def controlla(e):
    errori, avvisi = [], []
    portata = e.get("portata")
    if portata is None:
        errori.append("manca «portata» (internazionale o codice lingua)")
    elif portata not in PORTATE:
        errori.append(f"portata «{portata}» non valida")
    elif portata != "internazionale" and not str(e.get("motivoPortata", "")).strip():
        errori.append("enigma locale senza «motivoPortata»")

    lingue = e.get("lingue") or {}
    for lg in lingue_attese(e):
        if lg not in lingue:
            errori.append(f"{lg}: manca la lingua" + (" (per un internazionale servono tutte e 6)" if portata == "internazionale" else ""))
    for lg, x in lingue.items():
        indizi = x.get("indizi") or []
        risposte = x.get("accettate") or [e.get("parola", "")]
        sp = x.get("spiegazioni")
        if sp is None:
            errori.append(f"{lg}: mancano le spiegazioni")
        elif len(sp) != len(indizi):
            errori.append(f"{lg}: {len(sp)} spiegazioni per {len(indizi)} indizi")
        else:
            for i, s in enumerate(sp, 1):
                n = len(re.findall(r"\w+", s))
                if not s.strip():
                    errori.append(f"{lg}: spiegazione {i} vuota")
                elif n > MAX_PAROLE_SPIEGAZIONE:
                    avvisi.append(f"{lg}: spiegazione {i} lunga ({n} parole)")
        tipi = x.get("tipi")
        if tipi is None:
            continue  # enigmi vecchi: tutti «fatto»
        if len(tipi) != len(indizi):
            errori.append(f"{lg}: {len(tipi)} tipi per {len(indizi)} indizi")
            continue
        for i, t in enumerate(tipi, 1):
            if t not in TIPI:
                errori.append(f"{lg}: tipo «{t}» non valido all'indizio {i}")
            elif t == "gioco" and i not in (3, 4):
                errori.append(f"{lg}: gioco di parole all'indizio {i}: va solo negli indizi 3 e 4")
        if lg != "it":
            rit = x.get("ritraduzioni") or []
            for i, t in enumerate(tipi):
                if t == "gioco" and (i >= len(rit) or not str(rit[i] or "").strip()):
                    errori.append(f"{lg}: il gioco di parole dell'indizio {i + 1} non ha la ritraduzione in italiano")
        if sum(t == "gioco" for t in tipi) > 1:
            avvisi.append(f"{lg}: più di un gioco di parole: chi non li coglie resta senza aiuto")
    # le spiegazioni non devono svelare la parola prima del tempo? Si leggono a fine partita: si controlla solo
    # che non ripetano la parola in modo goffo nelle altre lingue (avviso, non errore)
    for lg, x in lingue.items():
        for i, s in enumerate(x.get("spiegazioni") or [], 1):
            if lg != "it" and (p := contiene(s, lingue.get("it", {}).get("accettate") or [])) and len(p) > 4:
                avvisi.append(f"{lg}: la spiegazione {i} contiene la parola italiana «{p}»")
    return errori, avvisi


def varieta(enigmi):
    avvisi = []
    if not enigmi:
        return avvisi
    d = collections.Counter(e.get("difficolta", "normal") for e in enigmi)
    quota = sum(n for k, n in d.items() if k in DIFFICILI) / len(enigmi)
    if len(enigmi) >= 20 and quota < QUOTA_DIFFICILI:
        avvisi.append(f"solo il {quota:.0%} degli enigmi è difficile (obiettivo {QUOTA_DIFFICILI:.0%})")
    cat = collections.Counter(e.get("categoria") for e in enigmi if e.get("categoria"))
    for c, n in cat.items():
        if len(enigmi) >= 20 and n / len(enigmi) > 0.30:
            avvisi.append(f"la categoria «{c}» è il {n / len(enigmi):.0%} dell'insieme (massimo 30%)")
    return avvisi


def main(percorsi):
    tutti, n_err = [], 0
    for p in percorsi:
        dati = json.load(open(p, encoding="utf-8"))
        enigmi = dati if isinstance(dati, list) else dati.get("enigmi", [])
        for e in enigmi:
            tutti.append(e)
            errori, avvisi = controlla(e)
            if errori or avvisi:
                print(f"{p} · {e.get('parola', e.get('id'))}")
                for x in errori:
                    print("  ERRORE  " + x)
                for x in avvisi:
                    print("  avviso  " + x)
            n_err += len(errori)
    for x in varieta(tutti):
        print("  avviso  " + x)
    print(f"{len(tutti)} enigmi, {n_err} errori")
    return 1 if n_err else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
