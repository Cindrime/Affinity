#!/usr/bin/env python3
"""Impagina le foto dell'App Store: frase in alto nella lingua, schermata sotto con angoli arrotondati.
Ingresso: tool/store/foto/<xx>/*.png (da foto_store_test.dart). Uscita: app_store/screenshots/<locale>/
(nomi e cartelle come li vuole fastlane deliver). Formato 1320×2868 (iPhone 6,9").
    python3 tool/store/impagina_store.py
"""
import os
from PIL import Image, ImageDraw, ImageFont, ImageFilter

QUI = os.path.dirname(os.path.abspath(__file__))
GIOCO = os.path.dirname(os.path.dirname(QUI))
W, H = 1320, 2868
LOCALE = {'it': 'it', 'en': 'en-US', 'es': 'es-ES', 'pt': 'pt-BR', 'fr': 'fr-FR', 'de': 'de-DE'}
FRASI = {
    '1_partita': {'it': 'Una parola segreta.\nPiù scotti, più sei vicino.', 'en': 'One secret word.\nThe hotter, the closer.', 'es': 'Una palabra secreta.\nMás caliente, más cerca.', 'pt': 'Uma palavra secreta.\nMais quente, mais perto.', 'fr': 'Un mot secret.\nPlus c’est chaud, plus c’est près.', 'de': 'Ein geheimes Wort.\nJe heißer, desto näher.'},
    '2_trovata': {'it': 'Meno indizi usi,\npiù punti fai.', 'en': 'Fewer clues,\nmore points.', 'es': 'Menos pistas,\nmás puntos.', 'pt': 'Menos pistas,\nmais pontos.', 'fr': 'Moins d’indices,\nplus de points.', 'de': 'Weniger Hinweise,\nmehr Punkte.'},
    '3_home': {'it': 'Un Daily al giorno,\nuguale per tutti.', 'en': 'A new Daily every day,\nthe same for everyone.', 'es': 'Un Daily cada día,\nigual para todos.', 'pt': 'Um Daily por dia,\nigual para todos.', 'fr': 'Un Daily chaque jour,\nle même pour tous.', 'de': 'Jeden Tag ein Daily,\nfür alle gleich.'},
    '4_competizioni': {'it': 'Duelli, leghe\ne tornei dal vivo.', 'en': 'Live duels,\nleagues and tournaments.', 'es': 'Duelos, ligas\ny torneos en directo.', 'pt': 'Duelos, ligas\ne torneios ao vivo.', 'fr': 'Duels, ligues\net tournois en direct.', 'de': 'Live-Duelle,\nLigen und Turniere.'},
    '5_party': {'it': 'Party Mode:\nda 2 a 6 amici.', 'en': 'Party Mode:\n2 to 6 friends.', 'es': 'Party Mode:\nde 2 a 6 amigos.', 'pt': 'Party Mode:\nde 2 a 6 amigos.', 'fr': 'Party Mode :\nde 2 à 6 amis.', 'de': 'Party Mode:\n2 bis 6 Freunde.'},
    '6_minigiochi': {'it': 'Sei minigiochi\nper allenare l’intuito.', 'en': 'Six mini-games\nto train your intuition.', 'es': 'Seis minijuegos\npara entrenar tu intuición.', 'pt': 'Seis minijogos\npara treinar a intuição.', 'fr': 'Six mini-jeux\npour entraîner ton intuition.', 'de': 'Sechs Minispiele\nfür dein Gespür.'},
    '7_bacheca': {'it': 'Coppe, medaglie e titoli\nche si guadagnano giocando.', 'en': 'Trophies, medals and titles\nearned by playing.', 'es': 'Copas, medallas y títulos\nque se ganan jugando.', 'pt': 'Taças, medalhas e títulos\nconquistados jogando.', 'fr': 'Coupes, médailles et titres\nà gagner en jouant.', 'de': 'Pokale, Medaillen und Titel,\ndie man sich erspielt.'},
}


def sfondo():
    img = Image.new('RGB', (W, H))
    d = ImageDraw.Draw(img)
    for y in range(H):
        t = y / H
        d.line([(0, y), (W, y)], fill=(int(13 + 30 * t), int(10 + 8 * t), int(34 + 40 * t)))
    alone = Image.new('RGB', (W, H), (0, 0, 0))
    ImageDraw.Draw(alone).ellipse([W * .1, -300, W * .9, 700], fill=(120, 90, 60))
    return Image.blend(img, alone.filter(ImageFilter.GaussianBlur(220)), .35)


def main():
    serif = os.path.join(GIOCO, 'assets/caratteri/CormorantGaramond.ttf')
    fatte = 0
    for l, loc in LOCALE.items():
        src = os.path.join(QUI, 'foto', l)
        if not os.path.isdir(src):
            continue
        out = os.path.join(GIOCO, 'app_store', 'screenshots', loc)
        os.makedirs(out, exist_ok=True)
        for i, (nome, frasi) in enumerate(FRASI.items(), 1):
            f = os.path.join(src, nome + '.png')
            if not os.path.exists(f):
                continue
            img = sfondo()
            d = ImageDraw.Draw(img)
            font = ImageFont.truetype(serif, 104)
            try:
                font.set_variation_by_axes([600])
            except Exception:
                pass
            d.multiline_text((W / 2, 300), frasi[l], font=font, fill=(233, 200, 141), anchor='mm', align='center', spacing=18)
            sc = Image.open(f).convert('RGB')
            k = 0.78
            sc = sc.resize((int(W * k), int(H * k)), Image.LANCZOS)
            m = Image.new('L', sc.size, 0)
            ImageDraw.Draw(m).rounded_rectangle([0, 0, sc.size[0] - 1, sc.size[1] - 1], radius=70, fill=255)
            x, y = (W - sc.size[0]) // 2, 560
            ombra = Image.new('L', (W, H), 0)
            ImageDraw.Draw(ombra).rounded_rectangle([x - 8, y - 8, x + sc.size[0] + 8, y + sc.size[1] + 8], radius=78, fill=160)
            img.paste((182, 139, 87), (0, 0), ombra.filter(ImageFilter.GaussianBlur(6)))
            img.paste(sc, (x, y), m)
            img.save(os.path.join(out, f'{nome}.jpg'), quality=88, optimize=True)
            fatte += 1
    print(f'{fatte} immagini in app_store/screenshots/')


if __name__ == '__main__':
    main()
