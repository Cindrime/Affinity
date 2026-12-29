"""Controlla i tre file privati prima della firma. Non importa né esegue codice esterno."""
import hashlib
import sys
import sqlite3
import struct
from pathlib import Path

import json

def token_table(path):
    # Il file SQLite può differire tra Linux e macOS. Verifica schema e tutte le righe.
    db = sqlite3.connect(path.absolute().as_uri()+"?mode=ro&immutable=1", uri=True)
    try:
        db.execute("PRAGMA trusted_schema=OFF")
        expected = "CREATE TABLE words(l text,w text,i int,e blob,d blob,primary key(l,w)) without rowid"
        if db.execute("SELECT sql FROM sqlite_schema").fetchall() != [(expected,)]:
            return False
        if db.execute("PRAGMA integrity_check").fetchall() != [("ok",)]:
            return False
        h = hashlib.sha256()
        for l,w,i,e,d in db.execute("SELECT l,w,i,e,d FROM words ORDER BY l,w"):
            for v in (l.encode(),w.encode(),struct.pack("<i",i),e,d):
                h.update(struct.pack("<I",len(v)))
                h.update(v)
        return h.hexdigest()=="b83ec15f32df61b0438ed5cd076bc89650c45e35b7261532334997f559e81945"
    finally:
        db.close()

def check(root):
    hashes=json.loads(Path('/tmp/allusive-r9-packed.json').read_text())
    # Impronte dei due pack prodotti indipendentemente sui checkpoint R9 verificati.
    if (hashes.get("e.r8") != "6be6b2e78ccbb959c224fe960c0420c542be617dee4de672d2e4608ff80e0db1" or
        hashes.get("d.r8") != "1ce25f07a031617fb28c837e9ca2da9b8f66ea5d75726ee63ffc0d90ab099b2d"):
        raise SystemExit("Variante selettiva R9 inattesa")
    if set(hashes) != {'d.r8','e.r8','tokens.db'} or not token_table(root/'tokens.db'):
        raise SystemExit("Indice R9 non valido")
    for name, digest in hashes.items():
        p = root / name
        if p.is_symlink() or not p.is_file():
            raise SystemExit("Manca il file privato " + name)
        h = hashlib.sha256()
        with p.open("rb") as f:
            for data in iter(lambda: f.read(1048576), b""):
                h.update(data)
        if h.hexdigest() != digest:
            raise SystemExit("Impronta errata per " + name)
    print("R9 verificato, due encoder con teste e indici locali")
if __name__ == "__main__":
    check(Path(sys.argv[1]))
