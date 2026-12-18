"""Foto della Home in formato telefono (390x844) per confrontare prima/dopo: Home, Home scorsa in fondo, menu aperto.
Uso: python prova_home_telefono.py <url-gioco> --uscita <cartella> [--api https://cindrime.eu]
Riusa gli aiuti di prova_pc.py (letti fino a giro()) e stampa le schermate nel log come «SCH ...»."""
import sys
from pathlib import Path
_qui = Path(__file__).resolve().parent
_testo = (_qui / "prova_pc.py").read_text()
_testo = _testo[:_testo.index("def giro(")]
_url = sys.argv[1]
sys.argv = [sys.argv[0]] + sys.argv[1:]
exec(compile(_testo, "prova_pc_aiuti", "exec"))

with sync_playwright() as pw:
    browser = pw.chromium.launch(args=["--enable-unsafe-swiftshader", "--use-angle=swiftshader"])
    context = browser.new_context(viewport={"width": 390, "height": 844}, device_scale_factor=2, locale="it-IT",
                                  is_mobile=True, has_touch=True)
    instrada_api(context)
    page = context.new_page()
    page.set_default_timeout(30000)
    ctx = {"browser": "chromium", "misura": "390x844", "lingua": "it"}
    try:
        page.goto(args.url.rstrip("/") + "/?pc=telefono", wait_until="domcontentloaded", timeout=60000)
        if partita_iniziale(page, "it", ctx, "tel"):
            verso_home(page, "it", ctx, "tel")
        page.wait_for_timeout(6000)
        scatta(page, "1_home")
        # chiude il riquadro della guida (compare solo ai nuovi) e rifotografa: com'è la Home di chi ha già letto
        try:
            b = page.get_by_role("button", name="Chiudi").first.bounding_box()
            page.mouse.click(b["x"] + b["width"] / 2, b["y"] + b["height"] / 2)
            page.wait_for_timeout(1500)
            scatta(page, "1b_home_senza_guida")
        except Exception as e:  # noqa: BLE001
            print("guida non chiusa", e)
        # in fondo: le scritte sotto la barra
        page.mouse.move(195, 400)
        page.mouse.wheel(0, 2000)
        page.wait_for_timeout(1000)
        scatta(page, "2_home_in_fondo")
        page.mouse.wheel(0, -3000)
        page.wait_for_timeout(1000)
        # menu a tendina
        try:
            b = page.get_by_role("button", name="Menu").first.bounding_box()
            page.mouse.click(b["x"] + b["width"] / 2, b["y"] + b["height"] / 2)
            page.wait_for_timeout(1500)
            scatta(page, "3_menu_aperto")
        except Exception as e:  # noqa: BLE001
            print("menu non aperto", e)
            scatta(page, "3_menu_no")
    finally:
        context.close()
        browser.close()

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
