"""What changed in each mod, as the client shows it before it updates one: `changes/<folder>/CHANGELOG.md` (and
`CHANGELOG.es.md` in Spanish) with the pictures they show. Used by build-index.py and check.py; nothing to install.
"""
import hashlib
import os
import re
import struct

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
NOTES = {"en": "CHANGELOG.md", "es": "CHANGELOG.es.md"}
MOST_TEXT = 128 << 10
MOST_PICTURE = 5 << 20
MOST_PICTURES = 16
MOST_SIDE = 2048
NAME = re.compile(r"^[A-Za-z0-9_-][A-Za-z0-9_.-]*$")
SHOWN = re.compile(r"!\[[^\]]*\]\(\s*<?([^)\s>]+)|<img[^>]*?\bsrc\s*=\s*[\"']?([^\"'\s>]+)", re.I)


def size_of(data):
    """How wide and tall a PNG, a GIF or a JPEG is; words for anything else."""
    if data[:8] == b"\x89PNG\r\n\x1a\n" and data[12:16] == b"IHDR":
        if data[28] != 0:
            return "it is interlaced: save it without interlacing"
        return struct.unpack(">II", data[16:24])
    if data[:6] in (b"GIF87a", b"GIF89a"):
        return struct.unpack("<HH", data[6:10])
    if data[:3] == b"\xff\xd8\xff":
        at = 2
        while at + 9 < len(data):
            if data[at] != 0xFF:
                break
            kind = data[at + 1]
            if kind in (0xC0, 0xC1, 0xC2):
                height, width = struct.unpack(">HH", data[at + 5:at + 9])
                return width, height
            if 0xC3 <= kind <= 0xCF and kind not in (0xC4, 0xC8, 0xCC):
                return "it is a kind of JPEG the client does not read: save it as a PNG"
            at += 1 if kind == 0xFF else 2 + struct.unpack(">H", data[at + 2:at + 4])[0]
        return "it is a damaged JPEG"
    return "it is not a PNG, a JPEG or a GIF"


def piece(path):
    with open(os.path.join(ROOT, path), "rb") as f:
        data = f.read()
    return data, {"file": path, "size": len(data), "sha256": hashlib.sha256(data).hexdigest()}


def read(folder, names=NOTES):
    """The notes and the pictures of a mod for index.json, and what is wrong with them. (`pages` reads its description so too.)"""
    base = f"changes/{folder}"
    notes, pictures, problems = {}, {}, []
    for lang, name in names.items():
        path = f"{base}/{name}"
        if not os.path.isfile(os.path.join(ROOT, path)):
            continue
        data, entry = piece(path)
        if len(data) > MOST_TEXT:
            problems.append(f"{path}: {len(data) // 1024} KiB; the client reads {MOST_TEXT // 1024}")
            continue
        try:
            text = data.decode("utf-8")
        except UnicodeDecodeError:
            problems.append(f"{path}: save it as UTF-8")
            continue
        notes[lang] = entry
        for found in SHOWN.finditer(text):
            shown = (found.group(1) or found.group(2)).removeprefix("./")
            if shown in pictures:
                continue
            where = f"{path}: picture {shown}"
            if not NAME.match(shown):
                problems.append(f"{where}: a picture is a file beside the notes, named with letters, digits, dots and dashes")
                continue
            file = f"{base}/{shown}"
            if not os.path.isfile(os.path.join(ROOT, file)):
                problems.append(f"{where} is not in {base}/")
                continue
            data, entry = piece(file)
            size = size_of(data)
            if isinstance(size, str):
                problems.append(f"{where}: {size}")
            elif len(data) > MOST_PICTURE:
                problems.append(f"{where}: {len(data) / (1 << 20):.1f} MB; the most is 5")
            elif max(size) > MOST_SIDE or min(size) < 1:
                problems.append(f"{where}: {size[0]}x{size[1]}; the most is {MOST_SIDE} on a side")
            else:
                pictures[shown] = {**entry, "width": size[0], "height": size[1]}
    if len(pictures) > MOST_PICTURES:
        problems.append(f"{base}: {len(pictures)} pictures; the most is {MOST_PICTURES}")
    return notes, list(pictures.values()), problems
