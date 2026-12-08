#!/usr/bin/env python3
"""Monta il video di anteprima dell'App Store (App Preview, iPhone 6,9": 886×1920, 30 fps)
dai fotogrammi di foto_store_test.dart con AFFINITY_VIDEO=1.

Uso: python3 tool/store/video_store.py [--natale] [it en ...]
Scrive app_store/anteprime/[natale/]<locale>.mp4 (H.264, audio stereo AAC muto: Apple chiede una traccia audio).
"""
import os
import subprocess
import sys

from PIL import Image, ImageDraw, ImageFilter

QUI = os.path.dirname(os.path.abspath(__file__))
APP = os.path.dirname(os.path.dirname(QUI))
DISSOLVENZA = 36  # fotogrammi (1,2 s a 30 fps) per il passaggio alla Home di Natale


def dissolvi(cartella, prima, dopo):
    """Dissolvenza circolare dall'orbe della Home: il fotogramma «dopo» si apre a cerchio sopra «prima»."""
    a = Image.open(os.path.join(cartella, prima + ".png")).convert("RGB")
    b = Image.open(os.path.join(cartella, dopo + ".png")).convert("RGB")
    w, h = a.size
    cx, cy = w / 2, h * 0.27
    rmax = max(((cx - x) ** 2 + (cy - y) ** 2) ** 0.5 for x in (0, w) for y in (0, h)) + 60
    nomi = []
    for i in range(1, DISSOLVENZA + 1):
        t = i / DISSOLVENZA
        t = t * t * (3 - 2 * t)  # parte e arriva piano
        r = rmax * t
        m = Image.new("L", (w, h), 0)
        ImageDraw.Draw(m).ellipse([cx - r, cy - r, cx + r, cy + r], fill=255)
        nome = f"d_{dopo}_{i:02d}"
        Image.composite(b, a, m.filter(ImageFilter.GaussianBlur(40))).save(os.path.join(cartella, nome + ".png"))
        nomi.append(nome)
    return nomi


LOCALE = {"it": "it", "en": "en-US", "es": "es-ES", "pt": "pt-BR", "fr": "fr-FR", "de": "de-DE"}


def monta(lingua, natale=False):
    cartella = os.path.join(QUI, "video_natale" if natale else "video", lingua)
    grezze = [r.split() for r in open(os.path.join(cartella, "durate.txt")) if r.strip()]
    righe = []
    for i, x in enumerate(grezze):
        if len(x) > 2 and x[2] == "dissolvi" and i > 0:
            righe += [(n, str(1 / 30)) for n in dissolvi(cartella, grezze[i - 1][0], x[0])]
        righe.append((x[0], x[1]))
    elenco = os.path.join(cartella, "elenco.txt")
    with open(elenco, "w") as f:
        for nome, secondi in righe:
            f.write(f"file '{nome}.png'\nduration {secondi}\n")
        f.write(f"file '{righe[-1][0]}.png'\n")  # il concat vuole l'ultimo file ripetuto
    totale = sum(float(s) for _, s in righe)
    assert 15 <= totale <= 30, f"{lingua}: {totale:.1f} s (Apple vuole 15-30 s)"
    uscita = os.path.join(APP, "app_store", "anteprime", *(["natale"] if natale else []), f"{LOCALE[lingua]}.mp4")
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
    # python3 video_store.py [--natale] [it en ...]
    natale = "--natale" in sys.argv
    lingue = [a for a in sys.argv[1:] if a != "--natale"]
    base = os.path.join(QUI, "video_natale" if natale else "video")
    for l in lingue or [d for d in LOCALE if os.path.isdir(os.path.join(base, d))]:
        monta(l, natale)
