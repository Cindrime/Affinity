# Libra TTS (Apache 2.0, 0.3B, distillato da Qwen3-TTS) con ONNX su processore.
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comune import gira
import soundfile as sf
from libra_tts import LibraTTS
tts = LibraTTS()
for v in ("nina", "sofia", "maya"):
    def genera(t, l, v=v):
        tts.save("tmp.wav", tts.synthesize(t, voice=v, lang=l, style="warm"))
        return sf.read("tmp.wav")
    gira("libra_" + v, genera)
