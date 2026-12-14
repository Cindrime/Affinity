"""Conta per lingua gli enigmi approvati senza traduzione e le coppie di affinità giudicate per le loro soluzioni.
Uso: python3 strumenti/lingue_enigmi/analizza.py out/approvati.json out/pubblico.json"""
import collections, glob, gzip, json, sys
L = ['it', 'en', 'es', 'pt', 'fr', 'de']
a = json.load(open(sys.argv[1]))['enigmi']
pub = json.load(open(sys.argv[2]))
coppie = {}
for l in L:
    s = {}
    for f in glob.glob(f'data/affinita/mira-srv/{l}/p*.json.gz'):
        for k, v in json.load(gzip.open(f)).items():
            s[k] = v.count('\n')
    coppie[l] = s
def ha(e, l):
    if l == 'it':
        return True
    x = (e.get('lingue') or {}).get(l) or {}
    return bool(x.get('accettate')) and len(x.get('indizi') or []) >= 3
print('coda: totale qN', pub.get('totale'), 'non approvati (coda+scartati+revisione)', len(pub.get('scartati', [])))
print('approvati', len(a))
lingue_pres = collections.Counter(tuple(l for l in L if ha(e, l)) for e in a)
print('combinazioni di lingue presenti:', {'+'.join(k): v for k, v in lingue_pres.most_common()})
orig = collections.Counter((e.get('origine') or '?', all(ha(e, l) for l in L)) for e in a)
print('origine x in6:', {f'{o} {"6L" if s else "solo-it"}': n for (o, s), n in orig.most_common()})
print('chiavi lingue nei non tradotti:', collections.Counter(tuple(sorted((e.get('lingue') or {}).keys())) for e in a if not all(ha(e, l) for l in L)).most_common(5))
for l in L:
    manca_tr = [e for e in a if not ha(e, l)]
    con = [e for e in a if ha(e, l)]
    print(f'{l}: senza traduzione {len(manca_tr)}; tradotti {len(con)} di cui con coppie {sum(1 for e in con if e["id"] in coppie[l])}; '
          f'non tradotti ma con coppie già giudicate {sum(1 for e in manca_tr if e["id"] in coppie[l])}')
print('IT approvati senza coppie it:', sum(1 for e in a if e['id'] not in coppie['it']))
n_ind = [len(e.get('indizi') or []) for e in a]
car = [sum(len(x) for x in (e.get('indizi') or [])) for e in a]
print('indizi per enigma', collections.Counter(n_ind).most_common(), 'caratteri medi indizi IT', sum(car) // len(car))
print('con spiegazioni IT', sum(1 for e in a if e.get('spiegazioni')))
print('difficolta', collections.Counter(e.get('difficolta') for e in a).most_common())
print('categorie (prime 12)', collections.Counter(e.get('categoria') for e in a).most_common(12))
es = [e for e in a if not all(ha(e, l) for l in L)][:3]
for e in es:
    print('ESEMPIO', json.dumps({k: v for k, v in e.items() if k not in ('storia',)}, ensure_ascii=False)[:900])
e6 = [e for e in a if all(ha(e, l) for l in L)][:1]
for e in e6:
    print('ESEMPIO 6L', json.dumps(e, ensure_ascii=False)[:1500])
