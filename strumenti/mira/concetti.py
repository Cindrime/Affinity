#!/usr/bin/env python3
"""Catalogo dei 15.000 concetti (strumenti/enigmi_nuovi/concetti_15000.json): quali sono liberi e quali tocca fare.

Lo usano crea_ora_mira.py (produzione sul pod, «Crea enigmi ora») e la prova W1 (avvia_w1.sh). Si parte dal lotto 1 e si va
in ordine. Una scheda è libera se nessuna delle sue sei parole è già una risposta nella stessa lingua: catalogo del gioco,
enigmi del server (approvati, riservati, in «Da approvare») e concetti già provati da Mira.
Si usano solo le schede con una parola intera, presente nel vocabolario del gioco in tutte e 6 le lingue (circa 2.600);
con composti=True anche le espressioni di più parole. Le schede con lacune nei vocabolari non si usano mai.

Solo libreria standard. Uso da riga di comando (sola lettura, non accende niente):
    python3 concetti.py                                conta i concetti liberi e mostra i prossimi 20
    python3 concetti.py --numero 200 --uscita f.json   scrive i prossimi 200 nel formato di parole_nuove.json
Con AFFINITY_TOKEN controlla anche la coda «Da approvare»; senza, solo catalogo ed enigmi approvati.
"""
import argparse, json, os, sys, time, unicodedata, urllib.error, urllib.parse, urllib.request
from pathlib import Path

LINGUE = ("it", "en", "es", "pt", "fr", "de")
SERVER = os.environ.get("AFFINITY_SERVER", "https://affinity.sascau1607.workers.dev").rstrip("/")
RADICE = os.environ.get("CREA_RADICE_URL", "https://raw.githubusercontent.com/Cindrime/Affinity/main")
UA = {"User-Agent": "AllusiveMira/1.0", "content-type": "application/json"}
QUI = Path(__file__).resolve().parent
# categorie del pannello (contenuti/categorie.json) → categorie del catalogo
PANNELLO = {
    "geografia": {"luoghi", "città"}, "storia": {"storia"}, "arte e cultura": {"arte", "musica", "lingua", "miti"},
    "scienza": {"scienza", "spazio", "corpo"}, "natura": {"natura", "animali", "mare", "meteo"}, "cibo e cucina": {"cucina"},
    "casa e oggetti": {"oggetti", "abbigliamento"}, "tecnologia": {"tecnologia"}, "trasporti e viaggi": {"viaggio"},
    "sport e giochi": {"sport", "giochi"}, "persone e mestieri": {"persone", "mestieri"},
    "mente ed emozioni": {"emozioni", "qualità", "concetti"},
}


def chiave(testo):
    """Stessa parola anche con maiuscole, accenti, spazi o apostrofi diversi (come lotto_mira.py)."""
    testo = str(testo).casefold().replace("œ", "oe").replace("æ", "ae")
    return "".join(c for c in unicodedata.normalize("NFKD", testo) if c.isalnum())


def carica(file=None):
    """Schede del catalogo: accanto a questo file (pod) o in strumenti/enigmi_nuovi (repo)."""
    for f in ([Path(file)] if file else [QUI / "concetti_15000.json", QUI.parent / "enigmi_nuovi" / "concetti_15000.json"]):
        if f.exists():
            return json.loads(f.read_text(encoding="utf-8"))["parole"]
    raise FileNotFoundError("concetti_15000.json non trovato")


class Note:
    """Risposte già usate, lingua per lingua, e id dei concetti già provati."""

    def __init__(self):
        self.forme = {l: set() for l in LINGUE}
        self.italiane = set()  # parole italiane così come sono scritte, per dirle a Mira quando sceglie lei
        self.provati = set()

    def metti(self, lingua, *parole):
        if lingua == "it":
            self.italiane.update(p.lower() for p in map(str, parole) if p and " " not in p)
        self.forme[lingua].update(k for k in map(chiave, parole) if k)

    def enigma(self, e):
        """Un enigma in uno qualunque dei formati del gioco (catalogo, traduzioni, server)."""
        # senza italiano (25/12/2026) la parola è nella lingua di base e il concetto italiano è parolaIt
        base = e["lingua"] if e.get("lingua") in self.forme else "it"
        self.metti(base, *(e.get("forme") or []), *filter(None, (e.get("parola"), e.get("parolaArchivio"))))
        if e.get("parolaIt"):
            self.metti("it", e["parolaIt"])
        for l, v in (e.get("lingue") or {}).items():
            if l in self.forme and isinstance(v, dict):
                self.metti(l, *(v.get("accettate") or []))
        for l, v in (e.get("accepted_answers") or {}).items():
            if l in self.forme:
                self.metti(l, *(v or []))
        if e.get("target_word"):
            self.metti("en", e["target_word"])

    def scheda(self, v):
        if v.get("id"):
            self.provati.add(v["id"])
        for l in LINGUE:
            if v["parole"].get(l):
                self.metti(l, v["parole"][l])

    def libera(self, v):
        return v.get("id") not in self.provati and not any(chiave(v["parole"][l]) in self.forme[l] for l in LINGUE)


def scarica(url):
    """JSON da GitHub o dal server; i guasti passeggeri (503, rete) si riprovano due volte."""
    for giro in range(3):
        try:
            return json.load(urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=90))
        except OSError as ex:
            if giro == 2 or (isinstance(ex, urllib.error.HTTPError) and ex.code < 500):
                raise
            time.sleep(5)


def enigmi_server(token, leggi=scarica):
    """Tutti gli enigmi del server a pagine da 500 (tutti=1: anche in attesa e scartati). Serve il token."""
    out, da = [], 0
    while True:
        d = leggi(f"{SERVER}/api/enigmi?tutti=1&da={da}&k={urllib.parse.quote(token)}")
        out += d.get("enigmi") or []
        if not d.get("enigmi") or int(d.get("n") or 0) <= da:
            return out
        da = int(d["n"])


def in_attesa(e):
    return (e.get("stato") or "nuovo") == "nuovo"


def occupa(e):
    """La parola è presa? Sì se l'enigma è approvato o in attesa, o se è già uno di Mira (il server ne tiene uno per
    parola, anche scartato). Gli scartati vecchi no: quelle parole si possono rifare."""
    return e.get("stato") != "no" or e.get("origine") == "mira-v2"


def note_del_gioco(token="", leggi=scarica, avvisa=print):
    """Note da catalogo (GitHub) e server. Un catalogo o un server che non risponde è un errore: meglio non scegliere
    niente che rifare enigmi già presenti."""
    note = Note()
    cat = leggi(RADICE + "/apps/gioco/assets/dati/enigmi.json")
    for e in cat.get("enigmi", []) + cat.get("classicaExtra", []):
        note.enigma(e)
    for e in leggi(RADICE + "/apps/gioco/assets/dati/enigmi_lingue.json").values():
        note.enigma(e)
    for e in leggi(RADICE + "/eco/revisione_catalogo.json"):
        if isinstance(e, dict):
            note.enigma(e)
    for e in leggi(RADICE + "/eco/confronto_admin.json")["proposte"]:  # varianti accettate (es. «est» per oriente)
        note.enigma(e)
    if token:
        for e in enigmi_server(token, leggi):
            if occupa(e):
                note.enigma(e)
        try:
            note.provati.update(leggi(f"{SERVER}/api/enigmi-concetti?k={urllib.parse.quote(token)}").get("provati") or {})
        except urllib.error.HTTPError as ex:
            if ex.code != 404:  # 404 = server non ancora aggiornato: nessun concetto provato
                raise
    else:
        avvisa("senza AFFINITY_TOKEN: la coda «Da approvare» e i concetti già provati non si controllano")
        for e in leggi(SERVER + "/api/enigmi?approvati=1").get("enigmi", []):
            note.enigma(e)
    return note


def usabile(v, composti=False):
    return all(v["lessico"][l] == "intera" or (composti and v["lessico"][l] == "composta") for l in LINGUE)


def nella_categoria(v, richiesta):
    """Categoria chiesta dal pannello (o una del catalogo). Le sottocategorie il catalogo non le ha: le sceglie Mira."""
    if richiesta.get("sottocategoria"):
        return False
    c = str(richiesta.get("categoria") or "").strip().lower()
    return not c or v["categoria"] in PANNELLO.get(c, {c})


def prossimi(voci, n, note, richiesta=None, composti=False):
    """I prossimi n concetti liberi, in ordine di lotto. Li segna in note, così non escono due volte."""
    out = []
    for v in voci:
        if len(out) >= n:
            break
        if usabile(v, composti) and nella_categoria(v, richiesta or {}) and note.libera(v):
            note.scheda(v)
            out.append(v)
    return out


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--numero", type=int, default=20)
    p.add_argument("--composti", action="store_true", help="ammette anche le espressioni di più parole")
    p.add_argument("--uscita", type=Path, help="file da scrivere, formato di parole_nuove.json")
    a = p.parse_args()
    voci = carica()
    note = note_del_gioco(os.environ.get("AFFINITY_TOKEN", ""), avvisa=lambda m: print(m, file=sys.stderr))
    usabili = [v for v in voci if usabile(v, a.composti)]
    libere = [v for v in usabili if note.libera(v)]
    occupate = [v["parole"]["it"] for v in usabili if v["id"] not in note.provati and not note.libera(v)]
    print(f"catalogo {len(voci)} | usabili {len(usabili)} | già provate {sum(v['id'] in note.provati for v in usabili)} | "
          f"già nel gioco o in coda {len(occupate)} | LIBERE {len(libere)}")
    if occupate:
        print("già nel gioco o in coda:", ", ".join(occupate[:80]))
    scelte = prossimi(voci, a.numero, note, composti=a.composti)
    print("prossime:", ", ".join(f"{v['parole']['it']} (lotto {v['lotto']})" for v in scelte[:20]))
    if a.uscita:
        if not scelte:
            sys.exit("nessun concetto libero")
        a.uscita.write_text(json.dumps({"parole": scelte}, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
        print(f"scritti {len(scelte)} concetti in {a.uscita}")


if __name__ == "__main__":
    main()
