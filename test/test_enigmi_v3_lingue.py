"""python3 -B test/test_enigmi_v3_lingue.py. Ogni lingua giudicata da sola, riscrittura del solo indizio bocciato, difficoltà
dal solutore, controllo dei fatti e scarti dell'admin: risposte di Mira simulate, nessuna rete."""
from pathlib import Path
import json
import sys
import tempfile
import unittest
from unittest.mock import patch

RADICE = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(RADICE / "strumenti" / "mira"))
import enigmi_v3 as v3

DATI = json.load(open(RADICE / "strumenti" / "mira_import" / "enigmi" / "2026-12-14_b300_metodo_w1.json"))
FLAUTO = next(v for v in DATI if v["parola"] == "flauto")["lingue"]
PAROLE = {"it": "flauto", "en": "flute", "es": "flauta", "pt": "flauta", "fr": "flûte", "de": "Flöte"}


def rotta(l):
    """Indizi con la soluzione dentro il secondo: una regola li boccia."""
    c = list(FLAUTO[l]["indizi"])
    c[1] = f"{PAROLE[l]} {PAROLE[l]}."
    return c


class LinguePerContoLoro(unittest.TestCase):
    def prova(self, buone, parole=PAROLE, cambia=None, id_catalogo=False, sicuro=True, altri=0, a=None, ripara=False, falsi=(), fatti=True):
        """buone = lingue con gli indizi in regola; le altre violano una regola e Mira non riesce a correggerle (ripara=True: sì).
        a = {lingua: indizio a cui il solutore indovina} (predefinito 3, None mai). falsi = risposte del controllo dei fatti."""
        def scheda(l):
            return {"clues": FLAUTO[l]["indizi"] if l in self.buone() else rotta(l), "accepted_answers": [], "target_word": parole.get(l, ""), **((cambia or {}).get(l) or {})}
        def risposta(*_):
            return {"concept_id": "FLUTE", "cross_lang_safe": sicuro, "pivot_en": scheda("en"),
                    "translations": {l: scheda(l) for l in v3.LINGUE if l != "en"}}
        self.riscritture, self.singole, self.letture, falsi = [], [], [], list(falsi)
        self.buone = lambda: buone(self.giro.call_count) if callable(buone) else buone

        def chiama(sistema, testo, **kw):
            if sistema.startswith("You are playing"):
                l = next(l for l, n in v3.NOMI_EN.items() if f"in {n}." in sistema)
                k = (a or {}).get(l, 3)
                return {"answer": PAROLE[l] if k and len(testo.splitlines()) >= k else "xyz"}
            if sistema.startswith("You are the fact checker"):
                self.letture.append(json.loads(testo))
                r = falsi.pop(0) if falsi else []
                if isinstance(r, Exception):
                    raise r
                return {"false_clues": r}
            if sistema.startswith("You are Mira. In this"):
                l = next(l for l, n in v3.NOMI_EN.items() if f"In this {n} riddle" in sistema)
                x = json.loads(testo)
                self.singole.append((l, x))
                return {"clue": (f"{FLAUTO[l]['indizi'][x['rewrite_clue'] - 1][:-1]} 1750." if ripara else rotta(l)[1])}
            if sistema.startswith("You are Mira. Adapt"):
                l = next(l for l, n in v3.NOMI_EN.items() if f"into {n}." in sistema)
                self.riscritture.append((l, sistema, json.loads(testo)))
                return {"clues": FLAUTO[l]["indizi"] if l in self.buone() or ripara == "lingua" else rotta(l), "accepted_answers": []}
            return {}

        voce = {"parole": parole, "categoria": "Musica", **({"id": "Q1", "significato": "strumento a fiato"} if id_catalogo else {})}
        with tempfile.TemporaryDirectory() as d, patch.object(v3, "SCARTI", d + "/s"), patch.object(v3, "ALTRI", altri), \
                patch.object(v3, "TENTATIVI", 3), patch.object(v3, "FATTI", fatti), patch.object(v3.v2, "chiama", side_effect=chiama), \
                patch.object(v3, "chiama_utente", side_effect=risposta) as self.giro:
            chiave, rec = v3.fai_parola(voce, {"parole": {}})
        return chiave, rec, None if rec["scartata"] else v3.per_la_coda(chiave, rec)

    def test_inglese_bocciato_non_butta_le_altre(self):
        _, rec, q = self.prova({"it", "es", "fr"})
        self.assertFalse(rec["scartata"])
        self.assertFalse(rec["completo"])
        self.assertEqual(list(q["lingue"]), ["it", "es", "fr"])
        self.assertEqual(set(q["lingueScartate"]), {"en", "pt", "de"})
        self.assertIn("contiene la parola nascosta", q["lingueScartate"]["en"])
        self.assertNotIn("lingua", q)
        self.assertEqual(q["parola"], "flauto")
        self.assertEqual(set(q["accepted_answers"]), {"it", "es", "fr"})
        # le bocciate si riprovano riscrivendole da una lingua buona
        self.assertEqual({l for l, _, _ in self.riscritture}, {"en", "pt", "de"})
        self.assertIn("Adapt this Italian riddle", self.riscritture[0][1])
        self.assertNotRegex(self.riscritture[0][1], r"at most \d+ (words|char)|no numbers")

    def test_si_riscrive_solo_l_indizio_bocciato(self):
        _, rec, q = self.prova(set(v3.LINGUE) - {"fr"}, ripara=True)
        self.assertTrue(rec["completo"])
        self.assertEqual([(l, x["rewrite_clue"]) for l, x in self.singole], [("fr", 2)])
        self.assertIn("contiene la parola nascosta", self.singole[0][1]["problems"][0])
        self.assertEqual(self.riscritture, [])
        attesi = list(FLAUTO["fr"]["indizi"])
        self.assertTrue(q["lingue"]["fr"]["indizi"][1].endswith(" 1750."), "numeri e date sono ammessi")
        self.assertEqual([x for i, x in enumerate(q["lingue"]["fr"]["indizi"]) if i != 1], [x for i, x in enumerate(attesi) if i != 1])

    def test_il_solutore_da_la_difficolta_e_non_scarta(self):
        for k, livello in [(1, "easy"), (3, "easy"), (4, "normal"), (5, "hard"), (None, "expert")]:
            _, rec, q = self.prova(set(v3.LINGUE), a={l: k for l in v3.LINGUE})
            self.assertEqual((rec["scartata"], len(q["lingue"]), q["difficolta"]), (False, 6, livello))
            self.assertEqual(q["solutore"], {l: k for l in v3.LINGUE})
            self.assertEqual(self.giro.call_count, 1)
        # una lingua sola in cui non indovina non cambia la difficoltà, ma resta segnata
        _, _, q = self.prova(set(v3.LINGUE), a={"de": None})
        self.assertEqual((q["difficolta"], q["solutore"]["de"]), ("easy", None))

    def test_nessun_limite_di_lunghezza_e_numeri_ammessi(self):
        lungo = "Nel 1832, il 14 luglio, qualcuno ne ridisegnò due volte la meccanica perché le dita arrivassero comode " + "ovunque e senza fatica " * 6 + "nel XIX secolo."
        c = [*FLAUTO["it"]["indizi"][:2], lungo, *FLAUTO["it"]["indizi"][3:]]
        self.assertGreater(len(lungo), 200)
        _, _, q = self.prova(set(v3.LINGUE), cambia={
            "it": {"clues": c}, "en": {"clues": [*FLAUTO["en"]["indizi"][:2], "In 1832 " + "it was redesigned twice " * 8 + "by hand.", *FLAUTO["en"]["indizi"][3:]]}})
        self.assertEqual(q["lingue"]["it"]["indizi"], c)
        self.assertEqual(self.singole, [])
        self.assertNotRegex("\n".join(v3.CONFIG["prompt_generazione"]), r"12 parole|85 caratteri")
        self.assertEqual((v3.MAX_PAROLE, v3.MAX_CARATTERI), (0, 0))
        with patch.object(v3, "MAX_PAROLE", 12):
            self.assertEqual(v3.limite(), ", at most 12 words")

    def test_fatti_falsi_riscritti_o_segnalati(self):
        falso = {"lang": "it", "clue": 4, "reason": "la data è sbagliata"}
        _, _, q = self.prova(set(v3.LINGUE), falsi=[[falso]], ripara=True)
        self.assertEqual([(l, x["rewrite_clue"]) for l, x in self.singole], [("it", 4)])
        self.assertTrue(q["lingue"]["it"]["indizi"][3].endswith(" 1750."))
        self.assertEqual(q["indizi"], q["lingue"]["it"]["indizi"])
        self.assertEqual((q["fattiLetti"], "fattiDubbi" in q, len(self.letture)), (True, False, 2))
        # se resta dubbio, o la riscrittura rompe una regola, l'enigma si salva con l'avviso
        _, _, q = self.prova(set(v3.LINGUE), falsi=[[falso]] * 3)
        self.assertEqual(q["lingue"]["it"]["indizi"], FLAUTO["it"]["indizi"])
        self.assertEqual(q["fattiDubbi"], {"it": {3: "la data è sbagliata"}})
        _, _, q = self.prova(set(v3.LINGUE), falsi=[ValueError("rotto")])
        self.assertFalse(q["fattiLetti"])
        _, _, q = self.prova(set(v3.LINGUE), fatti=False)
        self.assertNotIn("fattiLetti", q)

    def test_gli_scarti_dell_admin_arrivano_a_mira(self):
        with tempfile.NamedTemporaryFile("w", suffix=".json") as f:
            json.dump([{"tipo": "facile", "parola": "sole", "indizi": ["Scalda."] * 5, "nota": "si capiva subito"},
                       {"tipo": "brutto", "parola": "lampada", "indizi": ["È utile."] * 5}], f)
            f.flush()
            with patch.object(v3, "SCARTATI", f.name):
                self.prova(set(v3.LINGUE))
        prompt = self.giro.call_args[0][0]
        self.assertIn("TROPPO FACILI", prompt)
        self.assertIn("si capiva subito", prompt)
        self.assertIn("BRUTTI", prompt)
        self.assertNotIn("SBAGLIATI", prompt)
        self.prova(set(v3.LINGUE))
        self.assertNotIn("SCARTATI DI RECENTE", self.giro.call_args[0][0])

    def test_senza_italiano_la_scheda_e_nella_prima_lingua_buona(self):
        chiave, _, q = self.prova({"en", "de"})
        self.assertEqual(chiave, "flauto")
        self.assertEqual((q["lingua"], q["parola"], q["parolaIt"]), ("en", "flute", "flauto"))
        self.assertEqual(q["indizi"], FLAUTO["en"]["indizi"])
        self.assertIn("flute", q["forme"])
        self.assertEqual(list(q["lingue"]), ["en", "de"])

    def test_tutte_e_sei_come_prima(self):
        _, rec, q = self.prova(set(v3.LINGUE), altri=1)
        self.assertTrue(rec["completo"])
        self.assertEqual(self.giro.call_count, 1)
        self.assertEqual(list(q["lingue"]), v3.LINGUE)
        self.assertNotIn("lingueScartate", q)

    def test_nessuna_lingua_scartato(self):
        _, rec, _ = self.prova(set())
        self.assertTrue(rec["scartata"])
        self.assertEqual(self.giro.call_count, 3)
        self.assertFalse(rec["motivo"].endswith(":"))

    def test_un_tentativo_in_piu_e_resta_il_migliore(self):
        _, rec, q = self.prova(lambda n: {"it", "en", "fr"} if n == 1 else {"it"}, altri=1)
        self.assertEqual(self.giro.call_count, 2)
        self.assertEqual(list(q["lingue"]), ["it", "en", "fr"])

    def test_parola_sbagliata_esclude_solo_quella_lingua_poi_si_riscrive(self):
        _, _, q = self.prova(set(v3.LINGUE), cambia={"de": {"target_word": "Trommel", "accepted_answers": ["Trommel"]}}, id_catalogo=True)
        self.assertEqual(list(q["lingue"]), v3.LINGUE)
        self.assertNotIn("Trommel", q["lingue"]["de"]["accettate"])
        self.assertEqual([l for l, _, _ in self.riscritture], ["de"])

    def test_gioco_di_parole_e_lingua_senza_parola(self):
        parole = {l: w for l, w in PAROLE.items() if l != "en"}
        _, _, q = self.prova(set(v3.LINGUE), parole=parole, sicuro=False)
        self.assertEqual(list(q["lingue"]), ["it", "es", "pt", "fr", "de"])
        self.assertFalse(q["cross_lang_safe"])
        self.assertIn("manca la parola", q["lingueScartate"]["en"])


if __name__ == "__main__":
    unittest.main()
