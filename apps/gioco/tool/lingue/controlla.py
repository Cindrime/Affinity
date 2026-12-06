#!/usr/bin/env python3
"""Controlla le traduzioni di Allusive.

Uso (dalla cartella apps/gioco):
    python3 tool/lingue/controlla.py            # resoconto
    python3 tool/lingue/controlla.py --aggiorna # aggiunge ai file le frasi nuove (vuote) e toglie quelle sparite

Legge tutte le frasi dentro tr('...') e trN(n, '...', '...') in lib/ e confronta con
assets/lingue/<xx>.json. Segnala: frasi mancanti, segnaposti {x} diversi dall'italiano,
traduzioni molto più lunghe dell'italiano (rischio bottoni tagliati), frasi rimaste uguali.
"""
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(__file__))
from avvolgi import scansiona  # noqa: E402

LINGUE = ['en', 'es', 'pt', 'fr', 'de']
CARTELLA = 'assets/lingue'
# parole che restano uguali in tutte le lingue (nomi propri, marchi, termini di gioco)
UGUALI_OK = re.compile(r'^(Allusive|Surrexi|NOVA|Daily|Studio VFX|Eco|Standard|Ultra|Cinematic|Loki|Party|After Dark|Detective|Boss|Badge|Admin|Avatar|Ok|OK|Club|Online|Pass|Beta|beta)$')


def valore(lit):
    """Il testo vero di una stringa Dart (senza le sequenze di escape)."""
    q, t = lit[2], lit[4]
    out, i = [], 0
    while i < len(t):
        if t[i] == '\\' and i + 1 < len(t):
            c = t[i + 1]
            if c == 'n':
                out.append('\n')
            elif c == 't':
                out.append('\t')
            elif c == 'u':
                m = re.match(r'u\{([0-9a-fA-F]+)\}|u([0-9a-fA-F]{4})', t[i + 1:])
                if m:
                    out.append(chr(int(m.group(1) or m.group(2), 16)))
                    i += 1 + len(m.group(0))
                    continue
            else:
                out.append(c)
            i += 2
            continue
        out.append(t[i])
        i += 1
    return ''.join(out)


def frasi_del_codice(radice='lib'):
    trovate = {}
    for cartella, _, files in os.walk(radice):
        for f in sorted(files):
            if not f.endswith('.dart'):
                continue
            p = os.path.join(cartella, f)
            src = open(p, encoding='utf8').read()
            for m in re.finditer(r'\btr(N?)\(', src):
                lits = [x for x in scansiona(src[m.end():m.end() + 2000])]
                if not lits:
                    continue
                if m.group(1):
                    # trN(n, 'uno', 'molti'): le prime due stringhe dopo il numero
                    for lit in lits[:2]:
                        trovate.setdefault(valore(lit), p)
                elif lits[0][0] == 0 or src[m.end():m.end() + lits[0][0]].strip() == '':
                    trovate.setdefault(valore(lits[0]), p)
    return trovate


def segnaposti(s):
    return sorted(set(re.findall(r'\{(\w+)\}', s)))


def main():
    aggiorna = '--aggiorna' in sys.argv
    frasi = frasi_del_codice()
    print(f'Frasi da tradurre nel codice: {len(frasi)}')
    os.makedirs(CARTELLA, exist_ok=True)
    problemi = 0
    for l in LINGUE:
        p = f'{CARTELLA}/{l}.json'
        dati = json.load(open(p, encoding='utf8')) if os.path.exists(p) else {}
        mancanti = [k for k in frasi if not dati.get(k)]
        sparite = [k for k in dati if k not in frasi and not k.startswith('@')]
        errati, lunghi, uguali = [], [], []
        for k, v in dati.items():
            if k.startswith('@') or not v or k not in frasi:
                continue
            if segnaposti(k) != segnaposti(v):
                errati.append((k, v))
            if len(k) <= 24 and len(v) > max(len(k) * 1.6, len(k) + 8):
                lunghi.append((k, v))
            if v == k and len(k) > 3 and not UGUALI_OK.match(k):
                uguali.append(k)
        print(f'\n[{l}] tradotte {len(frasi) - len(mancanti)}/{len(frasi)}'
              f' · mancanti {len(mancanti)} · non più usate {len(sparite)}'
              f' · segnaposti sbagliati {len(errati)} · testi corti diventati lunghi {len(lunghi)} · uguali all\'italiano {len(uguali)}')
        for k, v in errati[:20]:
            print(f'   SEGNAPOSTI  {k!r} -> {v!r}')
        for k, v in lunghi[:20]:
            print(f'   LUNGO       {k!r} -> {v!r}')
        problemi += len(errati)
        if aggiorna:
            nuovo = {k: dati.get(k, '') for k in frasi}
            for k in dati:
                if k.startswith('@'):
                    nuovo[k] = dati[k]
            json.dump(nuovo, open(p, 'w', encoding='utf8'), ensure_ascii=False, indent=1)
            open(p, 'a', encoding='utf8').write('\n')
    sys.exit(1 if problemi else 0)


if __name__ == '__main__':
    main()
