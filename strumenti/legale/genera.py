#!/usr/bin/env python3
"""Crea le pagine legali di Allusive nelle 6 lingue dal file testi.py e dai dati in dati.json.

    python3 strumenti/legale/genera.py

Scrive legale/{privacy,termini,supporto}.html (italiano) e legale/<xx>/... per en es pt fr de.
Il Worker le pubblica così come sono (assets statici): l'app apre quella nella lingua del giocatore.
"""
import html, json, os, sys
sys.path.insert(0, os.path.dirname(__file__))
import testi as T

RADICE = os.path.join(os.path.dirname(__file__), '..', '..')
DATI = json.load(open(os.path.join(os.path.dirname(__file__), 'dati.json')))
LINGUE = ['it', 'en', 'es', 'pt', 'fr', 'de']
TAG_LINGUA = {'pt': 'pt-BR'}
NOMI = {'it': 'Italiano', 'en': 'English', 'es': 'Español', 'pt': 'Português', 'fr': 'Français', 'de': 'Deutsch'}
STILE = ("body{font-family:-apple-system,system-ui,sans-serif;background:#0d0a22;color:#ece8ff;max-width:760px;margin:0 auto;padding:24px 18px 60px;line-height:1.55}"
         "h1{color:#e9c88d;font-weight:600}h2{color:#e9c88d;margin-top:32px}a{color:#71e1f4}"
         "table{border-collapse:collapse;width:100%;font-size:14px;margin:12px 0}td,th{border:1px solid #3f3578;padding:8px;vertical-align:top;text-align:left}th{background:#1b1738}"
         "nav{font-size:13px;color:#c0bbda;margin-bottom:18px}nav a{margin-right:10px}.nota{color:#c0bbda;font-size:13px}")


def percorso(l, tipo, da):
    """Link relativo alla pagina `tipo` in lingua `l`, partendo da una pagina in lingua `da`."""
    su = '' if da == 'it' else '../'
    return f'{su}{tipo}.html' if l == 'it' else f'{su}{l}/{tipo}.html'


def riempi(t):
    data = DATI['aggiornato']
    return (t.replace('{NOME}', html.escape(DATI['nome'])).replace('{INDIRIZZO}', html.escape(DATI['indirizzo']))
             .replace('{EMAIL}', html.escape(DATI['email'])).replace('{DATA}', data))


def pagina(l, tipo, sezioni):
    e = T.ETICHETTE[l]
    corpo = []
    for s in sezioni:
        titolo, contenuto = s[0], s[1]
        if titolo:
            corpo.append(f'<h2>{html.escape(titolo)}</h2>')
        if contenuto == 'TABELLA':
            righe = s[2]
            t = '<table><tr>' + ''.join(f'<th>{html.escape(c)}</th>' for c in righe[0]) + '</tr>'
            for r in righe[1:]:
                t += '<tr>' + ''.join(f'<td>{html.escape(c)}</td>' for c in r) + '</tr>'
            corpo.append(t + '</table>')
        else:
            corpo.append(contenuto)
    altre = ' '.join(f'<a href="{percorso(x, tipo, l)}" lang="{TAG_LINGUA.get(x, x)}">{NOMI[x]}</a>' for x in LINGUE if x != l)
    menu = ' '.join(f'<a href="{percorso(l, t, l)}">{T.ETICHETTE[l][t]}</a>' for t in ('privacy', 'termini', 'supporto'))
    rif = f'<p class="nota">{html.escape(e["riferimento"])}</p>' if e['riferimento'] else ''
    return riempi(
        f'<!DOCTYPE html><html lang="{TAG_LINGUA.get(l, l)}"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">'
        f'<title>{html.escape(e[tipo])} · Allusive</title><style>{STILE}</style></head><body>'
        f'<nav>{menu}<br>{e["lingue"]}: {altre}</nav>'
        f'<h1>{html.escape(e[tipo])}</h1><p class="nota">{e["aggiornato"]}: {{DATA}}</p>{rif}'
        + '\n'.join(corpo) + '</body></html>\n')


def main():
    scritte = 0
    for l in LINGUE:
        for tipo, fonte in (('privacy', T.PRIVACY), ('termini', T.TERMINI), ('supporto', T.SUPPORTO)):
            cartella = os.path.join(RADICE, 'legale') if l == 'it' else os.path.join(RADICE, 'legale', l)
            os.makedirs(cartella, exist_ok=True)
            with open(os.path.join(cartella, f'{tipo}.html'), 'w') as f:
                f.write(pagina(l, tipo, fonte[l]))
            scritte += 1
    manca = [k for k in ('nome', 'indirizzo', 'email') if 'DA COMPLETARE' in DATI[k]]
    print(f'{scritte} pagine scritte in legale/.' + (f' Da completare in dati.json: {", ".join(manca)}' if manca else ''))


if __name__ == '__main__':
    main()
