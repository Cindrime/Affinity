"""Verifica la Benvenuto, il primo enigma usando tastiera fisica, percentuali e salvataggio del browser."""
import argparse
import json
from time import monotonic
from pathlib import Path
import re
from playwright.sync_api import sync_playwright


def segna_prova(context):
    """Marca ogni richiesta al server con «AllusiveProva» nello user-agent: il server non conta le prove nelle statistiche."""
    def passa(route):
        h = dict(route.request.headers)
        h["user-agent"] = (h.get("user-agent", "") + " AllusiveProva").strip()
        route.continue_(headers=h)
    context.route(re.compile(r".*/api/.*"), passa)

parser = argparse.ArgumentParser()
parser.add_argument("url")
parser.add_argument("--chromium")
parser.add_argument("--diagnosi", help="cartella dove salvare schermata e albero di accessibilità se la prova fallisce")
args = parser.parse_args()
catalogo = json.loads((Path(__file__).resolve().parents[2] / "apps/gioco/assets/dati/enigmi.json").read_text())
primo = catalogo["percorsi"]["solo"][0]
soluzione = next(e["parola"] for e in catalogo["enigmi"] if e["id"] == primo)

def accessibilita(pagina):
    # Sul telefono Flutter accende la semantica solo con un clic che cade sul segnaposto (coordinate comprese)
    pagina.locator("flt-semantics-placeholder").first.wait_for(state="attached", timeout=60000)
    pagina.evaluate("""() => { const p = document.querySelector('flt-semantics-placeholder'), r = p.getBoundingClientRect();
        p.dispatchEvent(new MouseEvent('click', {bubbles: true, cancelable: true,
          clientX: r.left + r.width / 2, clientY: r.top + r.height / 2})); }""")

def attendi_testo(page, testo):
    fine = monotonic() + 25
    while monotonic() < fine:
        albero = page.locator("body").aria_snapshot()
        if any(t.casefold() in albero.casefold() for t in ([testo] if isinstance(testo, str) else testo)):
            return
        page.wait_for_timeout(180)
    raise AssertionError(f"Testo assente: {testo}\n{albero[:1000]}")

with sync_playwright() as pw:
    browser = pw.chromium.launch(executable_path=args.chromium, args=["--enable-unsafe-swiftshader", "--use-angle=swiftshader"])
    page = None
    try:
        # 390×844 = iPhone (col percorso dei 10 enigmi di Solo), 1280×800 = PC (tutte le modalità subito, 15/12/2026)
        for width, height, telefono in [(390, 844, True), (1280, 800, False)]:
            # la prova è in italiano: con il browser in inglese il gioco chiederebbe di scaricare le parole inglesi
            opzioni = dict(viewport={"width": width, "height": height}, locale="it-IT")
            if telefono:
                opzioni.update(user_agent="Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 "
                               "(KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1")
            context = browser.new_context(**opzioni)
            segna_prova(context)
            # Una riga nota permette di verificare la percentuale effettivamente mostrata dal web.
            richieste = []
            def affinita_enigma(route):
                enigma = route.request.url.split("/enigma/")[1].split("?")[0]
                richieste.append(enigma)
                route.fulfill(json={"formato": 1, "versione": "prova", "lingua": "it", "id": enigma,
                                    "scala": 1, "tetto": 100, "righe": "\nmare\t8700"})
            context.route("**/api/affinita/mira/it/enigma/*", affinita_enigma)
            if telefono:
                # Flutter riconosce l'iPhone da navigator.platform, che l'emulazione di Chromium lascia «Linux»
                context.add_init_script("Object.defineProperty(Navigator.prototype, 'platform', {get: () => 'iPhone'})")
            page = context.new_page()
            page.set_default_timeout(30000)
            page.goto(args.url, wait_until="domcontentloaded")
            accessibilita(page)
            # dalla build 686 prima si sceglie (account o ospite), poi parte la prima partita guidata
            page.get_by_role("button", name="Entra come ospite").click(timeout=60000)
            page.get_by_role("button", name="Altro indizio").wait_for()
            # la prima partita guidata è «spiaggia» (regola primi.enigma) o il primo enigma di Solo
            parola = "spiaggia" if "ombrelloni" in page.locator("body").aria_snapshot() else soluzione
            page.keyboard.type("mare")
            attendi_testo(page, "mare")
            page.keyboard.press("Enter")
            attendi_testo(page, "% di affinità")  # la percentuale del tentativo (testo cambiato con la grafica nuova)
            attendi_testo(page, "87")
            assert len(richieste) == 1, richieste
            page.get_by_role("button", name="Altro indizio").click()
            attendi_testo(page, "Indizio 2 di")
            # Dopo il clic l'indizio ha il focus. La tastiera su schermo rimane utilizzabile.
            for lettera in parola:
                page.get_by_role("button", name=lettera, exact=True).first.click()
            page.get_by_role("button", name="Invia", exact=True).click()
            page.get_by_role("button", name="Continua", exact=True).click(timeout=40000)
            attendi_testo(page, "Modalità")  # la Home, con la barra in basso
            home = page.locator("body").aria_snapshot()
            if telefono:
                attendi_testo(page, "per la Classica")  # sul telefono il percorso dei 10 enigmi di Solo resta
            else:
                assert "di 10" not in home and "per la Classica" not in home, home[:1500]  # sul PC niente blocco
            stato = page.evaluate("() => localStorage.getItem('flutter.affinity-intro')")
            assert stato == "true", stato
            page.reload(wait_until="domcontentloaded")
            accessibilita(page)
            attendi_testo(page, ["Modalità", "Entra come ospite"])  # riaperta: la sua Home (o la scelta, come prima)
            print(f"{width}×{height}: ospite, tentativo, indizio, soluzione, Home {'col percorso' if telefono else 'senza blocco'} e riapertura superati", flush=True)
            context.close()
        # Un ospite che riapre il vecchio sito ritrova il salvataggio IndexedDB.
        context = browser.new_context(locale="it-IT")
        segna_prova(context)
        page = context.new_page()
        page.goto(args.url.rstrip("/") + "/gioco/manifest.json")
        page.evaluate("""() => new Promise((ok, no) => {
            const r = indexedDB.open('AFFINITY_Persistent_V1', 1);
            r.onupgradeneeded = () => r.result.createObjectStore('kv');
            r.onerror = no;
            r.onsuccess = () => {
              const db = r.result, tx = db.transaction('kv','readwrite');
              tx.objectStore('kv').put(JSON.stringify({coins:83, xp:190, solved:{abc:true}}), 'affinity-mini-v1');
              tx.oncomplete = () => { db.close(); ok(); };
              tx.onerror = no;
            };
        })""")
        page.goto(args.url, wait_until="domcontentloaded")
        page.wait_for_function("() => localStorage.getItem('allusive-web-migrazione-1') === '1'")
        dati = page.evaluate("() => JSON.parse(JSON.parse(localStorage.getItem('flutter.affinity-progressi-v1')))")
        assert dati["punti"] == 190 and dati["monete"] == 83 and dati["risolti"] == ["abc"]
        print("Migrazione dell’ospite da IndexedDB superata", flush=True)
        context.close()
    except Exception:
        # se la prova fallisce resta una schermata con quello che il browser mostrava davvero
        if args.diagnosi and page is not None:
            cartella = Path(args.diagnosi)
            cartella.mkdir(parents=True, exist_ok=True)
            try:
                page.screenshot(path=str(cartella / "schermata.png"))
                albero = page.locator("body").aria_snapshot()
                (cartella / "accessibilita.txt").write_text(albero)
                print("--- schermo al momento dell'errore ---\n" + albero[:4000], flush=True)
            except Exception as errore:
                (cartella / "errore.txt").write_text(str(errore))
        raise
    browser.close()
