# ZONOS3-Mini (Apache 2.0): voce italiana Ginevra e voce di Mira dal campione.
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comune import gira, campione_mira
import torch
import soundfile as sf
from huggingface_hub import hf_hub_download
from safetensors.torch import load_file
from transformers import AutoProcessor, Zonos3MiniForConditionalGeneration
from transformers.audio_utils import load_audio
torch.set_num_threads(os.cpu_count())
M = "Zyphra/ZONOS3-Mini"
proc = AutoProcessor.from_pretrained(M)
mod = Zonos3MiniForConditionalGeneration.from_pretrained(M, dtype=torch.float32)
voci = {"zonos3_ginevra": {"speaker_audio_codes": [load_file(hf_hub_download(M, "voices/Ginevra_it_F_1.safetensors"))["codes"]]}}
campione_mira()
sr_in = proc.feature_extractor.sampling_rate
f = proc.feature_extractor(load_audio("rif.wav", sampling_rate=sr_in), sampling_rate=sr_in, return_tensors="pt")
with torch.no_grad():
    voci["zonos3_mira"] = {"speaker_embeddings": mod.get_speaker_embeddings(f.input_features, f.input_features_mask).speaker_embeddings}

def fa(extra):
    def genera(t, l):
        conv = [{"role": "user", "content": [{"type": "audio"}, {"type": "text", "text": t}]}]
        x = proc.apply_chat_template(conv, tokenize=True, return_dict=True, processor_kwargs={"language": l, **extra})
        with torch.inference_mode():
            o = mod.generate(**x, return_dict_in_generate=True)
        a = proc.decode(o.audio_sequences, o.sequences)
        proc.save_audio(a, "tmp.wav")
        return sf.read("tmp.wav")
    return genera

for nome, extra in voci.items():
    gira(nome, fa(extra))
