"""Create English gameplay rows for every real translated ID (test data only)."""
from contextlib import closing
import json
from pathlib import Path
import sqlite3
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from prepare_resources import OUTPUT
from korean_patch import FIELDS, HANGUL, translation_rows

folder = OUTPUT.parent / "runtime-test"
folder.mkdir(parents=True, exist_ok=True)
expected = {}
for path in sorted((OUTPUT / "config/languages/Korean").glob("*.cdb"), key=lambda p: p.name.lower()):
    for code, *fields in translation_rows(path):
        current = expected.setdefault(code, [""] * len(FIELDS))
        for index, value in enumerate(fields):
            if value and value.strip() and (HANGUL.search(value) or not HANGUL.search(current[index])):
                current[index] = value

# These deliberately English rows emulate a gameplay repo arriving after a
# locale reload. They never become part of the app's runtime resources.
with closing(sqlite3.connect(folder / "english-gameplay.cdb")) as db:
    db.executescript("DROP TABLE IF EXISTS datas; DROP TABLE IF EXISTS texts;"
                     "CREATE TABLE datas(id INTEGER PRIMARY KEY,ot,alias,setcode,type,atk,def,level,race,attribute,category);"
                     "CREATE TABLE texts(id INTEGER PRIMARY KEY," + ",".join(FIELDS) + ");")
    db.executemany("INSERT INTO datas VALUES(?,1,0,0,1,2500,2000,8,2,4,0)", [(code,) for code in expected])
    db.executemany("INSERT INTO texts VALUES(" + ",".join(["?"] * 19) + ")",
                   [(code, "Sinful Spoils of the White Crow Forest" if code == 101403012 else "English card name",
                     "You can Special Summon this card (from your hand).", *["English prompt"] * 16)
                    for code in expected])
    db.commit()
(folder / "expected.json").write_text(json.dumps(expected, ensure_ascii=False), "utf-8")
print(f"Prepared English gameplay fixture for {len(expected)} actual translation IDs")
