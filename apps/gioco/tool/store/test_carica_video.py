"""Simulazione offline. Eseguire python3 -B test_carica_video.py, senza chiavi."""
import hashlib
import io
import sys
import unittest
from contextlib import redirect_stderr, redirect_stdout
from pathlib import Path
from unittest.mock import Mock, patch

import carica_video as video

DATI = b"demo-video"
MD5 = hashlib.md5(DATI, usedforsecurity=False).hexdigest()
SHA = hashlib.sha256(DATI).hexdigest()
FILMATO = video.Filmato("it", Path("it.mp4"), SHA, MD5, len(DATI))
VERSIONE = "1.26.4"
PERCORSO = "/appPreviewSets/set/relationships/appPreviews"


def anteprima(id_video, stato="COMPLETE", conversione="COMPLETE"):
    nuovo = id_video == "nuovo"
    return {"id": id_video, "attributes": {
        "assetDeliveryState": {"state": stato},
        "videoDeliveryState": {"state": conversione},
        "sourceFileChecksum": (None if stato == "AWAITING_UPLOAD" else MD5) if nuovo else "altro",
        "fileName": FILMATO.nome if nuovo else "altro.mp4",
        "fileSize": len(DATI),
        "uploadOperations": [
            {"method": "PUT", "offset": i, "length": 5, "url": f"https://assets.invalid/{i}",
             "requestHeaders": [{"name": "Test", "value": "ok"}]} for i in [5, 0]],
    }}


class Apple:
    """Solo stato locale con due frammenti, una conversione e un ordine verificabile."""
    def __init__(self):
        self.ordine = ["precedente"]
        self.bozza = {"versionString": VERSIONE, "platform": "IOS",
                      "appVersionState": "PREPARE_FOR_SUBMISSION"}
        self.fase = "COMPLETE"
        self.esito = "COMPLETE"
        self.scritture = []

    def __call__(self, metodo, percorso, corpo=None, **filtri):
        if metodo != "GET":
            self.scritture.append((metodo, percorso))
        if percorso == "/apps/6844633164/appStoreVersions":
            return [{"id": "versione", "attributes": self.bozza}]
        if percorso == "/appStoreVersions/versione/appStoreVersionLocalizations":
            return [{"id": "loc", "attributes": {"locale": "it"}}]
        if percorso == "/appStoreVersionLocalizations/loc/appPreviewSets":
            if self.ordine is None:
                return []
            return [{"id": "set", "attributes": {"previewType": "IPHONE_67"}}]
        if percorso == "/appPreviewSets" and metodo == "POST":
            self.ordine = []
            return {"id": "set"}
        if percorso == "/appPreviewSets/set/appPreviews":
            return [anteprima(i, self.fase if i == "nuovo" else "COMPLETE") for i in self.ordine]
        if percorso == "/appPreviews" and metodo == "POST":
            self.ordine.append("nuovo")
            self.fase = "AWAITING_UPLOAD"
            return anteprima("nuovo", self.fase)
        if percorso == "/appPreviews/nuovo":
            if metodo == "PATCH":
                if corpo["attributes"] != {"uploaded": True, "sourceFileChecksum": MD5}:
                    raise AssertionError(corpo)
                self.fase = "UPLOAD_COMPLETE"
                return anteprima("nuovo", self.fase)
            if self.fase == "UPLOAD_COMPLETE":
                self.fase = "COMPLETE"
                return anteprima("nuovo", "COMPLETE", "PROCESSING")
            return anteprima("nuovo", self.fase, self.esito)
        if percorso == PERCORSO:
            if metodo == "PATCH":
                self.ordine = [r["id"] for r in corpo]
                return None
            return [{"type": "appPreviews", "id": i} for i in self.ordine]
        raise AssertionError((metodo, percorso))


class Caricamento(unittest.TestCase):
    def setUp(self):
        self.apple = Apple()
        for sostituzione in (patch.object(video, "api", self.apple),
                             patch.object(Path, "read_bytes", return_value=DATI),
                             patch.object(video.time, "sleep"),
                             redirect_stdout(io.StringIO())):
            sostituzione.__enter__()
            self.addCleanup(sostituzione.__exit__, None, None, None)
        stop = patch.object(video, "trasporto")
        self.put = stop.start()
        self.addCleanup(stop.stop)

    def test_caricamento_riordino_e_seconda_esecuzione(self):
        self.apple.ordine.append("storico")
        video.carica([FILMATO], VERSIONE)
        self.assertEqual(self.apple.ordine, ["nuovo", "precedente", "storico"])
        self.assertEqual([x.kwargs["data"] for x in self.put.call_args_list], [DATI[:5], DATI[5:]])
        for chiamata in self.put.call_args_list:
            self.assertEqual(chiamata.args[0], "PUT")
            self.assertEqual(chiamata.kwargs["headers"], {"Test": "ok"})
        self.assertEqual(self.apple.scritture, [
            ("POST", "/appPreviews"), ("PATCH", "/appPreviews/nuovo"), ("PATCH", PERCORSO)])
        video.time.sleep.assert_called_once_with(20)
        self.apple.scritture.clear()
        video.carica([FILMATO], VERSIONE)
        self.assertEqual(self.apple.scritture, [])
        self.assertEqual(self.put.call_count, 2)

    def test_precontrollo_senza_scritture(self):
        video.carica([FILMATO], VERSIONE, verifica=True)
        self.assertEqual(self.apple.scritture, [])
        self.put.assert_not_called()

    def test_stato_video_senza_campo_deprecato(self):
        v = anteprima("nuovo")
        del v["attributes"]["assetDeliveryState"]
        for stato in ("AWAITING_UPLOAD", "PROCESSING", "COMPLETE", "FAILED"):
            v["attributes"]["videoDeliveryState"]["state"] = stato
            self.assertEqual(video.stati(v), (stato, stato))

    def test_nuovo_gruppo(self):
        self.apple.ordine = None
        video.carica([FILMATO], VERSIONE)
        self.assertEqual(self.apple.ordine, ["nuovo"])
        self.assertEqual(self.apple.scritture[0], ("POST", "/appPreviewSets"))

    def test_ripresa_prenotazione(self):
        self.apple.ordine = ["nuovo"]
        self.apple.fase = "AWAITING_UPLOAD"
        video.carica([FILMATO], VERSIONE)
        self.assertEqual(self.apple.scritture, [("PATCH", "/appPreviews/nuovo")])

    def test_nessuna_scrittura_su_versione_o_lingua_errata(self):
        for campo, valore in [("platform", "MAC_OS"), ("versionString", "1.26.3"),
                              ("appVersionState", "IN_REVIEW")]:
            with patch.dict(self.apple.bozza, {campo: valore}), self.assertRaises(video.Errore):
                video.carica([FILMATO], VERSIONE)
        with self.assertRaisesRegex(video.Errore, "localizzazione"):
            video.carica([FILMATO, video.Filmato("de-DE", FILMATO.file, SHA, MD5, len(DATI))], VERSIONE)
        self.assertEqual(self.apple.scritture, [])

    def test_pieno_o_aggiornato_altrove(self):
        self.apple.ordine = ["a", "b", "c"]
        with self.assertRaisesRegex(video.Errore, "tre anteprime"):
            video.carica([FILMATO], VERSIONE)
        with self.assertRaisesRegex(video.Errore, "cambiato"):
            video.primo("set", "b", ["a"])
        self.assertEqual(self.apple.scritture, [])

    def test_esito_negativo_o_timeout_non_riordina(self):
        self.apple.esito = "FAILED"
        with self.assertRaisesRegex(video.Errore, "rifiutato"):
            video.carica([FILMATO], VERSIONE)
        self.apple.esito = "PROCESSING"
        with patch.object(video.time, "monotonic", side_effect=[1, 1000]), self.assertRaises(video.Errore):
            video.carica([FILMATO], VERSIONE)
        self.assertEqual(self.apple.ordine, ["precedente", "nuovo"])

    def test_blocchi_incompleti(self):
        with self.assertRaises(video.Errore):
            video.trasferisci(FILMATO, anteprima("nuovo")["attributes"]["uploadOperations"][:1])
        self.put.assert_not_called()


class Interfaccia(unittest.TestCase):
    def test_default_locale_senza_apple(self):
        args = ["carica_video", "--directory", "anteprime", "--version", VERSIONE]
        with patch.object(sys, "argv", args), patch.object(video, "carica") as remoto, \
                patch.object(video, "pacchetto", return_value=[FILMATO]), redirect_stdout(io.StringIO()):
            self.assertEqual(video.main(), 0)
            remoto.assert_not_called()

    def test_impronte_e_alias(self):
        manifesto = "".join(f"{SHA}  anteprime/{l}.mp4\n" for l in video.LINGUE)
        with patch.object(Path, "read_text", side_effect=["version: 1.26.4+400", manifesto]), \
                patch.object(Path, "is_dir", return_value=True), patch.object(Path, "exists", return_value=False), \
                patch.object(Path, "is_file", return_value=True), patch.object(Path, "stat", return_value=Mock(st_size=10)), \
                patch.object(Path, "read_bytes", return_value=DATI):
            files = {f.lingua: f.file.name for f in video.pacchetto(Path("."), VERSIONE)}
            self.assertEqual(len(files), 8)
            self.assertEqual(files["en-GB"], "en-US.mp4")
            self.assertEqual(files["es-MX"], "es-ES.mp4")
        with patch.object(Path, "read_text", return_value="version: 1.26.3+400"), self.assertRaises(video.Errore):
            video.pacchetto(Path("."), VERSIONE)

    def test_riordino_senza_corpo_di_risposta(self):
        firma = Mock()
        firma.encode.return_value = "firma-di-prova"
        riferimento = [{"type": "appPreviews", "id": "nuovo"}]
        with patch.dict(sys.modules, jwt=firma), patch.dict(video.os.environ, KID="k", ISS="i", P8="prova"), \
                patch.object(video, "trasporto", return_value=Mock(status_code=204)) as trasporto:
            self.assertIsNone(video.api("PATCH", PERCORSO, riferimento))
            self.assertEqual(trasporto.call_args.args, ("PATCH", video.API + PERCORSO))
            self.assertEqual(trasporto.call_args.kwargs["json"], {"data": riferimento})
            self.assertEqual(trasporto.call_args.kwargs["headers"], {"Authorization": "Bearer firma-di-prova"})

    def test_retry_get_non_post(self):
        richieste = Mock(RequestException=OSError)
        with patch.dict(sys.modules, requests=richieste), patch.object(video.time, "sleep"):
            richieste.request.side_effect = [OSError(), Mock(status_code=429, headers={}), Mock(status_code=200)]
            self.assertEqual(video.trasporto("GET", "https://example.invalid").status_code, 200)
            richieste.request.side_effect = OSError("URL_FIRMATO")
            with self.assertRaisesRegex(video.Errore, "rete interrotta"):
                video.trasporto("POST", "https://example.invalid")
            self.assertEqual(richieste.request.call_count, 4)

    def test_nessuna_credenziale_nei_log(self):
        segreto = "TEST_FITTIZIO"
        args = ["carica_video", "--directory", "anteprime", "--version", VERSIONE, "--upload"]
        err = io.StringIO()
        with patch.object(sys, "argv", args), patch.dict(video.os.environ, KID="k", ISS="i", P8=segreto), \
                patch.object(video, "pacchetto", return_value=[FILMATO]), redirect_stdout(io.StringIO()), \
                redirect_stderr(err), patch.object(video, "carica", side_effect=ValueError(segreto)):
            self.assertEqual(video.main(), 1)
        self.assertNotIn(segreto, err.getvalue())


if __name__ == "__main__":
    unittest.main()
