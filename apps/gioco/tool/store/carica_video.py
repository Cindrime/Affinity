"""Anteprime iPhone Stellare per Allusive. Verifica locale predefinita. Con --check-apple legge la bozza senza scrivere.

Uso: python3 carica_video.py --directory ./anteprime --version 1.26.4 [--upload]
Con --upload servono requests, PyJWT[crypto] e KID, ISS, P8 (contenuto PEM).
Usare un solo job per versione. Apple non offre una chiave di idempotenza
sulle prenotazioni. Dopo una risposta incerta rilanciare per riconciliare
nome e checksum. Una prenotazione scaduta o fallita richiede verifica manuale.

Non modifica build, localizzazioni o poster e non invia alla revisione.
Porta il filmato al primo posto dopo la conversione, conservando gli altri
nell'ordine originario. Con tre anteprime diverse si ferma prima del caricamento.
Controllare il poster su App Store Connect prima dell'invio alla revisione.
"""
import argparse
import hashlib
import os
import re
import sys
import time
from dataclasses import dataclass
from pathlib import Path
from urllib.parse import urlsplit

GIOCO = Path(__file__).resolve().parents[2]
APP = "6844633164"
API = "https://api.appstoreconnect.apple.com/v1"
LINGUE = ("it", "en-US", "es-ES", "de-DE", "fr-FR", "pt-BR")
ALIAS = {"en-GB": "en-US", "es-MX": "es-ES"}
MODIFICABILI = {"PREPARE_FOR_SUBMISSION", "DEVELOPER_REJECTED", "REJECTED", "METADATA_REJECTED"}
# I due formati iPhone accettano il filmato verticale da 886 × 1920.
FORMATI = ("IPHONE_67", "IPHONE_65")


class Errore(Exception):
    """Messaggio pubblico: non includere URL firmati, credenziali o corpi HTTP."""


@dataclass(frozen=True)
class Filmato:
    lingua: str
    file: Path
    sha: str
    md5: str
    dimensione: int

    @property
    def nome(self):
        return f"allusive-{self.lingua}-{self.sha[:24]}.mp4"


def pacchetto(directory, versione):
    pubspec = (GIOCO / "pubspec.yaml").read_text(encoding="utf-8")
    m = re.search(r"^version:\s*(\d+\.\d+\.\d+)(?:\+\d+)?\s*$", pubspec, re.M)
    if not m or versione != m[1]:
        raise Errore("La versione richiesta non corrisponde a pubspec.yaml.")
    store = GIOCO / "app_store"
    impronte = {}
    for riga in (store / "stellare/SHA256SUMS").read_text().splitlines():
        if riga.strip():
            sha, nome = riga.split(maxsplit=1)
            impronte[nome] = sha
    lingue = list(LINGUE) + [l for l in ALIAS if (store / "metadata" / l).is_dir()]
    risultato = []
    for lingua in lingue:
        base = ALIAS.get(lingua, lingua)
        file = directory / (lingua + ".mp4")
        if lingua in ALIAS and not file.exists():
            file = directory / (base + ".mp4")
        if not file.is_file() or not 0 < file.stat().st_size <= 500_000_000:
            raise Errore(f"{lingua}: anteprima mancante o dimensione non ammessa.")
        dati = file.read_bytes()
        sha = hashlib.sha256(dati).hexdigest()
        if sha != impronte.get(f"anteprime/{base}.mp4"):
            raise Errore(f"{lingua}: il file non corrisponde al pacchetto Stellare.")
        # L'API di Apple richiede un MD5 esadecimale per la conferma del trasferimento.
        md5 = hashlib.md5(dati, usedforsecurity=False).hexdigest()
        risultato.append(Filmato(lingua, file, sha, md5, len(dati)))
    return risultato


def trasporto(metodo, url, **opzioni):
    import requests

    # Non ripetere mai una POST alla cieca: potrebbe aver già riservato il video.
    ripetibile = metodo in ("GET", "PUT")
    for tentativo in range(4):
        attesa = 2 ** tentativo
        try:
            risposta = requests.request(metodo, url, timeout=(10, 90),
                                        allow_redirects=False, **opzioni)
        except requests.RequestException:
            if not ripetibile or tentativo == 3:
                raise Errore(f"{metodo}: rete interrotta. Rilanciare la verifica.") from None
        else:
            stato = risposta.status_code
            if 200 <= stato < 300:
                return risposta
            if not ripetibile or stato not in (408, 429, 500, 502, 503, 504) or tentativo == 3:
                raise Errore(f"{metodo}: HTTP {stato}. Verificare App Store Connect e riprovare.")
            dopo = risposta.headers.get("Retry-After", "")
            if dopo.isdigit():
                attesa = min(90, int(dopo))
        time.sleep(attesa)


def api(metodo, percorso, dati=None, **filtri):
    import jwt

    ora = int(time.time())
    token = jwt.encode({"iss": os.environ["ISS"], "iat": ora, "exp": ora + 900,
                        "aud": "appstoreconnect-v1"}, os.environ["P8"], algorithm="ES256",
                       headers={"kid": os.environ["KID"], "typ": "JWT"})
    risposta = trasporto(metodo, API + percorso, params=filtri,
                          headers={"Authorization": "Bearer " + token},
                          json={"data": dati} if dati else None)
    if risposta.status_code == 204:
        return None
    risposta = risposta.json()
    if (risposta.get("links") or {}).get("next"):
        raise Errore("Risultati Apple incompleti. Nessuna scelta automatica tra più pagine.")
    return risposta["data"]


def relazione(tipo, identificativo):
    return {"data": {"type": tipo, "id": identificativo}}


def versione_ios(versione):
    versioni = api("GET", f"/apps/{APP}/appStoreVersions",
                   **{"filter[platform]": "IOS", "filter[versionString]": versione})
    bozze = [v for v in versioni if v["attributes"]["versionString"] == versione
             and v["attributes"]["platform"] == "IOS"]
    if len(bozze) != 1:
        raise Errore("Manca una bozza iOS univoca per la versione richiesta.")
    a = bozze[0]["attributes"]
    if (a.get("appVersionState") or a.get("appStoreState")) not in MODIFICABILI:
        raise Errore("La versione iOS non è modificabile.")
    return bozze[0]["id"]


def stati(video):
    a = video["attributes"]
    # Apple ha deprecato assetDeliveryState. Alcune risposte espongono solo lo stato video.
    video_state = (a.get("videoDeliveryState") or {}).get("state")
    asset_state = (a.get("assetDeliveryState") or {}).get("state")
    return asset_state or video_state, video_state


def seleziona(localizzazione, filmato):
    gruppi = api("GET", f"/appStoreVersionLocalizations/{localizzazione}/appPreviewSets", limit=50)
    compatibili = {g["attributes"]["previewType"]: g["id"] for g in gruppi}
    gruppo = next((compatibili[t] for t in FORMATI if t in compatibili), None)
    if gruppo is None:
        return None, None, []
    video = api("GET", f"/appPreviewSets/{gruppo}/appPreviews")
    precedenti = [v["id"] for v in video]
    for v in video:
        a = v["attributes"]
        somma = (a.get("sourceFileChecksum") or "").lower()
        if somma == filmato.md5 or a.get("fileName") == filmato.nome:
            if (somma and somma != filmato.md5) or a.get("fileSize") != filmato.dimensione:
                raise Errore(f"{filmato.lingua}: prenotazione diversa dal file locale.")
            if "FAILED" in stati(v):
                raise Errore(f"{filmato.lingua}: anteprima fallita, controllare la prenotazione.")
            return gruppo, v, precedenti
    if len(video) >= 3:
        raise Errore(f"{filmato.lingua}: tre anteprime già presenti, nessuna rimossa.")
    if video:
        print(f"{filmato.lingua}: altre anteprime conservate. Verificare l'ordine.")
    return gruppo, None, precedenti


def trasferisci(filmato, operazioni):
    dati = filmato.file.read_bytes()
    if hashlib.sha256(dati).hexdigest() != filmato.sha:
        raise Errore("Filmato cambiato dopo la verifica.")
    parti = []
    fine = 0
    for op in sorted(operazioni or [], key=lambda p: p["offset"]):
        inizio, lunghezza = op["offset"], op["length"]
        url = urlsplit(op["url"])
        if (op["method"] != "PUT" or url.scheme != "https" or not url.hostname or url.username
                or inizio != fine or lunghezza <= 0):
            raise Errore("Operazione di caricamento Apple non valida.")
        fine = inizio + lunghezza
        headers = {h["name"]: h["value"] for h in op.get("requestHeaders") or []}
        parti.append((op["url"], headers, inizio, fine))
    if fine != len(dati):
        raise Errore("Parti mancanti o scadute. Verificare la prenotazione su Apple.")
    for url, headers, inizio, fine in parti:
        # Richiesta separata: nessun JWT di App Store Connect verso lo storage.
        trasporto("PUT", url, headers=headers, data=dati[inizio:fine])


def invia(localizzazione, filmato, gruppo, video):
    if gruppo is None:
        gruppo = api("POST", "/appPreviewSets", {
            "type": "appPreviewSets", "attributes": {"previewType": FORMATI[0]},
            "relationships": {"appStoreVersionLocalization":
                              relazione("appStoreVersionLocalizations", localizzazione)}})["id"]
    if video is None:
        video = api("POST", "/appPreviews", {
            "type": "appPreviews",
            "attributes": {"fileName": filmato.nome, "fileSize": filmato.dimensione, "mimeType": "video/mp4"},
            "relationships": {"appPreviewSet": relazione("appPreviewSets", gruppo)}})
    elif stati(video)[0] == "AWAITING_UPLOAD":
        video = api("GET", "/appPreviews/" + video["id"])
    vid = video["id"]
    if stati(video)[0] == "AWAITING_UPLOAD":
        trasferisci(filmato, video["attributes"].get("uploadOperations"))
        api("PATCH", "/appPreviews/" + vid, {
            "type": "appPreviews", "id": vid,
            "attributes": {"uploaded": True, "sourceFileChecksum": filmato.md5}})
    return gruppo, vid


def primo(gruppo, identificativo, precedenti):
    percorso = f"/appPreviewSets/{gruppo}/relationships/appPreviews"
    desiderati = [identificativo] + [i for i in precedenti if i != identificativo]

    def ordine():
        return [r["id"] for r in api("GET", percorso)]

    attuali = ordine()
    if attuali == desiderati:
        return
    if (attuali.count(identificativo) != 1
            or [i for i in attuali if i != identificativo] != desiderati[1:]):
        raise Errore("Elenco dei video cambiato su Apple. Riordino interrotto.")
    api("PATCH", percorso, [{"type": "appPreviews", "id": i} for i in desiderati])
    if ordine() != desiderati:
        raise Errore("Ordine dei video non confermato da Apple.")


def carica(filmati, versione, *, verifica=False):
    vid = versione_ios(versione)
    locali = api("GET", f"/appStoreVersions/{vid}/appStoreVersionLocalizations", limit=100)
    ids = {x["attributes"]["locale"]: x["id"] for x in locali}
    # Prima delle scritture verificare che tutte le lingue possano ricevere i video.
    piano = []
    for f in filmati:
        if f.lingua not in ids:
            raise Errore(f"{f.lingua}: manca la localizzazione su Apple.")
        loc = ids[f.lingua]
        piano.append((loc, f, *seleziona(loc, f)))
    if versione_ios(versione) != vid:
        raise Errore("La bozza è cambiata durante i controlli.")
    if verifica:
        print("Bozza, localizzazioni e spazio per i video verificati.")
        return
    attesa = {}
    ordini = []
    for loc, f, gruppo, video, precedenti in piano:
        print(f"{f.lingua}: controllo e trasferimento anteprima", flush=True)
        gruppo, identificativo = invia(loc, f, gruppo, video)
        attesa[f.lingua] = (f, identificativo)
        ordini.append((gruppo, identificativo, precedenti))
    fine = time.monotonic() + 900
    while attesa:
        for lingua, (f, identificativo) in list(attesa.items()):
            v = api("GET", "/appPreviews/" + identificativo)
            stato = stati(v)
            if "FAILED" in stato:
                raise Errore(f"{lingua}: Apple ha rifiutato il filmato. Controllare App Store Connect.")
            if stato[1] == "COMPLETE" and stato[0] in ("COMPLETE", "UPLOAD_COMPLETE"):
                a = v["attributes"]
                if a["fileSize"] != f.dimensione or (a.get("sourceFileChecksum") or "").lower() != f.md5:
                    raise Errore(f"{lingua}: file finale non confermato da Apple.")
                del attesa[lingua]
                print(f"{lingua}: file e conversione confermati.")
        if attesa:
            if time.monotonic() >= fine:
                raise Errore("Elaborazione da riverificare per " + ", ".join(attesa) + ". Rilanciare il job.")
            time.sleep(20)
    if versione_ios(versione) != vid:
        raise Errore("La bozza è cambiata durante il caricamento.")
    for elementi in ordini:
        primo(*elementi)


def main():
    parser = argparse.ArgumentParser(description=__doc__, allow_abbrev=False)
    parser.add_argument("--version", required=True)
    parser.add_argument("--directory", type=Path, required=True)
    modo = parser.add_mutually_exclusive_group()
    modo.add_argument("--upload", action="store_true")
    modo.add_argument("--check-apple", action="store_true")
    args = parser.parse_args()
    try:
        filmati = pacchetto(args.directory, args.version)
        print(f"Allusive {args.version}: {len(filmati)} anteprime verificate.")
        if not args.upload and not args.check_apple:
            print("Solo controlli locali. Nessuna richiesta ad Apple.")
            return 0
        if not all(os.getenv(k, "").strip() for k in ("KID", "ISS", "P8")):
            raise Errore("Mancano le credenziali di App Store Connect.")
        if args.check_apple:
            carica(filmati, args.version, verifica=True)
            return 0
        carica(filmati, args.version)
        print("Verificare ordine e poster. Nessun invio in revisione.")
        return 0
    except Errore as e:
        print(str(e), file=sys.stderr)
    except Exception as e:
        # Gli errori delle librerie possono contenere chiavi, JWT o URL firmati.
        print(f"Verifica interrotta ({type(e).__name__}). Controllare file, credenziali e API.", file=sys.stderr)
    return 1


if __name__ == "__main__":
    sys.exit(main())
