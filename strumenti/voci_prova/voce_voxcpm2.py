# VoxCPM2 (Apache 2.0, 2B): voce disegnata da descrizione e voce di Mira clonata.
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comune import gira, campione_mira
import torch
from voxcpm import VoxCPM
torch.set_num_threads(os.cpu_count())
m = VoxCPM.from_pretrained("openbmb/VoxCPM2", load_denoiser=False, optimize=False, device="cpu")
sr = m.tts_model.sample_rate
testo_rif = campione_mira()
DESC = "(Giovane donna italiana, voce calda, naturale e fluida da presentatrice, sorridente)"
gira("voxcpm2_disegnata", lambda t, l: (m.generate(text=DESC + t, cfg_value=2.0, inference_timesteps=10), sr))
gira("voxcpm2_mira", lambda t, l: (m.generate(text=t, prompt_wav_path="rif.wav", prompt_text=testo_rif, reference_wav_path="rif.wav", cfg_value=2.0, inference_timesteps=10), sr))
