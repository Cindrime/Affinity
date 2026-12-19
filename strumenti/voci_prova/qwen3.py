# Qwen3-TTS Base (Apache 2.0) che clona la voce di Mira dal campione del sito.
import sys, os, json, base64, urllib.request
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comune import gira
import torch
from qwen_tts import Qwen3TTSModel
torch.set_num_threads(os.cpu_count())
UA = {"user-agent": "Mozilla/5.0 (X11; Linux x86_64) VociProva/1.0"}

def leggi(url):
    return json.loads(urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=60).read())

S = "https://cindrime.eu"
try:
    vers = int(leggi(S + "/api/aehtra/personalita").get("versioneVoce") or 2)
except Exception as e:
    print("personalita non letta:", e); vers = 2
j = None
for v in (vers, 2, 1):
    try:
        j = leggi(f"{S}/api/aehtra/voce-campione?v={v}")
        if j.get("wav"):
            print("Campione voce di Mira, versione", v, flush=True); break
    except Exception as e:
        print("campione", v, "non trovato:", e)
open("rif.wav", "wb").write(base64.b64decode(j["wav"]))
rif_txt = j["testo"]
dim = sys.argv[1]  # 1.7B o 0.6B
m = Qwen3TTSModel.from_pretrained(f"Qwen/Qwen3-TTS-12Hz-{dim}-Base", device_map="cpu", dtype=torch.float32)
p = m.create_voice_clone_prompt(ref_audio="rif.wav", ref_text=rif_txt, x_vector_only_mode=False)
L = {"it": "Italian", "en": "English"}

def genera(t, l):
    with torch.inference_mode():
        w, sr = m.generate_voice_clone(text=t, language=L[l], voice_clone_prompt=p)
    return w[0], sr

gira("qwen3_" + dim.replace(".", ""), genera)
