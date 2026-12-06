#!/usr/bin/env python3
"""Resoconto leggibile (Markdown) della prova enigmi_v2 per Andrei.

Uso: python3 enigmi_v2_resoconto.py enigmi_v2_uscita.json resoconto.md
"""
import json, sys

NOMI = {"it": "Italiano (madre)", "en": "Inglese", "es": "Spagnolo", "pt": "Portoghese", "fr": "Francese", "de": "Tedesco"}
LIV = {"easy": "facile", "normal": "normale", "hard": "difficile"}


def giocatore(g):
    out = []
    for k in ("dopo_1", "dopo_2", "dopo_4", "dopo_5"):
        x = g.get(k)
        if not x:
            continue
        pos = x["posizione"]
        out.append(f"dopo l'indizio {k[-1]}: {'non indovinata' if pos is None else f'{pos}° tentativo'} {'✅' if x['ok'] else '❌'}")
    return "; ".join(out)


def main():
    d = json.load(open(sys.argv[1]))
    righe = ["# Prova pilota enigmi v2: 5 parole in 6 lingue", ""]
    tot = sum(1 for v in d.values() if not v.get("scartata"))
    righe += [f"Parole provate: {', '.join(d)}. Schede madri approvate dai controlli: {tot} su {len(d)}.", "",
              "Come leggere: ogni enigma parte da una scheda madre italiana di 5 fatti universali. "
              "Ogni lingua è una resa della madre. Per ogni lingua ci sono i controlli automatici, il giocatore finto "
              "(dopo l'indizio 1 la soluzione non deve essere tra i primi 3 tentativi, dopo il 2 non deve essere la prima, "
              "dopo il 4 deve essere tra le prime 3, dopo il 5 deve essere la prima) e, per le lingue diverse dall'italiano, "
              "il confronto con la madre tramite ritraduzione. Un indizio che non passa viene corretto da solo, al massimo 3 volte.", ""]
    righe += ["## Riepilogo", "", "| Parola | " + " | ".join(l.upper() for l in NOMI) + " |", "|---" * (len(NOMI) + 1) + "|"]
    for p, v in d.items():
        cel = []
        for l in NOMI:
            x = v.get("versioni", {}).get(l)
            if not x:
                cel.append("–")
            elif x.get("scartata"):
                cel.append("❌ scartata")
            else:
                cel.append(f"✅ {LIV.get(x.get('difficolta'), '')}, giro {x.get('giri_usati')}")
        righe.append(f"| {p} | " + " | ".join(cel) + " |")
    righe.append("")
    for p, v in d.items():
        righe += [f"## {p}", ""]
        if v.get("portata"):
            et = {"internazionale": "🌍 Internazionale", "it": "Solo italiano", "da_rivedere": "Da rivedere"}.get(v["portata"], v["portata"])
            righe += [f"Etichetta: **{et}**. {v.get('motivoPortata', '')}", ""]
        if v.get("scartata") and v.get("motivo"):
            righe += [f"**Scartata.** {v['motivo']}", ""]
        if v.get("madre_prima_bozza"):
            righe += ["Prima bozza della madre (prima dei controlli):", ""]
            righe += [f"{i}. {s}" for i, s in enumerate(v["madre_prima_bozza"], 1)] + [""]
        for l, nome in NOMI.items():
            x = v.get("versioni", {}).get(l)
            if not x:
                continue
            stato = "scartata" if x.get("scartata") else f"approvata dai controlli, difficoltà {LIV.get(x.get('difficolta'), '?')}"
            righe += [f"### {nome}: {stato}", ""]
            tipi = x.get("tipi") or []
            sp = x.get("spiegazioni") or []
            for i, s in enumerate(x.get("indizi") or (x["giri"][-1]["indizi"] if x["giri"] else []), 1):
                t = f" _({tipi[i - 1]})_" if i <= len(tipi) and tipi[i - 1] != "fatto" else ""
                righe.append(f"{i}. {s}{t}")
                if i <= len(sp):
                    righe.append(f"   - Perché: {sp[i - 1]}")
            righe.append("")
            if x.get("scartata"):
                righe += [f"Motivo: {x.get('motivo')}", ""]
            for g in x["giri"]:
                pr = g.get("problemi") or {}
                testo = "; ".join(f"indizio {k}: {' / '.join(vv)}" for k, vv in pr.items()) or "nessun problema"
                righe.append(f"- Giro {g['giro']}: {testo}")
                if g.get("giocatore"):
                    righe.append(f"  - Giocatore finto: {giocatore(g['giocatore'])}")
                if g.get("ritraduzione"):
                    righe.append(f"  - Ritraduzione: {' / '.join(g['ritraduzione'])}")
                for c in g.get("correzioni", []):
                    righe.append(f"  - Corretto l'indizio {c['indizio']}: «{c['prima']}» → «{c['dopo']}»")
            righe.append("")
    open(sys.argv[2], "w").write("\n".join(righe))


if __name__ == "__main__":
    main()
