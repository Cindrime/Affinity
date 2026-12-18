#!/usr/bin/env python3
"""Controllo attese/presenti/mancanti del giudizio «più parole» (18/12/2026).
Uso: python3 controlla.py dati out_rig out_piu out_nuove  → JSON su stdout.
Lotti attesi = per ogni lingua e soluzione dell'elenco, uno ogni LOTTO parole (rigiudica 50, più parole 150).
«mancanti» conta solo le fasce di 600 parole già iniziate (le fasce mai partite per la scadenza sono «non_partiti»)."""
import json, gzip, sys, os
D, RIG, PIU, NUO = sys.argv[1:5]
def righe(f):
    out = []
    try:
        for r in open(f):
            try: out.append(json.loads(r))
            except Exception: pass
    except FileNotFoundError: pass
    return out
def conta(elenco, uscita, lotto, fascia):
    EL = json.load(gzip.open(os.path.join(D, elenco), 'rt', encoding='utf8'))
    fatti = {(d['l'], d['s'], d['a']) for d in righe(os.path.join(uscita, 'vicine.jsonl'))}
    attesi = {(l, s, a) for l, x in EL.items() for s, ws in x.items() for a in range(0, len(ws), lotto)}
    iniziate = {a // fascia for (_, _, a) in fatti}
    manc = [k for k in attesi - fatti if k[2] // fascia in iniziate]
    coppie = sum(min(lotto, len(EL[l][s]) - a) for (l, s, a) in fatti & attesi)
    return {'attesi': len(attesi), 'presenti': len(fatti & attesi), 'mancanti': len(manc), 'non_partiti': len(attesi - fatti) - len(manc),
            'coppie_giudicate': coppie, 'fasce_iniziate': sorted(iniziate), 'esempi_mancanti': sorted(manc)[:5]}
ris = {'rigiudica': conta('rigiudica.json.gz', RIG, 50, 100000), 'piu': conta('elenco_piu.json.gz', PIU, 150, 600)}
M = json.load(open(os.path.join(D, 'mancanti.json')))
fatte = {(d['l'], d['w']) for d in righe(os.path.join(NUO, 'vicine.jsonl'))}
att = {(l, w) for l, ws in M.items() for w in ws}
ris['nuove'] = {'attese': len(att), 'presenti': len(att & fatte), 'mancanti': len(att - fatte)}
print(json.dumps(ris, ensure_ascii=False))
