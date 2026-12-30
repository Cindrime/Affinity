"""Avvia la build di Allusive per TestFlight su Codemagic (lanciato da .github/workflows/codemagic.yml).

Copia i segreti di GitHub nel gruppo «allusive_store» di Codemagic, avvia il workflow
«allusive-testflight» di codemagic.yaml, ne segue l'andamento e, a build caricata,
la aggiunge al gruppo TestFlight «Andrei». Non stampa mai il valore dei segreti.
"""
import json
import os
import subprocess
import sys
import time
import urllib.error
import urllib.request
from datetime import datetime, timezone

import jwt

CM_API = "https://api.codemagic.io"
ASC_API = "https://api.appstoreconnect.apple.com"
REPO = "Cindrime/Affinity"
GRUPPO = "allusive_store"
WORKFLOW = "allusive-testflight"
BUNDLE = "com.affinityla.affinity"
GRUPPO_TESTFLIGHT = "Andrei"
FINITI = {"finished", "failed", "canceled", "cancelled", "timeout", "skipped", "warning"}


def http(metodo, url, intestazioni, corpo=None):
    dati = json.dumps(corpo).encode() if corpo is not None else None
    req = urllib.request.Request(url, data=dati, method=metodo, headers=intestazioni)
    if dati is not None:
        req.add_header("Content-Type", "application/json")
    try:
        with urllib.request.urlopen(req, timeout=60) as r:
            testo = r.read().decode() or "{}"
            return r.status, json.loads(testo) if testo.strip().startswith(("{", "[")) else testo
    except urllib.error.HTTPError as e:
        return e.code, e.read().decode()[:800]


def cm(metodo, percorso, corpo=None):
    return http(metodo, CM_API + percorso, {"x-auth-token": os.environ["CM"], "Accept": "application/json"}, corpo)


def asc(metodo, percorso, corpo=None):
    ora = int(time.time())
    token = jwt.encode(
        {"iss": os.environ["ASC_ISSUER_ID"], "iat": ora, "exp": ora + 1000, "aud": "appstoreconnect-v1"},
        os.environ["ASC_KEY_P8"].strip() + "\n",
        algorithm="ES256",
        headers={"kid": os.environ["ASC_KEY_ID"], "typ": "JWT"},
    )
    return http(metodo, ASC_API + percorso, {"Authorization": f"Bearer {token}"}, corpo)


def riassunto(riga):
    print(riga)
    f = os.environ.get("GITHUB_STEP_SUMMARY")
    if f:
        with open(f, "a") as s:
            s.write(riga + "\n\n")


def certificati():
    st, d = asc("GET", "/v1/certificates?limit=50")
    if st != 200:
        print(f"::warning::Elenco certificati non letto ({st}): {d}")
        return []
    tipi = {"DISTRIBUTION", "IOS_DISTRIBUTION"}
    cert = [c for c in d.get("data", []) if c["attributes"].get("certificateType") in tipi]
    riassunto(f"Certificati di distribuzione nel team: {len(cert)}")
    for c in cert:
        a = c["attributes"]
        riassunto(f"- {a.get('certificateType')} {a.get('displayName')} seriale {a.get('serialNumber')} scade {a.get('expirationDate')}")
    return cert


def app_codemagic():
    st, d = cm("GET", "/apps")
    if st != 200:
        sys.exit(f"::error::Codemagic non risponde ({st}): {d}. Il token CODEMAGIC_API_TOKEN è giusto?")
    for a in d.get("applications", []):
        url = json.dumps(a.get("repository", {})).lower()
        if REPO.lower() in url:
            print(f"Allusive già su Codemagic: {a['_id']} ({a.get('appName')})")
            return a["_id"]
    st, d = cm("POST", "/apps", {"repositoryUrl": f"https://github.com/{REPO}.git"})
    if st not in (200, 201):
        sys.exit(f"::error::Non riesco ad aggiungere Allusive a Codemagic ({st}): {d}")
    app = d.get("application", d)
    print(f"Allusive aggiunta a Codemagic: {app['_id']}")
    return app["_id"]


def variabili(app_id):
    st, d = cm("GET", f"/apps/{app_id}/variables")
    if st != 200:
        print(f"::warning::Variabili non lette ({st}): {d}")
        return []
    if isinstance(d, dict):
        d = d.get("variables", d.get("data", []))
    return d


def nome_gruppo(v):
    g = v.get("group")
    return g.get("name") if isinstance(g, dict) else g


def scrivi_segreti(app_id):
    esistenti = [v for v in variabili(app_id) if nome_gruppo(v) == GRUPPO]
    per_nome = {}
    for v in esistenti:
        per_nome.setdefault(v.get("key") or v.get("name"), []).append(v)
    valori = {
        "APPLE_TEAM_ID": os.environ["APPLE_TEAM_ID"],
        "APP_STORE_CONNECT_KEY_IDENTIFIER": os.environ["ASC_KEY_ID"],
        "APP_STORE_CONNECT_ISSUER_ID": os.environ["ASC_ISSUER_ID"],
        "APP_STORE_CONNECT_PRIVATE_KEY": os.environ["ASC_KEY_P8"].strip() + "\n",
        "AEHTRA_DEPLOY_KEY": os.environ["AEHTRA_DEPLOY_KEY"],
    }
    nuovo_certificato = "CERTIFICATE_PRIVATE_KEY" not in per_nome
    if nuovo_certificato:
        # chiave creata una sola volta: Codemagic la usa per il certificato e le build dopo lo riusano
        chiave = subprocess.run(["openssl", "genrsa", "-traditional", "2048"], capture_output=True, text=True, check=True).stdout
        valori["CERTIFICATE_PRIVATE_KEY"] = chiave
    for nome, valore in valori.items():
        for v in per_nome.get(nome, []):
            vid = v.get("id") or v.get("_id")
            cm("DELETE", f"/apps/{app_id}/variables/{vid}")
        st, d = cm("POST", f"/apps/{app_id}/variables", {"key": nome, "value": valore, "group": GRUPPO, "secure": True})
        if st not in (200, 201):
            sys.exit(f"::error::Segreto {nome} non scritto su Codemagic ({st}): {d}")
        print(f"Segreto {nome} scritto nel gruppo {GRUPPO}")
    return nuovo_certificato


def avvia_e_segui(app_id):
    st, d = cm("POST", "/builds", {"appId": app_id, "workflowId": WORKFLOW, "branch": os.environ["RAMO"]})
    if st not in (200, 201):
        sys.exit(f"::error::Build non avviata ({st}): {d}")
    bid = d.get("buildId") or d.get("_id")
    link = f"https://codemagic.io/app/{app_id}/build/{bid}"
    riassunto(f"Build Codemagic avviata: {link}")
    prima = None
    fine = time.time() + 140 * 60
    while time.time() < fine:
        time.sleep(30)
        st, d = cm("GET", f"/builds/{bid}")
        if st != 200:
            print(f"lettura stato fallita ({st})")
            continue
        b = d.get("build", d)
        stato = b.get("status")
        if stato != prima:
            passi = [f"{a.get('name')}={a.get('status')}" for a in b.get("buildActions", []) if a.get("status") not in (None, "skipped")]
            print(f"{time.strftime('%H:%M:%S')} stato: {stato} | {' · '.join(passi[-3:])}")
            prima = stato
        if stato in FINITI:
            for a in b.get("buildActions", []):
                if a.get("status") == "failed":
                    riassunto(f"Passo fallito su Codemagic: {a.get('name')}")
            riassunto(f"Build Codemagic finita: {stato} ({link})")
            return stato == "finished"
    sys.exit("::error::La build Codemagic non è finita in 140 minuti")


def su_testflight(partenza):
    st, d = asc("GET", f"/v1/apps?filter[bundleId]={BUNDLE}")
    app_id = d["data"][0]["id"]
    build = None
    for _ in range(60):
        st, d = asc("GET", f"/v1/builds?filter[app]={app_id}&sort=-uploadedDate&limit=1&include=preReleaseVersion")
        if st == 200 and d.get("data"):
            b = d["data"][0]
            caricata = b["attributes"].get("uploadedDate") or ""
            if caricata and datetime.fromisoformat(caricata.replace("Z", "+00:00")) >= partenza:
                stato = b["attributes"].get("processingState")
                print(f"Build {b['attributes'].get('version')} su App Store Connect: {stato}")
                if stato == "VALID":
                    build = b
                    break
                if stato in ("FAILED", "INVALID"):
                    sys.exit(f"::error::Apple ha scartato la build: {stato}")
        time.sleep(60)
    if not build:
        sys.exit("::error::La build non è comparsa pronta su App Store Connect entro un'ora")
    versione = next((i["attributes"].get("version") for i in d.get("included", []) if i["type"] == "preReleaseVersions"), "?")
    riassunto(f"Allusive {versione} ({build['attributes']['version']}) PRONTA su TestFlight")
    st, g = asc("GET", f"/v1/betaGroups?filter[app]={app_id}&filter[name]={GRUPPO_TESTFLIGHT}")
    if st == 200 and g.get("data"):
        gid = g["data"][0]["id"]
        st, r = asc("POST", f"/v1/betaGroups/{gid}/relationships/builds", {"data": [{"type": "builds", "id": build["id"]}]})
        riassunto(f"Aggiunta al gruppo TestFlight «{GRUPPO_TESTFLIGHT}»: {'sì' if st in (200, 204) else f'no ({st}) {r}'}")
    else:
        riassunto(f"Gruppo TestFlight «{GRUPPO_TESTFLIGHT}» non trovato ({st})")


def main():
    for n in ("APPLE_TEAM_ID", "ASC_KEY_ID", "ASC_ISSUER_ID", "ASC_KEY_P8", "AEHTRA_DEPLOY_KEY"):
        if not os.environ.get(n):
            sys.exit(f"::error::Manca il segreto GitHub {n}")
    cert = certificati()
    seriale = os.environ.get("REVOCA_SERIALE", "").strip()
    if seriale:
        # revoca UNA tantum, solo col sì di Andrei per quel certificato (limite Apple: 3 Distribution)
        c = next((c for c in cert if c["attributes"].get("serialNumber") == seriale), None)
        if not c:
            riassunto(f"Certificato {seriale} da revocare non trovato (già revocato?)")
        else:
            st, d = asc("DELETE", f"/v1/certificates/{c['id']}")
            if st not in (200, 204):
                sys.exit(f"::error::Revoca del certificato {seriale} non riuscita ({st}): {d}")
            riassunto(f"Certificato {seriale} revocato")
    app_id = app_codemagic()
    if os.environ.get("SOLO_CONTROLLO") == "true":
        riassunto(f"Solo controllo: Allusive collegata a Codemagic ({app_id}), nessuna build avviata")
        return
    nuovo = scrivi_segreti(app_id)
    riassunto("Certificato: " + ("ne verrà creato UNO nuovo (poi riusato dalle build seguenti)" if nuovo else "riuso di quello già creato da Codemagic"))
    partenza = datetime.now(timezone.utc)
    if not avvia_e_segui(app_id):
        sys.exit("::error::Build Codemagic non riuscita: guarda il link sopra")
    su_testflight(partenza)


if __name__ == "__main__":
    if os.environ.get("RAMO") == "codex/testflight-senza-modello":
        from testflight_interno import run
        run()
    else:
        main()
