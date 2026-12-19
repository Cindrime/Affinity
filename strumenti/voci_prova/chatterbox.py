# Chatterbox Multilingual (MIT) che clona la voce di Mira dal campione del sito.
import sys, os, json, base64, urllib.request
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comune import gira
import torch
torch.set_num_threads(os.cpu_count())
UA = {"user-agent": "Mozilla/5.0 (X11; Linux x86_64) VociProva/1.0"}
j = None
for v in (2, 1):
    try:
        j = json.loads(urllib.request.urlopen(urllib.request.Request(f"https://cindrime.eu/api/aehtra/voce-campione?v={v}", headers=UA), timeout=60).read())
        if j.get("wav"):
            break
    except Exception as e:
        print("campione", v, e)
open("rif.wav", "wb").write(base64.b64decode(j["wav"]))
_load = torch.load
torch.load = lambda *a, **k: _load(*a, **{**k, "map_location": "cpu"})
from chatterbox.mtl_tts import ChatterboxMultilingualTTS
m = ChatterboxMultilingualTTS.from_pretrained(device="cpu")

def genera(t, l):
    with torch.inference_mode():
        w = m.generate(t, language_id=l, audio_prompt_path="rif.wav")
    return w.squeeze().cpu().numpy(), m.sr

gira("chatterbox", genera)
