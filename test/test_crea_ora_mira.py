"""python3 -B test/test_crea_ora_mira.py. Scelta dei concetti sul pod, con server, GitHub e Mira simulati."""
import contextlib
import io
import json
import os
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "strumenti/mira"))
import concetti
import crea_ora_mira as crea

VOCI = concetti.carica()
LOTTO1 = [v["parole"]["it"] for v in VOCI[:20]]


def finto(server=(), provati=()):
    """Al posto della rete: i file veri della repo e un server con questi enigmi (pagine da 2)."""
    def leggi(url):
        if url.startswith(concetti.RADICE):
            return json.loads((ROOT / url[len(concetti.RADICE) + 1:]).read_text(encoding="utf-8"))
        if "/api/enigmi-concetti" in url:
            return {"provati": {i: {} for i in provati}}
        da = int(url.split("da=")[1].split("&")[0])
        return {"enigmi": list(server[da:da + 2]), "n": min(len(server), da + 2)}
    return leggi


def scelte(n, note, **k):
    return [v["parole"]["it"] for v in concetti.prossimi(VOCI, n, note, **k)]


class Scelta(unittest.TestCase):
    def test_parte_dal_lotto_1_e_va_in_ordine(self):
        note = concetti.note_del_gioco("t", finto())
        self.assertEqual(scelte(20, note), LOTTO1)
        self.assertTrue(all(v["lotto"] == 2 for v in concetti.prossimi(VOCI, 20, note)))

    def test_salta_server_coda_e_provati(self):
        id_di = {v["parole"]["it"]: v["id"] for v in VOCI[:20]}
        server = [{"parola": "ago", "stato": "ok"}, {"parola": "gabbiano"},
                  {"parola": "nascondere", "stato": "no", "origine": "mira-v2"},
                  {"parola": "salmone", "stato": "no", "origine": "aehtra"},
                  {"parola": "altro", "lingue": {"en": {"accettate": ["Doubt"]}}}]
        note = concetti.note_del_gioco("t", finto(server, [id_di["tavolozza"]]))
        self.assertEqual(scelte(3, note), ["salmone", "trofeo", "asteroide"])

    def test_errore_di_rete_non_passa_in_silenzio(self):
        def giu(url):
            if "tutti=1" in url:
                raise OSError("server giù")
            return finto()(url)
        with self.assertRaises(OSError):
            concetti.note_del_gioco("t", giu)

    def test_categorie_del_pannello(self):
        tassonomia = json.loads((ROOT / "contenuti/categorie.json").read_text(encoding="utf-8"))["tassonomia"]
        self.assertEqual({c.lower() for c in tassonomia}, set(concetti.PANNELLO))
        self.assertEqual(set().union(*concetti.PANNELLO.values()) | {"azioni", "società"}, {v["categoria"] for v in VOCI})
        for c in tassonomia:
            r = {"categoria": c}
            out = concetti.prossimi(VOCI, 5, concetti.Note(), r)
            self.assertEqual(len(out), 5, c)
            self.assertTrue(all(v["categoria"] in concetti.PANNELLO[c.lower()] for v in out))
        self.assertEqual([], concetti.prossimi(VOCI, 5, concetti.Note(), {"categoria": "Storia", "sottocategoria": "Medioevo"}))

    def test_solo_parole_intere_salvo_richiesta(self):
        self.assertEqual(sum(map(concetti.usabile, VOCI)), 2619)
        self.assertEqual(sum(concetti.usabile(v, True) for v in VOCI), 5751)


class Produzione(unittest.TestCase):
    """Il giro completo di «Crea enigmi ora»: enigmi_v3.py è finto, tutto il resto è il programma vero."""

    def giro(self, richiesta, esito, server=(), acceso=True):
        lanciate, inviati = [], []

        def lancia(comando, env=None, **k):
            voce = json.load(open(comando[2]))["parole"][0]
            lanciate.append(voce)
            json.dump({"x": esito(voce)}, open(comando[4], "w"))

        def verso_server(metodo, percorso, corpo=None):
            inviati.append((percorso, corpo))
            return {}
        with tempfile.TemporaryDirectory() as d, contextlib.chdir(d), \
                patch.object(crea, "server", verso_server), patch.object(crea.subprocess, "run", lancia), \
                patch.object(crea, "pipeline", lambda: "v3"), patch.object(crea, "concetti_accesi", lambda: acceso), \
                patch.object(crea, "ELENCO", str(ROOT / "strumenti/enigmi_nuovi/parole_nuove.json")), \
                patch.object(crea, "TOKEN", "t"), patch.object(crea.time, "sleep"), \
                patch.object(concetti.note_del_gioco, "__defaults__", ("", finto(server), print)), \
                contextlib.redirect_stdout(io.StringIO()):
            crea.esegui(richiesta)
            provate = Path("provate.txt").read_text().split("\n") if os.path.exists("provate.txt") else []
        return lanciate, inviati, provate

    def test_crea_dal_lotto_1_senza_buchi_e_lo_dice_al_server(self):
        bocciate = {"ago", "dubbio"}
        def esito(v):
            if v["parole"]["it"] in bocciate:
                return {"scartata": True, "motivo": "nessun enigma valido dopo 6 tentativi: solutore: troppo facile"}
            return {"scartata": False, "invio": {"salvati": 1}}
        lanciate, inviati, provate = self.giro({"id": "cro-1", "quanti": 5}, esito)
        parole = [v["parole"]["it"] for v in lanciate]
        self.assertEqual(sorted(parole), sorted(LOTTO1[:len(parole)]))
        self.assertTrue(all(v["significato"] for v in lanciate))
        segnati = {c["parola"]: c["creato"] for p, c in inviati if p == "/api/enigmi-concetti"}
        self.assertEqual(set(segnati), set(parole))
        self.assertFalse(segnati["ago"])
        self.assertTrue(segnati["gabbiano"])
        self.assertEqual(inviati[-1], ("/api/enigmi-crea-ora", {"fatto": "cro-1", "creati": len(parole) - 2}))
        self.assertEqual(sorted(filter(None, provate)), sorted(parole))

    def test_mira_spenta_non_consuma_il_catalogo(self):
        lanciate, inviati, provate = self.giro({"id": "cro-2", "quanti": 1},
                                               lambda v: {"scartata": True, "motivo": "nessun enigma valido dopo 6 tentativi: "})
        self.assertTrue(lanciate)
        self.assertEqual([p for p, _ in inviati if p != "/api/enigmi-da-rivedere"], ["/api/enigmi-crea-ora"])
        self.assertEqual(provate, [])

    def test_interruttore_spento_usa_l_elenco_di_prima(self):
        lanciate, _, _ = self.giro({"id": "cro-3", "quanti": 1}, lambda v: {"invio": {"salvati": 1}}, acceso=False)
        self.assertTrue(lanciate)
        self.assertTrue(all("significato" not in v for v in lanciate))

    def test_il_tetto_conta_solo_da_approvare(self):
        server = [{"parola": "a", "stato": "ok"}, {"parola": "b"}, {"parola": "c", "stato": "nuovo"}, {"parola": "d", "stato": "no"}]
        with patch.object(crea.concetti, "enigmi_server", lambda t: server), contextlib.redirect_stdout(io.StringIO()):
            with patch.object(crea, "tetto", lambda: 3):
                self.assertFalse(crea.coda_piena())
            with patch.object(crea, "tetto", lambda: 2):
                self.assertTrue(crea.coda_piena())


if __name__ == "__main__":
    unittest.main()
