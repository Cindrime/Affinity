"""Rigenera lib/servizi/svela_dati.dart da tool/svela/indovinelli.json.

Uso (dalla cartella apps/gioco): python3 tool/svela/genera_indovinelli.py
Il JSON ha: parola -> lingua -> {"risposta": ..., "indovinello": [versi]}.
"""
import json
import pathlib

QUI = pathlib.Path(__file__).resolve().parent
DATI = json.loads((QUI / "indovinelli.json").read_text(encoding="utf-8"))
LINGUE = ["it", "en", "es", "pt", "fr", "de"]


def q(s):
    return "'" + s.replace("\\", "\\\\").replace("'", "\\'").replace("$", "\\$") + "'"


righe = [
    "/// Indovinelli di Svela (dicembre 2026): uno per immagine, di circa 4 versi, in prima persona.",
    "/// Ogni lingua ha il suo indovinello scritto con modi di dire propri (non sono traduzioni).",
    "/// Si vede tutto fin dall'inizio. Per aggiungere un'immagine: la voce in `immaginiSvela`",
    "/// (avventura.dart) e l'indovinello in tool/svela/indovinelli.json, poi questo script.",
    "/// File generato da tool/svela/genera_indovinelli.py: non modificare a mano.",
    "library;",
    "",
    "const lingueSvela = [" + ", ".join(q(l) for l in LINGUE) + "];",
    "",
    "/// parola → lingua → (risposta in quella lingua, versi)",
    "const indovinelliSvela = <String, Map<String, (String, List<String>)>>{",
]
for parola in sorted(DATI):
    righe.append(f"  {q(parola)}: {{")
    for l in LINGUE:
        v = DATI[parola][l]
        versi = ", ".join(q(x) for x in v["indovinello"])
        righe.append(f"    {q(l)}: ({q(v['risposta'])}, [{versi}]),")
    righe.append("  },")
righe += [
    "};",
    "",
    "/// L'indovinello di [parola] nella lingua [lingua] (se manca, in italiano).",
    "List<String>? indovinelloSvela(String parola, String lingua) {",
    "  final voce = indovinelliSvela[parola];",
    "  if (voce == null) return null;",
    "  return (voce[lingua] ?? voce['it'])!.$2;",
    "}",
    "",
    "/// Punti in più se indovini presto: +20 entro 3 tentativi, +10 entro 6.",
    "int bonusSvela(int tentativi) => tentativi <= 3 ? 20 : tentativi <= 6 ? 10 : 0;",
    "",
]
(QUI.parent.parent / "lib/servizi/svela_dati.dart").write_text("\n".join(righe), encoding="utf-8")
print(len(DATI), "parole")
