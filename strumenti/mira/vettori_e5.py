#!/usr/bin/env python3
"""Vocabolario e vettori per lingua con multilingual-e5-large (MIT).

Vocabolario: parole più frequenti dalla lista Leipzig (CC BY) della lingua, oppure da Tatoeba
(CC BY) se manca, più tutte le traduzioni e forme delle parole del gioco (Wikidata, CC0).
I vettori sono calcolati da noi: nessun dato CC BY-SA.
Uso: python3 vettori_e5.py CARTELLA_FONTI parole_wikidata.json CARTELLA_USCITA [N]
"""
import bz2, collections, glob, json, os, re, sys, tarfile

import numpy as np

FONTI, PAROLE, USCITA = sys.argv[1], sys.argv[2], sys.argv[3]
N = int(sys.argv[4]) if len(sys.argv) > 4 else 80000
LINGUE = {"it": "ita", "en": "eng", "es": "spa", "pt": "por", "fr": "fra", "de": "deu"}
LETTERE = {
    "it": "a-zàèéìíòóùú'", "en": "a-z'", "es": "a-záéíóúüñ", "pt": "a-záâãàçéêíóôõú",
    "fr": "a-zàâæçéèêëîïôœùûüÿ'", "de": "a-zäöüß",
}
os.makedirs(USCITA, exist_ok=True)
gioco = json.load(open(PAROLE))


def da_leipzig(cod3):
    for t in sorted(glob.glob(f"{FONTI}/leipzig/{cod3}_*.tar.gz")):
        try:
            with tarfile.open(t) as tf:
                for m in tf.getmembers():
                    if m.name.endswith("-words.txt"):
                        conta = collections.Counter()
                        for riga in tf.extractfile(m).read().decode("utf-8", "ignore").splitlines():
                            parti = riga.split("\t")
                            if len(parti) >= 3 and parti[2].isdigit():
                                conta[parti[1]] += int(parti[2])
                        return conta, os.path.basename(t)
        except Exception as ex:
            print("errore", t, ex, flush=True)
    return None, None


def da_tatoeba(cod3, lingua):
    conta = collections.Counter()
    with bz2.open(f"{FONTI}/tatoeba/{cod3}_sentences.tsv.bz2", "rt", encoding="utf-8") as f:
        for riga in f:
            testo = riga.rstrip("\n").split("\t")[-1]
            for w in re.findall(r"[\wÀ-ÿ'’]+", testo):
                conta[w] += 1
    return conta, "tatoeba"


def main():
    from sentence_transformers import SentenceTransformer
    modello = SentenceTransformer("intfloat/multilingual-e5-large", device="cuda")
    resoconto = {}
    for lingua, cod3 in LINGUE.items():
        conta, fonte = da_leipzig(cod3)
        if not conta:
            conta, fonte = da_tatoeba(cod3, lingua)
        ok = re.compile(f"^[{LETTERE[lingua]}]{{2,30}}$")
        scelte, viste = [], set()
        for w, _ in conta.most_common():
            chiave = w if lingua == "de" else w.lower()
            if chiave in viste or not ok.match(chiave.lower()):
                continue
            viste.add(chiave)
            scelte.append(chiave)
            if len(scelte) >= N:
                break
        extra = 0
        for rec in gioco.values():
            for w in [(rec.get("traduzioni") or {}).get(lingua)] + (rec.get("forme") or {}).get(lingua, []):
                if w and w not in viste:
                    viste.add(w)
                    scelte.append(w)
                    extra += 1
        vet = modello.encode(["query: " + w for w in scelte], batch_size=512, normalize_embeddings=True,
                             convert_to_numpy=True, show_progress_bar=False)
        np.save(f"{USCITA}/{lingua}_vettori.npy", vet.astype(np.float16))
        open(f"{USCITA}/{lingua}_parole.txt", "w").write("\n".join(scelte))
        resoconto[lingua] = {"fonte_vocabolario": fonte, "parole": len(scelte), "parole_del_gioco_aggiunte": extra}
        print(lingua, resoconto[lingua], flush=True)
    json.dump(resoconto, open(f"{USCITA}/resoconto.json", "w"), indent=1)
    open(f"{USCITA}/FATTO", "w").write("ok")


if __name__ == "__main__":
    main()
