#!/usr/bin/env python3
"""Vettori «nostri» per lingua: word2vec addestrato da zero sulle frasi Leipzig (CC BY).

I vettori sono un'opera nostra (numeri calcolati), nessun dato CC BY-SA.
Uso: python3 vettori_nostri.py CARTELLA_LEIPZIG CARTELLA_USCITA lingua1 lingua2 ...
"""
import os, re, sys, tarfile, time

from gensim.models import Word2Vec

COD = {"it": "ita", "en": "eng", "es": "spa", "pt": "por", "fr": "fra", "de": "deu"}
TOKEN = re.compile(r"[a-zà-öø-ÿœæß]+(?:'[a-zà-öø-ÿ]+)?")


def frasi(percorso):
    with tarfile.open(percorso) as tf:
        for m in tf.getmembers():
            if m.name.endswith("-sentences.txt"):
                for riga in tf.extractfile(m):
                    testo = riga.decode("utf-8", "ignore").split("\t", 1)[-1].lower()
                    parole = TOKEN.findall(testo)
                    if len(parole) >= 4:
                        yield parole


def main():
    cartella, uscita, lingue = sys.argv[1], sys.argv[2], sys.argv[3:]
    os.makedirs(uscita, exist_ok=True)
    for l in lingue:
        t0 = time.time()
        tar = [f for f in os.listdir(cartella) if f.startswith(COD[l] + "_") and f.endswith(".tar.gz")][0]
        dati = list(frasi(os.path.join(cartella, tar)))
        m = Word2Vec(dati, vector_size=200, window=8, min_count=5, sg=1, negative=10, sample=1e-4,
                     workers=min(8, os.cpu_count() or 4), epochs=5)
        m.wv.save(os.path.join(uscita, f"{l}_w2v.kv"))
        print(l, "frasi", len(dati), "parole", len(m.wv), "minuti", round((time.time() - t0) / 60, 1), flush=True)
    open(os.path.join(uscita, "FATTO"), "w").write("ok")


if __name__ == "__main__":
    main()
