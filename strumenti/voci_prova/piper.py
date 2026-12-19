# Piper, voce italiana «paola» (dati CC0, modello MIT), solo processore.
import sys, os, wave, io
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comune import gira
import numpy as np
from piper import PiperVoice
from huggingface_hub import hf_hub_download
R = "rhasspy/piper-voices"
m = hf_hub_download(R, "it/it_IT/paola/medium/it_IT-paola-medium.onnx")
hf_hub_download(R, "it/it_IT/paola/medium/it_IT-paola-medium.onnx.json")
v = PiperVoice.load(m)

def genera(t, l):
    a = np.concatenate([c.audio_float_array for c in v.synthesize(t)])
    return a, v.config.sample_rate

gira("piper_paola", genera, lingue=("it",))
