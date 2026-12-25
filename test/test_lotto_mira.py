"""python3 -B test/test_lotto_mira.py. Dati locali e risposte Mira simulate, nessuna rete."""
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

STRUMENTI = Path(__file__).resolve().parents[1] / "strumenti"
sys.path.insert(0, str(STRUMENTI / "enigmi_nuovi"))
sys.path.insert(0, str(STRUMENTI / "mira"))
import lotto_mira as lotto
import enigmi_v3 as v3


class IngressoMira(unittest.TestCase):
    def test_tutti_i_concetti_sono_leggibili_da_mira(self):
        voci = lotto.leggi(lotto.ARCHIVIO)["parole"]
        self.assertEqual(len(voci), 15000)
        gia = lotto.leggi(lotto.POD / "gia_inviate.json")
        for inizio in range(0, len(voci), 20):
            gruppo = voci[inizio:inizio + 20]
            self.assertEqual({v["lotto"] for v in gruppo}, {inizio // 20 + 1})
            self.assertEqual(lotto.scegli(gruppo, 20, gia, []), gruppo)
        with patch.object(v3.v2, "chiama", new=lambda *a, **kw: {}):
            for voce in voci:
                chiave, dati, extra = v3.v2.da_elenco_nuovo(voce)
                parola = v3.v2.Parola(chiave, dati, extra["categoria"])
                self.assertEqual(chiave, voce["parole"]["it"])
                self.assertEqual(extra["portata_attesa"], "internazionale")
                self.assertEqual(extra["difficolta_attesa"], voce["difficolta"])
                for lingua in v3.LINGUE:
                    self.assertTrue(parola.accettate(lingua), voce["id"])
                    self.assertEqual(parola.accettate(lingua), [voce["parole"][lingua]])

    def test_due_lotti_distinti_senza_sovrascritture(self):
        with tempfile.TemporaryDirectory() as spazio:
            primo, secondo = Path(spazio) / "a", Path(spazio) / "b"
            a = lotto.leggi(lotto.prepara(primo, 20, [], 1))["parole"]
            b = lotto.leggi(lotto.prepara(secondo, 20, [primo]))["parole"]
            self.assertEqual(len({v["id"] for v in a + b}), 40)
            self.assertTrue((primo / "prova_enigmi.py").is_file())
            self.assertTrue((primo / "codice" / "enigmi_v3.py").is_file())
            self.assertFalse((primo / "lavori").exists())
            with self.assertRaises(FileExistsError):
                lotto.prepara(primo, 20, [])
            with self.assertRaises(ValueError):
                lotto.prepara(Path(spazio) / "c", 20, [primo], 1)
            for n in (0, 101, 15000):
                with self.assertRaises(ValueError):
                    lotto.scegli(a, n, [], [])

    def test_senso_facoltativo_e_ordine_delle_risposte(self):
        # Ripete un caso W1 su cui prima 'flauti' precedeva 'flauto'.
        voci = lotto.leggi(lotto.QUI / "parole_nuove.json")["parole"]
        vecchia = next(v for v in voci if v["parole"].get("it") == "flauto")
        nuova = dict(vecchia, id="prova-flauto", significato="Strumento musicale a fiato")
        dati = lotto.leggi(lotto.POD.parent / "enigmi" / "2026-12-14_b300_metodo_w1.json")
        lingue = next(v for v in dati if v["parola"] == "flauto")["lingue"]
        schede = {l: {"clues": v["indizi"], "accepted_answers": v["accettate"],
                      "target_word": vecchia["parole"][l]} for l, v in lingue.items()}
        risposta = {"concept_id": "FLUTE", "cross_lang_safe": True,
                    "pivot_en": schede["en"], "translations": schede}
        # Nel primo tentativo solo della scheda nuova compare una risposta estranea.
        errate = {l: dict(x, accepted_answers=["panda"], clues=x["clues"][:4]) for l, x in schede.items()}
        scarto = dict(risposta, cross_lang_safe=False, pivot_en=errate["en"], translations=errate)
        richieste = []

        def chiamata(sistema, testo, **kwargs):
            if sistema.startswith("You are playing"):
                richieste.append(testo)
                codice = next(l for l, n in v3.NOMI_EN.items() if f"in {n}." in sistema)
                return {"answer": vecchia["parole"][codice] if len(testo.splitlines()) >= 3 else "drum"}
            for codice, lingua in v3.v2.NOMI.items():
                if sistema.startswith(v3.v2.SPIEGAZIONI.format(lingua=lingua, parola=vecchia["parole"][codice])):
                    return {"spiegazioni": lingue[codice]["spiegazioni"]}
            return {}

        with tempfile.TemporaryDirectory() as spazio, patch.object(v3, "SCARTI", Path(spazio) / "scarti"), \
                patch.object(v3.v2, "chiama", side_effect=chiamata), \
                patch.object(v3, "chiama_utente", side_effect=[risposta, scarto, risposta]) as generatrice:
            for voce in (vecchia, nuova):
                chiave, rec = v3.fai_parola(voce, {"parole": {}})
                self.assertFalse(rec["scartata"], rec.get("motivo"))
                risultato = v3.per_la_coda(chiave, rec)
                self.assertEqual(chiave, "flauto")
                prompt = generatrice.call_args.args[0]
                if voce is vecchia:
                    self.assertEqual(prompt, v3.GENERA.replace("[PAROLA_IN_INGLESE]", "FLUTE")
                                     .replace("[CONCEPT_ID]", "FLUTE"))
                    self.assertEqual(risultato["forme"][0], "flauto")
                else:
                    self.assertEqual(len(rec["candidati"]), 2)
                    self.assertIn("5 indizi", rec["candidati"][0]["motivo"])
                    self.assertIn(voce["significato"], prompt)
                    self.assertEqual(risultato["concept_id"], voce["id"])
                    for l in v3.LINGUE:
                        self.assertNotIn("panda", risultato["lingue"][l]["accettate"])
                        self.assertEqual(risultato["lingue"][l]["accettate"][0], voce["parole"][l])
        self.assertEqual(len(richieste), 36)  # due enigmi promossi: 3 indizi per 6 lingue ciascuno
        self.assertNotIn(nuova["significato"], "".join(richieste))


if __name__ == "__main__":
    unittest.main()
