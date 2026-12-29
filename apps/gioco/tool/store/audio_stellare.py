"""Monta le anteprime App Store dai frame Flutter e dai campioni di Allusive."""
from pathlib import Path
import json
import subprocess
import sys

app = Path(__file__).resolve().parents[2]
out = app/'app_store/stellare/anteprime'
locali = {'it':'it','fr':'fr-FR','en':'en-US','de':'de-DE','es':'es-ES','pt':'pt-BR'}


def verifica_scrigno(file):
    # Dal dialogo visibile al taglio su Avventura. Un cambio di superficie
    # non deve lasciare nemmeno un singolo fotogramma privo di oggetto.
    inizio, fine = 342, 431
    area = 80 * 72
    grigi = subprocess.check_output([
        'ffmpeg', '-nostdin', '-v', 'error', '-threads', '2',
        '-ss', str(inizio / 30), '-i', file, '-frames:v', str(fine - inizio),
        '-filter_threads', '1', '-vf', 'crop=200:180:342:800,scale=80:72,format=gray',
        '-f', 'rawvideo', '-'])
    assert len(grigi) == area * (fine - inizio)
    vuoti = [inizio + i for i in range(fine - inizio)
             if sum(v > 130 for v in grigi[i*area:(i+1)*area]) < 45]
    if vuoti:
        raise ValueError(f'{file.name} · forziere o premio assente ai frame {vuoti}')


def monta(lingua):
    cartella = app/'build/celestial'/lingua/'video'
    sorgente = cartella/'gioco.mp4'
    destinazione = out/(locali[lingua]+'.mp4')
    # Suoni locali originali del gioco. Le azioni della tastiera hanno tempi
    # diversi in ogni lingua e sono allineate al numero di frame di Flutter.
    eventi = [(0,'musica_calma'), (0,'musica_calda')]
    for riga in (cartella/'eventi.txt').read_text().splitlines():
        n, effetto = riga.split()
        assert 0 <= int(n) < 600 and effetto in {
            'tocco','tocco_2','scia_2','scia_4','indizio','trovata','costellazione','moneta','raro','firma'}
        eventi.append((int(n), effetto))
    cmd = ['ffmpeg','-nostdin','-v','error','-y','-i',sorgente]
    tracce = []
    for i, (n, nome) in enumerate(eventi,1):
        cmd.extend(['-i',app/'assets/suoni'/(nome+'.mp3')])
        gain = {'tocco':0.50,'tocco_2':0.50,'trovata':0.82,'raro':0.56,
                'musica_calma':1.32,'musica_calda':1.05,'firma':0.88}.get(nome,0.84)
        filtri = ['aresample=48000', 'aformat=channel_layouts=stereo',f'volume={gain}']
        if i <= 2:
            filtri += ['atrim=duration=20','afade=t=in:st=0:d=0.25' if i==1 else
                       'afade=t=in:st=4:d=4,afade=t=out:st=10:d=6']
        else:
            filtri += [f'adelay={1600*n}S:all=1']
        tracce.append(f'[{i}:a]'+','.join(filtri)+f'[s{i}]')
    tracce.append(''.join(f'[s{i+1}]' for i in range(len(eventi))) +
                  f'amix=inputs={len(eventi)}:duration=first:normalize=0,volume=1.38,'
                  'alimiter=limit=0.84:level=false:latency=1,afade=t=out:st=19:d=1[a]')
    cmd += ['-filter_complex',';'.join(tracce),'-map','0:v:0','-map','[a]',
            '-c:v','copy','-c:a','aac','-b:a','256k','-ac','2','-ar','48000',
            '-map_metadata','-1','-movflags','+faststart',destinazione]
    subprocess.run(cmd,check=True)
    dati=json.loads(subprocess.check_output(['ffprobe','-v','error','-show_streams',
                                            '-of','json',destinazione]))['streams']
    video,audio=dati
    assert (video['codec_name'],video['width'],video['height'],video['pix_fmt'],
            video['avg_frame_rate'],video['nb_frames'])==('h264',886,1920,'yuv420p','30/1','600')
    assert 10_000_000 <= int(video['bit_rate']) <= 12_000_000
    assert (audio['codec_name'],audio['channels'],int(audio['sample_rate']))==('aac',2,48000)
    assert all(abs(float(s['duration'])-20)<.04 for s in dati)
    subprocess.run(['ffmpeg','-nostdin','-v','error','-xerror','-threads','2','-i',
                    destinazione,'-f','null','-'],check=True)
    verifica_scrigno(destinazione)
    print(destinazione.name,video['bit_rate'],audio['bit_rate'],flush=True)


if __name__ == '__main__':
    out.mkdir(exist_ok=True,parents=True)
    for lingua in sys.argv[1:] or locali:
        monta(lingua)
