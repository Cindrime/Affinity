#!/usr/bin/env python3
"""Correttore di grammatica e ortografia per i testi di Mira (LanguageTool, LGPL 2.1, usato solo come strumento:
non entra nel gioco). Si installa da solo la prima volta (Java portatile + LanguageTool) fuori da /workspace,
si accende quando serve con al massimo 1 GB di memoria e si spegne alla fine.
Se non si riesce a installarlo, i controlli vanno avanti senza (disponibile() restituisce False).

Uso nel codice:
    import correttore as lt
    with lt.Sessione():                     # accende e alla fine spegne
        errori = lt.controlla(testo, "it", ignora={"Fantoni", "farista"})
"""
import glob, json, os, re, shutil, subprocess, time, urllib.parse, urllib.request

CARTELLA = os.environ.get("CORRETTORE_DIR", os.path.expanduser("~/.cache/allusive_lt"))
PORTA = int(os.environ.get("CORRETTORE_PORTA", "8099"))
URL_JRE = "https://api.adoptium.net/v3/binary/latest/17/ga/linux/x64/jre/hotspot/normal/eclipse"
URL_LT = "https://languagetool.org/download/LanguageTool-stable.zip"
LINGUE = {"it": "it", "en": "en-US", "es": "es", "pt": "pt-PT", "fr": "fr", "de": "de-DE"}
# categorie che contano (le altre sono stile, tipografia, ridondanze: le ignoriamo)
CATEGORIE = {"TYPOS", "GRAMMAR", "CASING", "CONFUSED_WORDS", "MISC"}
_proc = None
stato = {"disponibile": None, "motivo": ""}


def _scarica(url, dest):
    req = urllib.request.Request(url, headers={"User-Agent": "AllusiveCorrettore/1.0"})
    with urllib.request.urlopen(req, timeout=300) as r, open(dest, "wb") as f:
        shutil.copyfileobj(r, f)


def installa():
    """Scarica Java portatile e LanguageTool se mancano. Restituisce True se è tutto pronto."""
    os.makedirs(CARTELLA, exist_ok=True)
    try:
        if not os.path.exists(os.path.join(CARTELLA, "jre", "bin", "java")) and not shutil.which("java"):
            _scarica(URL_JRE, os.path.join(CARTELLA, "jre.tgz"))
            os.makedirs(os.path.join(CARTELLA, "jre"), exist_ok=True)
            subprocess.run(["tar", "-xzf", "jre.tgz", "-C", "jre", "--strip-components=1"], cwd=CARTELLA, check=True)
            os.remove(os.path.join(CARTELLA, "jre.tgz"))
        if not glob.glob(os.path.join(CARTELLA, "LanguageTool-*", "languagetool-server.jar")):
            import zipfile
            _scarica(URL_LT, os.path.join(CARTELLA, "lt.zip"))
            zipfile.ZipFile(os.path.join(CARTELLA, "lt.zip")).extractall(CARTELLA)
            os.remove(os.path.join(CARTELLA, "lt.zip"))
        return True
    except Exception as ex:
        stato["motivo"] = "installazione non riuscita: %r" % ex
        return False


def _java():
    j = os.path.join(CARTELLA, "jre", "bin", "java")
    return j if os.path.exists(j) else shutil.which("java")


def _pronto():
    try:
        r = json.load(urllib.request.urlopen("http://127.0.0.1:%d/v2/languages" % PORTA, timeout=3))
        return isinstance(r, list) and any(x.get("longCode", "").startswith("it") for x in r)
    except Exception:
        return False


def accendi():
    global _proc
    if _pronto():
        stato["disponibile"] = True
        return True
    if not installa():
        stato["disponibile"] = False
        return False
    jar = glob.glob(os.path.join(CARTELLA, "LanguageTool-*", "languagetool-server.jar"))[0]
    _proc = subprocess.Popen([_java(), "-Xmx1g", "-cp", jar, "org.languagetool.server.HTTPServer", "--port", str(PORTA)],
                             cwd=os.path.dirname(jar), stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    for _ in range(60):
        if _pronto():
            stato["disponibile"] = True
            return True
        time.sleep(1)
    stato["disponibile"], stato["motivo"] = False, "il server non si è acceso"
    spegni()
    return False


def spegni():
    global _proc
    if _proc:
        _proc.terminate()
        try:
            _proc.wait(10)
        except Exception:
            _proc.kill()
        _proc = None


class Sessione:
    def __enter__(self):
        accendi()
        return self

    def __exit__(self, *a):
        spegni()


def disponibile():
    return bool(stato["disponibile"])


def controlla(testo, lingua="it", ignora=()):
    """Errori veri (ortografia, grammatica) come lista di dict: frase, parola, messaggio, suggerimenti, offset, lunghezza.
    I nomi propri del caso (ignora) e le parole con la maiuscola non sono errori di ortografia."""
    if not disponibile() or not testo.strip():
        return []
    dati = urllib.parse.urlencode({"text": testo, "language": LINGUE.get(lingua, lingua)}).encode()
    r = json.load(urllib.request.urlopen(urllib.request.Request("http://127.0.0.1:%d/v2/check" % PORTA, data=dati), timeout=60))
    ignora = {w.lower() for x in ignora for w in re.findall(r"[\wÀ-ÿ']+", x)}
    out = []
    for m in r.get("matches", []):
        cat = m.get("rule", {}).get("category", {}).get("id", "")
        if cat not in CATEGORIE:
            continue
        parola = testo[m["offset"]:m["offset"] + m["length"]]
        if cat == "TYPOS" and (parola[:1].isupper() or parola.lower() in ignora):
            continue
        out.append({"parola": parola, "messaggio": m.get("message", ""), "regola": m.get("rule", {}).get("id", ""), "categoria": cat,
                    "suggerimenti": [x["value"] for x in m.get("replacements", [])[:3]],
                    "offset": m["offset"], "lunghezza": m["length"],
                    "frase": m.get("sentence", "")})
    return out


def applica_sicure(testo, errori):
    """Applica da sola solo le correzioni di grammatica con un unico suggerimento (es. «dal carta» → «dalla carta»).
    Le parole sconosciute non si cambiano qui: le riscrive Mira con il contesto."""
    for e in sorted(errori, key=lambda e: -e["offset"]):
        if e["categoria"] != "TYPOS" and len(e["suggerimenti"]) == 1:
            testo = testo[:e["offset"]] + e["suggerimenti"][0] + testo[e["offset"] + e["lunghezza"]:]
    return testo


if __name__ == "__main__":
    import sys
    with Sessione():
        print("disponibile:", disponibile(), stato["motivo"])
        for e in controlla(sys.argv[1] if len(sys.argv) > 1 else "Non staccava mai le dita dal carta e contava la contante alle cinque e quinze.", "it"):
            print(e["categoria"], "|", e["parola"], "|", e["messaggio"], "|", e["suggerimenti"])
