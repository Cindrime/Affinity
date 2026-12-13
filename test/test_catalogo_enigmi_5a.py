"""Eseguire con python3 -B test/test_catalogo_enigmi_5a.py e NumPy."""
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
DATI = ROOT / "apps/gioco/assets/dati"


class Cataloghi(unittest.TestCase):
    def setUp(self):
        spazio = tempfile.TemporaryDirectory()
        self.addCleanup(spazio.cleanup)
        self.cart = Path(spazio.name)
        self.file = self.cart / "enigmi.json"
        self.out = self.cart / "risultato.json"
        self.indice = self.cart / "versioni_cataloghi.json"

    def esegui(self, nome, atteso=True):
        ingresso = self.file if nome == "classifica_categorie" else self.cart
        self.out.write_text("precedente")
        r = subprocess.run(
            [sys.executable, "-B", ROOT / "strumenti" / (nome + ".py"), ingresso, self.out],
            capture_output=True, text=True, env={**os.environ, "OPENBLAS_NUM_THREADS": "1"})
        if not atteso:
            self.assertNotEqual(r.returncode, 0)
            self.assertEqual(self.out.read_text(), "precedente")
            self.assertNotIn("segreto", r.stderr)
            self.assertIn("Uscita invariata", r.stderr)
            return
        self.assertEqual(r.returncode, 0, r.stderr)
        dati = json.loads(self.out.read_text())
        self.assertEqual((dati["version"], dati["versione"]), (1, 1))
        return dati

    def test_rigenerazione_categorie(self):
        self.file.write_bytes((DATI / self.file.name).read_bytes())
        self.indice.write_bytes((DATI / self.indice.name).read_bytes())
        base = self.esegui("classifica_categorie")
        self.assertEqual(base, json.loads((DATI / "categorie.json").read_text()))
        self.file.write_text(json.dumps(dict(json.loads(self.file.read_text()), version=1)))
        self.indice.unlink()
        self.assertEqual(self.esegui("classifica_categorie"), base)

    def test_uscita_protetta(self):
        self.indice.write_bytes((DATI / self.indice.name).read_bytes())
        for nome in ("classifica_categorie", "analisi_difficolta"):
            for versione in (None, 2, "1", True, 1.0):
                self.file.write_text(json.dumps(dict(version=versione, enigmi=[dict(parola="segreto")])))
                self.esegui(nome, False)
            self.file.write_text("{segreto")
            self.esegui(nome, False)
            self.file.write_text('{"version":1,"enigmi":[{"parola":"segreto","indizi":12}]}')
            self.esegui(nome, False)
        self.file.write_text('{"enigmi":[{"parola":"segreto"}]}')
        for indice in ({}, {"version":2,"file":{"enigmi.json":{"version":1}}},
                       {"version":1,"file":{"enigmi.json":{"version":2}}}):
            self.indice.write_text(json.dumps(indice))
            self.esegui("classifica_categorie", False)
        self.indice.unlink()
        self.esegui("classifica_categorie", False)

    def test_vettori(self):
        self.file.write_text('{"version":1,"enigmi":[{"parola":"luna"}]}')
        (self.cart / "vocabolario.txt").write_text("luna\nsole\n")
        for dimensione in (100, 150, 200, 300):
            (self.cart / "vettori.bin").write_bytes(bytes([1]) * (2 * dimensione))
            self.assertIn("luna", self.esegui("analisi_difficolta")["parole"])
        for lunghezza in (0, 298, 301):
            (self.cart / "vettori.bin").write_bytes(bytes(lunghezza))
            self.esegui("analisi_difficolta", False)


if __name__ == "__main__":
    unittest.main()
