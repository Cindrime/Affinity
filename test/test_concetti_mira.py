"""Verifica offline del catalogo per Mira. Usare dalla radice con python3 -B test/test_concetti_mira.py."""
from collections import Counter
from pathlib import Path
import re
import sys
import tempfile
import unittest
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "strumenti/enigmi_nuovi"))
sys.path.insert(0, str(ROOT / "strumenti/mira"))
import lotto_mira as lotto
import enigmi_v3 as mira
import concetti

APP = ROOT / "apps/gioco/assets/dati"
LINGUE = lotto.LINGUE
LETTERE = r"[a-zàèéìòùáíóúçâêîôûãõñäöüßëïœæ]+"


def gia_usate():
    forme = {l: set() for l in LINGUE}

    def aggiungi(voce):
        forme["it"].update(voce.get("forme", []))
        for campo in ("parola", "parolaArchivio"):
            if voce.get(campo):
                forme["it"].add(voce[campo])
        for lingua, dati in voce.get("lingue", {}).items():
            forme[lingua].update(dati.get("accettate", []))
        for lingua, parole in voce.get("accepted_answers", {}).items():
            forme[lingua].update(parole)
        if voce.get("target_word"):
            forme["en"].add(voce["target_word"])

    base = lotto.leggi(APP / "enigmi.json")
    traduzioni = lotto.leggi(APP / "enigmi_lingue.json")
    for voce in base["enigmi"] + base["classicaExtra"]:
        aggiungi(voce)
        aggiungi(traduzioni[voce["id"]])
    for archivio in ("approvati", "riservati", "riservati_admin", "inattivi", "in_revisione",
                     "da_confrontare", "scartati_admin", "admin_associati"):
        for voce in lotto.leggi(ROOT / f"eco/testi_{archivio}.json").values():
            aggiungi(voce)
    for voce in lotto.leggi(ROOT / "eco/revisione_catalogo.json"):
        aggiungi(voce)
    forme["it"].update(lotto.leggi(ROOT / "eco/indice_proposte_admin.json"))
    for voce in lotto.leggi(lotto.QUI / "parole_nuove.json")["parole"]:
        for l, w in voce["parole"].items():
            if w:
                forme[l].add(w)
    forme["it"].update(lotto.leggi(lotto.POD / "gia_inviate.json"))
    indice = lotto.leggi(lotto.POD.parent / "indice.json")
    for sezione in ("enigmi", "traduzioni"):
        for file in indice[sezione]:
            for voce in lotto.leggi(lotto.POD.parent / sezione / file):
                aggiungi(voce)
    return forme


def copertura(forma, vocabolario):
    if forma in vocabolario:
        return "intera"
    parti = [p in vocabolario for p in forma.split() if len(p) >= 2]
    if not any(parti):
        return "assente"
    return "composta" if all(parti) else "parziale"


class Concetti(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        dati = lotto.leggi(lotto.ARCHIVIO)
        cls.voci = dati["parole"]
        cls.riepilogo = dati["riepilogo"]

    def test_struttura_e_lotti(self):
        self.assertEqual(len(self.voci), 15000)
        self.assertEqual(len({v["id"] for v in self.voci}), 15000)
        self.assertEqual(self.riepilogo["totale"], 15000)
        self.assertEqual(self.riepilogo["lotti"], 750)
        self.assertEqual(self.riepilogo["categorie"], Counter(v["categoria"] for v in self.voci))
        self.assertEqual(self.riepilogo["difficolta"], Counter(v["difficolta"] for v in self.voci))
        for n in range(750):
            gruppo = self.voci[n*20:n*20+20]
            self.assertTrue(all(v["lotto"] == n + 1 for v in gruppo))
            self.assertLessEqual(max(Counter(v["categoria"] for v in gruppo).values()), 6)
            self.assertGreaterEqual(sum(v["difficolta"] in {"hard", "expert"} for v in gruppo), 4)
        for v in self.voci:
            self.assertRegex(v["id"], r"^(?:Q|[A-Z]{2})\d+$")
            self.assertEqual(set(v["parole"]), set(LINGUE))
            self.assertEqual(set(v["lessico"]), set(LINGUE))
            self.assertIn(v["difficolta"], ("easy", "normal", "hard", "expert"))
            self.assertTrue(v["temi"] and all(v["temi"]))
            self.assertGreaterEqual(len(v["significato"].split()), 3, v["id"])
            self.assertNotEqual(lotto.chiave(v["significato"]), lotto.chiave(v["parole"]["it"]), v["id"])
            self.assertNotRegex(v["significato"], r"[\r\n\t<>]|https?://")

    def test_nessuna_collisione_nelle_sei_lingue(self):
        note = gia_usate()
        for l in LINGUE:
            forme = [v["parole"][l] for v in self.voci]
            for w in forme:
                self.assertLessEqual(len(w), 30, w)
                self.assertTrue(mira.v2.alfabeto_ok(w, l), (l, w))
                self.assertGreaterEqual(len(lotto.chiave(w)), 3, w)
                self.assertTrue(re.fullmatch(rf"{LETTERE}(?:[ ']{LETTERE})*", w.lower()), w)
            for chiave in (lotto.chiave, mira.v2.norm):
                esistenti = {chiave(w) for w in note[l]}
                nuove = Counter(chiave(w) for w in forme)
                self.assertEqual([], [w for w, n in nuove.items() if not w or n > 1], l)
                self.assertEqual(set(), esistenti.intersection(nuove), l)

    def test_copertura_dichiarata(self):
        for l in LINGUE:
            base = APP if l == "it" else ROOT / "data/motore" / l
            voc = set((base / "vocabolario.txt").read_text(encoding="utf-8").splitlines())
            conteggio = Counter()
            for v in self.voci:
                stato = copertura(v["parole"][l].lower(), voc)
                self.assertEqual(stato, v["lessico"][l], (l, v["id"]))
                conteggio[stato] += 1
            self.assertEqual(conteggio, self.riepilogo["lessico"][l])
        attese = Counter(str(sum(s in ("intera", "composta") for s in v["lessico"].values()))
                         for v in self.voci)
        self.assertEqual(attese, self.riepilogo["copertura"])

    def test_dimensioni_personalizzate(self):
        coperte = [v for v in self.voci if lotto.coperta(v)]
        for n in range(4, 101):
            gruppo = lotto.scegli(coperte, n, [], [])
            self.assertEqual(len(gruppo), n)
            self.assertGreaterEqual(sum(v["difficolta"] in {"hard", "expert"} for v in gruppo), (n+4)//5)
            self.assertLessEqual(max(Counter(v["categoria"] for v in gruppo).values()), n*3//10)

    def test_riserva_esplicita(self):
        with tempfile.TemporaryDirectory() as cartella:
            dest = Path(cartella) / "prova"
            with self.assertRaisesRegex(ValueError, "lacune"):
                lotto.prepara(dest, 20, [], 750)
            self.assertFalse(dest.exists())
            file = lotto.prepara(dest, 20, [], 750, includi_riserva=True)
            self.assertEqual(lotto.leggi(file)["parole"], self.voci[-20:])
            prime = lotto.leggi(lotto.prepara(Path(cartella) / "prime", 60, []))["parole"]
            self.assertTrue(all(map(lotto.coperta, prime)))

    def test_segna_la_lingua_con_una_soluzione_cambiata(self):
        voce = self.voci[0]
        with patch.object(mira.v2, "chiama", return_value={}):
            chiave, dati, _ = mira.v2.da_elenco_nuovo(voce)
        p = mira.v2.Parola(chiave, dati, voce["categoria"])
        p.id_catalogo, p.significato = voce["id"], voce["significato"]
        p.spia = {}
        trad = {l: {"target_word": w.upper()} for l, w in voce["parole"].items()}
        risposta = {"cross_lang_safe": True, "pivot_en": trad.pop("en"), "translations": trad}
        with patch.object(mira, "chiama_utente", return_value=risposta):
            diverse = lambda c: [l for l, x in c["lingue"].items() if x["soluzione_diversa"]]
            self.assertEqual(diverse(mira.genera(p, 0, [])), [])
            trad["pt"]["target_word"] = "outra solução"
            self.assertEqual(diverse(mira.genera(p, 0, [])), ["pt"])

    def test_un_enigma_senza_italiano_occupa_il_concetto(self):
        note = concetti.Note()
        note.enigma({"lingua": "en", "parola": "flute", "forme": ["flute", "flutes"], "parolaIt": "flauto", "lingue": {}})
        self.assertIn(concetti.chiave("flauto"), note.forme["it"])
        self.assertIn(concetti.chiave("flutes"), note.forme["en"])
        self.assertNotIn(concetti.chiave("flute"), note.forme["it"])


if __name__ == "__main__":
    unittest.main()
