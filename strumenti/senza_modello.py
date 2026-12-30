"""Verifica di risorse e codice prima di consegnare l'archivio a TestFlight."""
import sys
from pathlib import Path


def controlla(root):
    if not root.is_dir():
        raise ValueError('Cartella app assente')
    size = 0
    for p in root.rglob('*'):
        nome = p.name.lower()
        if (nome in {'allusivemodel','tokens.db','allusive_r8','allusive_r9','allusive_r13'}
                or nome.startswith(('allusive_r8.', 'allusive_r9.', 'allusive_r13.', 'allusiver8plugin'))
                or nome.endswith(('.r8','.r9','.r13','.safetensors','.pt','.onnx','.mlmodelc','.gguf','.tflite'))):
            raise ValueError('Modello trovato in ' + str(p.relative_to(root)))
        if p.is_file():
            size += p.stat().st_size
    if not 0 < size < 680_000_000:
        raise ValueError('Dimensione app anomala')
    print('Senza modello, byte prima della compressione',size)


if __name__ == '__main__':
    app = Path(sys.argv[1])
    controlla(app)
    if not (app/'Runner').is_file():
        raise ValueError('Runner assente')
    for f in sys.argv[2:]:
        data = Path(f).read_text().lower()
        if any(s in data for s in ('allusiver8plugin','allusive_r8','allusive_r9','allusivemodel','allusive_r13')):
            raise ValueError('Plugin locale presente in ' + f)
