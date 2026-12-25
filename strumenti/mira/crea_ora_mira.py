#!/usr/bin/env python3
"""«Crea enigmi ora» del pannello admin con Mira (13/12/2026).

Il pannello (Admin › Crea enigmi ora) salva una richiesta sul server: quanti enigmi, categoria e sottocategoria
facoltative. Questo programma, sul pod dove gira Mira, la prende (GET /api/enigmi-crea-ora, una volta sola),
prende i prossimi concetti liberi del catalogo dei 15.000 (concetti.py, dal lotto 1; interruttore «Concetti pronti per Mira»),
poi l'elenco di Andrei e solo alla fine parole scelte da Mira, sempre senza doppioni, le passa una alla volta a enigmi_v2.py (scheda madre
italiana + 6 lingue, controlli e correzioni) con INVIA=1, così ogni enigma completo finisce nella coda
«Da approvare» del pannello, e alla fine dice al server quanti ne ha creati (POST, il pannello lo mostra).
Un enigma alla volta: il resto del pod (es. calcoli) non rallenta più di un posto di Mira.

Solo libreria standard. Uso sul pod:
  AFFINITY_TOKEN=<token del pod> MIRA_URL=http://127.0.0.1:8098/v1/chat/completions python3 crea_ora_mira.py
Variabili: AFFINITY_SERVER (predefinito https://affinity.sascau1607.workers.dev), CREA_ORA_OGNI (secondi, 60),
ENIGMI_V2_VELOCE (predefinito 0: controlli con ragionamento, come la produzione v2; con 1 più veloce ma quasi tutte le madri scartate, prova 13/12),
CREA_AUTO (enigmi per lotto quando la produzione automatica del pannello è accesa, predefinito 3; 0 = mai),
CREA_ORA_PROVA="parola" (crea subito un solo enigma per quella parola, senza richiesta: per provare).
"""
import json, os, re, subprocess, sys, time, urllib.request, urllib.parse
from concurrent.futures import ThreadPoolExecutor

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import concetti  # catalogo dei 15.000 concetti e parole già usate

SERVER = os.environ.get("AFFINITY_SERVER", "https://affinity.sascau1607.workers.dev").rstrip("/")
TOKEN = os.environ.get("AFFINITY_TOKEN", "")
MIRA = os.environ.get("MIRA_URL", "http://127.0.0.1:8098/v1/chat/completions")
OGNI = int(os.environ.get("CREA_ORA_OGNI", "60"))
PARALLELI = int(os.environ.get("CREA_ORA_PARALLELI", "3"))
QUI = os.path.dirname(os.path.abspath(__file__))
LINGUE = ["it", "en", "es", "pt", "fr", "de"]
UA = {"User-Agent": "AllusiveMira/1.0", "content-type": "application/json"}  # Cloudflare risponde 1010 a Python-urllib


AUTO = int(os.environ.get("CREA_AUTO", "3"))  # enigmi per lotto della produzione automatica (0 = solo «Crea enigmi ora»)
CONFIG_URL = os.environ.get("CREA_CONFIG_URL",
                            "https://raw.githubusercontent.com/Cindrime/Affinity/main/strumenti/mira/enigmi_v3_config.json")


def aggiorna_config():
    """Riscarica enigmi_v3_config.json (prompt di Andrei e impostazioni) da GitHub prima di ogni lotto: chi cambia il file
    su main cambia la produzione senza toccare il pod. Il file vale se è JSON con il prompt; sennò resta la copia locale.
    Imposta anche Mira (base_url), enigmi per lotto e posti paralleli."""
    global MIRA, AUTO, PARALLELI
    f = os.path.join(QUI, "enigmi_v3_config.json")
    try:
        req = urllib.request.Request(CONFIG_URL + "?t=" + str(int(time.time())), headers=UA)
        testo = urllib.request.urlopen(req, timeout=30).read().decode()
        c = json.loads(testo)
        if "[PAROLA_IN_INGLESE]" in "\n".join(c.get("prompt_generazione") or []) if isinstance(c.get("prompt_generazione"), list) else False:
            if not os.path.exists(f) or open(f).read() != testo:
                open(f + ".tmp", "w").write(testo)
                os.replace(f + ".tmp", f)
                log("configurazione v3 aggiornata da GitHub")
    except Exception as ex:
        log(f"configurazione non scaricata ({ex}): uso la copia locale")
    try:
        c = json.load(open(f))
        MIRA = c.get("base_url") or MIRA
        AUTO = int(c.get("enigmi_per_lotto", AUTO))
        PARALLELI = int(c.get("posti_paralleli", PARALLELI))
    except Exception:
        pass


def in_pausa():
    """Interruttore Pausa/Riprendi della produzione nel pannello (stesso di aehtra_enigmi.py). Nel dubbio: in pausa."""
    try:
        req = urllib.request.Request(SERVER + "/api/aehtra/pausa-enigmi", headers=UA)
        return bool(json.load(urllib.request.urlopen(req, timeout=30)).get("pausa", True))
    except Exception:
        return True


TETTO = int(os.environ.get("CREA_TETTO", "300"))  # produzione automatica: si ferma con tanti enigmi in «Da approvare» (14/12: 208)


def tetto():
    """Regola del pannello (Admin › Aspetto › Regole, chiave enigmi.tetto_coda, numero): si cambia senza build."""
    try:
        req = urllib.request.Request(SERVER + "/api/aspetto", headers=UA)
        v = (json.load(urllib.request.urlopen(req, timeout=30)).get("regole") or {}).get("enigmi.tetto_coda") or {}
        return int(v.get("valore")) if isinstance(v, dict) and str(v.get("valore", "")).lstrip("-").isdigit() else TETTO
    except Exception:
        return TETTO


def accesa(nome):
    """Interruttore del pannello funzioni.<nome>. Senza risposta: acceso."""
    try:
        req = urllib.request.Request(SERVER + "/api/aspetto", headers=UA)
        v = (json.load(urllib.request.urlopen(req, timeout=30)).get("regole") or {}).get("funzioni." + nome)
        return v["valore"] if isinstance(v, dict) and isinstance(v.get("valore"), bool) else True
    except Exception:
        return True


def concetti_accesi():
    return accesa("concetti_mira")


def scarti_admin():
    """Gli ultimi enigmi scartati dall'admin col motivo («troppo facile», «sbagliato», «brutto»), in un file per enigmi_v3.py.
    Torna il percorso, vuoto se l'interruttore «Mira impara dagli scarti» è spento o il server non risponde."""
    if not accesa("motivi_mira"):
        return ""
    try:
        voci = server("GET", "/api/enigmi-da-rivedere").get("eliminati") or []
    except Exception as ex:
        log(f"scarti dell'admin non letti ({ex})")
        return ""
    os.makedirs("lavoro", exist_ok=True)
    f = os.path.abspath("lavoro/scarti_admin.json")
    json.dump([x for x in voci if x.get("tipo")], open(f, "w"), ensure_ascii=False)
    return f


def pipeline():
    """Interruttore del pannello «Enigmi v3 di Mira» (funzioni.enigmi_v3, Impostazioni › Interruttori): acceso = v3
    (5 ruoli, solutore cieco, localizzazione), spento = enigmi_v2. Senza risposta dal server vale CREA_PIPELINE (v3)."""
    ripiego = os.environ.get("CREA_PIPELINE", "v3")
    try:
        req = urllib.request.Request(SERVER + "/api/aspetto", headers=UA)
        v = (json.load(urllib.request.urlopen(req, timeout=30)).get("regole") or {}).get("funzioni.enigmi_v3")
        if isinstance(v, dict) and isinstance(v.get("valore"), bool):
            return "v3" if v["valore"] else "v2"
    except Exception:
        pass
    return ripiego


def coda_piena():
    try:
        n = sum(concetti.in_attesa(e) for e in concetti.enigmi_server(TOKEN))
    except Exception as ex:
        log(f"coda «Da approvare» non letta ({ex}): produzione automatica ferma per questo giro")
        return True
    t = tetto()
    if n >= t:
        log(f"produzione automatica ferma: {n} enigmi in «Da approvare» (tetto {t}, regola enigmi.tetto_coda)")
        return True
    return False


def log(m):
    print(time.strftime("%Y-%m-%d %H:%M:%S"), m, flush=True)


def server(metodo, percorso, corpo=None):
    url = SERVER + percorso + ("&" if "?" in percorso else "?") + "k=" + urllib.parse.quote(TOKEN)
    req = urllib.request.Request(url, data=None if corpo is None else json.dumps(corpo).encode(), method=metodo, headers=UA)
    return json.load(urllib.request.urlopen(req, timeout=60))


def mira(testo, max_tokens=1500, temperatura=0.7):
    corpo = {"messages": [{"role": "user", "content": testo}], "temperature": temperatura, "max_tokens": max_tokens,
             "chat_template_kwargs": {"enable_thinking": False}}
    req = urllib.request.Request(MIRA, data=json.dumps(corpo).encode(), headers={"content-type": "application/json"})
    t = json.load(urllib.request.urlopen(req, timeout=900))["choices"][0]["message"]["content"]
    t = re.sub(r"<think>.*?</think>", "", t, flags=re.S)
    return json.JSONDecoder().raw_decode(t[t.find("{"):])[0]


def parole_note():
    """Risposte già usate nelle 6 lingue: catalogo su main, enigmi del server (approvati, riservati e in «Da approvare»),
    concetti già provati e parole già provate da questo programma. Se una fonte non risponde solleva l'errore:
    chi chiama riprova, così non si rifanno enigmi già presenti."""
    note = concetti.note_del_gioco(TOKEN, avvisa=log)
    if os.path.exists("provate.txt"):
        note.metti("it", *(w.strip() for w in open("provate.txt") if w.strip()))
    return note


def dal_catalogo(n, richiesta, note):
    """I prossimi concetti liberi dei 15.000, in ordine dal lotto 1."""
    if not concetti_accesi():
        return []
    try:
        voci = concetti.prossimi(concetti.carica(), n, note, richiesta, composti=os.environ.get("CREA_CONCETTI_COMPOSTI") == "1")
    except Exception as ex:
        log(f"catalogo dei concetti non letto ({ex})")
        return []
    if voci:
        log("  dal catalogo: " + ", ".join(f"{v['parole']['it']} (lotto {v['lotto']})" for v in voci))
    return voci


ELENCO = os.environ.get("CREA_ELENCO", os.path.join(QUI, "parole_nuove.json"))  # elenco di Andrei (strumenti/enigmi_nuovi)


def dall_elenco(n, richiesta, note):
    """Finito il catalogo dei concetti, le parole dell'elenco di Andrei (come la produzione v2 su A100/A6000): concrete prima, astratte (0-31) per ultime."""
    try:
        voci = json.load(open(ELENCO))["parole"]
    except Exception:
        return []
    voci = voci[32:] + voci[:32]
    out = []
    for v in voci:
        it = str(v.get("parole", {}).get("it") or "").lower()
        if not it or not all(v["parole"].get(l) for l in LINGUE) or not note.libera(v):
            continue
        if richiesta.get("categoria") and richiesta["categoria"].lower() not in (str(v.get("categoria", "")).lower(), *[str(t).lower() for t in v.get("temi") or []]):
            continue
        out.append(v); note.scheda(v)
        if len(out) >= n:
            break
    if out:
        with open("provate.txt", "a") as f:
            f.write("".join(str(v["parole"]["it"]).lower() + "\n" for v in out))
    return out


SCEGLI = """Sei Mira e scegli parole per Allusive, un gioco in cui si indovina una parola nascosta da 5 indizi.
Proponi {n} parole italiane NUOVE{cat}: nomi comuni, concreti o concetti noti a tutti, che una persona di qualunque
paese conosce (portata internazionale), adatte a 5 indizi dal più vago al più preciso. Varia le categorie (animali, oggetti, cibo, luoghi, natura, mestieri,
strumenti, sport e giochi, corpo, feste, scienza, arte...): mai due parole della stessa categoria nello stesso elenco; prima le cose
concrete, le astratte solo ogni tanto; circa una parola su cinque davvero difficile (meno nota ma che tutti possono capire). Evita le parole più ovvie
che vengono in mente per prime (albero, casa, sole): scegli cose concrete ma meno scontate (es. clessidra, mongolfiera, astrolabio). Niente nomi propri, marche,
parole volgari o per adulti, niente parole troppo rare o troppo tecniche. NON usare queste parole (già nel gioco): {noti}.
Per ogni parola dai la traduzione più comune (una parola) in inglese, spagnolo, portoghese del Brasile, francese e tedesco.
Rispondi SOLO con JSON: {{"parole": [{{"it": "...", "en": "...", "es": "...", "pt": "...", "fr": "...", "de": "...", "categoria": "...", "temi": ["..."]}}]}}"""


def scegli(n, richiesta, note):
    voci = dal_catalogo(n, richiesta, note) or dall_elenco(n, richiesta, note)
    if voci:
        return voci
    cat = ""
    if richiesta.get("categoria"):
        cat = " della categoria «" + richiesta["categoria"] + "»" + (" / «" + richiesta["sottocategoria"] + "»" if richiesta.get("sottocategoria") else "")
    elenco = ", ".join(sorted(note.italiane)[:900])
    r = mira(SCEGLI.format(n=n, cat=cat, noti=elenco), max_tokens=2500)
    out = []
    for v in r.get("parole") or []:
        it = str(v.get("it") or "").strip().lower()
        if not it or not all(str(v.get(l) or "").strip() for l in LINGUE):
            continue
        parole = {l: str(v[l]).strip() for l in LINGUE}
        if not note.libera({"parole": parole}):
            continue
        out.append({"parole": parole, "categoria": v.get("categoria") or richiesta.get("categoria") or "",
                    "difficolta": "normal", "temi": v.get("temi") or [], "portata": "internazionale"})
        note.scheda(out[-1])
    if out:  # segnate subito: due richieste in parallelo non scelgono la stessa parola
        with open("provate.txt", "a") as p:
            p.write("".join(v["parole"]["it"].lower() + "\n" for v in out))
    return out


def guasti(voce):
    """Quante volte questa parola si è fermata per un guasto (Mira spenta, server giù): dopo 3 si lascia stare.
    Così un'ora di Mira spenta non consuma il catalogo."""
    it = voce["parole"]["it"].lower()
    with open("guasti.txt", "a") as f:
        f.write(it + "\n")
    return open("guasti.txt").read().splitlines().count(it)


def segna_provato(voce, creati, esito):
    """Dice al server che il concetto è stato provato: su un pod nuovo si riparte da dove si era rimasti."""
    if not voce.get("id"):
        return
    try:
        server("POST", "/api/enigmi-concetti", {"id": voce["id"], "parola": voce["parole"]["it"], "creato": creati > 0, "esito": esito[:200]})
    except Exception as ex:
        log(f"concetto {voce['id']} non segnato sul server: {ex}")


def un_enigma(voce, tag, scarti=""):
    """enigmi_v3.py (o enigmi_v2.py, interruttore funzioni.enigmi_v3) su una sola parola, con invio nella coda dell'admin. Torna (enigmi salvati dal server, esito,
    concluso): concluso è falso se si è fermato per un guasto (Mira o server giù) e quindi la parola va riprovata."""
    os.makedirs("lavoro", exist_ok=True)
    f = f"lavoro/{tag}.json"
    json.dump({"parole": [voce]}, open(f, "w"), ensure_ascii=False)
    env = dict(os.environ, INVIA="1", MIRA_URL=MIRA, ENIGMI_V2_AVANZAMENTO=f"lavoro/{tag}_avanzamento.json", ENIGMI_V2_MADRI=os.environ.get("ENIGMI_V2_MADRI", "4"),
               ENIGMI_V2_VELOCE=os.environ.get("ENIGMI_V2_VELOCE", "0"))
    env["V3_FATTI"], env["V3_SCARTATI"] = "1" if accesa("fatti_mira") else "0", scarti or ""
    quale = pipeline()
    env["V3_SCARTI"], env["V3_VALIDATI"] = os.path.join(QUI, "scarti_v3.jsonl"), os.path.join(QUI, "enigmi_v3.jsonl")
    with open(f"lavoro/{tag}.log", "w") as lg:
        lg.write(f"pipeline {quale}\n")
        lg.flush()
        subprocess.run([sys.executable, os.path.join(QUI, f"enigmi_{quale}.py"), f, "-", f"lavoro/{tag}_uscita.json"],
                       env=env, stdout=lg, stderr=subprocess.STDOUT, timeout=4 * 3600)
    try:
        rec = next(iter(json.load(open(f"lavoro/{tag}_uscita.json")).values()))
    except Exception:
        return 0, "nessun risultato", False
    inv = rec.get("invio") or {}
    if rec.get("scartata"):
        motivo = str(rec.get("motivo", "")).strip()
        # «nessun enigma valido dopo 6 tentativi:» senza motivi = Mira non ha mai risposto
        return 0, "scartata: " + motivo[:200], not (motivo.startswith("errore") or motivo.endswith(":"))
    if not inv or inv.get("errore"):
        return 0, "non inviata: " + str(inv.get("errore") or rec.get("portata") or "")[:200], False
    n = inv.get("salvati", inv.get("aggiunti", inv.get("ok", 1)))
    return (int(n) if isinstance(n, (int, float)) else 1), json.dumps(inv)[:200], True


def esegui(richiesta):
    quanti = max(1, min(60, int(richiesta.get("quanti") or 1)))
    log(f"richiesta {richiesta.get('id')}: {quanti} enigmi, categoria {richiesta.get('categoria') or '-'}")
    note = None
    for giro in range(5):
        try:
            note = parole_note()
            break
        except Exception as ex:
            log(f"parole già usate non lette ({ex}), riprovo"); time.sleep(20)
    if note is None:  # senza sapere cosa c'è già non si sceglie niente: la richiesta si chiude con 0 enigmi
        log("non riesco a leggere le parole già usate: lotto saltato")
    creati = tentate = 0
    scarti = scarti_admin()
    while note is not None and creati < quanti and tentate < max(6, quanti * 4):
        try:
            # quante se ne provano davvero in questo giro: così nessun concetto scelto va perso
            n = min(10, (quanti - creati) * 2, max(6, quanti * 4) - tentate, quanti - creati + PARALLELI - 1)
            voci = scegli(n, richiesta, note)
            for _ in range(3):  # Mira a volte propone parole già nel gioco: si chiede ancora finché i posti sono pieni
                if len(voci) >= min(PARALLELI, quanti - creati):
                    break
                voci += scegli(n - len(voci), richiesta, note)
        except Exception as ex:
            log(f"scelta parole fallita ({ex}), riprovo"); time.sleep(20); tentate += 1; continue
        if not voci:
            tentate += 1; continue
        # fino a PARALLELI enigmi insieme (posti della seconda Mira del pod, --parallel 3)
        def uno(iv):
            i, v = iv
            t0 = time.time()
            n, esito, concluso = un_enigma(v, f"{richiesta.get('id') or richiesta.get('tag') or 'prova'}-{tentate + i + 1}", scarti)
            if concluso:
                segna_provato(v, n, esito)
            if concluso or guasti(v) >= 3:
                with open("provate.txt", "a") as p:
                    p.write(v["parole"]["it"].lower() + "\n")
            log(f"  {v['parole']['it']}: {esito} ({(time.time() - t0) / 60:.1f} min)")
            return n
        with ThreadPoolExecutor(PARALLELI) as ex:
            for n in ex.map(uno, list(enumerate(voci))):
                creati += n
        tentate += len(voci)
        log(f"  creati {creati}/{quanti} (parole provate {tentate})")
    if richiesta.get("id"):
        try:
            server("POST", "/api/enigmi-crea-ora", {"fatto": richiesta["id"], "creati": creati})
        except Exception as ex:
            log(f"esito non mandato al server: {ex}")
    log(f"richiesta {richiesta.get('id')} finita: {creati} enigmi nella coda «Da approvare»")


def main():
    if not TOKEN:
        sys.exit("manca AFFINITY_TOKEN")
    prova = os.environ.get("CREA_ORA_PROVA")
    if prova:
        n, esito, _ = un_enigma({"parole": {"it": prova}, "categoria": "", "difficolta": "normal", "temi": [], "portata": "internazionale"} | (
            {"parole": json.loads(os.environ["CREA_ORA_PROVA_LINGUE"])} if os.environ.get("CREA_ORA_PROVA_LINGUE") else {}), "prova-" + prova)
        log(f"prova {prova}: {esito}")
        return
    log(f"in ascolto delle richieste «Crea enigmi ora» ogni {OGNI} s (server {SERVER}, Mira {MIRA})")
    while True:
        try:
            r = server("GET", "/api/enigmi-crea-ora").get("richiesta")
            aggiorna_config()
            if r:
                esegui(r)
            elif AUTO and not in_pausa() and not coda_piena():
                # produzione automatica (pannello › Pausa/Riprendi produzione): un lotto dopo l'altro finché non è in pausa
                log(f"produzione automatica: lotto di {AUTO} enigmi")
                esegui({"quanti": AUTO, "tag": time.strftime("auto%m%d-%H%M")})
                continue
        except Exception as ex:
            log(f"server non raggiungibile: {ex}")
        time.sleep(OGNI)


if __name__ == "__main__":
    main()
