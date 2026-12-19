#!/usr/bin/env python3
"""Controllo attese/presenti/mancanti del giudizio «più parole» (18-19/12/2026).
Uso: python3 controlla.py dati out_rig out_piu out_nuove [out_zeri]  → JSON su stdout.
Lotti attesi = per ogni lingua e soluzione dell'elenco, uno ogni LOTTO parole (rigiudica e zeri 50, più parole 150).
I lotti partono in ordine (fascia, lingua, soluzione, inizio): «mancanti» = lotti NON fatti che stanno prima dell'ultimo lotto
fatto (persi per errore: devono essere 0); quelli dopo sono «non_partiti» (fermati dalla scadenza, tetto di spesa).
FASCIA_PIU = parole per fascia dell'elenco «più parole» (600 nel primo giro, predefinito)."""
import json, gzip, sys, os
D, RIG, PIU, NUO = sys.argv[1:5]; ZER = sys.argv[5] if len(sys.argv) > 5 else None
LINGUE = ['it', 'en', 'es', 'pt', 'fr', 'de']
SOL = json.load(open(os.path.join(D, 'soluzioni.json')))
def righe(f):
    out = []
    try:
        for r in open(f):
            try: out.append(json.loads(r))
            except Exception: pass
    except FileNotFoundError: pass
    return out
def conta(elenco, uscita, lotto, fascia):
    if not os.path.exists(os.path.join(D, elenco)): return None
    EL = json.load(gzip.open(os.path.join(D, elenco), 'rt', encoding='utf8'))
    fatti = {(d['l'], d['s'], d['a']) for d in righe(os.path.join(uscita, 'vicine.jsonl'))}
    massimo = max((len(ws) for x in EL.values() for ws in x.values()), default=0)
    ordine = [(l, s, a) for inizio in range(0, massimo, fascia) for l in LINGUE for s in SOL.get(l, []) if s in EL.get(l, {})
              for a in range(inizio, min(inizio + fascia, len(EL[l][s])), lotto)]
    ultimo = max((i for i, k in enumerate(ordine) if k in fatti), default=-1)
    manc = [k for k in ordine[:ultimo + 1] if k not in fatti]
    presenti = sum(1 for k in ordine if k in fatti)
    coppie = sum(min(lotto, len(EL[l][s]) - a) for (l, s, a) in ordine if (l, s, a) in fatti)
    return {'attesi': len(ordine), 'presenti': presenti, 'mancanti': len(manc), 'non_partiti': len(ordine) - presenti - len(manc),
            'coppie_giudicate': coppie, 'coppie_in_elenco': sum(len(ws) for x in EL.values() for ws in x.values()),
            'esempi_mancanti': manc[:5]}
ris = {'rigiudica': conta('rigiudica.json.gz', RIG, 50, 100000),
       'piu': conta('elenco_piu.json.gz', PIU, 150, int(os.environ.get('FASCIA_PIU', 600)))}
if ZER: ris['zeri'] = conta('zeri.json.gz', ZER, 50, 100000)
M = json.load(open(os.path.join(D, 'mancanti.json')))
fatte = {(d['l'], d['w']) for d in righe(os.path.join(NUO, 'vicine.jsonl'))}
att = {(l, w) for l, ws in M.items() for w in ws}
ris['nuove'] = {'attese': len(att), 'presenti': len(att & fatte), 'mancanti': len(att - fatte)}
print(json.dumps(ris, ensure_ascii=False))
