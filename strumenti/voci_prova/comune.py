"""Pezzi comuni per le voci di prova: frasi, misura del tempo, uscita nel log.

L'audio esce nel log in base64 (righe VOCE|...), perché da fuori si leggono i
log ma non gli artefatti. Ogni riga di tempo: TEMPO|voce|n|secondi_calcolo|secondi_audio.
"""
import base64, json, os, subprocess, sys, time

QUI = os.path.dirname(os.path.abspath(__file__))
FRASI = json.load(open(os.path.join(QUI, "frasi.json"), encoding="utf-8"))
USCITA = os.environ.get("USCITA", "/tmp/voci")
os.makedirs(USCITA, exist_ok=True)
SOLO = {int(x) for x in os.environ.get("SOLO", "").split(",") if x}  # per i modelli lenti: solo alcune frasi


def salva(voce, n, audio, sr, secondi):
    import numpy as np, soundfile as sf
    audio = np.asarray(audio, dtype="float32").reshape(-1)
    wav = f"{USCITA}/{voce}_{n:02d}.wav"
    mp3 = wav[:-4] + ".mp3"
    sf.write(wav, audio, sr)
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", wav, "-ac", "1", "-b:a", "64k", mp3], check=True)
    durata = len(audio) / sr
    print(f"TEMPO|{voce}|{n}|{secondi:.2f}|{durata:.2f}", flush=True)
    b = base64.b64encode(open(mp3, "rb").read()).decode()
    pezzi = [b[i:i + 3000] for i in range(0, len(b), 3000)]
    for i, p in enumerate(pezzi):
        print(f"VOCE|{voce}|{n}|{i}|{len(pezzi)}|{p}", flush=True)


def campione_mira():
    """Scarica dal sito il campione della voce v2 di Mira (rif.wav) e ne torna il testo."""
    import urllib.request
    ua = {"user-agent": "Mozilla/5.0 (X11; Linux x86_64) VociProva/1.0"}
    for v in (2, 1):
        try:
            j = json.loads(urllib.request.urlopen(urllib.request.Request(f"https://cindrime.eu/api/aehtra/voce-campione?v={v}", headers=ua), timeout=60).read())
            if j.get("wav"):
                open("rif.wav", "wb").write(base64.b64decode(j["wav"]))
                return j["testo"]
        except Exception as e:
            print("campione", v, e)


def gira(voce, genera, lingue=("it", "en")):
    """genera(testo, lingua) -> (audio, sr). La prima frase scalda il modello."""
    print(f"INIZIO|{voce}|cpu={os.cpu_count()}", flush=True)
    genera("Ciao.", "it")
    for n, (lingua, testo) in enumerate(FRASI, 1):
        if lingua not in lingue or (SOLO and n not in SOLO):
            continue
        t = time.time()
        try:
            audio, sr = genera(testo, lingua)
        except Exception as e:
            print(f"ERRORE|{voce}|{n}|{e!r}"[:500], flush=True)
            continue
        salva(voce, n, audio, sr, time.time() - t)
    print(f"FINE|{voce}", flush=True)
