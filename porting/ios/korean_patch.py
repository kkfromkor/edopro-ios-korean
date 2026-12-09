"""Package every upstream translation database and audit merged text coverage."""
import hashlib
from contextlib import closing
import json
import re
import shutil
import sqlite3

HANGUL = re.compile(r"[\u1100-\u11ff\u3130-\u318f\ua960-\ua97f\uac00-\ud7a3\ud7b0-\ud7ff]")
FIELDS = ["name", "desc", *[f"str{i}" for i in range(1, 17)]]
WHITE_FOREST_IDS = [101403009, 101403010, 101403011, 101403012, 101403034,
                    101403037, 101403038, 101403059, 101403077, 101403078, 101403134]


def language_repositories():
    # RepoManager consumes the configured repositories in reverse order.
    # This makes the regular pack load first and the delta pack load last.
    return [{"url": f"https://github.com/Team-AllYGOPro/edopro-{name}.git",
             "repo_name": f"{title} (Team-AllYGOPro)",
             "repo_path": f"./repositories/{name}", "data_path": ".",
             "is_language": True, "language": "Korean",
             "should_read": True, "should_update": True}
            for name, title in [("korean-delta", "Korean delta translation"),
                                ("korean", "Korean translation")]]


def translation_rows(path):
    with closing(sqlite3.connect(path.resolve().as_uri() + "?mode=ro", uri=True)) as db:
        if db.execute("PRAGMA integrity_check").fetchone()[0] != "ok":
            raise ValueError(f"Corrupt translation database: {path}")
        return list(db.execute("SELECT id," + ",".join(FIELDS) + " FROM texts ORDER BY id"))


def audit_translations(paths):
    """Mirror the client's field merge; fail if any available Korean field is lost."""
    merged, translated = {}, set()
    for path in paths:
        for code, *fields in translation_rows(path):
            current = merged.setdefault(code, [""] * len(FIELDS))
            for index, incoming in enumerate(fields):
                if not incoming or not incoming.strip():
                    continue
                korean = bool(HANGUL.search(incoming))
                if korean:
                    translated.add((code, index))
                if korean or not HANGUL.search(current[index]):
                    current[index] = incoming
    lost = [(code, FIELDS[index]) for code, index in translated
            if not HANGUL.search(merged[code][index])]
    if lost:
        raise ValueError(f"Korean fields lost during merge: {lost[:10]}")
    theme = {str(code): merged.get(code, ["", ""])[:2] for code in WHITE_FOREST_IDS}
    if any("백아" not in name or not HANGUL.search(desc) for name, desc in theme.values()):
        raise ValueError("Missing White Forest / 백아 translation")
    return {"ids": len(merged), "korean_name_ids": sum(bool(HANGUL.search(v[0])) for v in merged.values()),
            "korean_fields": len(translated), "lost_korean_fields": len(lost),
            "white_forest": theme}


def package_translations(regular, delta, language, revisions, inspect_database):
    language.mkdir(parents=True, exist_ok=True)
    databases, files = {}, []
    for source, prefix in [(regular, ""), (delta, "zz-delta-")]:
        paths = sorted(source.glob("*.cdb"), key=lambda p: p.name.lower())
        if not paths:
            raise ValueError(f"Missing translation databases: {source}")
        for path in paths:
            filename = prefix + path.name
            databases[filename] = {**inspect_database(path), "source": source.name,
                                   "source_file": path.name}
            shutil.copy2(path, language / filename)
            files.append(filename)
    for path, filename in [(regular / "strings.conf", "strings.conf"),
                           (regular / "LICENSE", "LICENSE"), (delta / "LICENSE", "LICENSE-Delta")]:
        shutil.copy2(path, language / filename)
        files.append(filename)
    coverage = audit_translations(sorted(language.glob("*.cdb"), key=lambda p: p.name.lower()))
    digest = hashlib.sha256(json.dumps(revisions, sort_keys=True).encode()).hexdigest()
    manifest = {"revision": "korean-delta-v1-" + digest, "sources": revisions,
                "files": files, "repositories": language_repositories(),
                "databases": databases, "coverage": coverage}
    (language / "patch-manifest.json").write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", "utf-8")
    return manifest
