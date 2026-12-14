# Rapporto della prova (prova_b300.py): velocità, costo e confronto coi punteggi già dati.
# Uso: python3 rapporto_b300.py lotti_b300.jsonl.gz uscita.jsonl PREZZO_ORA_DOLLARI [NOME_SCHEDA]
import json, sys, gzip, statistics as st
fin, fout, prezzo = sys.argv[1], sys.argv[2], float(sys.argv[3]); nome = sys.argv[4] if len(sys.argv) > 4 else 'scheda'
lotti = {(d['k'], d['l'], d['s'], str(d['a'])): d for d in map(json.loads, gzip.open(fin, 'rt', encoding='utf8'))}
out = [json.loads(r) for r in open(fout, encoding='utf8')]
visti = {}
for d in out: visti[(d['k'], d['l'], d['s'], str(d['a']))] = d
print(f"== {nome}: lotti {len(visti)}/{len(lotti)} (mancanti {len(set(lotti) - set(visti))}, doppioni {len(out) - len(visti)})")
ts = sorted(d['t'] for d in out); t_ini = min(d['t0'] for d in out); dur = ts[-1] - t_ini
# regime: dal 5% al 95% dei lotti finiti (senza riscaldamento e coda)
a, b = ts[len(ts) // 20], ts[len(ts) * 19 // 20]; regime = (len(ts) * 9 // 10) / ((b - a) / 60)
coppie = sum(d['n'] for d in out)
for etichetta, lm in (('totale', len(out) / (dur / 60)), ('a regime', regime)):
    cm = lm * coppie / len(out)
    print(f"{etichetta}: {lm:.0f} lotti/min, {cm:,.0f} coppie/min, {prezzo / 60 / cm * 1000:.5f} $ per 1.000 coppie")
print(f"durata {dur / 60:.1f} min, costo della prova {prezzo * dur / 3600:.2f} $ (solo calcolo, senza avvio)")
ct = sum(d.get('ct') or 0 for d in out); pt = sum(d.get('pt') or 0 for d in out)
print(f"token generati {ct:,} ({ct / dur:,.0f}/s), token letti {pt:,}")
lat = [d['t'] - d['t0'] for d in out]; print(f"latenza per lotto: mediana {st.median(lat):.1f} s, 95° {sorted(lat)[len(lat) * 95 // 100]:.1f} s")
# riferimenti misurati il 14/12 (stesso prompt, lotti da 150 parole)
for n_, lm, p in (('H200 vLLM FP8 (giudizio 2.150)', 840, 5.29), ('H200 vLLM FP8 (esteso 4.000)', 1000, 5.29), ('H200 llama Q4 3 copie', 89, 5.29), ('A40 llama Q4 24 posti', 31.4, 0.59)):
    print(f"rif. {n_}: {lm} lotti/min, {p / 60 / (lm * 150) * 1000:.5f} $ per 1.000 coppie")
def conf(k):
    xs = [(lotti[x], visti[x]) for x in visti if x[0] == k]
    return xs
# A: ripetibilità rispetto a FP8 sull'H200
dif = []; alti_ok = alti = 0
for L, d in conf('A'):
    for w in set(L['ref']) | set(d['r']):
        x, y = L['ref'].get(w, 0), d['r'].get(w, 0); dif.append(abs(x - y))
        if x >= 50: alti += 1; alti_ok += y >= 50
if dif: print(f"A ripetibilità (FP8 H200 → {nome}): differenza media {st.mean(dif):.1f} punti, parole >=50 rimaste >=50 {alti_ok}/{alti} ({100 * alti_ok / max(1, alti):.1f}%)")
# B: falsi alti del Q4
alti = giu = 0; esempi = []
for L, d in conf('B'):
    for w, v in L['ref'].items():
        if v >= 50:
            alti += 1; y = d['r'].get(w, 0)
            if y < 30: giu += 1; esempi.append(f"{L['s']}/{w} {v}→{y}")
if alti: print(f"B falsi alti: coppie Q4 >=50 {alti}, sotto 30 con FP8 {giu} ({100 * giu / alti:.1f}%); es. {', '.join(esempi[:12])}")
# C: copertura (parole mai giudicate)
nuove = sum(1 for L, d in conf('C') for v in d['r'].values() if v >= 50); tot = sum(L and d['n'] for L, d in conf('C'))
print(f"C copertura: coppie mai giudicate {tot}, ora >=50: {nuove} ({100 * nuove / max(1, tot):.2f}%)")
for L, d in conf('C'):
    if L.get('casi'): print(f"   {L['s']}: " + ", ".join(f"{w} {d['r'].get(w, 0)}" for w in L['casi']))
