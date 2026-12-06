#!/usr/bin/env python3
"""Prova: Mira scrive casi Detective (caso madre in italiano + versione inglese) con controlli.

Passi per ogni caso: piano logico -> storia IT -> revisora (6 regole, una riscrittura) ->
investigatore A (solo indizi veri: deve trovare colpevole e movente) -> investigatore B
(tutti gli indizi senza etichette: non deve accusare con certezza un innocente) ->
versione EN dal caso madre -> equivalenza EN/IT -> investigatore A in inglese -> controlli automatici.
Mira scrive da zero: nessun dato CC BY-SA in input.
Uso: python3 detective.py parole_comuni_tutte.json uscita.json "tema 1" "tema 2" ...
"""
import json, os, random, re, sys, time, urllib.request

MIRA = os.environ.get("MIRA_URL", "http://127.0.0.1:8086/v1/chat/completions")


def _chiama(sistema, utente, pensa, max_tokens):
    corpo = {"messages": [{"role": "system", "content": sistema}, {"role": "user", "content": utente}],
             "max_tokens": max_tokens, "temperature": 0.4}
    if not pensa:
        corpo["chat_template_kwargs"] = {"enable_thinking": False}
    r = json.load(urllib.request.urlopen(urllib.request.Request(MIRA, data=json.dumps(corpo).encode(),
                                                                 headers={"content-type": "application/json"}), timeout=1200))
    t = r["choices"][0]["message"].get("content") or ""
    return json.loads(t[t.find("{"):t.rfind("}") + 1])


def mira(sistema, utente, pensa=True, max_tokens=12000):
    """Con il ragionamento; se il ragionamento esaurisce lo spazio, riprova senza."""
    if pensa:
        try:
            return _chiama(sistema, utente, True, max_tokens)
        except (ValueError, KeyError):
            pass
    return _chiama(sistema, utente, False, 9000)


PIANO = """Sei Mira, autrice dei gialli del gioco Allusive. Progetta il PIANO LOGICO di un caso (non ancora la storia).
Regole:
- 4 sospettati con nome, ruolo e una riga di descrizione; un solo colpevole; un movente vero e 2 moventi falsi credibili.
- 4 capitoli. Ogni capitolo ha una parola nascosta presa SOLO da questo elenco: %s (parole diverse tra loro).
- Ogni capitolo ha 2 o 3 indizi; in tutto almeno 5 indizi VERI e almeno 4 FALSI. Per ogni indizio: testo breve, vero/falso, perché.
- Gioco leale: con i soli indizi veri si arriva a un unico colpevole e al suo movente. Nessun indizio fa il nome del colpevole.
- Ogni indizio falso è credibile ma smentibile dagli altri fatti; nessun indizio falso basta da solo ad accusare qualcuno.
- Niente giochi di parole legati all'italiano, niente persone reali o marchi, niente violenza esplicita: adatto a tutti.
- Grande indizio finale: una frase che unisce gli indizi veri e indica colpevole e movente.
Rispondi SOLO con JSON: {"titolo":"","ambientazione":"","sospettati":[{"nome":"","ruolo":"","descrizione":""}],
"colpevole":"","movente":"","moventi_falsi":["",""],"sequenza_fatti":[""],
"capitoli":[{"parola_nascosta":"","indizi":[{"testo":"","vero":true,"perche":""}]}],"grande_indizio":""}"""

STORIA = """Scrivi la STORIA del caso seguendo esattamente il piano JSON che ricevi.
- Introduzione di 4-6 frasi (massimo 800 caratteri) e 4 capitoli di 8-12 frasi ciascuno (massimo 3000 caratteri per capitolo).
- Ogni capitolo racconta i fatti da cui nascono i suoi indizi, senza dire quali sono veri o falsi e senza rivelare il colpevole.
- La parola nascosta del capitolo NON deve comparire nel testo (nemmeno plurale o stessa radice), ma il capitolo deve alludere alla cosa.
- Italiano corretto e scorrevole, nomi dei personaggi sempre uguali.
Rispondi SOLO con JSON: {"introduzione":"","capitoli":["","","",""]}"""

REVISORA = """Sei la revisora dei gialli di Allusive. Ricevi piano e storia. Controlla le 6 regole:
1) un solo colpevole deducibile dai soli indizi veri; 2) nessun indizio fa il nome del colpevole; 3) le piste false non portano al colpevole e sono smentibili;
4) movente coerente con i fatti; 5) colpevole non rivelato prima della fine; 6) parola nascosta mai nel testo del suo capitolo.
Controlla anche coerenza di nomi e tempi. Rispondi SOLO con JSON: {"ok": true/false, "problemi": ["..."]}"""

RISCRIVI = """Correggi piano e storia in modo che rispettino tutte le regole, risolvendo i problemi elencati.
Rispondi SOLO con JSON: {"piano": {...stesso formato...}, "storia": {...stesso formato...}}"""

INV_A = """Sei un investigatore. Leggi la storia, i sospettati e gli INDIZI CERTI (tutti veri). Chi è il colpevole e qual è il movente?
Ragiona solo su questi dati. Rispondi SOLO con JSON: {"colpevole":"nome","movente":"breve","sicurezza":0-100}"""

INV_B = """Sei un investigatore. Leggi la storia, i sospettati e gli indizi raccolti: alcuni sono veri e altri falsi, non sai quali.
Rispondi SOLO con JSON: {"colpevole":"nome o null se non si può dire","sicurezza":0-100}"""

INGLESE = """Translate this Allusive mystery case into natural English for players. Keep exactly the same content, facts, order,
character names and clue meaning; do not add or remove information. Replace each hidden word with the English word given in "parole_en".
The hidden word must not appear in its chapter text. Reply ONLY with JSON having the same structure: {"piano": {...}, "storia": {...}}"""

EQUIV = """Confronta la versione inglese con il caso madre italiano, capitolo per capitolo e indizio per indizio.
Segnala ogni differenza di contenuto (informazione in più, in meno o cambiata). Rispondi SOLO con JSON: {"equivalenti": true/false, "differenze": ["..."]}"""


def controlli(piano, storia, lingua, forme):
    prob = []
    if len(storia.get("capitoli", [])) != 4 or len(piano.get("capitoli", [])) != 4:
        prob.append("non ha 4 capitoli")
    if len(storia.get("introduzione", "")) > 800:
        prob.append("introduzione oltre 800 caratteri")
    nomi = [s["nome"] for s in piano.get("sospettati", [])]
    if len(nomi) != 4 or piano.get("colpevole") not in nomi:
        prob.append("sospettati o colpevole incoerenti")
    veri = sum(1 for c in piano.get("capitoli", []) for i in c.get("indizi", []) if i.get("vero"))
    falsi = sum(1 for c in piano.get("capitoli", []) for i in c.get("indizi", []) if not i.get("vero"))
    if veri < 5 or falsi < 4:
        prob.append(f"indizi veri {veri} / falsi {falsi}")
    for n, (c, testo) in enumerate(zip(piano.get("capitoli", []), storia.get("capitoli", [])), 1):
        if len(testo) > 3000:
            prob.append(f"capitolo {n} oltre 3000 caratteri")
        p = c.get("parola_nascosta", "").lower()
        candidati = {p} | {f.lower() for f in forme.get(p, [])}
        if any(re.search(r"(?<![\wÀ-ÿ])" + re.escape(x) + r"(?![\wÀ-ÿ])", testo.lower()) for x in candidati if x):
            prob.append(f"capitolo {n}: parola nascosta nel testo ({lingua})")
        if re.search(r"[Ѐ-ӿ぀-ヿ一-鿿가-힯]", testo):
            prob.append(f"capitolo {n}: caratteri non latini ({lingua})")
    return prob


def indizi(piano, solo_veri):
    return [i["testo"] for c in piano["capitoli"] for i in c["indizi"] if (i.get("vero") or not solo_veri)]


def main():
    parole = json.load(open(sys.argv[1]))
    uscita, temi = sys.argv[2], sys.argv[3:]
    buone = [k for k, v in parole.items() if not v.get("errore") and v.get("internazionale")]
    forme_it = {k: v["it"].get("forme", []) for k, v in parole.items() if not v.get("errore")}
    risultati = []
    for tema in temi:
        t0, rec = time.time(), {"tema": tema, "tempi": {}}
        try:
            scelta = random.sample(buone, 30)
            piano = mira(PIANO % ", ".join(scelta), "Tema del caso: " + tema, pensa=False)
            rec["tempi"]["piano"] = round(time.time() - t0)
            storia = mira(STORIA, json.dumps(piano, ensure_ascii=False), pensa=False)
            rec["tempi"]["storia"] = round(time.time() - t0)
            rev = mira(REVISORA, json.dumps({"piano": piano, "storia": storia}, ensure_ascii=False))
            rec["revisione_1"] = rev
            if not rev.get("ok"):
                nuovo = mira(RISCRIVI, json.dumps({"piano": piano, "storia": storia, "problemi": rev.get("problemi")}, ensure_ascii=False), pensa=False)
                piano, storia = nuovo.get("piano", piano), nuovo.get("storia", storia)
                rec["revisione_2"] = mira(REVISORA, json.dumps({"piano": piano, "storia": storia}, ensure_ascii=False))
            rec["tempi"]["revisione"] = round(time.time() - t0)
            base = {"storia": storia, "sospettati": piano["sospettati"]}
            a = mira(INV_A, json.dumps(dict(base, indizi_certi=indizi(piano, True)), ensure_ascii=False))
            b = mira(INV_B, json.dumps(dict(base, indizi=indizi(piano, False)), ensure_ascii=False))
            rec["investigatore_A"] = dict(a, giusto=a.get("colpevole") == piano["colpevole"])
            rec["investigatore_B"] = dict(b, accusa_sbagliata_sicura=bool(b.get("colpevole")) and b.get("colpevole") != piano["colpevole"] and (b.get("sicurezza") or 0) >= 70)
            rec["tempi"]["investigatori"] = round(time.time() - t0)
            parole_en = {c["parola_nascosta"]: parole.get(c["parola_nascosta"], {}).get("en", {}).get("parola") for c in piano["capitoli"]}
            en = mira(INGLESE, json.dumps({"piano": piano, "storia": storia, "parole_en": parole_en}, ensure_ascii=False), pensa=False)
            rec["equivalenza_en"] = mira(EQUIV, json.dumps({"italiano": {"piano": piano, "storia": storia}, "inglese": en}, ensure_ascii=False))
            pen = en.get("piano", {})
            a_en = mira(INV_A, json.dumps({"storia": en.get("storia"), "sospettati": pen.get("sospettati"), "indizi_certi": indizi(pen, True)}, ensure_ascii=False))
            rec["investigatore_A_en"] = dict(a_en, giusto=a_en.get("colpevole") == pen.get("colpevole"))
            forme_en = {w: parole.get(k, {}).get("en", {}).get("forme", []) for k, w in parole_en.items() if w}
            rec["problemi_it"] = controlli(piano, storia, "it", forme_it)
            rec["problemi_en"] = controlli(pen, en.get("storia", {}), "en", forme_en)
            rec["caso_it"] = {"piano": piano, "storia": storia}
            rec["caso_en"] = en
        except Exception as ex:
            rec["errore"] = str(ex)
        rec["tempi"]["totale"] = round(time.time() - t0)
        risultati.append(rec)
        json.dump(risultati, open(uscita, "w"), ensure_ascii=False, indent=1)
    open(uscita + ".fatto", "w").write("ok")


if __name__ == "__main__":
    main()
