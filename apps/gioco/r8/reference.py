"""Confronto indipendente in float32 prima della firma. Solo file già verificati."""
import json
import torch
import torch.nn.functional as F
from transformers import AutoModel, AutoTokenizer


@torch.inference_mode()
def reference(root, release, work, languages, selective=False):
    words = json.loads((root / 'parole.json').read_bytes())
    pairs = [('it', 'candela', 'fuoco'), ('pt', 'vela', 'fogo')]
    values = torch.zeros(len(pairs))
    for key in 'ed':
        directory = root / f'modello_{release}_{key}'
        def load(path):
            return torch.load(path, map_location='cpu', weights_only=True)
        checkpoint = load(root / f'm_{release}_{key}.pt')
        tensors = {name: value.float() for name, value in checkpoint['m'].items()}
        rotation = load(directory / 'rotazione.pt')
        encoder = AutoModel.from_pretrained(directory, local_files_only=True, trust_remote_code=False,
                                             use_safetensors=True, dtype=torch.float32).eval()
        if selective:
            # Riproduzione indipendente della quantizzazione per riga sugli originali.
            matrices = list(tensors.values())
            if key=='d':
                matrices.extend(encoder.parameters())
            for matrix in matrices:
                if matrix.ndim != 2 or matrix.size(0) <= 1:
                    continue
                for rows in matrix.split(2048):
                    scale = (rows.abs().amax(1, keepdim=True)/127).clamp_min(1e-12)
                    rows.copy_((rows/scale).round().clamp(-127,127)*scale)
        tokenizer = AutoTokenizer.from_pretrained(directory, local_files_only=True, trust_remote_code=False)
        if type(encoder).__name__ != {'e':'ModernBertModel','d':'Qwen3Model'}[key]:
            raise ValueError('encoder')
        def vector(word):
            prompt = rotation['testo'].format(w=word, n=languages[lang])
            ids = tokenizer(prompt)['input_ids'][:32]
            hidden = encoder(input_ids=torch.tensor([ids])).last_hidden_state[0]
            pooling = rotation['p']
            row = hidden[-1] if pooling=='ultimo' else hidden[0] if pooling=='cls' else hidden.mean(0)
            centered = F.normalize(row, dim=0) - rotation['mu']
            return F.normalize(centered @ rotation['rot'], dim=0) * rotation['D']**0.5
        def layer(x, name, norm=False):
            w, b = tensors[name+'.weight'], tensors[name+'.bias']
            return F.layer_norm(x,w.shape,w,b) if norm else F.linear(x,w,b)
        def tower(x, side):
            y = layer(x,side+'.i')
            for block in ('b.0','b.1'):
                prefix = side+'.'+block+'.'
                z = layer(y,prefix+'0',True)
                y = y + layer(F.gelu(layer(z,prefix+'1')),prefix+'4')
            return layer(layer(y,side+'.o.0',True),side+'.o.1')
        for i,(lang,solution,guess) in enumerate(pairs):
            a,b = vector(solution),vector(guess)
            u,v = tower(a,'s'),tower(b,'p')
            vocab = words[lang][:checkpoint['nv'][lang]]
            if guess in vocab:
                v += F.linear(tensors['lib.'+lang+'.weight'][vocab.index(guess)], tensors['su.weight'])
            u,v = F.normalize(u,dim=0),F.normalize(v,dim=0)
            heads = checkpoint['o']['H']
            dots = (layer(u,'a')*layer(v,'c')).reshape(heads,-1).sum(1)
            dots *= u.numel()/16/(u.numel()/heads)**0.5
            cos = torch.stack([F.cosine_similarity(a,b,dim=0), u@v])*4
            x = torch.cat([dots,cos,layer(v,'fw'),layer(u,'fs')])
            x = layer(x,'m.0',True)
            for name in ('m.1','m.3'):
                x = F.gelu(layer(x,name))
            values[i] += (layer(x,'m.5').softmax(0) @ torch.arange(0.,101.,5.))/2
        del encoder
    if not torch.isfinite(values).all():
        raise ValueError('invalid reference')
    if selective:
        base = list(map(float,(work/'reference.txt').read_text().split()))
        if len(base)!=len(values) or any(abs(x-y)>1.1 or y>=100 for x,y in zip(base,values.tolist())):
            raise ValueError('Scarto fixture INT8')
    (work/('int8.txt' if selective else 'reference.txt')).write_text(' '.join(map(str,values.tolist())))
