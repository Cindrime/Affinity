"""Dalla radice: python3 -B tool/lingue_5b.py. Italiano sorgente, pt = pt-BR."""
import json
import os
import re
import sys
from pathlib import Path

APP = Path(__file__).resolve().parents[1] / 'apps/gioco'
sys.path.insert(0, str(APP / 'tool/lingue'))
from controlla import frasi_del_codice, segnaposti, UGUALI_OK

LINGUE = ('en', 'fr', 'es', 'de', 'pt')


def verifica(frasi, cataloghi):
    errori, avvisi = [], []
    if not frasi:
        errori.append('it · nessuna frase sorgente')
    for lingua in LINGUE:
        if lingua not in cataloghi:
            errori.append(f'{lingua} · catalogo assente')
            continue
        for k in sorted(frasi):
            v = cataloghi[lingua].get(k)
            if not isinstance(v, str) or not v.strip():
                errori.append(f'{lingua} · manca {k!r}')
                continue
            if segnaposti(v) != segnaposti(k):
                errori.append(f'{lingua} · segnaposti {k!r}')
            if len(k) <= 24 and len(v) > max(len(k)*1.6, len(k)+8):
                avvisi.append(f'{lingua} · lungo {k!r} → {v!r}')
            testo = re.sub(r'\{\w+\}', '', v)
            if (v == k and len(v)>3 and not UGUALI_OK.match(k)) or re.search(
                    r'\b(giocatore|indizio|puoi|scegli|attendi|nessun|sfida|giorni|riprova|monete)\b', testo, re.I):
                avvisi.append(f'{lingua} · verificare {v!r}')
    return errori, avvisi


if __name__ == '__main__':
    os.chdir(APP)
    dati = {}
    for lingua in LINGUE:
        file = Path('assets/lingue') / (lingua+'.json')
        if file.exists():
            dati[lingua] = json.loads(file.read_text(encoding='utf8'))
    frasi = frasi_del_codice()
    errori, avvisi = verifica(frasi, dati)
    print(*avvisi, *errori, sep='\n')
    print(len(frasi), 'frasi italiane,', len(avvisi), 'avvisi,', len(errori), 'errori')
    sys.exit(bool(errori))
