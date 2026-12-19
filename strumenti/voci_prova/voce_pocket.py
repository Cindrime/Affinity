# Pocket TTS (Kyutai, CC BY 4.0) modello italiano grande, voci VCTK (CC BY 4.0).
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comune import gira
from pocket_tts import TTSModel
it = TTSModel.load_model(language="italian_24l")
en = TTSModel.load_model(language="english")
for v in ("vera", "eve", "fantine"):
    s_it, s_en = it.get_state_for_audio_prompt(v), en.get_state_for_audio_prompt(v)
    gira("pocket_" + v, lambda t, l, a=s_it, b=s_en: ((it.generate_audio(a, t) if l == "it" else en.generate_audio(b, t)).numpy(), it.sample_rate))
