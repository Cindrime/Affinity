"""«Segnala» dei casi Detective nel pannello admin, rifatto con Mira sulla A100 (7/12/2026).

Prima lo faceva il vecchio ciclo di Surrexi sul pod (aehtra_enigmi.py → rivedi_casi), che non gira più.
Qui Mira corregge SOLO quello che l'admin ha segnalato, senza toccare la logica del giallo
(i casi v4 hanno uno schema di indizi costruito dal programma): colpevole, sospettati, parole nascoste,
numero di indizi e quali sono veri o falsi devono restare uguali, altrimenti la correzione si butta.

Lo chiama guardiano_produzione.py ogni 10 minuti. Legge /api/casi-da-rivedere e manda /api/casi-rivisto.
Un caso che non si riesce a correggere in 3 giri si lascia stare (resta «in revisione» nel pannello).
"""
import json, os, re, time, urllib.parse, urllib.request

# Cloudflare blocca l'intestazione predefinita di urllib (errore 1010): ci si presenta con un nome proprio
UA = "allusive-mira-a100/1.0"
SERVER = os.environ.get("AFFINITY_SERVER", "https://affinity.sascau1607.workers.dev")
MIRA = os.environ.get("MIRA_URL", "http://127.0.0.1:8086/v1/chat/completions")
TENTATIVI_FILE = os.environ.get("RIVEDI_CASI_STATO", "rivedi_casi_stato.json")
MAX_GIRI = 3
CAMPI = ("titolo", "intro", "sospettati", "colpevole", "movente", "moventiFalsi", "capitoli", "finale")

SISTEMA = ("Sei Mira, l'autrice dei gialli del gioco Allusive. Correggi un caso già scritto seguendo le note dell'admin. "
           "Cambia SOLO le frasi che servono a risolvere i problemi indicati; tutto il resto resta identico parola per parola. "
           "Non puoi cambiare: il colpevole, i nomi e i ruoli dei sospettati, quanti capitoli ci sono, la parola nascosta di ogni "
           "capitolo, quanti indizi ha ogni capitolo e quali sono veri o falsi. In ogni testo di capitolo la parola nascosta resta "
           "sostituita da ___ una volta sola. Scrivi in italiano semplice, adatto a tutti. Rispondi SOLO con il JSON completo del caso "
           "corretto, con le stesse chiavi di quello che ricevi.")


def _url(percorso):
    return SERVER + percorso + "?k=" + urllib.parse.quote(os.environ["AFFINITY_TOKEN"])


def _http(metodo, url, corpo=None, attesa=60):
    req = urllib.request.Request(url, data=json.dumps(corpo).encode() if corpo is not None else None, method=metodo,
                                 headers={"content-type": "application/json", "user-agent": UA})
    with urllib.request.urlopen(req, timeout=attesa) as r:
        return json.load(r)


def _mira(caso, note):
    utente = "Note dell'admin:\n" + note + "\n\nCaso da correggere (JSON):\n" + json.dumps(caso, ensure_ascii=False)
    r = _http("POST", MIRA, {"messages": [{"role": "system", "content": SISTEMA}, {"role": "user", "content": utente}],
                             "temperature": 0.3, "max_tokens": 6000, "chat_template_kwargs": {"enable_thinking": False}}, attesa=900)
    t = (r["choices"][0]["message"].get("content") or "").strip()
    t = re.sub(r"<think>[\s\S]*?(</think>|$)", "", t)
    a, b = t.find("{"), t.rfind("}")
    return json.loads(t[a:b + 1]) if a >= 0 and b > a else None


def stessa_logica(prima, dopo):
    """None se la correzione rispetta la logica del caso, altrimenti il motivo per buttarla."""
    if not isinstance(dopo, dict):
        return "risposta non valida"
    if str(dopo.get("colpevole", "")).strip() != str(prima.get("colpevole", "")).strip():
        return "colpevole cambiato"
    nomi = lambda c: [str(s.get("nome", "")).strip() for s in c.get("sospettati") or []]
    if nomi(dopo) != nomi(prima):
        return "sospettati cambiati"
    cp, cd = prima.get("capitoli") or [], dopo.get("capitoli") or []
    if len(cp) != len(cd):
        return "numero di capitoli cambiato"
    for i, (a, b) in enumerate(zip(cp, cd), 1):
        if (a.get("parola") or None) != (b.get("parola") or None):
            return f"parola nascosta del capitolo {i} cambiata"
        if a.get("parola") and str(b.get("testo", "")).count("___") != 1:
            return f"capitolo {i}: ___ non compare una volta sola"
        if [bool(x.get("vero")) for x in a.get("indizi") or []] != [bool(x.get("vero")) for x in b.get("indizi") or []]:
            return f"indizi del capitolo {i} cambiati"
    return None


def _stato():
    try:
        return json.load(open(TENTATIVI_FILE))
    except (OSError, ValueError):
        return {}


def giro(log=print):
    """Un giro: corregge i casi segnalati. Restituisce (corretti, in_attesa)."""
    dati = _http("GET", _url("/api/casi-da-rivedere"))
    casi = dati.get("casi") or []
    st, fatti = _stato(), 0
    for v in casi:
        cid = v.get("id")
        chiave = f"{cid}:{len(v.get('segnalati') or [])}:{v.get('rivisto', 0)}"  # una segnalazione nuova riparte da zero
        if st.get(chiave, 0) >= MAX_GIRI:
            continue
        st[chiave] = st.get(chiave, 0) + 1
        json.dump(st, open(TENTATIVI_FILE, "w"))
        note = "\n".join(f"- {x.get('dove')}: {x.get('motivo')}" for x in v.get("segnalati") or [])
        prima = {k: v.get(k) for k in CAMPI}
        try:
            dopo = _mira(prima, note)
        except Exception as e:
            log(f"caso {cid}: Mira non ha risposto ({e})")
            continue
        motivo = stessa_logica(prima, dopo)
        if motivo:
            log(f"caso {cid}: correzione buttata ({motivo}), giro {st[chiave]} di {MAX_GIRI}")
            continue
        dopo["titolo"] = prima.get("titolo") or dopo.get("titolo")
        try:
            _http("POST", _url("/api/casi-rivisto"), {"id": cid, "caso": dopo})
            fatti += 1
            log(f"caso {cid} «{dopo['titolo']}» corretto e rimandato all'admin")
        except Exception as e:
            log(f"caso {cid}: correzione non salvata ({e})")
    return fatti, len(casi) - fatti


if __name__ == "__main__":
    print(giro())
