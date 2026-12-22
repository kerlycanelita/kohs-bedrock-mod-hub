"""Packs a KoHs Bedrock mod folder into the .kohsmod the client loads: a zip with the mod's files at
its root (manifest.json, its script, its .ogg / .wav sounds), deflated, inside the client's limits
(4 MB unpacked, 256 files, 2 MB a sound).

usage: py -3 pack-mod.py <mod folder> [<folder for the .kohsmod>]
The .kohsmod takes the folder's name and goes next to the folder unless another is given; put it in
%LOCALAPPDATA%\\KoHs Bedrock\\mods to play it.
"""
import json
import os
import sys
import zipfile

MAX_TOTAL = 4 << 20
MAX_FILES = 256
MAX_SOUND = 2 << 20


def main():
    if len(sys.argv) not in (2, 3):
        print(__doc__)
        return 2
    source = os.path.normpath(sys.argv[1])
    target = sys.argv[2] if len(sys.argv) == 3 else os.path.dirname(os.path.abspath(source))
    try:
        with open(os.path.join(source, "manifest.json"), encoding="utf-8-sig") as f:
            manifest = json.load(f)
    except (OSError, ValueError) as e:
        print(f"{source}: no manifest.json the client can read ({e})")
        return 1
    script = manifest.get("main", "main.rhai")
    if not os.path.isfile(os.path.join(source, script)):
        print(f"{source}: the manifest names {script}, which is not there")
        return 1
    files = []
    for root, dirs, names in os.walk(source):
        dirs[:] = sorted(d for d in dirs if not d.startswith("."))
        for name in sorted(names):
            if name.startswith(".") or name.endswith(".kohsmod"):
                continue
            path = os.path.join(root, name)
            files.append((path, os.path.relpath(path, source).replace(os.sep, "/")))
    total = sum(os.path.getsize(path) for path, _ in files)
    if len(files) >= MAX_FILES or total > MAX_TOTAL:
        print(f"{source}: {len(files)} files, {total} bytes; the client takes under {MAX_FILES} files and {MAX_TOTAL} bytes")
        return 1
    for path, name in files:
        if name.lower().endswith((".ogg", ".wav")) and os.path.getsize(path) > MAX_SOUND:
            print(f"{name}: {os.path.getsize(path)} bytes; a sound may have {MAX_SOUND}")
            return 1
    os.makedirs(target, exist_ok=True)
    out = os.path.join(target, os.path.basename(source) + ".kohsmod")
    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
        for path, name in files:
            # No dates in it: the same files make the same pack.
            entry = zipfile.ZipInfo(name, date_time=(1980, 1, 1, 0, 0, 0))
            entry.compress_type = zipfile.ZIP_DEFLATED
            entry.external_attr = 0o644 << 16
            entry.create_system = 0
            with open(path, "rb") as f:
                z.writestr(entry, f.read(), compresslevel=9)
    print(f"{out}: {manifest.get('name', '?')} {manifest.get('version', '?')}, {len(files)} files, {total // 1024} KiB in {os.path.getsize(out) // 1024} KiB")
    return 0


if __name__ == "__main__":
    sys.exit(main())
