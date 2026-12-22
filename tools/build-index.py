"""Packs every mod in mods/ into packs/<folder>.kohsmod and writes index.json: the list the KoHs Bedrock client reads to
tell a player that a mod of theirs has a newer version, what changed in it (changes/<folder>/) and where it is. Run it
after adding or changing a mod:

    py -3 tools/build-index.py
"""
import hashlib
import json
import os
import subprocess
import sys
import zipfile

import changes

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MODS = os.path.join(ROOT, "mods")
PACKS = os.path.join(ROOT, "packs")


def files_of(source):
    out = {}
    for base, dirs, names in os.walk(source):
        dirs[:] = [d for d in dirs if not d.startswith(".")]
        for name in names:
            if not name.startswith(".") and not name.endswith(".kohsmod"):
                path = os.path.join(base, name)
                with open(path, "rb") as f:
                    out[os.path.relpath(path, source).replace(os.sep, "/")] = f.read()
    return out


def packed(pack):
    """The files a pack holds; nothing for what is no pack."""
    try:
        with zipfile.ZipFile(pack) as z:
            return {n: z.read(n) for n in z.namelist() if not n.endswith("/")}
    except (OSError, zipfile.BadZipFile):
        return {}


def content(files):
    """What the files of a mod are, whatever they were packed in: the client works it out the same way
    (client/src/mods/mod.rs, `content`) and tells the player when theirs are others, even under the same version."""
    return hashlib.sha256(b"".join(name.encode() + b"\0" + hashlib.sha256(files[name]).digest() for name in sorted(files))).hexdigest()


def words(value, lang):
    return value.get(lang, "") if isinstance(value, dict) else (value if lang == "en" else "")


def main():
    os.makedirs(PACKS, exist_ok=True)
    entries, problems = [], []
    for folder in sorted(os.listdir(MODS)):
        source = os.path.join(MODS, folder)
        if not os.path.isdir(source):
            continue
        with open(os.path.join(source, "manifest.json"), encoding="utf-8-sig") as f:
            manifest = json.load(f)
        pack = os.path.join(PACKS, folder + ".kohsmod")
        # A pack that already holds these very files stays as it is.
        kept = packed(pack) == files_of(source)
        if not kept:
            done = subprocess.run([sys.executable, os.path.join(ROOT, "tools", "pack-mod.py"), source, PACKS], capture_output=True, text=True)
            if done.returncode != 0:
                print(done.stdout, done.stderr)
                return 1
        with open(pack, "rb") as f:
            data = f.read()
        notes, pictures, wrong = changes.read(folder)
        problems += wrong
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
            "content": content(packed(pack)),
        }
        if words(description, "es"):
            entry["description_es"] = words(description, "es")
        if notes:
            entry["notes"] = notes
        if pictures:
            entry["pictures"] = pictures
        entries.append(entry)
        print(f"{folder}: {manifest['id']} {manifest.get('version', '')} ({len(data) // 1024} KiB{', as it was' if kept else ''}), notes in {', '.join(notes) or 'no language'}, {len(pictures)} pictures")
    for line in problems:
        print("problem:", line)
    if problems:
        return 1
    with open(os.path.join(ROOT, "index.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump({"format": 1, "mods": entries}, f, ensure_ascii=False, indent=2)
        f.write("\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
