"""Prova 2: coach SENZA addestramento. Schede dei personaggi migliori, esempi nella lingua del giocatore,
4 candidati per situazione, guardia automatica (guardia.py), scelta del candidato più «sicuro» del modello.
Uso: python prova2.py NOME porta uscita.jsonl"""
import json, sys, time, math, urllib.request, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import guardia

nome, porta, uscita = sys.argv[1], int(sys.argv[2]), sys.argv[3]
F = json.load(open('apps/gioco/assets/dati/coach_frasi.json'))['situazioni']
LINGUE_EN = {'it': 'Italian', 'en': 'English', 'es': 'Spanish', 'pt': 'Brazilian Portuguese', 'fr': 'French', 'de': 'German'}

SCHEDE = {
 'nova': ("You are Nova, the kind coach of the word game Allusive. Warm, patient, encouraging, never syrupy or sarcastic. "
          "You make the player feel capable and you often say we do it 'together'. Short, calm sentences."),
 'atlas': ("You are Atlas, the strategist of the word game Allusive. Practical and precise. You always give ONE concrete method tip "
           "(e.g. start with a broad word then narrow down, use the percentage as a compass, compare each guess with all hints). Dry, no jokes."),
 'loki': ("You are Loki, the rival of the word game Allusive. You talk about yourself ('I'), you challenge, bet and tease the player to push them to do better."),
 'nyx': ("You are Nyx, the voice of the night in the word game Allusive. Poetic and mysterious: images of night, stars, silence, light, the sea. "
         "Very short sentences, never heavy, never sad."),
 'echo': ("You are Echo, the curious one of the word game Allusive. Reflective and friendly. You ALWAYS end with a short question to the player."),
}
TONI = {'scherzoso': "Your tone: playful, friendly teasing. The player may be a child: never mean, never rude.",
        'aggressivo': "Your tone: fierce and cutting provocation, but never insults, swearing or personal attacks."}

TRAD = {'faro': dict(en='lighthouse', es='faro', pt='farol', fr='phare', de='Leuchtturm'),
        'conchiglia': dict(en='shell', es='concha', pt='concha', fr='coquillage', de='Muschel'),
        'cucina': dict(en='cooking', es='cocina', pt='cozinha', fr='cuisine', de='Kochen')}
SIT = {  # fatti, numeri ammessi, esito
 'apertura.ritorno': ("Moment: start of the game. The player is back after {giorni} days of break. The last word they found was «{w}».", {'giorni': 4, 'w': 'faro'}, {4}, None),
 'apertura.tema_debole': ("Moment: start of the game. Today's puzzle theme is «{tema}», a theme where the player usually struggles (they win 35% of the time on it).", {'tema': 'cucina'}, {35}, None),
 'finale.persa_vicina': ("Moment: end of the game. The player LOST, but got very close: best guess at {pct}% affinity. The secret word was «{w}».", {'pct': 92, 'w': 'conchiglia'}, {92}, 'persa'),
 'finale.serie_allungata': ("Moment: end of the game. The player WON and their streak of consecutive days is now {serie}.", {'serie': 12}, {12}, 'vinta'),
 'finale.consiglio_indizi': ("Moment: end of the game. The player WON but opened all {indizi} hints; most players open only 1.", {'indizi': 3}, {3, 1}, 'vinta'),
}

class Vuoto(dict):
    def __missing__(self, k):
        return '...'

def frasi_coach(coach, tono, lingua, dati, escludi=None):
    out = []
    for sit, per in F.items():
        v = per.get(coach)
        if v is None:
            continue
        if isinstance(v, dict):
            v = v.get(tono) or v.get('deciso') or []
        for x in v:
            t = (x.get(lingua) or x['it']).format_map(Vuoto(dati))
            if '...' not in t and '{' not in t:
                out.append((sit, t))
    return out

def chiedi(msgs, seme, temp):
    corpo = {'messages': msgs, 'temperature': temp, 'top_p': 0.9, 'max_tokens': 60, 'seed': seme,
             'logprobs': True, 'chat_template_kwargs': {'enable_thinking': False}}
    r = urllib.request.Request(f'http://127.0.0.1:{porta}/v1/chat/completions', json.dumps(corpo).encode(), {'Content-Type': 'application/json'})
    d = json.load(urllib.request.urlopen(r, timeout=300))
    c = d['choices'][0]
    testo = c['message']['content'].strip().strip('"«»“”').strip()
    lp = [t['logprob'] for t in (c.get('logprobs') or {}).get('content', []) or []]
    return testo, (sum(lp) / len(lp) if lp else -9), d.get('timings', {})

casi = []
for sit in SIT:
    for coach in SCHEDE:
        for tono in (['scherzoso', 'aggressivo'] if coach == 'loki' else [None]):
            for lingua in ('it', 'en', 'es', 'pt', 'fr', 'de'):
                casi.append((sit, coach, tono, lingua))

with open(uscita, 'w') as out:
    for sit, coach, tono, lingua in casi:
        testo, dati, numeri, esito = SIT[sit]
        d = {k: (TRAD[v][lingua] if isinstance(v, str) and v in TRAD and lingua != 'it' else v) for k, v in dati.items()}
        fatti = testo.format(**d)
        tutte = frasi_coach(coach, tono, lingua, d)
        proprie = [t for s, t in tutte if s == sit]
        stile = [t for s, t in tutte if s != sit][:5]
        base = proprie[0] if proprie else None
        sistema = (SCHEDE[coach] + ("\n" + TONI[tono] if tono else "") +
                   f"\n\nWrite ONE sentence to the player, in {LINGUE_EN[lingua]} only, max 18 words, talking to them as 'you' (informal, singular)."
                   "\nStrict rules: use ONLY the facts given, never change or invent numbers, never say the player won if they lost (or the opposite); "
                   "gender-neutral (no words that reveal if the player is male or female); no emoji, no quotes, no name in front, nothing else but the sentence.")
        if stile:
            sistema += f"\n\nHow you usually talk (examples in {LINGUE_EN[lingua]}):\n" + "\n".join('- ' + s for s in stile)
        utente = f"{fatti}"
        if base:
            utente += f"\nA ready-made line for this moment (say it in a fresh way, same meaning): {base}"
        msgs = [{'role': 'system', 'content': sistema}, {'role': 'user', 'content': utente}]
        cand = []
        t0 = time.time()
        for seme, temp in ((1, 0.4), (2, 0.6), (3, 0.7), (4, 0.8)):
            try:
                f, lp, tim = chiedi(msgs, seme, temp)
            except Exception as e:  # noqa
                f, lp, tim = f'ERRORE {e}', -99, {}
            ok, motivo = guardia.controlla(f, lingua, numeri, esito)
            cand.append({'frase': f, 'lp': round(lp, 3), 'ok': ok, 'motivo': motivo, 'tok_s': tim.get('predicted_per_second')})
        buoni = [c for c in cand if c['ok']]
        scelta = max(buoni, key=lambda c: c['lp'])['frase'] if buoni else None
        riga = {'modello': nome, 'situazione': sit, 'coach': coach, 'tono': tono, 'lingua': lingua,
                'scelta': scelta, 'ripiego': base, 'candidati': cand, 'secondi': round(time.time() - t0, 1)}
        out.write(json.dumps(riga, ensure_ascii=False) + '\n'); out.flush()
        print('SCELTA', coach, tono or '-', lingua, sit, f"{len(buoni)}/4", '|', scelta or ('RIPIEGO: ' + str(base)), flush=True)
