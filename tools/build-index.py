"""Packs every mod in mods/ into packs/<folder>.kohsmod and writes index.json: the list the KoHs Bedrock client reads to
tell a player that a mod of theirs has a newer version, what changed in it (changes/<folder>/) and where it is. The website
shows that same list, and here its page of each mod is written too (m/<folder>/). Run it after adding or changing a mod:

    py -3 tools/build-index.py
"""
import hashlib
import json
import os
import shutil
import subprocess
import sys

import changes
import packs
import pages

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MODS = os.path.join(ROOT, "mods")
PACKS = os.path.join(ROOT, "packs")


def words(value, lang):
    return value.get(lang, "") if isinstance(value, dict) else (value if lang == "en" else "")


def main():
    os.makedirs(PACKS, exist_ok=True)
    entries, problems, written = [], [], {}
    for folder in sorted(os.listdir(MODS)):
        source = os.path.join(MODS, folder)
        if not os.path.isdir(source):
            continue
        with open(os.path.join(source, "manifest.json"), encoding="utf-8-sig") as f:
            manifest = json.load(f)
        pack = os.path.join(PACKS, folder + ".kohsmod")
        # Always made again from what is reviewed: whatever pack was there is not looked at.
        done = subprocess.run([sys.executable, os.path.join(ROOT, "tools", "pack-mod.py"), source, PACKS], capture_output=True, text=True)
        if done.returncode != 0:
            print(done.stdout, done.stderr)
            return 1
        data, inside = packs.read(pack)
        if inside != packs.files_of(source):
            print(f"{pack}: it is not what mods/{folder} holds")
            return 1
        notes, pictures, wrong = changes.read(folder)
        problems += wrong
        page, links, wrong = pages.read(folder, manifest)
        problems += wrong
        written[folder] = pages.written(folder, manifest, page)
        description = manifest.get("description", "")
        entry = {
            "id": manifest["id"],
            "name": manifest.get("name", manifest["id"]),
            "version": manifest.get("version", ""),
            "author": manifest.get("author", ""),
            "description": words(description, "en"),
            "api": manifest.get("api", 1),
            "source": f"mods/{folder}",
            "file": f"packs/{folder}.kohsmod",
            "size": len(data),
            "sha256": hashlib.sha256(data).hexdigest(),
            "content": packs.content(inside),
        }
        if words(description, "es"):
            entry["description_es"] = words(description, "es")
        if notes:
            entry["notes"] = notes
        if pictures:
            entry["pictures"] = pictures
        entry.update(pages.facts(folder, manifest, page, links))
        entry["page"] = page
        entries.append(entry)
        print(f"{folder}: {manifest['id']} {manifest.get('version', '')} ({len(data) // 1024} KiB), notes in {', '.join(notes) or 'no language'}, {len(pictures)} pictures")
    for line in problems:
        print("problem:", line)
    if problems:
        return 1
    with open(os.path.join(ROOT, "index.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump({"format": 1, "mods": entries}, f, ensure_ascii=False, indent=2)
        f.write("\n")
    shutil.rmtree(os.path.join(ROOT, "m"), ignore_errors=True)
    for folder, text in written.items():
        os.makedirs(os.path.join(ROOT, "m", folder))
        with open(os.path.join(ROOT, "m", folder, "index.html"), "w", encoding="utf-8", newline="\n") as f:
            f.write(text)
    return 0


if __name__ == "__main__":
    sys.exit(main())
