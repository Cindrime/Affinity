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
from avvolgi import scansiona, sembra_testo  # noqa: E402

# Cataloghi scritti in italiano nel codice e tradotti dove si mostrano (nome, testo, rarità…):
# ogni frase per il giocatore che contengono è una chiave da tradurre.
CATALOGHI = ['lib/servizi/premi.dart', 'lib/schermate/party_dati.dart',
             'lib/widget/avatar.dart',
             # commenti dei personaggi del motore (tradotti con traduciMotore → tr)
             '../../packages/motore_gioco/lib/src/commenti.dart']
# svela_dati.dart non c'è: ogni lingua ha già il suo indovinello di Svela scritto a parte.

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


# Il motore (packages/motore_gioco) scrive le battute dei personaggi con la sua `traduciMotore`,
# che l'app collega a tr(): anche quelle frasi sono chiavi da tradurre.
MOTORE = '../../packages/motore_gioco/lib'


def frasi_del_codice(radice='lib'):
    trovate = {}
    for p in [os.path.join(c, f) for c, _, fs in os.walk(MOTORE) for f in sorted(fs) if f.endswith('.dart')]:
        src = open(p, encoding='utf8').read()
        if 'traduciMotore' not in src:
            continue
        for lit in scansiona(src):
            t = lit[4]
            if lit[3] or '$' in t or not sembra_testo(t):
                continue
            riga = src[src.rfind('\n', 0, lit[0]) + 1:lit[0]]
            if riga.lstrip().startswith(('import', '//')) or lit[0] < src.find('static const aehtra'):
                continue
            trovate.setdefault(valore(lit), p)
    for cartella, _, files in os.walk(radice):
        for f in sorted(files):
            if not f.endswith('.dart'):
                continue
            p = os.path.join(cartella, f)
            src = open(p, encoding='utf8').read()
            if p.endswith('lingua.dart'):
                continue
            for m in re.finditer(r'\btr(N?)\(', src):
                lits = [x for x in scansiona(src[m.end():m.end() + 2000])]
                if not lits:
                    continue
                if m.group(1):
                    # trN(n, 'uno', 'molti'): le prime due stringhe dopo il numero
                    # (il numero può contenere stringhe, es. m['parole']: si salta fino alla prima virgola fuori dalle parentesi)
                    resto, prof, virgola = src[m.end():m.end() + 2000], 0, 0
                    for i, ch in enumerate(resto):
                        if ch in '([{':
                            prof += 1
                        elif ch in ')]}':
                            prof -= 1
                        elif ch == ',' and prof == 0:
                            virgola = i
                            break
                    lits = [x for x in lits if x[0] > virgola]
                    for lit in lits[:2]:
                        trovate.setdefault(valore(lit), p)
                elif lits[0][0] == 0 or src[m.end():m.end() + lits[0][0]].strip() == '':
                    chiave = valore(lits[0])
                    if os.path.basename(p) == 'lega.dart' and chiave == "${d?['divisione'] ?? 'Bronzo'}":
                        for nome in ('Bronzo', 'Argento', 'Oro', 'Diamante'):
                            trovate.setdefault(nome, p)
                    else:
                        trovate.setdefault(chiave, p)
    for p in CATALOGHI:
        src = open(p, encoding='utf8').read()
        if p.endswith('commenti.dart'):
            # solo le battute del Regista (i temi dei personaggi sono chiavi interne)
            src = ' ' * src.index('class Regista') + src[src.index('class Regista'):]
        for lit in scansiona(src):
            t = lit[4]
            if lit[3] or '$' in t or not (sembra_testo(t) or re.fullmatch(r'[A-ZÀ-Ý][a-zà-ÿ]+', t)):
                continue
            riga = src[src.rfind('\n', 0, lit[0]) + 1:lit[0]]
            if riga.lstrip().startswith(('import', '//')) or 'assets/' in t:
                continue
            trovate.setdefault(valore(lit), p)
    # frasi del motore tradotte con traduciMotore('...') (aiuti extra della partita…)
    for cartella, _, files in os.walk('../../packages/motore_gioco/lib'):
        for f in sorted(files):
            if not f.endswith('.dart'):
                continue
            src = open(os.path.join(cartella, f), encoding='utf8').read()
            for m in re.finditer(r'\btraduciMotore\(', src):
                lits = [x for x in scansiona(src[m.end():m.end() + 400])]
                if lits and lits[0][0] == 0:
                    trovate.setdefault(valore(lits[0]), f)
    # zone «no-tr» degli altri file (missioni, skin, pacchetti…)
    for cartella, _, files in os.walk(radice):
        for f in files:
            pf = os.path.join(cartella, f)
            if not f.endswith('.dart') or pf in CATALOGHI or 'allenamento.dart' in pf:
                continue
            src = open(pf, encoding='utf8').read()
            for m in re.finditer(r'// no-tr: inizio', src):
                fine = src.find('// no-tr: fine', m.start())
                for lit in scansiona(src[m.start():fine]):
                    if not lit[3] and '$' not in lit[4] and (sembra_testo(lit[4]) or re.fullmatch(r'[A-ZÀ-Ý][a-zà-ÿ]+', lit[4])):
                        trovate.setdefault(valore(lit), pf)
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
