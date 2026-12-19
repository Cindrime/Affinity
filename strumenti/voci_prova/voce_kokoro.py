# Kokoro 82M (Apache 2.0) con kokoro-onnx, solo processore.
import sys, urllib.request, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comune import gira
from kokoro_onnx import Kokoro
B = "https://github.com/thewh1teagle/kokoro-onnx/releases/download/model-files-v1.0/"
for f in ("kokoro-v1.0.onnx", "voices-v1.0.bin"):
    if not os.path.exists(f):
        urllib.request.urlretrieve(B + f, f)
k = Kokoro("kokoro-v1.0.onnx", "voices-v1.0.bin")
for voce in sys.argv[1:]:
    gira("kokoro_" + voce, lambda t, l, v=voce: k.create(t, voice=v, speed=1.0, lang="it" if l == "it" else "en-us"))
