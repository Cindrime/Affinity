import unittest
from lingue_5b import verifica, LINGUE


class Lingue(unittest.TestCase):
    def test_cataloghi(self):
        frase = 'Ciao {nome}'
        dati = {l: {frase:'Hi {nome}'} for l in LINGUE}
        self.assertEqual(verifica([frase], dati), ([], []))
        self.assertTrue(verifica([], dati)[0])
        for lingua in LINGUE:
            copia = dati.copy()
            del copia[lingua]
            self.assertTrue(verifica([frase], copia)[0])
            for valore in (' ', 'Hi {name}'):
                copia[lingua] = {frase:valore}
                self.assertTrue(verifica([frase], copia)[0])

    def test_avvisi(self):
        dati = {l: {'Gioca':'Gioca', 'Via':'A very long button label'} for l in LINGUE}
        errori, avvisi = verifica(['Gioca','Via'], dati)
        self.assertFalse(errori)
        self.assertEqual(len(avvisi), 10)


if __name__ == '__main__':
    unittest.main()
