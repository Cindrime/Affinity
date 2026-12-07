"""Guardiano delle produzioni di Mira sulle macchine Thunder (A100, A6000; 7/12/2026).

Collega i tasti «Pausa / Riprendi» del pannello admin di Allusive (enigmi e casi Detective)
alle produzioni vere, e manda al server lo stato reale ogni 30 secondi (POST /api/produzione-mira).

- Enigmi (enigmi_v2.py): con la pausa crea il file PAUSA_ENIGMI; enigmi_v2.py lo controlla prima di
  ogni parola nuova e aspetta finché c'è. La parola in corso si finisce sempre.
- Casi Detective (allusive-detective*.sh che lancia detective_v4.py / detective_en.py uno dopo
  l'altro): con la pausa il guardiano ferma (SIGSTOP) lo script che lancia i casi. Il caso in corso
  finisce da solo, il successivo non parte finché non si preme Riprendi (SIGCONT).

Ogni 10 minuti fa anche girare rivedi_casi.py (il «Segnala» dei casi nel pannello: Mira corregge
solo quello che l'admin ha segnalato), in un filo a parte così lo stato continua ad arrivare.

All'avvio il guardiano NON applica l'interruttore che trova (poteva essere rimasto da prima):
segue solo i cambi fatti dopo. Non cancella file, non uccide processi, non riavvia servizi.
Gira con la cartella di lavoro fuori da /workspace/allusive, così da solo non tiene accesa la macchina.

Uso: AFFINITY_TOKEN=... [MACCHINA=A6000 ALLUSIVE_LAVORO=/workspace/lavoro] python3 guardiano_produzione.py
"""
import json, os, signal, threading, time, urllib.parse, urllib.request

import rivedi_casi

# Cloudflare blocca l'intestazione predefinita di urllib (errore 1010): ci si presenta con un nome proprio
UA = "allusive-mira-a100/1.0"
SERVER = os.environ.get("AFFINITY_SERVER", "https://affinity.sascau1607.workers.dev")
LAVORO = os.environ.get("ALLUSIVE_LAVORO", "/workspace/allusive/lavoro")
PAUSA_ENIGMI = os.path.join(LAVORO, "PAUSA_ENIGMI")
# nome della macchina nel pannello (A100, A6000…); il Segnala dei casi gira solo dove RIVEDI_CASI=1 (sulla A100)
MACCHINA = os.environ.get("MACCHINA", "A100")
RIVEDI = os.environ.get("RIVEDI_CASI", "1" if MACCHINA == "A100" else "0") == "1"
GIRO = 30
OGNI_REVISIONE = 600
REVISIONE = {"filo": None, "ultimo": 0.0, "esito": ""}


def revisione():
    try:
        fatti, attesa = rivedi_casi.giro(log=lambda *a: print(time.strftime("%H:%M:%S"), "segnala:", *a, flush=True))
        REVISIONE["esito"] = f"segnalati: {fatti} corretti, {attesa} in attesa" if fatti or attesa else ""
    except Exception as err:
        print("segnala: errore", err, flush=True)


def processi():
    """[(pid, argv, stato)] di tutti i processi."""
    out = []
    for d in os.listdir("/proc"):
        if not d.isdigit():
            continue
        try:
            argv = open(f"/proc/{d}/cmdline", "rb").read().split(b"\0")
            stato = open(f"/proc/{d}/stat").read().rsplit(")", 1)[1].split()[0]
            out.append((int(d), [a.decode(errors="replace") for a in argv if a], stato))
        except OSError:
            continue
    return out


def nome(argv, i):
    return os.path.basename(argv[i]) if len(argv) > i else ""


def chiama(metodo, corpo=None):
    url = SERVER + "/api/produzione-mira?k=" + urllib.parse.quote(os.environ["AFFINITY_TOKEN"])
    dati = json.dumps(corpo).encode() if corpo is not None else None
    req = urllib.request.Request(url, data=dati, method=metodo, headers={"content-type": "application/json", "user-agent": UA})
    with urllib.request.urlopen(req, timeout=20) as r:
        return json.load(r)


def main():
    base = None  # interruttori trovati all'avvio: si seguono solo i cambi successivi
    voglio = {"enigmi": False, "casi": False}
    while True:
        try:
            s = chiama("GET")
            ora = {"enigmi": bool((s.get("enigmi") or {}).get("pausa")), "casi": bool((s.get("casi") or {}).get("pausa"))}
            if base is None:
                base = dict(ora)
                print("interruttori all'avvio (non applicati):", base, flush=True)
            for k in voglio:
                if ora[k] != base[k]:
                    voglio[k], base[k] = ora[k], ora[k]
                    print(time.strftime("%H:%M:%S"), k, "→", "pausa" if voglio[k] else "riprendi", flush=True)
            ps = processi()
            # --- enigmi
            # parole nuove (enigmi_v2.py) e Rifai dei rimandati (rifai_enigmi.py): tutte e due sono produzione di enigmi
            parole = [p for p in ps if nome(p[1], 0) == "python3" and nome(p[1], 1) == "enigmi_v2.py"]
            rifai = [p for p in ps if nome(p[1], 0) == "python3" and nome(p[1], 1) == "rifai_enigmi.py"]
            enigmi = parole + rifai
            cosa = " e ".join(x for x in (f"{len(parole)} gruppi di parole nuove" if parole else "",
                                          f"{len(rifai)} lavori sui rimandati (Rifai)" if rifai else "") if x)
            if voglio["enigmi"]:
                open(PAUSA_ENIGMI, "a").close()
            elif os.path.exists(PAUSA_ENIGMI):
                os.remove(PAUSA_ENIGMI)
            in_attesa = sum(1 for p in enigmi if os.path.exists(f"/tmp/enigmi_v2_in_pausa_{p[0]}"))
            if not enigmi:
                e = {"stato": "ferma", "processi": 0, "dettaglio": f"nessun lavoro sugli enigmi sulla {MACCHINA}"}
            elif voglio["enigmi"]:
                e = {"stato": "in pausa" if in_attesa == len(enigmi) else "si ferma", "processi": len(enigmi),
                     "dettaglio": f"{in_attesa} di {len(enigmi)} lavori fermi; gli altri finiscono quello in corso ({cosa})"}
            else:
                e = {"stato": "lavora", "processi": len(enigmi), "dettaglio": cosa}
            # --- casi Detective: lo script che li lancia uno dopo l'altro
            lanciatori = [p for p in ps if nome(p[1], 0) == "bash" and nome(p[1], 1).startswith("allusive-detective")]
            casi = [p for p in ps if nome(p[1], 0) == "python3" and nome(p[1], 1) in ("detective_v4.py", "detective_en.py")]
            for pid, _, st in lanciatori:
                try:
                    if voglio["casi"] and st != "T":
                        os.kill(pid, signal.SIGSTOP)
                    elif not voglio["casi"] and st == "T":
                        os.kill(pid, signal.SIGCONT)
                except OSError:
                    pass
            if not lanciatori and not casi:
                c = {"stato": "ferma", "processi": 0, "dettaglio": f"nessun caso in lavorazione sulla {MACCHINA}"}
            elif voglio["casi"]:
                c = {"stato": "si ferma" if casi else "in pausa", "processi": len(casi),
                     "dettaglio": "finisce il caso in corso, poi si ferma" if casi else "ferma dopo l'ultimo caso finito"}
            else:
                c = {"stato": "lavora", "processi": len(casi), "dettaglio": "scrive un caso" if casi else "tra un caso e l'altro"}
            filo = REVISIONE["filo"]
            if RIVEDI and (filo is None or not filo.is_alive()) and time.time() - REVISIONE["ultimo"] >= OGNI_REVISIONE:
                REVISIONE["ultimo"] = time.time()
                REVISIONE["filo"] = threading.Thread(target=revisione, daemon=True)
                REVISIONE["filo"].start()
            if REVISIONE["filo"] is not None and REVISIONE["filo"].is_alive():
                c["dettaglio"] = (c["dettaglio"] + " · " if c["processi"] else "") + "Mira corregge i casi segnalati"
            elif REVISIONE["esito"]:
                c["dettaglio"] += " · " + REVISIONE["esito"]
            chiama("POST", {"nome": MACCHINA, "enigmi": e, "casi": c})
        except Exception as err:  # la rete o il server possono mancare: si riprova al giro dopo
            print("errore:", err, flush=True)
        time.sleep(GIRO)


if __name__ == "__main__":
    main()
