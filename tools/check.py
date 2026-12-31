"""Checks every mod in mods/ the way the KoHs Bedrock client reads them, what changes/ says of each, and that
index.json and the packs match the sources. The pull request check runs it; run it before you send yours:

    py -3 tools/check.py
"""
import hashlib
import json
import os
import re
import sys

import changes
import packs
import pages

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ID = re.compile(r"^[a-z0-9_]{3,40}$")
MAX_TOTAL = 4 << 20
MAX_FILES = 256
KINDS = {"toggle", "color", "choice", "slider", "number", "key"}


def fail(problems, where, what):
    problems.append(f"{where}: {what}")


def check_mod(folder, problems, ids):
    where = f"mods/{folder}"
    path = os.path.join(ROOT, "mods", folder)
    try:
        with open(os.path.join(path, "manifest.json"), encoding="utf-8-sig") as f:
            m = json.load(f)
    except (OSError, ValueError) as e:
        fail(problems, where, f"manifest.json does not read ({e})")
        return None
    mod_id = m.get("id", "")
    if not ID.match(mod_id):
        fail(problems, where, "id must be 3-40 of a-z, 0-9 and _")
    if mod_id in ids:
        fail(problems, where, f"id {mod_id} is taken by {ids[mod_id]}")
    ids[mod_id] = where
    for key in ("name", "version", "author", "description"):
        value = m.get(key, "")
        # Words may come in both languages: {"en": ..., "es": ...}.
        if not str(value.get("en", "") if isinstance(value, dict) else value).strip():
            fail(problems, where, f"manifest.json needs a {key}" + (" in English" if isinstance(value, dict) else ""))
    if m.get("api") not in pages.CLIENT:
        fail(problems, where, f"api must be one of {', '.join(map(str, pages.CLIENT))} (KoHs API)")
    main = m.get("main", "main.rhai")
    if not os.path.isfile(os.path.join(path, main)):
        fail(problems, where, f"its script {main} is missing")
    for opt in m.get("options", []):
        if not ID.match(str(opt.get("id", ""))):
            fail(problems, where, f"option {opt.get('id')!r}: ids are a-z, 0-9 and _")
        kind = opt.get("type")
        if kind is not None and kind not in KINDS:
            fail(problems, where, f"option {opt.get('id')}: type must be toggle, choice, slider, number, color or key")
    total, count = 0, 0
    for base, _, files in os.walk(path):
        for name in files:
            count += 1
            total += os.path.getsize(os.path.join(base, name))
    if total > MAX_TOTAL or count > MAX_FILES:
        fail(problems, where, f"{count} files, {total // 1024} KiB: the client takes 256 files and 4 MB at most")
    return m


def main():
    problems, ids = [], {}
    folders = sorted(f for f in os.listdir(os.path.join(ROOT, "mods")) if os.path.isdir(os.path.join(ROOT, "mods", f)))
    manifests = {f: check_mod(f, problems, ids) for f in folders}
    try:
        with open(os.path.join(ROOT, "index.json"), encoding="utf-8") as f:
            index = json.load(f)
    except (OSError, ValueError) as e:
        problems.append(f"index.json does not read ({e}): run tools/build-index.py")
        index = {"mods": []}
    listed = {e.get("source"): e for e in index.get("mods", [])}
    if len(listed) != len(index.get("mods", [])) or set(listed) != {f"mods/{f}" for f in folders}:
        problems.append("index.json does not list the mods of mods/ and nothing else, once each: run tools/build-index.py")
    for name in sorted(os.listdir(os.path.join(ROOT, "packs"))):
        if name.removesuffix(".kohsmod") not in folders:
            problems.append(f"packs/{name} is the pack of no mod here")
    for name in sorted(os.listdir(os.path.join(ROOT, "m"))) if os.path.isdir(os.path.join(ROOT, "m")) else []:
        if name not in folders:
            problems.append(f"m/{name} is the page of no mod here: run tools/build-index.py")
    for folder, m in manifests.items():
        entry = listed.get(f"mods/{folder}")
        if not entry or not m:
            problems.append(f"mods/{folder} is not in index.json: run tools/build-index.py")
            continue
        if entry.get("version") != m.get("version") or entry.get("id") != m.get("id"):
            problems.append(f"index.json is out of date for mods/{folder}: run tools/build-index.py")
        notes, pictures, wrong = changes.read(folder)
        problems += wrong
        if "en" not in notes:
            problems.append(f"changes/{folder}/CHANGELOG.md is missing: what the player reads before they update")
        elif f"## {m.get('version')}" not in open(os.path.join(ROOT, "changes", folder, "CHANGELOG.md"), encoding="utf-8").read():
            problems.append(f"changes/{folder}/CHANGELOG.md has no part for {m.get('version')} (a heading: ## {m.get('version')})")
        if not wrong and (entry.get("notes", {}) != notes or entry.get("pictures", []) != pictures):
            problems.append(f"index.json is out of date for changes/{folder}: run tools/build-index.py")
        # Its page on the website.
        page, links, wrong = pages.read(folder, m)
        problems += wrong
        old = [key for key, value in pages.facts(folder, m, page, links).items() if entry.get(key) != value]
        if not wrong and old:
            problems.append(f"index.json is out of date for {folder} ({', '.join(old)}): run tools/build-index.py")
        try:
            with open(os.path.join(ROOT, "m", folder, "index.html"), encoding="utf-8", newline="") as f:
                there = f.read()
        except OSError:
            there = None
        if not wrong and (entry.get("page") != page or there != pages.written(folder, m, page)):
            problems.append(f"m/{folder}/ or index.json is out of date for its page: run tools/build-index.py")
        # What players get is the pack: it has to be what is reviewed here, byte for byte, and what the list says of it.
        where = f"packs/{folder}.kohsmod"
        try:
            data, inside = packs.read(os.path.join(ROOT, where))
            source = packs.files_of(os.path.join(ROOT, "mods", folder))
            if inside != source:
                other = sorted(n for n in inside.keys() | source.keys() if inside.get(n) != source.get(n))
                problems.append(f"{where} is not what mods/{folder} holds ({', '.join(other)}): run tools/build-index.py")
            said = {"file": where, "size": len(data), "sha256": hashlib.sha256(data).hexdigest(), "content": packs.content(source), "api": m.get("api")}
            wrong = [key for key, value in said.items() if entry.get(key) != value]
            if wrong:
                problems.append(f"index.json does not say what {where} is ({', '.join(wrong)}): run tools/build-index.py")
        except (OSError, ValueError) as e:
            problems.append(f"{where}: {e}")
    for line in problems:
        print("problem:", line)
    print(f"{len(folders)} mods checked, {len(problems)} problems")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
