#!/usr/bin/env python3
"""Mira traduce in en/es/pt/fr/de gli enigmi APPROVATI che esistono solo in italiano (14/12/2026, richiesta di Andrei).

Una regola per tutto l'archivio (niente correzioni enigma per enigma):
 1. Mira sceglie la soluzione in ogni lingua (nome comune, singolare; portoghese del Brasile) e le sue forme accettate.
    La soluzione deve essere nel vocabolario del gioco di quella lingua (data/motore/<l>/vocabolario.txt),
    altrimenti la lingua non passa.
 2. Mira rende gli indizi italiani nella lingua (prompt RESA di enigmi_v2: stesso ordine e contenuto).
 3. Controlli in ogni lingua, come per gli enigmi v2: controlli automatici (parola o radice negli indizi, caratteri,
    numeri…), revisora madrelingua (equivalenza con l'italiano, errori, genere che tradisce) e giocatore che non
    conosce la soluzione: dopo l'indizio 1 non deve indovinarla tra i primi 3 tentativi, dopo tutti e 5 sì al primo.
 4. Un indizio con problemi lo corregge Mira (solo quello), al massimo 3 giri. Se restano problemi la lingua non passa:
    va in «fallite» col motivo e l'enigma continua a uscire in italiano (non si scarta niente).
 5. Le lingue che passano entrano nel server come lingue nuove dell'enigma, che resta approvato
    (strumenti/mira_import/traduzioni/<file>.json, importato dal Worker; oppure subito con AFFINITY_TOKEN).

Uso sul pod (vLLM con Mira base, contesto ≥ 16k: la revisora ragiona):
  MIRA_URL=http://127.0.0.1:8200/v1/chat/completions python3 traduci.py cartella_lavoro [paralleli] [limite]
Ingresso: cartella_lavoro/da_tradurre.json ({"enigmi": [...]}, se manca si scarica dal server pubblico)
          cartella_lavoro/vocabolario-<l>.txt (se manca si scarica da GitHub)
Uscite:   cartella_lavoro/risultati.jsonl (una riga per enigma, riprendibile), registro.jsonl (giri e controlli),
          cartella_lavoro/traduzioni.json (il file per strumenti/mira_import/traduzioni/), log/FINE_TRADUZIONI
"""
import json, os, re, sys, time, threading, urllib.request
from concurrent.futures import ThreadPoolExecutor

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(QUI, "..", "mira"))
import enigmi_v2 as v2  # noqa: E402  (stesse funzioni e stessi testi degli enigmi v2)

CART = sys.argv[1]
PAR = int(sys.argv[2]) if len(sys.argv) > 2 else 24
LIMITE = int(sys.argv[3]) if len(sys.argv) > 3 else 100000
ESTERE = ["en", "es", "pt", "fr", "de"]
GIRI = 3
SERVER = os.environ.get("ALLUSIVE_SERVER", "https://affinity.sascau1607.workers.dev")
RAW = os.environ.get("ALLUSIVE_RAW", "https://raw.githubusercontent.com/Cindrime/Affinity/main")
os.makedirs(os.path.join(CART, "log"), exist_ok=True)
lock = threading.Lock()


def log(msg):
    with lock:
        print(time.strftime("%H:%M:%S"), msg, flush=True)


v2.log = log  # gli errori di rete di enigmi_v2 finiscono nello stesso registro


def scarica(url, dest):
    req = urllib.request.Request(url, headers={"User-Agent": "AllusiveMira/1.0"})
    with urllib.request.urlopen(req, timeout=120) as r, open(dest, "wb") as f:
        f.write(r.read())


def carica_elenco():
    f = os.path.join(CART, "da_tradurre.json")
    if not os.path.exists(f):
        # elenco pubblico degli approvati: quelli con lingue mancanti e non già fallite (stessa regola del server)
        scarica(SERVER + "/api/enigmi?approvati=1", f + ".tutti")
        tutti = json.load(open(f + ".tutti"))["enigmi"]
        out = []
        for e in tutti:
            if (e.get("portata") or "internazionale") != "internazionale" or len(e.get("indizi") or []) < 3:
                continue
            lingue, fallite = e.get("lingue") or {}, e.get("traduzioneFallita") or {}
            manca = [l for l in ESTERE if not ((lingue.get(l) or {}).get("accettate") and len((lingue.get(l) or {}).get("indizi") or []) >= 3)
                     and l not in fallite]
            if manca:
                out.append({**e, "mancanti": manca})
        json.dump({"enigmi": out}, open(f, "w"), ensure_ascii=False)
    return json.load(open(f))["enigmi"]


def vocabolari():
    voc = {}
    for l in ESTERE:
        f = os.path.join(CART, f"vocabolario-{l}.txt")
        if not os.path.exists(f):
            scarica(f"{RAW}/data/motore/{l}/vocabolario.txt", f)
        voc[l] = {w.strip().lower() for w in open(f, encoding="utf8") if w.strip()}
    return voc


SOLUZIONE = """Gioco di parole Allusive. Ti do la soluzione italiana di un enigma e i suoi indizi (servono solo a capire il significato giusto).
Scrivi la STESSA cosa in ognuna delle lingue richieste: il nome comune che un madrelingua userebbe per primo, singolare, minuscolo, una sola parola (in tedesco anche composta), senza articolo. Portoghese = Brasile.
Se in una lingua non esiste un nome comune che corrisponda davvero, scrivi "-".
Rispondi SOLO con JSON: {"en": "...", "es": "...", "pt": "...", "fr": "...", "de": "..."} (solo le lingue richieste)."""

GIOCATORE_REGOLE = [
    (1, lambda x: x is None or x >= 3, 0, "troppo facile: dopo il primo indizio un giocatore mette già la soluzione tra i primi 3 tentativi; rendilo più generale come in italiano"),
    (5, lambda x: x == 0, 4, "non abbastanza chiaro: dopo tutti gli indizi la soluzione non è il primo tentativo; rendi l'ultimo indizio preciso come in italiano"),
]


def giocatore(p, l, indizi):
    """Il giocatore che non conosce la soluzione: solo inizio (non troppo facile) e fine (si arriva alla soluzione)."""
    esito, prob = {}, {}
    for k, regola, idx, problema in GIOCATORE_REGOLE:
        tent = []
        for prova in range(3):
            try:
                g = v2.chiama(v2.GIOCATORE.format(lingua=v2.NOMI[l]), "\n".join(f"{i + 1}. {s}" for i, s in enumerate(indizi[:k])),
                              temperatura=0.2 + 0.2 * prova)
                tent = [str(x).strip() for x in g.get("tentativi", []) if str(x).strip()][:5]
            except (ValueError, KeyError, AttributeError):
                tent = []
            if tent:
                break
        pos = v2.indovinata(p, l, tent)
        esito[f"dopo_{k}"] = {"tentativi": tent, "posizione": None if pos is None else pos + 1}
        if not regola(pos):
            prob.setdefault(idx, []).append(problema + (f" (il giocatore ha pensato a: {', '.join(tent)})" if tent else ""))
    return esito, prob


def soluzioni(e, manca, voc):
    """Parola e forme accettate in ogni lingua mancante; None + motivo se non c'è una parola valida nel vocabolario."""
    utente = json.dumps({"italiano": e["parola"], "indizi": e["indizi"], "lingue": manca}, ensure_ascii=False)
    r = v2.chiama(SOLUZIONE, utente, temperatura=0.1)
    parole = {l: str(r.get(l) or "").strip().lower() for l in manca}
    da_formare = {l: w for l, w in parole.items() if w and w != "-" and " " not in w}
    forme = {}
    if da_formare:
        try:
            f = v2.chiama(v2.FORME, json.dumps(da_formare, ensure_ascii=False), temperatura=0.1)
            forme = {l: [str(x).strip().lower() for x in (f.get(l) or []) if str(x).strip() and " " not in str(x).strip()] for l in da_formare}
        except Exception as ex:
            log(f"  {e['parola']}: forme non trovate ({ex})")
    out, motivi = {}, {}
    for l in manca:
        w = parole.get(l) or ""
        if not w or w == "-":
            motivi[l] = "in questa lingua non c'è un nome comune per la soluzione"
            continue
        acc = [x for x in dict.fromkeys([w, *forme.get(l, [])]) if x and v2.alfabeto_ok(x, l)]
        nel_voc = [x for x in acc if x in voc[l]]
        if not nel_voc:
            motivi[l] = f"la soluzione «{w}» non è nel vocabolario del gioco in questa lingua"
            continue
        # la prima risposta accettata è la soluzione mostrata: quella che il gioco conosce
        out[l] = [nel_voc[0], *[x for x in acc if x != nel_voc[0]]][:10]
    return out, motivi


def traduci_lingua(p, l, madre, reg):
    tipi = ["fatto"] * len(madre)
    r = v2.chiama(v2.RESA.format(lingua=v2.NOMI[l], parola=p.per_lingua[l]["parola"], forme=", ".join(p.accettate(l))),
                  json.dumps({"madre": madre, "tipi": tipi}, ensure_ascii=False), temperatura=0.2)
    indizi = [str(x).strip() for x in (r.get("indizi") or [])][:len(madre)]
    if len(indizi) != len(madre):
        return None, f"resa con {len(indizi)} indizi invece di {len(madre)}"
    for giro in range(1, GIRI + 2):
        auto, generali = v2.controlli_auto(p, l, indizi, tipi)
        if generali and len(indizi) != 5:
            return None, "; ".join(generali)
        ritr, eqp = v2.equivalenza(p, l, madre, indizi, tipi)
        gioc, gp = giocatore(p, l, indizi)
        problemi = v2.unisci(auto, eqp, gp)
        if generali and not problemi:
            problemi = {0: generali}
        reg["giri"].append({"lingua": l, "giro": giro, "indizi": list(indizi), "ritraduzione": ritr, "giocatore": gioc,
                            "problemi": {str(k + 1): v for k, v in sorted(problemi.items())}})
        if not problemi:
            return indizi, None
        if giro > GIRI:
            break
        for i, pr in sorted(problemi.items()):
            indizi[i] = v2.correggi(p, l, i, "; ".join(pr), indizi)
    return None, "dopo 3 correzioni restano problemi: " + " | ".join(f"indizio {k + 1}: {'; '.join(v)}" for k, v in sorted(problemi.items()))


def un_enigma(e, voc):
    t0 = time.time()
    manca = [l for l in e["mancanti"] if l in ESTERE]
    reg = {"id": e["id"], "parola": e["parola"], "giri": []}
    lingue, fallite = {}, {}
    try:
        sol, motivi = soluzioni(e, manca, voc)
        fallite.update(motivi)
        rec = {"it": {"parola": e["parola"], "forme": e.get("forme") or []}}
        for l, x in (e.get("lingue") or {}).items():
            if l != "it" and x.get("accettate"):
                rec[l] = {"parola": x["accettate"][0], "forme": x["accettate"]}
        for l, acc in sol.items():
            rec[l] = {"parola": acc[0], "forme": acc}
        p = v2.Parola(e["parola"], rec, e.get("categoria") or "?")
        madre = [str(x) for x in e["indizi"]]
        for l in sol:
            try:
                indizi, motivo = traduci_lingua(p, l, madre, reg)
            except Exception as ex:
                indizi, motivo = None, f"errore: {ex}"
            if indizi is None:
                fallite[l] = motivo
                continue
            x = {"accettate": sol[l], "indizi": indizi, "tipi": ["fatto"] * len(indizi)}
            try:
                sp = v2.spiegazioni(p, l, indizi, x["tipi"])
                if sp:
                    x["spiegazioni"] = sp
            except Exception:
                pass
            lingue[l] = x
    except Exception as ex:
        for l in manca:
            fallite.setdefault(l, f"errore: {ex}")
    reg["minuti"] = round((time.time() - t0) / 60, 1)
    return {"id": e["id"], "parola": e["parola"], "lingue": lingue, "fallite": fallite}, reg


def main():
    elenco = carica_elenco()[:LIMITE]
    voc = vocabolari()
    f_ris, f_reg = os.path.join(CART, "risultati.jsonl"), os.path.join(CART, "registro.jsonl")
    fatti = set()
    if os.path.exists(f_ris):
        for r in open(f_ris):
            try:
                fatti.add(json.loads(r)["id"])
            except Exception:
                pass
    da_fare = [e for e in elenco if e["id"] not in fatti]
    log(f"enigmi da tradurre {len(elenco)}, già fatti {len(fatti)}, ora {len(da_fare)}, paralleli {PAR}")
    t0, n = time.time(), [0]

    def lavora(e):
        ris, reg = un_enigma(e, voc)
        with lock:
            open(f_ris, "a").write(json.dumps(ris, ensure_ascii=False) + "\n")
            open(f_reg, "a").write(json.dumps(reg, ensure_ascii=False) + "\n")
            n[0] += 1
        log(f"{n[0]}/{len(da_fare)} {e['parola']}: passate {sorted(ris['lingue'])}, non passate {sorted(ris['fallite'])} ({reg['minuti']} min)")

    with ThreadPoolExecutor(PAR) as ex:
        list(ex.map(lavora, da_fare))
    tutti = [json.loads(r) for r in open(f_ris)]
    json.dump(tutti, open(os.path.join(CART, "traduzioni.json"), "w"), ensure_ascii=False)
    conta = {l: sum(1 for r in tutti if l in r["lingue"]) for l in ESTERE}
    fall = {l: sum(1 for r in tutti if l in r["fallite"]) for l in ESTERE}
    riass = {"enigmi": len(tutti), "passate": conta, "non_passate": fall, "minuti": round((time.time() - t0) / 60, 1)}
    log("FINE " + json.dumps(riass, ensure_ascii=False))
    json.dump(riass, open(os.path.join(CART, "log", "FINE_TRADUZIONI"), "w"), ensure_ascii=False)
    if os.environ.get("AFFINITY_TOKEN"):
        import urllib.parse
        url = SERVER + "/api/enigmi-lingue?k=" + urllib.parse.quote(os.environ["AFFINITY_TOKEN"])
        for r in tutti:
            req = urllib.request.Request(url, data=json.dumps(r, ensure_ascii=False).encode(), method="POST",
                                         headers={"content-type": "application/json", "User-Agent": "AllusiveMira/1.0"})
            try:
                urllib.request.urlopen(req, timeout=60).read()
            except Exception as ex:
                log(f"  invio {r['id']} fallito: {ex}")


if __name__ == "__main__":
    main()
