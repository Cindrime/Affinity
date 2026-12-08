#!/usr/bin/env python3
"""Plurali ed equivalenze italiane del gioco, scritti da noi (senza Wikizionario).

    python3 strumenti/lingue/forme_it.py [vocabolario.txt]

- plurali.json: coppie [singolare, plurale] ricavate con le regole dell'italiano, tenendo solo le
  coppie in cui ENTRAMBE le forme sono nel vocabolario del gioco, più le eccezioni scritte a mano.
- sinonimi.json: gruppi di parole che valgono come la stessa risposta, scritti a mano qui sotto.
Rilanciare quando cambia il vocabolario (per esempio con i vettori nuovi).
"""
import json, os, sys

RADICE = os.path.join(os.path.dirname(__file__), '..', '..')
DATI = os.path.join(RADICE, 'apps', 'gioco', 'assets', 'dati')

# Plurali irregolari o che le regole sbagliano (scritti a mano).
IRREGOLARI = {
    'uomo': ['uomini'], 'dio': ['dei'], 'bue': ['buoi'], 'mano': ['mani'], 'ala': ['ali'], 'arma': ['armi'],
    'moglie': ['mogli'], 'tempio': ['templi', 'tempi'], 'uovo': ['uova'], 'paio': ['paia'], 'miglio': ['miglia'],
    'centinaio': ['centinaia'], 'migliaio': ['migliaia'], 'braccio': ['braccia'],
    'dito': ['dita'], 'labbro': ['labbra'], 'ginocchio': ['ginocchia'], 'osso': ['ossa'], 'ciglio': ['ciglia'],
    'sopracciglio': ['sopracciglia'], 'lenzuolo': ['lenzuola'], 'muro': ['mura', 'muri'], 'orecchio': ['orecchie', 'orecchi'],
    'corno': ['corna', 'corni'], 'filo': ['fili', 'fila'], 'grido': ['grida'], 'urlo': ['urla'], 'budello': ['budella'],
    'amico': ['amici'], 'nemico': ['nemici'], 'greco': ['greci'], 'porco': ['porci'], 'medico': ['medici'],
    'monaco': ['monaci'], 'sindaco': ['sindaci'], 'tecnico': ['tecnici'], 'meccanico': ['meccanici'],
    'chirurgo': ['chirurghi', 'chirurgi'], 'asparago': ['asparagi'], 'mago': ['maghi', 'magi'],
    'psicologo': ['psicologi'], 'biologo': ['biologi'], 'geologo': ['geologi'], 'astrologo': ['astrologi'],
    'dialogo': ['dialoghi'], 'catalogo': ['cataloghi'], 'albergo': ['alberghi'], 'luogo': ['luoghi'],
    'valigia': ['valigie'], 'camicia': ['camicie'], 'ciliegia': ['ciliegie'], 'farmacia': ['farmacie'],
    'zio': ['zii'], 'rio': ['rii'], 'pendio': ['pendii'], 'fruscio': ['fruscii'], 'leccio': ['lecci'],
    'problema': ['problemi'], 'tema': ['temi'], 'sistema': ['sistemi'], 'programma': ['programmi'],
    'poeta': ['poeti'], 'pianeta': ['pianeti'], 'clima': ['climi'], 'dramma': ['drammi'], 'diploma': ['diplomi'],
    'papa': ['papi'], 'pirata': ['pirati'], 'atleta': ['atleti', 'atlete'], 'collega': ['colleghi', 'colleghe'],
    'eremita': ['eremiti'],
    # regolari che le regole automatiche perdono (scritti a mano, controllati sulle soluzioni del catalogo)
    'bussola': ['bussole'], 'castagna': ['castagne'], 'camaleonte': ['camaleonti'], 'faro': ['fari'], 'polpo': ['polpi'],
    'frullatore': ['frullatori'], 'castoro': ['castori'], 'ambivalenza': ['ambivalenze'], 'dissonanza': ['dissonanze'],
    'archivista': ['archivisti', 'archiviste'], 'fisioterapista': ['fisioterapisti', 'fisioterapiste'], 'carbonio': ['carboni'],
    'pioggia': ['piogge'], 'mare': ['mari'], 'pattinaggio': ['pattinaggi'], 'coraggio': ['coraggi'], 'rabbia': ['rabbie'], 'profeta': ['profeti'], 'monarca': ['monarchi'], 'patriarca': ['patriarchi'],
}
# Parole che non cambiano al plurale o non vanno accoppiate (evitano coppie sbagliate tipo colla/colle).
ESCLUSE = {'reno', 'riso', 'sci', 'sco', 'rame', 'rama', 'atene', 'atena', 'pompei', 'pompeo', 'cina', 'cine', 'cuba', 'cube', 'giove', 'marte', 'roma', 'milano', 'italia', 'francia', 'russia', 'india', 'sicilia', 'venezia', 'vienna', 'svizzera', 'argentina', 'scacchi', 'alpi', 'latte', 'colla', 'fine', 'parte', 'origina', 'restate', 'lucio', 'capa', 'mana', 'scusi'}

# Gruppi di parole equivalenti: chi ne scrive una ha indovinato le altre (scritti a mano).
EQUIVALENTI = [
    ['auto', 'automobile', 'macchina', 'autovettura', 'vettura'], ['bici', 'bicicletta'], ['moto', 'motocicletta'],
    ['frigo', 'frigorifero'], ['tele', 'televisione'], ['foto', 'fotografia'], ['cinema', 'cinematografo'],
    ['metro', 'metropolitana'], ['bus', 'autobus'], ['aereo', 'aeroplano'], ['radio', 'radiofonia'],
    ['chilo', 'chilogrammo'], ['etto', 'ettogrammo'], ['prof', 'professore'], ['doc', 'documentario'],
    ['boxe', 'pugilato'], ['calcio', 'football'], ['videogioco', 'videogame'], ['computer', 'calcolatore'],
    ['telefonino', 'cellulare', 'smartphone'], ['email', 'mail', 'posta elettronica'], ['web', 'internet', 'rete'],
    ['prugna', 'susina'], ['rosmarino', 'ramerino'], ['anguria', 'cocomero'], ['melanzana', 'petonciano'],
    ['oculista', 'oftalmologo'], ['dentista', 'odontoiatra'], ['pediatra', 'medico dei bambini'],
    ['regno', 'reame'], ['cistifellea', 'colecisti'], ['flogosi', 'infiammazione'], ['spartiacque', 'displuvio'],
    ['fruttosio', 'levulosio'], ['transistor', 'transistore'], ['palpitazione', 'cardiopalmo'],
    ['scaldacqua', 'scaldaacqua', 'scaldabagno'], ['parente', 'congiunto'], ['birichino', 'birbante'],
    ['tram', 'tranvai'], ['camion', 'autocarro'], ['spazzatura', 'immondizia', 'rifiuti'],
    ['bagno', 'gabinetto', 'toilette'], ['divano', 'sofà'], ['sedia', 'seggiola'],
]


def plurale(s):
    """Plurali possibili di un nome singolare, con le regole dell'italiano (più candidati: tiene quelli veri)."""
    c = []
    if s.endswith(('co', 'go')):
        c += [s[:-1] + 'hi', s[:-1] + 'i']
    elif s.endswith(('ca', 'ga')):
        c += [s[:-1] + 'he', s[:-1] + 'hi']
    elif s.endswith(('cia', 'gia')):
        c += [s[:-2] + 'e', s[:-1] + 'e']
    elif s.endswith('io'):
        c += [s[:-1], s[:-1] + 'i']
    elif s.endswith('o'):
        c += [s[:-1] + 'i']
    elif s.endswith('a'):
        c += [s[:-1] + 'e', s[:-1] + 'i']
    elif s.endswith('e'):
        c += [s[:-1] + 'i']
    return c


def main():
    voc_file = sys.argv[1] if len(sys.argv) > 1 else os.path.join(DATI, 'vocabolario.txt')
    parole = [w.strip() for w in open(voc_file, encoding='utf-8') if w.strip()]
    rango = {w: i for i, w in enumerate(parole)}
    coppie = set()
    for s, ps in IRREGOLARI.items():
        for p in ps:
            if s in rango or p in rango:
                coppie.add((s, p))
    # Le parole si guardano dalla più frequente: una parola già usata in una coppia non ne fa un'altra
    # (così «cane» prende «cani» prima che «cana» prenda «cane»). Una parola in -e che ha la forma in -a
    # più frequente è il plurale di quella («scuse» di «scusa»), non un singolare.
    usate = {w for c in coppie for w in c}
    for s in parole:
        if len(s) < 3 or not s.isalpha() or s in ESCLUSE or s in IRREGOLARI or s in usate:
            continue
        if s.endswith('e') and rango.get(s[:-1] + 'a', 10**9) < rango[s]:
            continue
        for p in plurale(s):
            if p != s and p in rango and p not in usate and p not in ESCLUSE:
                coppie.add((s, p)); usate.update((s, p))
                break
    # una forma plurale ha un solo singolare: il più frequente
    per_plurale = {}
    for s, p in sorted(coppie, key=lambda x: rango.get(x[0], 10**9)):
        per_plurale.setdefault(p, s)
    finali = sorted({(s, p) for p, s in per_plurale.items()})
    json.dump([list(x) for x in finali], open(os.path.join(DATI, 'plurali.json'), 'w'), ensure_ascii=False, separators=(',', ':'))
    eq = {}
    for g in EQUIVALENTI:
        g = list(dict.fromkeys(g))
        for w in g:
            eq.setdefault(w, [])
            eq[w] += [x for x in g if x != w and x not in eq[w]]
    json.dump(eq, open(os.path.join(DATI, 'sinonimi.json'), 'w'), ensure_ascii=False, separators=(',', ':'))
    print(f'plurali: {len(finali)} coppie · equivalenze: {len(eq)} parole')


if __name__ == '__main__':
    main()
