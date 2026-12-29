#!/usr/bin/env python3
"""Tutte le parole di una lingua, con la parola del gioco che le somiglia di piu' (29/12/2026).

  python3 calcola.py <lingua> <cartella di lavoro> <GB di testo>

Testi: FineWeb e FineWeb-2 (ODC-BY). Composti e nomi: Wikidata (CC0), da wikidata.py.
1. legge il testo, conta le parole e in quanti documenti stanno;
2. addestra vettori con le sotto-parole (fastText, MIT) sullo stesso testo;
3. per ogni parola che il gioco non ha cerca la piu' vicina fra le parole comuni del gioco.
Scrive data/parole/<lingua>/p<n>.txt.gz, una riga per parola (formato in eco/tutte_parole.js).
"""
import collections, gzip, hashlib, json, os, pickle, re, subprocess, sys, time, unicodedata, urllib.request
import numpy as np

L, W, GB = sys.argv[1], sys.argv[2], float(sys.argv[3])
RADICE = os.path.abspath(os.path.join(os.path.dirname(__file__), "../.."))
PARTI = 128
os.makedirs(W, exist_ok=True)
T0 = time.time()
def log(*a): print(f"[{int(time.time()-T0)}s]", *a, flush=True)

def piana(t):
    t = unicodedata.normalize("NFC", t).lower().replace("œ", "oe").replace("æ", "ae").replace("ß", "ss")
    t = "".join(c for c in unicodedata.normalize("NFD", t) if not "\u0300" <= c <= "\u036f")
    return re.sub(r"[\s'’-]", "", t)
def parte(k): return int(hashlib.sha256(k.encode()).hexdigest()[:8], 16) % PARTI

LETTERE = "a-zàèéìòùáíóúçâêîôûãõñäöüßëïœæ"
PAROLA = re.compile(rf"[^\W\d_]+(?:['’][^\W\d_]+)*", re.U)
BUONA = re.compile(rf"^[{LETTERE}]{{2,30}}$")

# ---------------------------------------------------------------- testo
def elenco_file():
    repo, cart = ("HuggingFaceFW/fineweb", "sample/10BT") if L == "en" else ("HuggingFaceFW/fineweb-2", "data/" + {
        "it": "ita_Latn", "es": "spa_Latn", "pt": "por_Latn", "fr": "fra_Latn", "de": "deu_Latn"}[L] + "/train")
    j = json.load(urllib.request.urlopen(f"https://huggingface.co/api/datasets/{repo}/tree/main/{cart}?limit=1000"))
    f = [x["path"] for x in j if x["path"].endswith(".parquet")]
    return [f"https://huggingface.co/datasets/{repo}/resolve/main/{p}" for p in f]

def documenti():
    import fsspec, pyarrow.parquet as pq
    fs = fsspec.filesystem("http", block_size=16 << 20)
    tutti = elenco_file(); scelti = tutti[:: max(1, len(tutti) // 8)][:8]
    log("file", len(tutti), "usati", len(scelti))
    aperti = [pq.ParquetFile(fs.open(u)) for u in scelti]
    for g in range(max(p.num_row_groups for p in aperti)):
        for p in aperti:
            if g >= p.num_row_groups: continue
            for k in range(3):
                try: tab = p.read_row_group(g, columns=["text"]); break
                except Exception as e: log("riprovo", e); time.sleep(10)
            else: continue
            yield from (x.as_py() for x in tab.column("text"))

ft, CONTI = W + "/fastText/fasttext", W + "/conti.pkl"
ADDESTRA = float(os.environ.get("ADDESTRA_GB", "4"))  # il conteggio usa tutto il testo, i vettori ne bastano una parte
def leggi_e_addestra():
    conta, doc = collections.Counter(), collections.Counter()
    corpus = W + "/testo.txt"; scritti = 0; n = 0
    with open(corpus, "w", encoding="utf8") as f:
        for t in documenti():
            t = unicodedata.normalize("NFC", t).lower().replace("’", "'")
            tok = []
            for w in PAROLA.findall(t):
                tok += [x for x in w.split("'") if len(x) > 1] if L != "en" else [w.split("'")[0]] if len(w.split("'")[0]) > 1 else []
            if len(tok) < 20: continue
            conta.update(tok); doc.update(set(tok))
            r = " ".join(tok) + "\n"; g = len(r.encode()); scritti += g; n += 1
            if scritti <= ADDESTRA * 1e9: f.write(r)
            if n % 100000 == 0:
                log(n, "documenti", round(scritti / 1e9, 2), "GB", len(conta), "forme")
                minimo = 1
                while len(conta) > 12_000_000:  # le parole viste una volta sola sono rumore
                    for w in [w for w, c in conta.items() if c <= minimo]: del conta[w]; doc.pop(w, None)
                    minimo += 1
            if scritti > GB * 1e9: break
    usate = sum(conta.values()); log("testo pronto", n, "documenti,", usate, "parole,", len(conta), "forme diverse")

    # ---------------------------------------------------------------- vettori
    if not os.path.exists(W + "/fastText/fasttext"):
        subprocess.run(["git", "clone", "-q", "--depth", "1", "https://github.com/facebookresearch/fastText", W + "/fastText"], check=True)
        subprocess.run(["make", "-s", "-C", W + "/fastText"], check=True)
    subprocess.run([ft, "skipgram", "-input", corpus, "-output", W + "/m", "-dim", "128", "-minCount", "5", "-epoch", os.environ.get("EPOCHE", "1"),
                    "-minn", "3", "-maxn", "6", "-ws", "6", "-neg", "8", "-t", "1e-4", "-bucket", "2000000", "-thread", str(os.cpu_count()), "-verbose", "1"], check=True)
    os.remove(corpus); log("vettori addestrati")
    # solo le parole che servono dopo
    buone = {w: (c, doc[w]) for w, c in conta.items() if c >= 3}
    with open(CONTI, "wb") as f: pickle.dump((buone, n, usate), f)

if not (os.path.exists(CONTI) and os.path.exists(W + "/m.bin")): leggi_e_addestra()
if os.environ.get("SOLO_VETTORI"): sys.exit(0)
if not os.path.exists(ft):
    subprocess.run(["git", "clone", "-q", "--depth", "1", "https://github.com/facebookresearch/fastText", W + "/fastText"], check=True)
    subprocess.run(["make", "-s", "-C", W + "/fastText"], check=True)
with open(CONTI, "rb") as f: buone, n, usate = pickle.load(f)
conta = collections.Counter({w: c for w, (c, _) in buone.items()}); doc = {w: d for w, (_, d) in buone.items()}; del buone

def vettori(parole):
    r = subprocess.run([ft, "print-word-vectors", W + "/m.bin"], input="\n".join(parole) + "\n", capture_output=True, text=True, check=True).stdout.splitlines()
    m = np.zeros((len(parole), 128), np.float32)
    for i, x in enumerate(r): m[i] = np.array(x.rsplit(" ", 128)[-128:] if x[-1] != " " else x.split()[-128:], np.float32)
    return m
norma = lambda m: m / np.maximum(np.linalg.norm(m, axis=1, keepdims=True), 1e-6)

voc = open(RADICE + ("/apps/gioco/assets/dati/vocabolario.txt" if L == "it" else f"/data/motore/{L}/vocabolario.txt"), encoding="utf8").read().split("\n")
voc = [v for v in voc if v]; gia = {piana(v) for v in voc}
# bersagli: le parole piu' usate del gioco, quelle con i voti migliori
bers = [v for v in voc if BUONA.match(v) and len(v) > 2 and conta[v] >= 50][:40000]
V = vettori(bers); medio = V.mean(0); V = norma(V - medio); log("bersagli", len(bers))

nuove = {}
for w, c in conta.items():
    if c < 3 or doc[w] < 3 or not BUONA.match(w) or re.search(r"(.)\1\1", w): continue
    k = piana(w)
    if k in gia or len(k) < 3: continue
    if k not in nuove or conta[nuove[k]] < c: nuove[k] = w
log("parole nuove", len(nuove))

def simili(parole, medie=None):
    out = []
    for i in range(0, len(parole), 60000):
        b = parole[i:i + 60000]
        m = norma((vettori(b) if medie is None else medie[i:i + 60000]) - medio)
        for x in range(0, len(b), 4000):  # a pezzi: 60.000 x 40.000 insieme sono 10 GB e la macchina muore
            s = m[x:x + 4000] @ V.T; j = s.argmax(1)
            out += [(bers[a], float(s[q, a])) for q, a in enumerate(j)]
        if i % 300000 == 0: log("  vicine", i)
    return out
SOGLIA = 0.42
chiavi = sorted(nuove); r = simili([nuove[k] for k in chiavi])
def riga(k, e, voce, segno=""): return "\t".join([k, e, "" if voce == k else voce, segno]).rstrip("\t") if e or voce != k or segno else k + "\t"

# errori di battitura: a una lettera da una parola del gioco centinaia di volte piu' usata. Restano, ma segnati «~».
def tolte(w): return {w[:i] + w[i + 1:] for i in range(len(w))}
freq = {}
for v in voc:
    p = piana(v)
    if BUONA.match(v) and len(p) > 3: freq[p] = max(freq.get(p, 0), conta[v])
vicine = collections.defaultdict(list)
for p, c in freq.items():
    if c >= 1000:
        for x in tolte(p): vicine[x].append(p)
def refuso(k, c):
    for q in {k} | tolte(k):
        if q != k and freq.get(q, 0) > 300 * c: return True
        for p in vicine.get(q, ()):
            if freq[p] <= 300 * c or abs(len(p) - len(k)) > 1: continue
            if len(p) != len(k): return True
            d = [i for i in range(len(k)) if k[i] != p[i]]
            if len(d) == 1 or (len(d) == 2 and d[1] == d[0] + 1 and k[d[0]] == p[d[1]] and k[d[1]] == p[d[0]]): return True
    return False
sospette = {k for k in chiavi if len(k) > 3 and refuso(k, conta[nuove[k]])}; log("forse refusi", len(sospette))
righe = {k: riga(k, e if s >= SOGLIA else "", nuove[k], "~" if k in sospette else "") for k, (e, s) in zip(chiavi, r)}
senza = sum(1 for _, s in r if s < SOGLIA)

# ---------------------------------------------------------------- composti e nomi (Wikidata)
comp = 0
p = f"{W}/wikidata.txt"
if os.path.exists(p):
    noti = {piana(v) for v in json.load(open(f"{RADICE}/data/composti/{L}.json", encoding="utf8"))["voci"]}
    # come nel gioco: le sigle del nazismo restano fuori
    vietata = re.compile(r"^(ss|sa|hj|nsdap|ns)[ -]") if L == "de" else None
    voci = {}
    for v in open(p, encoding="utf8"):
        v = re.sub(r"\s+", " ", unicodedata.normalize("NFC", v.strip()).lower().replace("’", "'").replace(".", ""))
        if not re.fullmatch(rf"[{LETTERE}][{LETTERE}' -]{{2,38}}[{LETTERE}]", v) or (vietata and vietata.match(v)): continue
        k = piana(v)
        if len(k) < 4 or k in gia or k in noti: continue
        if re.search(r"[ '-]", v): voci.setdefault(k, v)
        elif k not in righe: voci.setdefault(k, v)
    ks = [k for k in sorted(voci) if re.search(r"[ '-]", voci[k]) or k not in righe]
    pezzi = [[x for x in re.split(r"[\s'-]+", voci[k]) if len(x) > 2] or [k] for k in ks]
    unici = sorted({x for z in pezzi for x in z}); ind = {x: i for i, x in enumerate(unici)}; m = norma(vettori(unici) - medio)
    M = np.stack([m[[ind[x] for x in z]].mean(0) for z in pezzi]) + medio if ks else np.zeros((0, 128), np.float32)
    for k, (e, s) in zip(ks, simili(ks, M)):
        e = e if s >= SOGLIA else ""
        righe[k] = riga(k, e, voci[k]); comp += bool(re.search(r"[ '-]", voci[k]))

out = f"{RADICE}/data/parole/{L}"; os.makedirs(out, exist_ok=True)
parti = [[] for _ in range(PARTI)]
for k in sorted(righe): parti[parte(k)].append(righe[k])
for i, x in enumerate(parti):
    with open(f"{out}/p{i}.txt.gz", "wb") as f: f.write(gzip.compress(("\n" + "\n".join(x) + "\n").encode(), 9, mtime=0))
tot = {"formato": 1, "lingua": L, "parti": PARTI, "vocabolario": len(gia), "parole": len(righe) - comp, "composte": comp, "senzaLegame": senza, "sospette": len(sospette),
       "testo": {"documenti": n, "parole": usate}}
json.dump(tot, open(out + "/testa.json", "w"), ensure_ascii=False)
log(tot)
import random; random.seed(1)
for k, (e, s) in random.sample(list(zip(chiavi, r)), 60): print("  ", nuove[k], conta[nuove[k]], "->", e, round(s, 2))
