"""Controlla i tre file privati prima della firma. Non importa né esegue codice esterno."""
import hashlib
import sys
from pathlib import Path

hashes = {
    "e.r8": "1abbaae86232f29043c17dd1cda3e1104f04ff242223cd78de3f5c163039b136",
    "d.r8": "958c8b6b95726a826a3cd1ff380dad49ac12331db6c91b6615813601f96a6518",
    "tokens.db": "f4422d4f3b29bab89a2e4fd16fd7ccdd07612ac4226c002761e47c37810cb034",
}
def check(root):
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
    print("R8 verificato, due encoder con teste e indici locali")
if __name__ == "__main__":
    check(Path(sys.argv[1]))
