"""Controlla i tre file privati prima della firma. Non importa né esegue codice esterno."""
import hashlib
import sys
import sqlite3
import struct
from pathlib import Path

hashes = {
    "e.r8": "1abbaae86232f29043c17dd1cda3e1104f04ff242223cd78de3f5c163039b136",
    "d.r8": "958c8b6b95726a826a3cd1ff380dad49ac12331db6c91b6615813601f96a6518",
    "tokens.db": "f4422d4f3b29bab89a2e4fd16fd7ccdd07612ac4226c002761e47c37810cb034",
}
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
        return h.hexdigest()=="6e13937bf05e8fb346895f0071faa1c526d0a22e863c869682cec42355d47ae2"
    finally:
        db.close()

def check(root):
    for name, digest in hashes.items():
        p = root / name
        if p.is_symlink() or not p.is_file():
            raise SystemExit("Manca il file privato " + name)
        h = hashlib.sha256()
        with p.open("rb") as f:
            for data in iter(lambda: f.read(1048576), b""):
                h.update(data)
        if h.hexdigest() != digest and not (name == "tokens.db" and token_table(p)):
            raise SystemExit("Impronta errata per " + name)
    print("R8 verificato, due encoder con teste e indici locali")
if __name__ == "__main__":
    check(Path(sys.argv[1]))
