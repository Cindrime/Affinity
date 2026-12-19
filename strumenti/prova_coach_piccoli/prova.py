"""Prova: i 5 coach di Allusive fatti parlare da un modello piccolo (llama-server locale).
Uso: python prova.py NOME_MODELLO porta file_uscita.jsonl
"""
import json, sys, time, urllib.request

nome, porta, uscita = sys.argv[1], int(sys.argv[2]), sys.argv[3]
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

def esempi(sit, coach, tono):
    v = F.get(sit, {}).get(coach)
    if v is None:
        return []
    if isinstance(v, dict):
        v = v.get(tono) or v.get('deciso') or []
    return [x['it'] for x in v][:2]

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
        fatto = testo.format(**dati)
        sistema = ("Sei un personaggio del gioco di parole Allusive (si indovina una parola segreta guidati da una percentuale di affinità e da indizi).\n"
                   + CARATTERI[coach] + ("\n" + TONI[tono] if tono else "") +
                   "\nRegole: scrivi UNA sola frase breve (massimo 20 parole) rivolta al giocatore, in seconda persona singolare. "
                   "Usa solo i fatti forniti, non inventare numeri. Linguaggio neutro rispetto al genere del giocatore. Niente emoji, niente virgolette intorno alla frase. "
                   f"Rispondi SOLO in {LINGUE[lingua]}.")
        es = [e.format_map(Vuoto(dati)) for e in esempi(sit, coach, tono)]
        es = [e for e in es if '...' not in e]
        if es:
            sistema += "\nEsempi del tuo stile (in italiano, non copiarli):\n" + "\n".join("- " + e for e in es)
        msgs = [{'role': 'system', 'content': sistema}, {'role': 'user', 'content': 'Situazione: ' + fatto}]
        try:
            frase, tim, sec = chiedi(msgs, seme)
        except Exception as e:  # noqa
            frase, tim, sec = f'ERRORE {e}', {}, 0
        riga = {'modello': nome, 'situazione': sit, 'coach': coach, 'tono': tono, 'lingua': lingua, 'seme': seme,
                'frase': frase, 'tok_s': tim.get('predicted_per_second'), 'prompt_tok_s': tim.get('prompt_per_second'), 'secondi': round(sec, 2)}
        out.write(json.dumps(riga, ensure_ascii=False) + '\n'); out.flush()
        print(coach, tono or '', lingua, '|', frase, flush=True)
