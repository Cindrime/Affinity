"""Prova di Allusive web da computer (streamer, influencer): browser desktop, risoluzioni, tastiera, mouse, lingue.

Uso: python prova_pc.py <url-gioco> --uscita <cartella> [--browser chromium,firefox,webkit] [--api https://cindrime.eu]
                         [--vivo https://cindrime.eu]

- <url-gioco> è il gioco compilato (es. http://127.0.0.1:8788/). Con --api le chiamate /api/ vanno al server vero
  (solo letture e partite da ospite: niente Daily concluso, niente duelli, niente account).
- --vivo prova anche il sito pubblicato: pagina iniziale, http→https, link di sfida /e/ aperto da PC.
Scrive rapporto.md, rapporto.json e le schermate in --uscita. Esce con 1 se una prova BLOCCANTE fallisce.
"""
import argparse
import json
import re
import time
import traceback
from pathlib import Path
from urllib.parse import urlsplit

from playwright.sync_api import sync_playwright


def segna_prova(context):
    """Marca ogni richiesta al server con «AllusiveProva» nello user-agent: il server non conta le prove nelle statistiche."""
    def passa(route):
        h = dict(route.request.headers)
        h["user-agent"] = (h.get("user-agent", "") + " AllusiveProva").strip()
        route.continue_(headers=h)
    context.route(re.compile(r".*/api/.*"), passa)

p = argparse.ArgumentParser()
p.add_argument("url")
p.add_argument("--uscita", required=True)
p.add_argument("--browser", default="chromium,firefox,webkit")
p.add_argument("--api")
p.add_argument("--vivo")
p.add_argument("--lingue", default="it,en,es,pt,fr,de")
args = p.parse_args()

OUT = Path(args.uscita)
OUT.mkdir(parents=True, exist_ok=True)
RADICE = Path(__file__).resolve().parents[2]
catalogo = json.loads((RADICE / "apps/gioco/assets/dati/enigmi.json").read_text())
SOLO = [next(e for e in catalogo["enigmi"] if e["id"] == i) for i in catalogo["percorsi"]["solo"]]
INTRO = {"it": "spiaggia", "en": "beach", "es": "playa", "pt": "praia", "fr": "plage", "de": "strand"}
LOCALE = {"it": "it-IT", "en": "en-US", "es": "es-ES", "pt": "pt-BR", "fr": "fr-FR", "de": "de-DE"}
TRADUZIONI = {l: json.loads((RADICE / f"apps/gioco/assets/lingue/{l}.json").read_text()) for l in ["en", "es", "pt", "fr", "de"]}


def T(lingua, frase):
    """La frase come la mostra il gioco in quella lingua (file di traduzione dell'app)."""
    return frase if lingua == "it" else (TRADUZIONI[lingua].get(frase) or frase)
RISOLUZIONI = [(1366, 768), (1920, 1080), (2560, 1440)]

esiti = []  # {prova, browser, misura, lingua, ok, gravita, nota, schermata}


def registra(prova, ok, gravita="media", nota="", schermata=None, **ctx):
    esiti.append({"prova": prova, "ok": bool(ok), "gravita": gravita, "nota": str(nota)[:600], "schermata": schermata, **ctx})
    print(("OK  " if ok else "NO  ") + f"[{gravita}] {prova} {ctx} {str(nota)[:200]}", flush=True)


def albero(page):
    try:
        return page.locator("body").aria_snapshot(timeout=8000)
    except Exception as e:  # noqa: BLE001
        return f"(albero non disponibile: {e})"


def attendi(page, testo, secondi=25):
    fine = time.monotonic() + secondi
    t = testo if isinstance(testo, list) else [testo]
    a = ""
    while time.monotonic() < fine:
        a = albero(page)
        for x in t:
            if x.casefold() in a.casefold():
                return x
        page.wait_for_timeout(250)
    raise AssertionError(f"Testo assente: {t}\n{a[:1500]}")


def scatta(page, nome):
    f = OUT / f"{nome}.jpg"
    try:
        page.screenshot(path=str(f), type="jpeg", quality=70)
        (OUT / f"{nome}.txt").write_text(albero(page))
    except Exception as e:  # noqa: BLE001
        print("schermata non riuscita", nome, e)
        return None
    return f.name


def accendi_semantica(page):
    # La tastiera e il mouse veri non ne hanno bisogno; serve a Playwright per leggere i testi del canvas.
    page.locator("flt-semantics-placeholder").first.dispatch_event("click", timeout=60000)


def instrada_api(context):
    if not args.api:
        return
    base = args.api.rstrip("/")

    def gira(route):
        u = urlsplit(route.request.url)
        try:
            r = route.fetch(url=base + u.path + (("?" + u.query) if u.query else ""), timeout=30000)
            route.fulfill(response=r)
        except Exception:  # noqa: BLE001
            route.abort()

    context.route(re.compile(r"^https?://127\.0\.0\.1:\d+/(api|e|a|condividi)/.*"), gira)


def misura_fps(page, ms=4000):
    return page.evaluate("""(ms) => new Promise(ok => { let n = 0; const t0 = performance.now();
        function f(t) { n++; if (t - t0 < ms) requestAnimationFrame(f); else ok(Math.round(n * 1000 / (t - t0))); }
        requestAnimationFrame(f); })""", ms)


def bbox_testo(page, nome):
    """Riquadro del primo elemento con quel nome (ruolo qualsiasi) per cliccarlo col mouse vero."""
    for ruolo in ("button", "link", "tab", "menuitem"):
        loc = page.get_by_role(ruolo, name=nome, exact=False)
        if loc.count():
            b = loc.first.bounding_box()
            if b:
                return b
    loc = page.get_by_text(nome, exact=False)
    if loc.count():
        return loc.first.bounding_box()
    return None


def clic_mouse(page, nome):
    b = bbox_testo(page, nome)
    if not b:
        raise AssertionError(f"Non trovo «{nome}»")
    page.mouse.move(b["x"] + b["width"] / 2, b["y"] + b["height"] / 2)
    page.mouse.click(b["x"] + b["width"] / 2, b["y"] + b["height"] / 2)


def contenuto_tagliato(page, w, h):
    """Elementi della semantica fuori dalla finestra in orizzontale (testo tagliato a destra/sinistra)."""
    return page.evaluate("""([w, h]) => {
        const fuori = [];
        for (const e of document.querySelectorAll('flt-semantics')) {
          const r = e.getBoundingClientRect(); const t = (e.getAttribute('aria-label') || e.textContent || '').trim();
          if (!t || r.width < 2) continue;
          if (r.left < -2 || r.right > w + 2) fuori.push(t.slice(0, 40) + ' @' + Math.round(r.left) + '-' + Math.round(r.right));
        }
        return fuori.slice(0, 12); }""", [w, h])


def larghezza_contenuto(page):
    """Larghezza occupata dagli elementi della Home (per capire se il layout è una colonna da telefono)."""
    return page.evaluate("""() => { let l = 1e9, r = -1e9;
        for (const e of document.querySelectorAll('flt-semantics')) { const b = e.getBoundingClientRect();
          if (b.width < 2 || b.width > innerWidth - 4) continue; l = Math.min(l, b.left); r = Math.max(r, b.right); }
        return [Math.round(l), Math.round(r), innerWidth]; }""")


def partita_iniziale(page, lingua, ctx, nome):
    """Dalla prima schermata al primo enigma (Benvenuto → «Entra come ospite» col mouse), poi la tastiera fisica."""
    accendi_semantica(page)
    ospite, indizio = T(lingua, "Entra come ospite"), T(lingua, "Altro indizio")
    # Firefox senza scheda grafica (GitHub) impiega fino a 2-3 minuti solo a disegnare la prima schermata
    trovato = attendi(page, [ospite, indizio], 200)
    if trovato == ospite:
        scatta(page, f"{nome}_00_benvenuto")
        clic_mouse(page, ospite)
        registra("Mouse: «Entra come ospite» nella prima schermata", True, "bloccante", **ctx)
        try:
            attendi(page, indizio, 40)
        except AssertionError as e:
            registra("Dopo «Ospite» parte il primo enigma", False, "bloccante", e, scatta(page, f"{nome}_00_dopo_ospite"), **ctx)
            return False
    scatta(page, f"{nome}_01_primo_enigma")
    # «marex», Backspace toglie la x, le frecce non rompono niente, Invio manda «mare» (parola nel dizionario)
    page.keyboard.type("marex")
    page.keyboard.press("Backspace")
    page.keyboard.press("ArrowLeft")
    page.keyboard.press("ArrowRight")
    page.keyboard.press("Enter")
    try:
        # Firefox disegna senza scheda grafica: a 2560x1440 una sola risposta può superare i 15 s
        attendi(page, "%", 60 if ctx.get("browser") == "firefox" else 15)
        registra("Tastiera fisica: lettere, Backspace, frecce e Invio", True, "bloccante", **ctx)
    except AssertionError as e:
        registra("Tastiera fisica: lettere, Backspace, frecce e Invio", False, "bloccante", e, scatta(page, f"{nome}_invio"), **ctx)
    risolto = False
    for parola in [INTRO[lingua], SOLO[0]["parola"]] + [x for x in (SOLO[0].get("lingue", {}).get(lingua, {}).get("accettate") or [])[:1]]:
        page.keyboard.type(parola)
        page.keyboard.press("Enter")
        try:
            attendi(page, T(lingua, "Continua"), 12)
            risolto = True
            break
        except AssertionError:
            pass
    registra("Primo enigma risolto con la tastiera", risolto, "bloccante", "", scatta(page, f"{nome}_02_risolto"), **ctx)
    return risolto


def verso_home(page, lingua, ctx, nome):
    """Dopo il primo enigma: «Continua» col mouse e, se ricompare la Benvenuto, «Entra come ospite»."""
    clic_mouse(page, T(lingua, "Continua"))
    page.wait_for_timeout(3000)
    for _ in range(3):
        a = albero(page)
        if T(lingua, "Entra come ospite").casefold() in a.casefold():
            scatta(page, f"{nome}_03_benvenuto")
            clic_mouse(page, T(lingua, "Entra come ospite"))
            page.wait_for_timeout(3000)
        elif T(lingua, "Continua").casefold() in a.casefold():
            clic_mouse(page, T(lingua, "Continua"))
            page.wait_for_timeout(3000)
        else:
            break
    return True


def giro(pw, nome_browser, w, h, lingua, completo):
    ctx = {"browser": nome_browser, "misura": f"{w}x{h}", "lingua": lingua}
    nome = f"{nome_browser}_{w}x{h}_{lingua}"
    tipo = getattr(pw, nome_browser)
    opzioni = {"args": ["--enable-unsafe-swiftshader", "--use-angle=swiftshader"]} if nome_browser == "chromium" else {}
    browser = tipo.launch(**opzioni)
    context = browser.new_context(viewport={"width": w, "height": h}, locale=LOCALE[lingua])
    segna_prova(context)
    instrada_api(context)
    page = context.new_page()
    page.set_default_timeout(30000)
    errori = []
    page.on("console", lambda m: errori.append(m.text) if m.type == "error" else None)
    page.on("pageerror", lambda e: errori.append(str(e)))
    t0 = time.monotonic()
    try:
        page.goto(args.url, wait_until="domcontentloaded", timeout=60000)
        if not partita_iniziale(page, lingua, ctx, nome):
            return
        registra("Tempo fino al primo enigma risolto", True, "info", f"{time.monotonic() - t0:.0f} s", **ctx)
        verso_home(page, lingua, ctx, nome)
        page.wait_for_timeout(3000)
        home = scatta(page, f"{nome}_04_home")
        a = albero(page)
        sblocca = T(lingua, "{enigmiSoloRisolti}/{totaleSolo} risolti · Sblocca la Classica 1v1").split("·")[-1].strip()
        numero = re.escape(T(lingua, "ENIGMA {numero} DI {totale}")).replace(r"\{numero\}", r"\d+").replace(r"\{totale\}", r"\d+")
        bloccato = sblocca.casefold() in a.casefold() or bool(re.search(numero, a, re.I))
        registra("Nessun blocco dei 10 enigmi su PC", not bloccato, "bloccante", a[:400] if bloccato else "", home, **ctx)
        # la Parola della settimana mostrava l'id dell'Enigma consigliato (stato scambiato nell'elenco della Home)
        registra("Home: niente codici interni (gen-…) al posto delle parole", not re.search(r"\bgen-[0-9a-f]{8}", a), "alta",
                 (re.search(r".{0,40}gen-[0-9a-f]{8}", a) or [""])[0], home, **ctx)
        tagliati = contenuto_tagliato(page, w, h)
        registra("Home: niente tagliato ai lati", not tagliati, "alta", tagliati, home, **ctx)
        l, r, iw = larghezza_contenuto(page)
        registra("Home: larghezza usata", True, "info", f"contenuto da {l} a {r} px su {iw}", home, **ctx)
        fps = misura_fps(page)
        # Chromium senza scheda grafica disegna in software (SwiftShader): i suoi numeri non dicono niente sul PC vero
        registra("Fluidità Home (fotogrammi al secondo, browser senza GPU)", fps >= 20 or nome_browser == "chromium",
                 "info" if nome_browser == "chromium" else "media", f"{fps} fps", **ctx)
        # rotella del mouse
        page.mouse.move(w / 2, h / 2)
        page.mouse.wheel(0, 900)
        page.wait_for_timeout(800)
        scatta(page, f"{nome}_05_home_scorsa")
        page.mouse.wheel(0, -900)
        if completo:
            # finestra ridimensionata (streamer con OBS a metà schermo)
            for rw, rh in [(960, 1040), (1280, 720), (800, 600)]:
                page.set_viewport_size({"width": rw, "height": rh})
                page.wait_for_timeout(1500)
                f = scatta(page, f"{nome}_06_finestra_{rw}x{rh}")
                t = contenuto_tagliato(page, rw, rh)
                registra(f"Finestra ridimensionata {rw}x{rh}: niente tagliato", not t, "alta", t, f, **ctx)
            page.set_viewport_size({"width": w, "height": h})
            page.wait_for_timeout(1500)
            # Daily: apre la partita e manda un tentativo, senza concluderla (niente dati veri)
            for voce in ["Daily"]:
                try:
                    clic_mouse(page, T(lingua, "Modalità"))
                    page.wait_for_timeout(2500)
                    clic_mouse(page, T(lingua, "Gioca il Daily"))
                    page.wait_for_timeout(5000)
                    f = scatta(page, f"{nome}_07_daily")
                    page.keyboard.type("casa")
                    page.keyboard.press("Enter")
                    attendi(page, "%", 20)
                    registra("Daily: si apre e accetta tentativi dalla tastiera", True, "alta", "", f, **ctx)
                    page.keyboard.press("Escape")
                    page.wait_for_timeout(2000)
                except Exception as e:  # noqa: BLE001
                    registra("Daily: si apre e accetta tentativi dalla tastiera", False, "alta", e, scatta(page, f"{nome}_07_daily_no"), **ctx)
        registra("Errori nella console", not errori, "media", errori[:5], **ctx)
    except Exception as e:  # noqa: BLE001
        registra("Giro completo senza eccezioni", False, "alta", traceback.format_exc()[-500:], scatta(page, f"{nome}_errore"), **ctx)
    finally:
        context.close()
        browser.close()


def sito_vivo(pw):
    base = args.vivo.rstrip("/")
    browser = pw.chromium.launch(args=["--enable-unsafe-swiftshader", "--use-angle=swiftshader"])
    context = browser.new_context(viewport={"width": 1920, "height": 1080}, locale="it-IT")
    segna_prova(context)
    page = context.new_page()
    try:
        r = page.goto(base + "/", wait_until="domcontentloaded", timeout=60000)
        registra("Sito: cindrime.eu/ risponde", r.ok, "bloccante", f"{r.status} {page.url}", **{"browser": "chromium", "misura": "1920x1080", "lingua": "it"})
        page.wait_for_timeout(9000)
        scatta(page, "vivo_01_radice")
        r = page.request.get(base.replace("https://", "http://") + "/", max_redirects=0)
        registra("http:// passa a https://", r.status in (301, 302, 307, 308) and "https://" in r.headers.get("location", ""), "media",
                 f"{r.status} {r.headers.get('location')}", **{"browser": "-", "misura": "-", "lingua": "-"})
        for via in ["/api/parola-settimana?lingua=it", "/api/parola-settimana?lingua=en"]:
            r = page.request.get(base + via)
            registra("Server: " + via, r.ok, "info", r.text()[:300], browser="-", misura="-", lingua="-")
        # un enigma condiviso qualsiasi tra quelli liberi
        eid = catalogo["percorsi"]["solo"][3]
        for lingua in ["it", "en"]:
            c2 = browser.new_context(viewport={"width": 1920, "height": 1080}, locale=LOCALE[lingua])
            segna_prova(c2)
            pg = c2.new_page()
            pg.goto(f"{base}/e/{eid}", wait_until="domcontentloaded")
            f = OUT / f"vivo_02_sfida_{lingua}.jpg"
            pg.screenshot(path=str(f), type="jpeg", quality=70)
            app_vis = pg.locator("#app").is_visible()
            web = pg.locator("#web")
            registra("Link di sfida da PC: tasto «Gioca nel browser» in evidenza, niente «Apri in Allusive»",
                     web.is_visible() and not app_vis and "oro" in (web.get_attribute("class") or ""), "alta",
                     f"app visibile={app_vis}", f.name, browser="chromium", misura="1920x1080", lingua=lingua)
            web.click()
            pg.wait_for_url(re.compile(r"/gioco/\?e="), timeout=20000)
            try:
                accendi_semantica(pg)
                # nell'enigma condiviso i tasti sono «Indizio», «Rivela» e «Salta»
                if attendi(pg, [T(lingua, "Entra come ospite"), T(lingua, "Rivela")], 60) == T(lingua, "Entra come ospite"):
                    clic_mouse(pg, T(lingua, "Entra come ospite"))
                attendi(pg, T(lingua, "Rivela"), 40)
                # dev'essere l'enigma del link, non la prima parola di sempre («spiaggia»)
                assert "ombrell" not in albero(pg).casefold() and "umbrella" not in albero(pg).casefold()
                ok = True
            except Exception as e:  # noqa: BLE001
                ok = False
            f2 = OUT / f"vivo_03_sfida_gioco_{lingua}.jpg"
            pg.screenshot(path=str(f2), type="jpeg", quality=70)
            (OUT / f"vivo_03_sfida_gioco_{lingua}.txt").write_text(albero(pg))
            registra("Link di sfida da PC porta a giocare quell'enigma nel browser", ok, "alta", pg.url, f2.name,
                     browser="chromium", misura="1920x1080", lingua=lingua)
            c2.close()
    except Exception:  # noqa: BLE001
        registra("Sito pubblicato: giro senza eccezioni", False, "alta", traceback.format_exc()[-500:], scatta(page, "vivo_errore"),
                 browser="chromium", misura="1920x1080", lingua="it")
    finally:
        context.close()
        browser.close()


with sync_playwright() as pw:
    if args.vivo:
        sito_vivo(pw)
    for nome_browser in args.browser.split(","):
        for (w, h) in RISOLUZIONI:
            giro(pw, nome_browser, w, h, "it", completo=(w, h) == (1920, 1080))
    for lingua in args.lingue.split(","):
        if lingua != "it":
            giro(pw, "chromium", 1920, 1080, lingua, completo=True)

(OUT / "rapporto.json").write_text(json.dumps(esiti, ensure_ascii=False, indent=1))
ordine = {"bloccante": 0, "alta": 1, "media": 2, "info": 3}
righe = ["| | gravità | prova | browser | misura | lingua | nota |", "|---|---|---|---|---|---|---|"]
for e in sorted(esiti, key=lambda e: (e["ok"], ordine.get(e["gravita"], 9))):
    nota = e["nota"].replace("|", "/").replace("\n", " ")[:160]
    righe.append(f"| {'✅' if e['ok'] else '❌'} | {e['gravita']} | {e['prova']} | {e['browser']} | {e['misura']} | {e['lingua']} | {nota} |")
(OUT / "rapporto.md").write_text("# Prova Allusive web da PC\n\n" + "\n".join(righe) + "\n")
print("\n" + (OUT / "rapporto.md").read_text(), flush=True)
# Le schermate anche nel log (gli artefatti non sempre si possono scaricare): tar.xz in base64 a pezzi.
import base64, io, tarfile  # noqa: E402
buf = io.BytesIO()
with tarfile.open(fileobj=buf, mode="w:xz") as tar:
    for f in sorted(OUT.glob("*")):
        if f.suffix in {".jpg", ".txt"}:
            tar.add(f, arcname=f.name)
b64 = base64.b64encode(buf.getvalue()).decode()
print(f"=== SCHERMATE {len(b64)} ===")
for i in range(0, len(b64), 20000):
    print("SCH " + b64[i:i + 20000])
print("=== FINE SCHERMATE ===", flush=True)
falliti = [e for e in esiti if not e["ok"] and e["gravita"] == "bloccante"]
print(f"\n{len(esiti)} prove, {sum(not e['ok'] for e in esiti)} non superate, {len(falliti)} bloccanti", flush=True)
raise SystemExit(1 if falliti else 0)
