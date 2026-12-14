# Regia della fase 300: A (8099) va avanti in ordine; quando B (8098) finisce, C riparte su 8098 da A al contrario;
# quando insieme coprono tutto A si fermano, si uniscono B e C in out/ e parte la fase completa (verifica + traduzioni).
import os, json, time, subprocess, signal
os.chdir('/workspace/affinita_mira')
A, B = 7364, 7281
def vivo(p):
    try: os.kill(p, 0); return True
    except OSError: return False
def log(*a): print(time.strftime('%H:%M:%S'), *a, flush=True)
while vivo(B): time.sleep(20)
log('B finita')
cand = json.load(open('candidati_300_A.json'))
json.dump({s: cand[s] for s in reversed(list(cand))}, open('candidati_300_A_rev.json', 'w'), ensure_ascii=False)
os.makedirs('out300C', exist_ok=True)
subprocess.run('cp out/punteggi.jsonl out300C/punteggi.jsonl', shell=True, check=True)
semeC = sum(1 for _ in open('out300C/punteggi.jsonl'))
C = subprocess.Popen(['python3', 'mira_catalogo_solo.py', 'candidati_300_A_rev.json', 'out300C', 'http://127.0.0.1:8098/v1/chat/completions', '6'],
                     env=dict(os.environ, SOLO_PUNTEGGI='1'), stdout=open('log/calcolo300C.txt', 'w'), stderr=subprocess.STDOUT)
log('C partita, seme', semeC)
def coppie(fn):
    f = set()
    for r in open(fn):
        try: d = json.loads(r); f.add((d['s'], d['w']))
        except Exception: pass
    return f
prima, fermo = None, 0
while vivo(A) and C.poll() is None:
    time.sleep(60)
    f = coppie('out/punteggi.jsonl') | coppie('out300C/punteggi.jsonl')
    m = sum(1 for s, ws in cand.items() for w in ws if (s, w) not in f)
    fermo = fermo + 1 if m == prima else 0; prima = m
    log('mancanti A', m)
    if m == 0 or fermo >= 3: break
for p in (A, C.pid):
    if vivo(p): os.kill(p, signal.SIGTERM)
time.sleep(10)
righe = []
for fn, seme in (('out/punteggi.jsonl', 0), ('out300B/punteggi.jsonl', int(open('out300B/seme.txt').read())), ('out300C/punteggi.jsonl', semeC)):
    for i, r in enumerate(open(fn)):
        if i < seme: continue
        try: json.loads(r); righe.append(r if r.endswith('\n') else r + '\n')
        except Exception: pass
viste, uniche = set(), []
for r in righe:
    d = json.loads(r); k = (d['s'], d['w'])
    if k not in viste: viste.add(k); uniche.append(r)
open('out/punteggi.jsonl.nuovo', 'w').writelines(uniche); os.replace('out/punteggi.jsonl.nuovo', 'out/punteggi.jsonl')
log('unite', len(uniche), 'coppie uniche in out/punteggi.jsonl')
with open('log/calcolo300.txt', 'w') as lg:
    subprocess.run(['python3', 'mira_catalogo_solo.py', 'candidati_300.json', 'out', 'http://127.0.0.1:8099/v1/chat/completions', '8'], stdout=lg, stderr=subprocess.STDOUT)
open('log/FINE300', 'w').write(time.strftime('%c') + '\n')
log('FINE300')
