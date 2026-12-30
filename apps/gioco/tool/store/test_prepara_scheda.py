"""Verifica offline l'isolamento tra le vecchie serie e il pacchetto da trasferire."""
import hashlib
from pathlib import Path
import tempfile
import unittest

from prepara_scheda import ALIAS, Errore, IMMAGINI, LINGUE, prepara


class Scheda(unittest.TestCase):
    def setUp(self):
        area = tempfile.TemporaryDirectory()
        self.addCleanup(area.cleanup)
        self.store = Path(area.name)
        self.dest = self.store / "output"
        base = self.store / "stellare"
        self.manifesto = base / "SHA256SUMS"
        righe = []
        for lingua in LINGUE:
            for nome in [f"screenshots/{lingua}/{i}" for i in IMMAGINI] + [f"anteprime/{lingua}.mp4"]:
                file = base / nome
                file.parent.mkdir(parents=True, exist_ok=True)
                file.write_bytes(nome.encode())
                righe.append(f"{hashlib.sha256(file.read_bytes()).hexdigest()}  {nome}\n")
        self.manifesto.write_text("".join(righe))
        for lingua in (*LINGUE, *ALIAS):
            meta = self.store / "metadata" / lingua
            meta.mkdir(parents=True)
            for nome in ("name", "subtitle", "description", "keywords", "release_notes", "promotional_text"):
                (meta / f"{nome}.txt").write_text("Prova")

            for nome in ("privacy_url", "support_url"):
                (meta / f"{nome}.txt").write_text("https://example.com/")

    def test_limite_parole_chiave_e_indirizzi(self):
        for campo, valore in (("keywords", "à" * 51), ("privacy_url", "https://")):
            file = self.store / "metadata/it" / (campo + ".txt")
            originale = file.read_text()
            file.write_text(valore)
            with self.assertRaises(Errore):
                prepara(self.store, self.dest)
            self.assertFalse(self.dest.exists())
            file.write_text(originale)

    def test_solo_serie_approvata(self):
        (self.store / "stellare/screenshots/it/06_vecchia.jpg").write_text("Vecchia serie")
        prepara(self.store, self.dest)
        self.assertEqual(len(list(self.dest.glob("*/*"))), 80)
        for lingua in (*LINGUE, *ALIAS):
            origine = ALIAS.get(lingua, lingua)
            self.assertEqual((self.dest / lingua / "06_duello.jpg").read_text(),
                             f"screenshots/{origine}/06_duello.jpg")
        with self.assertRaises(Errore):
            prepara(self.store, self.dest)

    def test_modifica_blocca_prima_della_copia(self):
        (self.store / "stellare/screenshots/it/06_duello.jpg").write_text("Errato")
        with self.assertRaises(Errore):
            prepara(self.store, self.dest)
        self.assertFalse(self.dest.exists())

    def test_manifesto_incompleto_o_duplicato(self):
        originale = self.manifesto.read_text()
        prima, resto = originale.split("\n", 1)
        for righe in (resto, originale + prima + "\n"):
            self.manifesto.write_text(righe)
            with self.assertRaises(Errore):
                prepara(self.store, self.dest)
            self.assertFalse(self.dest.exists())

    def test_testo_regionale_vuoto(self):
        (self.store / "metadata/es-MX/release_notes.txt").write_text("   ")
        with self.assertRaises(Errore):
            prepara(self.store, self.dest)
        self.assertFalse(self.dest.exists())
