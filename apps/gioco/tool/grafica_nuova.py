#!/usr/bin/env python3
"""Grafica nuova (dicembre 2026): porta nell'app le immagini del rifacimento grafico.

Le immagini arrivano a lotti nella repo della grafica (cartelle lotto-NN/assets/grafica/... con gli
stessi percorsi dell'app). Dopo il controllo di ogni lotto si lancia questo script: copia le immagini
in apps/gioco/assets, aggiunge al pubspec le cartelle nuove e usa la nuova icona e la nuova schermata
di avvio (file in grafica_build/, fuori dal bundle). Il codice usa un'immagine nuova solo se c'è
(GraficaNuova), altrimenti quella di prima.

Uso (da apps/gioco):  python3 tool/grafica_nuova.py <cartella della repo grafica>
"""
import os, re, shutil, sys

sorgente = sys.argv[1]
app = os.getcwd()
# Immagini che servono solo fuori dal gioco (store, link): non entrano nell'app.
FUORI = {'assets/grafica/store/'}
TENUTE = {'assets/grafica/store/scheda_risultato.jpg'}
# Icona e avvio vanno nei file nativi (flutter_launcher_icons / flutter_native_splash), non nel bundle.
NATIVE = {'assets/grafica/marchio/icona_app.png', 'assets/grafica/marchio/icona_app_natale.png',
          'assets/grafica/marchio/icona_app_leggendaria.png', 'assets/grafica/marchio/avvio_splash.jpg'}
cartella_native = os.path.join(app, 'grafica_build')

# Misura e formato finali nell'app (lotti 54-67, 13/12/2026): gli originali arrivano grandi in PNG.
# (prefisso, estensione finale, larghezza, altezza, ritaglio al rapporto prima della riduzione)
CONVERTI = [
    ('assets/grafica/arte/carta_', '.webp', 768, 640, True),
    ('assets/grafica/studio/cornici/', '.webp', 384, 384, False),
    ('assets/grafica/studio/profilo/', '.jpg', 720, 1280, True),
    ('assets/grafica/studio/banner/', '.jpg', 1080, 216, True),
    ('assets/grafica/sigilli/', '.png', 256, 256, False),
    ('assets/grafica/ricompense/', '.png', 384, 384, False),
    ('assets/grafica/cornici/', '.png', 384, 384, False),
]


def converti(src, dest_senza_estensione, ext, w, h, ritaglia):
    from PIL import Image
    im = Image.open(src)
    im = im.convert('RGBA' if ext in ('.png', '.webp') and im.mode in ('RGBA', 'LA', 'P') else 'RGB')
    if ritaglia:  # taglio al centro allo stesso rapporto della misura finale
        r = w / h
        if im.width / im.height > r:
            nw = round(im.height * r)
            im = im.crop(((im.width - nw) // 2, 0, (im.width - nw) // 2 + nw, im.height))
        else:
            nh = round(im.width / r)
            im = im.crop((0, (im.height - nh) // 2, im.width, (im.height - nh) // 2 + nh))
    if im.size != (w, h):
        im = im.resize((w, h), Image.LANCZOS)
    dest = dest_senza_estensione + ext
    if ext == '.jpg':
        im.convert('RGB').save(dest, quality=82, progressive=True)
    elif ext == '.webp':
        im.save(dest, quality=84, method=6)
    else:
        im.save(dest)
    return dest

copiate, cartelle = 0, set()
for lotto in sorted(os.listdir(sorgente)):
    base = os.path.join(sorgente, lotto)
    if not (lotto.startswith('lotto-') and os.path.isdir(os.path.join(base, 'assets'))):
        continue
    for radice, _, file in os.walk(os.path.join(base, 'assets')):
        for f in file:
            if f.startswith('.'):
                continue
            rel = os.path.relpath(os.path.join(radice, f), base).replace(os.sep, '/')
            if rel in NATIVE:
                os.makedirs(cartella_native, exist_ok=True)
                shutil.copy2(os.path.join(radice, f), os.path.join(cartella_native, f))
                continue
            if any(rel.startswith(x) for x in FUORI) and rel not in TENUTE:
                continue
            dest = os.path.join(app, rel)
            os.makedirs(os.path.dirname(dest), exist_ok=True)
            regola = next((c for c in CONVERTI if rel.startswith(c[0])), None)
            if regola:
                converti(os.path.join(radice, f), os.path.splitext(dest)[0], *regola[1:])
            else:
                shutil.copy2(os.path.join(radice, f), dest)
            cartelle.add(os.path.dirname(rel) + '/')
            copiate += 1

p = open('pubspec.yaml', encoding='utf-8').read()
nuove = [c for c in sorted(cartelle) if not re.search(r'^    - ' + re.escape(c) + r'\s*$', p, re.M)]
if nuove:
    p = p.replace('    - assets/grafica/\n', '    - assets/grafica/\n' + ''.join(f'    - {c}\n' for c in nuove), 1)

# Icona dell'app e simbolo della schermata di avvio restano la «A» di Allusive (regola fissa di Andrei,
# 13/12/2026): lo script non li sostituisce più con le immagini dei lotti. Cambia solo lo sfondo dell'avvio,
# che va copiato anche nel bundle (assets/grafica/marchio/avvio_sfondo.jpg) per la schermata Flutter.
sfondo = os.path.join(cartella_native, 'avvio_splash.jpg')
if os.path.exists(sfondo):
    try:
        from PIL import Image
        Image.open(sfondo).convert('RGB').save(os.path.join(app, 'assets/grafica/marchio/avvio_sfondo.jpg'), quality=82)
    except ImportError:
        shutil.copy2(sfondo, os.path.join(app, 'assets/grafica/marchio/avvio_sfondo.jpg'))
open('pubspec.yaml', 'w', encoding='utf-8').write(p)
print(f'Grafica nuova: {copiate} immagini copiate, cartelle nuove nel pubspec: {", ".join(nuove) or "nessuna"}')
