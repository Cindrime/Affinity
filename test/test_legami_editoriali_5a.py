import json
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'strumenti'))
from legami_editoriali_5a import legami_editoriali

DATI = json.loads((ROOT / 'eco/legami_editoriali.json').read_bytes())


class TestLegami(unittest.TestCase):
    def test_dati_reali(self):
        self.assertEqual(legami_editoriali(json.loads(json.dumps(DATI))), DATI)

    def test_versioni(self):
        senza = dict(DATI)
        del senza['version']
        with self.assertRaises(ValueError):
            legami_editoriali(senza)
        for campo in ('version', 'versione'):
            for v in [None, True, 1.0, '1', 0, 2]:
                with self.assertRaises(ValueError):
                    legami_editoriali({**DATI, campo: v})

    def test_struttura(self):
        for campo, v in [('categorie', ['a']), ('situazioni', [[' ']]),
                         ('relazioni', {'a': {'b': None}}), ('altriSignificati', []),
                         ('vicinanzeSolo', {'a': {'b': [1, 2, 3, 101, 'nota']}})]:
            with self.assertRaises(ValueError):
                legami_editoriali({**DATI, campo: v})


if __name__ == '__main__':
    unittest.main()
