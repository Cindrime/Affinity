"""Ricezione monouso sul Mac di firma. Nessun URL, dato o chiave nei log."""
import base64
import hashlib
import os
import re
import shutil
import subprocess
import sys
import tarfile

from pathlib import Path


def extract(stream, root):
    allowed = {'parole.json','modello_r9_d/chat_template.jinja'}
    for k in 'ed':
        allowed.add(f'm_r9_{k}.pt')
        for name in ('config.json','rotazione.pt','model.safetensors','tokenizer.json','tokenizer_config.json'):
            allowed.add(f'modello_r9_{k}/{name}')
    budget = 2400000000
    root.mkdir()
    with tarfile.open(fileobj=stream, mode='r|') as archive:
        for member in archive:
            budget -= member.size
            if member.name not in allowed or not member.isfile() or budget < 0 or member.size <= 0:
                raise ValueError('archive')
            allowed.remove(member.name)
            dst = root/member.name
            dst.parent.mkdir(exist_ok=True)
            with dst.open('xb') as out:
                shutil.copyfileobj(archive.extractfile(member), out)
    if allowed:
        raise ValueError('incomplete')

def receive():
    os.umask(0o077)
    key = Path('once.pem')
    openssl = sys.argv[1]
    phase = sys.argv[2]
    if phase == 'key':
        key.write_text(os.environ.pop('ALLUSIVE_R8_ONCE').strip()+'\n')
    if phase in ('key','fetch'):
        packet = base64.b64decode(os.environ.pop('R8_LOCATOR').strip(), validate=True)
        fields = subprocess.check_output([openssl,'pkeyutl','-decrypt','-inkey',str(key),
                  '-pkeyopt','rsa_padding_mode:oaep','-pkeyopt','rsa_oaep_md:sha256'],input=packet).decode()
        if not re.fullmatch('[a-z0-9]{14} [a-f0-9]{40} [a-f0-9]{64}', fields):
            raise ValueError('locator')
        if phase=='key':
            return
        pod, name, digest = fields.split()
        url = f'https://{pod}-8000.proxy.runpod.net/{name}.cms'
        subprocess.run(['/usr/bin/curl','-q','-fs','--proto','=https','--retry','2',
            '--max-time','900','--max-filesize','2100000000','--output','sealed','--config','-'],
            input=('url = "'+url+'"\n').encode(),check=True)
        h = hashlib.sha256()
        with open('sealed','rb') as f:
            for block in iter(lambda:f.read(1048576),b''):
                h.update(block)
        if h.hexdigest()!=digest:
            raise ValueError('digest')
        return
    if phase!='open':
        raise ValueError('phase')
    subprocess.run([openssl,'cms','-decrypt','-binary','-inform','DER','-inkey',str(key),
                    '-in','sealed','-out','private.zst'],check=True)
    key.unlink()
    Path('sealed').unlink()
    with subprocess.Popen(['zstd','-dc','private.zst'],stdout=subprocess.PIPE) as p:
        with p.stdout:
            extract(p.stdout,Path('original'))
        if p.wait():
            raise ValueError('zstd')
    Path('private.zst').unlink()

if __name__=='__main__':
    try:
        receive()
    except Exception as e:
        sys.exit('Ricezione privata fallita / '+type(e).__name__)
