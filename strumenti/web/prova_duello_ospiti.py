"""Prova vera del duello online SENZA account (15/12/2026): due browser entrano come ospiti, cercano
un avversario dalla Home, si trovano, giocano lo stesso enigma e uno vince. Schermate di ogni passo.

Uso: python prova_duello_ospiti.py <url-gioco> --uscita <cartella>
Il gioco deve parlare con strumenti/web/server_locale.mjs (codice vero del server, archivio in memoria),
che con /prova/duelli dice la soluzione del duello in corso.
"""
import argparse
import unicodedata
import base64
import io
import json
import tarfile
import time
import traceback
import urllib.request
from pathlib import Path

from playwright.sync_api import sync_playwright

p = argparse.ArgumentParser()
p.add_argument("url")
p.add_argument("--uscita", required=True)
args = p.parse_args()
OUT = Path(args.uscita)
OUT.mkdir(parents=True, exist_ok=True)
RADICE = Path(__file__).resolve().parents[2]
catalogo = json.loads((RADICE / "apps/gioco/assets/dati/enigmi.json").read_text())
SOLO0 = next(e for e in catalogo["enigmi"] if e["id"] == catalogo["percorsi"]["solo"][0])
BASE = args.url.split("/gioco")[0].rstrip("/")
esiti = []


def registra(prova, ok, nota=""):
    esiti.append((prova, bool(ok), str(nota)[:400]))
    print(("OK  " if ok else "NO  ") + prova + (" · " + str(nota)[:300] if nota else ""), flush=True)


def albero(page):
    try:
        return page.locator("body").aria_snapshot(timeout=8000)
    except Exception as e:  # noqa: BLE001
        return f"(albero non disponibile: {e})"


def attendi(page, testi, secondi=30):
    fine = time.monotonic() + secondi
    t = testi if isinstance(testi, list) else [testi]
    a = ""
    while time.monotonic() < fine:
        a = albero(page)
        for x in t:
            if x.casefold() in a.casefold():
                return x
        page.wait_for_timeout(300)
    raise AssertionError(f"Testo assente: {t}\n{a[:1500]}")


def scatta(page, nome):
    page.screenshot(path=str(OUT / f"{nome}.jpg"), type="jpeg", quality=75)
    (OUT / f"{nome}.txt").write_text(albero(page))


def clic(page, nome):
    for ruolo in ("button", "link"):
        loc = page.get_by_role(ruolo, name=nome, exact=False)
        if loc.count() and loc.first.bounding_box():
            b = loc.first.bounding_box()
            break
    else:
        loc = page.get_by_text(nome, exact=False)
        if not loc.count():
            raise AssertionError(f"Non trovo «{nome}»\n{albero(page)[:1200]}")
        b = loc.first.bounding_box()
    page.mouse.click(b["x"] + b["width"] / 2, b["y"] + b["height"] / 2)


def fino_a(page, testi, secondi=60):
    """Aspetta uno dei testi premendo «Continua» se la partita mostra prima la sua schermata di fine."""
    fine = time.monotonic() + secondi
    while time.monotonic() < fine:
        a = albero(page).casefold()
        for x in testi:
            if x.casefold() in a:
                return x
        if "continua" in a:
            try:
                clic(page, "Continua")
            except AssertionError:
                pass
        page.wait_for_timeout(1500)
    raise AssertionError(f"Testo assente: {testi}\n{albero(page)[:1500]}")


def duelli():
    with urllib.request.urlopen(BASE + "/prova/duelli", timeout=10) as r:
        return json.loads(r.read())


def fino_alla_home(page, nome):
    """Benvenuto → «Entra come ospite» → primo enigma risolto → Home."""
    page.goto(args.url, wait_until="domcontentloaded", timeout=60000)
    page.locator("flt-semantics-placeholder").first.dispatch_event("click", timeout=90000)
    if attendi(page, ["Entra come ospite", "Altro indizio"], 200) == "Entra come ospite":
        clic(page, "Entra come ospite")
        attendi(page, "Altro indizio", 60)
    for parola in ["spiaggia", SOLO0["parola"]]:
        page.keyboard.type(parola)
        page.keyboard.press("Enter")
        try:
            attendi(page, "Continua", 15)
            break
        except AssertionError:
            pass
    clic(page, "Continua")
    page.wait_for_timeout(3000)
    for _ in range(4):
        a = albero(page)
        if "entra come ospite" in a.casefold():
            clic(page, "Entra come ospite")
        elif "continua" in a.casefold() and "1 contro 1" not in a.casefold():
            clic(page, "Continua")
        else:
            break
        page.wait_for_timeout(3000)
    attendi(page, "1 CONTRO 1", 40)
    scatta(page, f"{nome}_1_home")


with sync_playwright() as pw:
    browser = pw.chromium.launch(args=["--enable-unsafe-swiftshader", "--use-angle=swiftshader"])
    pagine = {}
    try:
        for nome in ("A", "B"):
            ctx = browser.new_context(viewport={"width": 1366, "height": 900}, locale="it-IT")
            page = ctx.new_page()
            page.set_default_timeout(30000)
            pagine[nome] = page
            fino_alla_home(page, nome)
            registra(f"Ospite {nome}: arriva alla Home senza account", True)
        A, B = pagine["A"], pagine["B"]
        # A cerca un avversario dalla Home (la sfera «Gioca Classica»), poi B
        # subito uno dopo l'altro: chi resta solo per 5 secondi riceve un avversario simulato (come sul server vero)
        clic(A, "Gioca Classica")
        clic(B, "Gioca Classica")
        # «DUELLO ·» col punto: nella Home da PC c'è già scritto «Duello online»
        attendi(A, ["Cerco un avversario", "DUELLO ·"], 30)
        scatta(A, "A_2_cerca")
        registra("Ospite A: parte la ricerca dell'avversario (niente «Accedi»)", "accedi per cercare" not in albero(A).casefold())
        attendi(A, "DUELLO ·", 40)
        attendi(B, "DUELLO ·", 40)
        d = [x for x in duelli() if x["b"]][-1]
        registra("I due ospiti si trovano nello stesso duello", d["a"].startswith("ospite_") and d["b"].startswith("ospite_"), d)
        A.wait_for_timeout(2000)
        scatta(A, "A_3_duello")
        scatta(B, "B_3_duello")
        # B prova una parola sbagliata: A la vede nella barra in alto
        B.keyboard.type("casa")
        B.keyboard.press("Enter")
        B.wait_for_timeout(5000)
        scatta(A, "A_4_vede_avversario")
        scatta(B, "B_4_primo_tentativo")
        # «caffè»: la tastiera di Playwright non preme i tasti con l'accento; il gioco accetta la parola senza
        B.keyboard.type("".join(c for c in unicodedata.normalize("NFD", d["parola"]) if not unicodedata.combining(c)))
        B.keyboard.press("Enter")
        B.wait_for_timeout(2500)
        scatta(B, "B_5a_parola_trovata")
        vinto = fino_a(B, ["Hai vinto il duello"])
        registra("Ospite B vince il duello", bool(vinto))
        fino_a(A, ["Vince @"])
        A.wait_for_timeout(1500)
        scatta(B, "B_5_vittoria")
        scatta(A, "A_5_sconfitta")
        fine = [x for x in duelli() if x["codice"] == d["codice"]][0]
        # chi ha creato la partita (a) dipende da chi è arrivato prima: conta che il vincitore sia uno dei due
        # e che sia proprio quello che A vede come vincitore
        registra("Il server segna il vincitore giusto", fine["vincitore"] in (d["a"], d["b"])
                 and ("vince @" + fine["vincitore"]).casefold() in albero(A).casefold(), fine)
        registra("A vede la riga «Crea un account per salvare vittorie e classifica»",
                 "crea un account per salvare vittorie" in albero(A).casefold())
        # A torna alla lobby: si vede il nome da ospite
        try:
            clic(A, "Torna alla lobby")
            attendi(A, "Giochi come @ospite_", 20)
            A.wait_for_timeout(1500)
            scatta(A, "A_6_lobby")
            registra("Lobby: «Giochi come @ospite_…»", True)
        except Exception as e:  # noqa: BLE001
            registra("Lobby: «Giochi come @ospite_…»", False, e)
            scatta(A, "A_6_lobby_no")
        # Stanze col codice (16/12/2026): l'ospite A crea una Battaglia dal Party Mode
        try:
            for _ in range(3):
                if "1 contro 1" in albero(A).casefold():
                    break
                clic(A, "Indietro")
                A.wait_for_timeout(2000)
            # 19/12/2026: con la Home di Codex i tre accessi (Party compreso) stanno in «Modalità»
            if "party mode" not in albero(A).casefold():
                clic(A, "Modalità")
                attendi(A, "Party Mode", 20)
                A.wait_for_timeout(1500)
            clic(A, "Party Mode")
            attendi(A, "Ognuno dal suo telefono", 20)
            scatta(A, "A_7_party")
            registra("Party: «Crea stanza o entra con codice» anche senza account",
                     "crea stanza o entra con codice" in albero(A).casefold())
            clic(A, "Ognuno dal suo telefono")
            attendi(A, "Crea la battaglia", 20)
            A.wait_for_timeout(1500)
            scatta(A, "A_8_stanze")
            registra("Stanze: niente «Accedi», riga da ospite", "giochi come @ospite_" in albero(A).casefold())
            clic(A, "Crea la battaglia")
            A.wait_for_timeout(5000)
            scatta(A, "A_9_battaglia_creata")
            # 19/12/2026: la stanza di Codex scrive «@nick · TU» al posto di «(tu)»
            testo = albero(A).casefold()
            registra("Stanze: l'ospite crea una Battaglia", "(tu)" in testo or "· tu" in testo, albero(A)[:300])
        except Exception as e:  # noqa: BLE001
            registra("Stanze da ospite", False, e)
            scatta(A, "A_stanze_errore")
    except Exception:  # noqa: BLE001
        registra("Prova completa senza errori", False, traceback.format_exc()[-800:])
        for n, pg in pagine.items():
            try:
                scatta(pg, f"{n}_errore")
            except Exception:  # noqa: BLE001
                pass
    finally:
        browser.close()

testo = "# Duello online senza account: prova dal browser\n\n" + "\n".join(
    f"- {'✅' if ok else '❌'} {pr}" + (f" — {nota}" if nota and not ok else "") for pr, ok, nota in esiti)
(OUT / "rapporto.md").write_text(testo)
print(testo)
# Le schermate anche nel log (gli artefatti non si scaricano da ogni posto): tar.xz in base64 a pezzi.
buf = io.BytesIO()
with tarfile.open(fileobj=buf, mode="w:xz") as t:
    for f in sorted(OUT.glob("*.jpg")):
        t.add(f, arcname=f.name)
b64 = base64.b64encode(buf.getvalue()).decode()
print(f"=== SCHERMATE {len(b64)} ===")
for i in range(0, len(b64), 20000):
    print("SCH " + b64[i:i + 20000])
print("=== FINE SCHERMATE ===", flush=True)
raise SystemExit(0 if esiti and all(ok for _, ok, _ in esiti) else 1)
