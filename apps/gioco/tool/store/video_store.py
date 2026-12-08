#!/usr/bin/env python3
"""Monta il video di anteprima dell'App Store (App Preview, iPhone 6,9": 886×1920, 30 fps)
dai fotogrammi di foto_store_test.dart con AFFINITY_VIDEO=1.

Uso: python3 tool/store/video_store.py [it en ...]
Scrive app_store/anteprime/<locale>.mp4 (H.264, audio stereo AAC muto: Apple chiede una traccia audio).
"""
import os
import subprocess
import sys

QUI = os.path.dirname(os.path.abspath(__file__))
APP = os.path.dirname(os.path.dirname(QUI))
LOCALE = {"it": "it", "en": "en-US", "es": "es-ES", "pt": "pt-BR", "fr": "fr-FR", "de": "de-DE"}


def monta(lingua):
    cartella = os.path.join(QUI, "video", lingua)
    righe = [r.split() for r in open(os.path.join(cartella, "durate.txt")) if r.strip()]
    elenco = os.path.join(cartella, "elenco.txt")
    with open(elenco, "w") as f:
        for nome, secondi in righe:
            f.write(f"file '{nome}.png'\nduration {secondi}\n")
        f.write(f"file '{righe[-1][0]}.png'\n")  # il concat vuole l'ultimo file ripetuto
    totale = sum(float(s) for _, s in righe)
    assert 15 <= totale <= 30, f"{lingua}: {totale:.1f} s (Apple vuole 15-30 s)"
    uscita = os.path.join(APP, "app_store", "anteprime", f"{LOCALE[lingua]}.mp4")
    os.makedirs(os.path.dirname(uscita), exist_ok=True)
    subprocess.run([
        "ffmpeg", "-y", "-loglevel", "error",
        "-f", "concat", "-safe", "0", "-i", elenco,
        "-f", "lavfi", "-i", "anullsrc=channel_layout=stereo:sample_rate=44100",
        "-vf", "fps=30,scale=886:1920,format=yuv420p,fade=t=out:st=%.2f:d=0.4" % (totale - 0.4),
        "-c:v", "libx264", "-profile:v", "high", "-level", "4.0", "-crf", "18", "-r", "30",
        "-c:a", "aac", "-b:a", "256k", "-t", "%.2f" % totale,
        "-movflags", "+faststart", uscita,
    ], check=True)
    print(f"{uscita}  {totale:.1f} s")


if __name__ == "__main__":
    for l in sys.argv[1:] or [d for d in LOCALE if os.path.isdir(os.path.join(QUI, "video", d))]:
        monta(l)
