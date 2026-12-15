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
OSPITE = {"it": "Entra come ospite", "en": "Play as guest", "es": "Entrar como invitado", "pt": "Entrar como convidado",
          "fr": "Jouer en invité", "de": "Als Gast spielen"}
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
    """Primo enigma con la tastiera fisica: lettere, Backspace, frecce, Invio."""
    accendi_semantica(page)
    attendi(page, ["Altro indizio", "More clues", "Another clue", "Otro", "Outra", "Autre", "Weitere", "Noch", "indizio", "clue"], 60)
    scatta(page, f"{nome}_01_primo_enigma")
    page.keyboard.type("marx")
    page.keyboard.press("Backspace")
    page.keyboard.press("ArrowLeft")
    page.keyboard.press("ArrowRight")
    a = albero(page)
    registra("Tastiera: lettere e Backspace", "mar" in a.casefold() and "marx" not in a.casefold(), "alta",
             "" if "mar" in a.casefold() else a[:300], **ctx)
    page.keyboard.press("Enter")
    try:
        attendi(page, "%", 15)
        registra("Tastiera: Invio manda il tentativo", True, "alta", **ctx)
    except AssertionError as e:
        registra("Tastiera: Invio manda il tentativo", False, "alta", e, scatta(page, f"{nome}_invio"), **ctx)
    risolto = False
    for parola in [INTRO[lingua], SOLO[0]["parola"]] + [x for x in (SOLO[0].get("lingue", {}).get(lingua, {}).get("accettate") or [])[:1]]:
        page.keyboard.type(parola)
        page.keyboard.press("Enter")
        try:
            attendi(page, ["Continua", "Continue", "Continuar", "Continuer", "Weiter"], 12)
            risolto = True
            break
        except AssertionError:
            pass
    registra("Primo enigma risolto con la tastiera", risolto, "bloccante", "", scatta(page, f"{nome}_02_risolto"), **ctx)
    return risolto


def entra_ospite(page, lingua, ctx, nome):
    for testo in ["Continua", "Continue", "Continuar", "Continuer", "Weiter"]:
        b = bbox_testo(page, testo)
        if b:
            clic_mouse(page, testo)
            break
    try:
        attendi(page, OSPITE[lingua], 30)
        scatta(page, f"{nome}_03_benvenuto")
        clic_mouse(page, OSPITE[lingua])
        page.wait_for_timeout(4000)
        registra("Mouse: «Entra come ospite»", True, "bloccante", **ctx)
        return True
    except Exception as e:  # noqa: BLE001
        registra("Mouse: «Entra come ospite»", False, "bloccante", e, scatta(page, f"{nome}_03_benvenuto_no"), **ctx)
        return False


def giro(pw, nome_browser, w, h, lingua, completo):
    ctx = {"browser": nome_browser, "misura": f"{w}x{h}", "lingua": lingua}
    nome = f"{nome_browser}_{w}x{h}_{lingua}"
    tipo = getattr(pw, nome_browser)
    opzioni = {"args": ["--enable-unsafe-swiftshader", "--use-angle=swiftshader"]} if nome_browser == "chromium" else {}
    browser = tipo.launch(**opzioni)
    context = browser.new_context(viewport={"width": w, "height": h}, locale=LOCALE[lingua])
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
        if not entra_ospite(page, lingua, ctx, nome):
            return
        page.wait_for_timeout(3000)
        home = scatta(page, f"{nome}_04_home")
        a = albero(page)
        bloccato = bool(re.search(r"2\s*/\s*10|2 di 10|2 of 10|Sblocca la Classica|Unlock", a))
        registra("Nessun blocco dei 10 enigmi su PC", not bloccato, "bloccante", a[:400] if bloccato else "", home, **ctx)
        tagliati = contenuto_tagliato(page, w, h)
        registra("Home: niente tagliato ai lati", not tagliati, "alta", tagliati, home, **ctx)
        l, r, iw = larghezza_contenuto(page)
        registra("Home: larghezza usata", True, "info", f"contenuto da {l} a {r} px su {iw}", home, **ctx)
        fps = misura_fps(page)
        registra("Fluidità Home (fotogrammi al secondo, browser senza GPU)", fps >= 20, "media", f"{fps} fps", **ctx)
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
                    clic_mouse(page, voce)
                    page.wait_for_timeout(5000)
                    f = scatta(page, f"{nome}_07_daily")
                    page.keyboard.type("casa")
                    page.keyboard.press("Enter")
                    attendi(page, "%", 20)
                    registra("Daily: si apre e accetta tentativi dalla tastiera", True, "alta", "", f, **ctx)
                    page.keyboard.press("Escape")
                    page.go_back()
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
    page = context.new_page()
    try:
        r = page.goto(base + "/", wait_until="domcontentloaded", timeout=60000)
        registra("Sito: cindrime.eu/ risponde", r.ok, "bloccante", f"{r.status} {page.url}", **{"browser": "chromium", "misura": "1920x1080", "lingua": "it"})
        page.wait_for_timeout(9000)
        scatta(page, "vivo_01_radice")
        r = page.request.get(base.replace("https://", "http://") + "/", max_redirects=0)
        registra("http:// passa a https://", r.status in (301, 302, 307, 308) and "https://" in r.headers.get("location", ""), "media",
                 f"{r.status} {r.headers.get('location')}", **{"browser": "-", "misura": "-", "lingua": "-"})
        # un enigma condiviso qualsiasi tra quelli liberi
        eid = catalogo["percorsi"]["solo"][3]
        for lingua in ["it", "en"]:
            c2 = browser.new_context(viewport={"width": 1920, "height": 1080}, locale=LOCALE[lingua])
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
                attendi(pg, ["ENIGMA CONDIVISO", "SHARED", "enigma condiviso", "shared"], 60)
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
falliti = [e for e in esiti if not e["ok"] and e["gravita"] == "bloccante"]
print(f"\n{len(esiti)} prove, {sum(not e['ok'] for e in esiti)} non superate, {len(falliti)} bloccanti", flush=True)
raise SystemExit(1 if falliti else 0)
