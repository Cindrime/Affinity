#!/usr/bin/env python3
"""Mira scrive enigmi per Allusive partendo dalle schede (prepara_schede.py).

Passaggi per ogni parola: scrittura -> revisione -> prova del giocatore (solo i primi
due indizi: se Mira indovina, gli indizi iniziali vengono resi più vaghi) -> controlli
automatici. Mira riceve solo la scheda (dati con licenza permessa) e le regole.

Uso: python3 genera_enigmi.py schede.json uscita.json
Variabili: MIRA_URL (default llama-server locale del pod), MIRA_TOKEN (facoltativo).
"""
import json, os, re, sys, time, urllib.request

URL = os.environ.get("MIRA_URL", "http://127.0.0.1:8086/v1/chat/completions")
TOKEN = os.environ.get("MIRA_TOKEN", "")

REGOLE = """Sei Mira, l'autrice degli enigmi del gioco di parole Allusive. Ricevi la scheda di una parola nascosta e scrivi un enigma.
La scheda contiene la categoria scelta dall'autore del gioco e alcune frasi d'esempio: le frasi servono solo a capire come si usa la parola, non sono fatti da copiare.
Regole:
1. Esattamente 5 indizi graduali e naturali: il primo vago ma onesto, poi sempre più precisi; il quinto è la definizione chiara.
2. I primi due indizi da soli non devono bastare a indovinare: niente dettagli unici della cosa all'inizio.
3. Mai la parola nascosta, il plurale o parole della stessa radice. Niente acrostici o giochi sulle lettere.
4. Genere grammaticale coerente con la parola nascosta dall'inizio alla fine, oppure frasi impersonali.
5. Frasi complete in italiano corretto, al massimo 20 parole, che finiscono con il punto. Niente parole straniere, niente lettere k, w, x, y, j.
6. Vietate etichette con i due punti («Categoria:») e frasi da elenco o statistica («Spesso compare con», «Pensa a»). Vietato «Completa la frase».
7. Solo fatti noti e certi: niente date, nomi di persone o aneddoti dubbi.
Difficoltà: easy = la conosce un bambino; normal = parola comune da adulto; hard = rara o specialistica.
Rispondi SOLO con JSON: {"parola": "...", "difficolta": "easy|normal|hard", "indizi": ["...","...","...","...","..."]}"""

REVISORE = """Sei la revisora degli enigmi di Allusive. Controlla l'enigma JSON: fatti veri e certi; italiano corretto senza parole straniere; nessuno spoiler nei primi due indizi; genere grammaticale coerente; nessuna parola nascosta o della stessa radice; massimo 20 parole per indizio; ordine dal vago al preciso con il quinto come definizione. Correggi ciò che non va.
Rispondi SOLO con JSON nello stesso formato, più "correzioni": ["breve nota per ogni cambiamento"]."""

GIOCATORE = """Stai giocando a un gioco di parole: indovina la parola nascosta (un nome comune o proprio italiano) da questi indizi.
Rispondi SOLO con JSON: {"tentativi": ["...","...","...","...","..."]} con i tuoi 5 tentativi migliori, in minuscolo."""

VAGHI = """Gli indizi 1 e 2 di questo enigma sono troppo facili: un giocatore ha indovinato la parola solo con quelli.
Riscrivi SOLO gli indizi 1 e 2 rendendoli più vaghi ma sempre veri e naturali; lascia invariati gli indizi 3, 4 e 5.
Rispondi SOLO con JSON nello stesso formato dell'enigma."""

ETICHETTE = re.compile(r"^\s*\w+( \w+)?\s*:|spesso compare con|pensa a|lo associ a|appartiene all'ambito|completa la frase", re.I)


def chiama(sistema, utente, pensa=True):
    corpo = {"messages": [{"role": "system", "content": sistema}, {"role": "user", "content": utente}],
             "max_tokens": 7000, "temperature": 0.3}
    if not pensa:
        corpo["chat_template_kwargs"] = {"enable_thinking": False}
    intest = {"content-type": "application/json"}
    if TOKEN:
        intest["authorization"] = "Bearer " + TOKEN
    r = json.load(urllib.request.urlopen(urllib.request.Request(URL, data=json.dumps(corpo).encode(), headers=intest), timeout=600))
    t = r["choices"][0]["message"].get("content") or ""
    return json.loads(t[t.find("{"):t.rfind("}") + 1])


def controlli(parola, indizi):
    problemi = []
    w = parola.lower()
    forme = {w, w[:-1] + "i", w[:-1] + "e", w[:-1] + "a"} if len(w) <= 4 else {w[:max(4, len(w) - 2)]}
    if len(indizi) != 5:
        problemi.append("non ha 5 indizi")
    for i, s in enumerate(indizi, 1):
        bassa = s.lower()
        if any(re.search(r"(?<![a-zàèéìòù])" + re.escape(f) + (r"(?![a-zàèéìòù])" if len(w) <= 4 else ""), bassa) for f in forme):
            problemi.append(f"indizio {i}: contiene la parola o la sua radice")
        if re.search(r"[^\x00-\x7F\u00C0-\u00FF«»’‘“”–—…°]", s):
            problemi.append(f"indizio {i}: caratteri non latini")
        if re.search(r"\b\w*[kwxyj]\w*\b", bassa):
            problemi.append(f"indizio {i}: lettere straniere ({re.findall(r'\b\w*[kwxyj]\w*\b', bassa)})")
        if ETICHETTE.search(s):
            problemi.append(f"indizio {i}: etichetta o frase vietata")
        if len(s.split()) > 22:
            problemi.append(f"indizio {i}: troppo lungo ({len(s.split())} parole)")
    iniziali = "".join(s.strip()[:1].lower() for s in indizi)
    if parola.lower()[:3] in iniziali:
        problemi.append("possibile acrostico")
    return problemi


def main():
    schede = json.load(open(sys.argv[1]))
    uscita = sys.argv[2]
    risultati = []
    for scheda in schede:
        p, t0, rec = scheda["parola"], time.time(), {"parola": scheda["parola"]}
        try:
            e = chiama(REGOLE, json.dumps(scheda, ensure_ascii=False))
            e = chiama(REVISORE, json.dumps(e, ensure_ascii=False))
            rec["correzioni_revisora"] = e.pop("correzioni", [])
            rec["prova_giocatore"] = []
            for giro in range(2):
                g = chiama(GIOCATORE, "\n".join(e["indizi"][:2]), pensa=False)
                tent = [x.lower().strip() for x in g.get("tentativi", [])]
                indovinata = any(x == p or x.startswith(p[:max(3, len(p) - 2)]) for x in tent)
                rec["prova_giocatore"].append({"tentativi": tent, "indovinata": indovinata})
                if not indovinata:
                    break
                nuovo = chiama(VAGHI, json.dumps(e, ensure_ascii=False))
                e["indizi"] = nuovo["indizi"][:2] + e["indizi"][2:]
            rec["enigma"] = {"parola": p, "difficolta": e.get("difficolta"), "indizi": e["indizi"]}
            rec["problemi"] = controlli(p, e["indizi"])
        except Exception as ex:
            rec["errore"] = str(ex)
        rec["secondi"] = round(time.time() - t0, 1)
        risultati.append(rec)
        json.dump(risultati, open(uscita, "w"), ensure_ascii=False, indent=1)
    open(uscita + ".fatto", "w").write("ok")


if __name__ == "__main__":
    main()
