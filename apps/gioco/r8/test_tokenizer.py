"""Controllo privato dei tokenizer BPE in memoria. Nessun accesso di rete."""
import os
import sqlite3
from pathlib import Path
import statistics
import struct
import sys
from time import perf_counter_ns

from tokenizers import Tokenizer
from check import check

languages = dict(it="italiano", en="English", es="español",
                 pt="português", fr="français", de="Deutsch")
directory = Path(sys.argv[1]).absolute()
check(directory)
models = Path(os.environ["R8_ORIGINAL"])
db = sqlite3.connect(directory.joinpath("tokens.db").as_uri()+"?mode=ro&immutable=1", uri=True)
start = perf_counter_ns()
encoders = [Tokenizer.from_file(str(models / f"modello_r9_{k}" / "tokenizer.json")) for k in "ed"]
print("Inizializzazione ms", (perf_counter_ns()-start)/1e6)
for code, name in languages.items():
    times = []
    sql = "SELECT w,e,d FROM words WHERE l=? ORDER BY w"
    for i, (word, e, d) in enumerate(db.execute(sql, (code,))):
        if i % 97:
            continue
        start = perf_counter_ns()
        pair = [t.encode(f"{word} ({name})").ids[:32] for t in encoders]
        times.append((perf_counter_ns()-start)/1e3)
        for ids, expected in zip(pair, (e,d)):
            if struct.pack(f"<{len(ids)}i", *ids) != expected:
                raise ValueError(f"{code} riga {i}")
    print(code, len(times), "p50/p95 µs", statistics.median(times), sorted(times)[int(.95*len(times))])
db.close()
