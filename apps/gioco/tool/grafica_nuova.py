#!/usr/bin/env python3
"""Grafica nuova (dicembre 2026): porta nell'app le immagini del rifacimento grafico.

Le immagini arrivano a lotti nella repo della grafica (cartelle lotto-NN/assets/grafica/... con gli
stessi percorsi dell'app). Dopo il controllo di ogni lotto si lancia questo script: copia le immagini
in apps/gioco/assets, aggiunge al pubspec le cartelle nuove e usa la nuova icona e la nuova schermata
di avvio (file in grafica_build/, fuori dal bundle). Il codice usa un'immagine nuova solo se c'è
(GraficaNuova), altrimenti quella di prima.

Uso (da apps/gioco):  python3 tool/grafica_nuova.py <cartella della repo grafica>
"""Grafica nuova (dicembre 2026): porta nella build le immagini del rifacimento grafico.

Le immagini NON stanno in questa repo (è pubblica): stanno nella repo privata della grafica,
cartelle lotto-NN/assets/grafica/... con gli stessi percorsi dell'app. Questo script, lanciato
da build-gioco solo quando si chiede la build con la grafica nuova, le copia in apps/gioco/assets,
aggiunge al pubspec le cartelle nuove e usa la nuova icona e la nuova schermata di avvio.
Il codice del gioco usa un'immagine nuova solo se c'è (GraficaNuova), altrimenti quella di prima.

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
            shutil.copy2(os.path.join(radice, f), dest)
            cartelle.add(os.path.dirname(rel) + '/')
            copiate += 1

p = open('pubspec.yaml', encoding='utf-8').read()
nuove = [c for c in sorted(cartelle) if not re.search(r'^    - ' + re.escape(c) + r'\s*$', p, re.M)]
if nuove:
    p = p.replace('    - assets/grafica/\n', '    - assets/grafica/\n' + ''.join(f'    - {c}\n' for c in nuove), 1)

def blocco(nome, testo):
    """Sostituisce il blocco di primo livello «nome:» del pubspec."""
    global p
    p = re.sub(r'^' + nome + r':\n(?:[ \t]+.*\n|\n)*?(?=^\S)', testo, p, count=1, flags=re.M)

if os.path.exists(os.path.join(cartella_native, 'icona_app.png')):
    blocco('flutter_launcher_icons', 'flutter_launcher_icons:\n  android: true\n  ios: true\n'
           '  image_path: grafica_build/icona_app.png\n  remove_alpha_ios: true\n\n')
logo = 'assets/grafica/marchio/logo_simbolo.png'
if os.path.exists(os.path.join(cartella_native, 'avvio_splash.jpg')) and os.path.exists(logo):
    # Android 12 non accetta un'immagine di sfondo: lì resta il sigillo su fondo scuro.
    blocco('flutter_native_splash', 'flutter_native_splash:\n  background_image: grafica_build/avvio_splash.jpg\n'
           f'  image: {logo}\n  android_12:\n    color: "#0D1020"\n    image: assets/grafica/sigillo_affinity.png\n\n')
open('pubspec.yaml', 'w', encoding='utf-8').write(p)
print(f'Grafica nuova: {copiate} immagini copiate, cartelle nuove nel pubspec: {", ".join(nuove) or "nessuna"}')
