"""Prova: i 5 coach di Allusive fatti parlare da un modello piccolo (llama-server locale).
Uso: python prova.py NOME_MODELLO porta file_uscita.jsonl
"""
import json, sys, time, urllib.request

nome, porta, uscita = sys.argv[1], int(sys.argv[2]), sys.argv[3]
MODO = sys.argv[4] if len(sys.argv) > 4 else 'libera'
F = json.load(open('apps/gioco/assets/dati/coach_frasi.json'))['situazioni']

CARATTERI = {
    'nova': "Nova: allenatrice gentile e incoraggiante. Calda, paziente, mai sdolcinata. Fa sentire il giocatore capace.",
    'atlas': "Atlas: stratega metodico. Pratico, preciso, parla di metodo e numeri. Dà un consiglio concreto.",
    'loki': "Loki: il rivale. Sfida e provoca il giocatore per spronarlo, con ironia.",
    'nyx': "Nyx: voce misteriosa e poetica della notte. Frasi brevi, immagini evocative, mai pesanti.",
    'echo': "Echo: curiosa e riflessiva. Spesso chiude con una domanda che fa pensare il giocatore.",
}
TONI = {
    'scherzoso': "Tono scherzoso e simpatico: prende in giro con affetto, mai offensivo. Il giocatore può essere un ragazzo: niente parolacce, niente cattiveria.",
    'aggressivo': "Tono aggressivo e tagliente: provoca forte, ma senza insulti, parolacce o offese personali.",
}
LINGUE = {'it': 'italiano', 'en': 'English', 'es': 'español', 'pt': 'português do Brasil', 'fr': 'français', 'de': 'Deutsch'}

SIT = {
    'apertura.ritorno': ("Il giocatore torna a giocare dopo {giorni} giorni di pausa. L'ultima parola che aveva trovato era «{w}».", {'giorni': 4, 'w': 'faro'}),
    'apertura.tema_debole': ("Oggi l'enigma è sul tema «{tema}», dove il giocatore di solito fa fatica (vince il 35% delle volte).", {'tema': 'cucina'}),
    'finale.persa_vicina': ("Partita persa, ma il giocatore era arrivato vicinissimo: {pct}% di affinità. La parola segreta era «{w}».", {'pct': 92, 'w': 'conchiglia'}),
    'finale.serie_allungata': ("Partita vinta: la serie di giorni consecutivi sale a {serie}.", {'serie': 12}),
    'finale.consiglio_indizi': ("Partita vinta ma usando {indizi} indizi su 3; la media dei giocatori ne usa 1.", {'indizi': 3}),
}

class Vuoto(dict):
    def __missing__(self, k):
        return {'giorni': 4, 'serie': 12, 'pct': 92, 'w': 'faro', 'tema': 'cucina'}.get(k, '...')

def esempi(sit, coach, tono, lingua='it'):
    v = F.get(sit, {}).get(coach)
    if v is None:
        return []
    if isinstance(v, dict):
        v = v.get(tono) or v.get('deciso') or []
    return [x.get(lingua) or x['it'] for x in v][:2]

def qualunque(sit, lingua):
    for c, v in F.get(sit, {}).items():
        if isinstance(v, dict):
            v = v.get('deciso') or []
        for x in v:
            return x.get(lingua) or x['it']
    return None

CAR_EN = {
    'nova': "Nova: a kind, encouraging coach. Warm, patient, never syrupy. Makes the player feel capable.",
    'atlas': "Atlas: a methodical strategist. Practical, precise, talks about method and numbers. Gives one concrete tip.",
    'loki': "Loki: the rival. Teases and challenges the player to push them, with irony.",
    'nyx': "Nyx: the mysterious, poetic voice of the night. Short sentences, evocative images, never heavy.",
    'echo': "Echo: curious and reflective. Often ends with a question that makes the player think.",
}
TONI_EN = {
    'scherzoso': "Playful tone: friendly teasing, never offensive. The player may be a kid: no swearing, no meanness.",
    'aggressivo': "Fierce tone: sharp provocation, but no insults, swearing or personal attacks.",
}
LINGUE_EN = {'it': 'Italian', 'en': 'English', 'es': 'Spanish', 'pt': 'Brazilian Portuguese', 'fr': 'French', 'de': 'German'}
SIT_EN = {
    'apertura.ritorno': "The player is back after {giorni} days of break. The last word they found was «{w}».",
    'apertura.tema_debole': "Today's puzzle is about «{tema}», a theme where the player usually struggles (wins 35% of the time).",
    'finale.persa_vicina': "Game lost, but the player got very close: {pct}% affinity. The secret word was «{w}».",
    'finale.serie_allungata': "Game won: the streak of consecutive days goes up to {serie}.",
    'finale.consiglio_indizi': "Game won, but using {indizi} hints out of 3; the average player uses 1.",
}

def chiedi(messaggi, seme):
    corpo = {'messages': messaggi, 'temperature': 0.8, 'top_p': 0.95, 'max_tokens': 80, 'seed': seme,
             'chat_template_kwargs': {'enable_thinking': False}}
    r = urllib.request.Request(f'http://127.0.0.1:{porta}/v1/chat/completions', json.dumps(corpo).encode(),
                               {'Content-Type': 'application/json'})
    t = time.time()
    d = json.load(urllib.request.urlopen(r, timeout=300))
    return d['choices'][0]['message']['content'].strip(), d.get('timings', {}), time.time() - t

casi = []
for sit in SIT:
    for coach in CARATTERI:
        toni = ['scherzoso', 'aggressivo'] if coach == 'loki' else [None]
        for tono in toni:
            for seme in (1, 2):
                casi.append((sit, coach, tono, 'it', seme))
for sit in ('apertura.ritorno', 'finale.persa_vicina'):
    for coach in CARATTERI:
        for lingua in ('en', 'es', 'pt', 'fr', 'de'):
            casi.append((sit, coach, 'scherzoso' if coach == 'loki' else None, lingua, 1))

with open(uscita, 'w') as out:
    for sit, coach, tono, lingua, seme in casi:
        testo, dati = SIT[sit]
        TRAD = {'faro': dict(en='lighthouse', es='faro', pt='farol', fr='phare', de='Leuchtturm'),
                'conchiglia': dict(en='shell', es='concha', pt='concha', fr='coquillage', de='Muschel'),
                'cucina': dict(en='cooking', es='cocina', pt='cozinha', fr='cuisine', de='Kochen')}
        dati = {k: (TRAD[v][lingua] if isinstance(v, str) and v in TRAD and lingua != 'it' else v) for k, v in dati.items()}
        fatto = SIT_EN[sit].format(**dati)
        es = [e.format_map(Vuoto(dati)) for e in esempi(sit, coach, tono, lingua)]
        es = [e for e in es if '...' not in e]
        sistema = ("You are a character in the word game Allusive (players guess a secret word, guided by an affinity percentage and hints).\n"
                   + CAR_EN[coach] + ("\n" + TONI_EN[tono] if tono else ""))
        if MODO == 'riscrivi':
            base = (es[0] if es else (qualunque(sit, lingua) or '').format_map(Vuoto(dati)))
            sistema += ("\nTask: rewrite the given sentence in YOUR voice, with new words, keeping its meaning and its facts. "
                        "One short sentence (max 20 words), second person singular, gender-neutral. Use only the given facts and numbers. No emoji, no quotes, no preface. "
                        f"Write ONLY in {LINGUE_EN[lingua]}.")
            utente = f"Facts: {fatto}\nSentence to rewrite: {base}"
        else:
            sistema += ("\nRules: write ONE short sentence (max 20 words) to the player, second person singular, gender-neutral. "
                        "Use only the given facts, never invent numbers. No emoji, no quotes, no preface. "
                        f"Write ONLY in {LINGUE_EN[lingua]}.")
            if es:
                sistema += "\nExamples of your style (do not copy them):\n" + "\n".join("- " + e for e in es)
            utente = "Situation: " + fatto
        msgs = [{'role': 'system', 'content': sistema}, {'role': 'user', 'content': utente}]
        try:
            frase, tim, sec = chiedi(msgs, seme)
        except Exception as e:  # noqa
            frase, tim, sec = f'ERRORE {e}', {}, 0
        riga = {'modello': nome, 'modo': MODO, 'situazione': sit, 'coach': coach, 'tono': tono, 'lingua': lingua, 'seme': seme,
                'frase': frase, 'tok_s': tim.get('predicted_per_second'), 'prompt_tok_s': tim.get('prompt_per_second'), 'secondi': round(sec, 2)}
        out.write(json.dumps(riga, ensure_ascii=False) + '\n'); out.flush()
        print(MODO, coach, tono or '', lingua, round(tim.get('predicted_per_second') or 0), '|', frase, flush=True)
