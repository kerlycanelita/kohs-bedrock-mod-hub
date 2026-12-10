"""Packs every mod in mods/ into packs/<folder>.kohsmod and writes index.json, the list the KoHs Bedrock
launcher and this repo's README show. Run it after adding or changing a mod:

    py -3 tools/build-index.py
"""
import hashlib
import json
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MODS = os.path.join(ROOT, "mods")
PACKS = os.path.join(ROOT, "packs")


def main():
    os.makedirs(PACKS, exist_ok=True)
    entries = []
    for folder in sorted(os.listdir(MODS)):
        source = os.path.join(MODS, folder)
        if not os.path.isdir(source):
            continue
        with open(os.path.join(source, "manifest.json"), encoding="utf-8-sig") as f:
            manifest = json.load(f)
        done = subprocess.run([sys.executable, os.path.join(ROOT, "tools", "pack-mod.py"), source, PACKS], capture_output=True, text=True)
        if done.returncode != 0:
            print(done.stdout, done.stderr)
            return 1
        pack = os.path.join(PACKS, folder + ".kohsmod")
        with open(pack, "rb") as f:
            data = f.read()
        entries.append({
            "id": manifest["id"],
            "name": manifest.get("name", manifest["id"]),
            "version": manifest.get("version", ""),
            "author": manifest.get("author", ""),
            "description": manifest.get("description", ""),
            "api": manifest.get("api", 1),
            "source": f"mods/{folder}",
            "file": f"packs/{folder}.kohsmod",
            "size": len(data),
            "sha256": hashlib.sha256(data).hexdigest(),
        })
        print(f"{folder}: {manifest['id']} {manifest.get('version', '')} ({len(data) // 1024} KiB)")
    with open(os.path.join(ROOT, "index.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump({"format": 1, "mods": entries}, f, ensure_ascii=False, indent=2)
        f.write("\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
