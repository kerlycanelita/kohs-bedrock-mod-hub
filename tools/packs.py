"""A mod's pack and the files it is made from. What is reviewed is the folder in mods/; what players get is the pack: here is
what makes sure that they are one and the same. Used by build-index.py and check.py; nothing to install.
"""
import hashlib
import os
import struct
import zipfile
import zlib


def files_of(source):
    """The files of a mod's folder, by name."""
    out = {}
    for base, dirs, names in os.walk(source):
        dirs[:] = [d for d in dirs if not d.startswith(".")]
        for name in names:
            if not name.startswith(".") and not name.endswith(".kohsmod"):
                path = os.path.join(base, name)
                with open(path, "rb") as f:
                    out[os.path.relpath(path, source).replace(os.sep, "/")] = f.read()
    return out


def content(files):
    """What the files of a mod are, whatever they were packed in: the client works it out the same way
    (client/src/mods/mod.rs, `content`) and tells the player when theirs are others, even under the same version."""
    return hashlib.sha256(b"".join(name.encode() + b"\0" + hashlib.sha256(files[name]).digest() for name in sorted(files))).hexdigest()


def unpack(data):
    """The files of a pack, read strictly: one entry after another from the first byte to the last, each named once, the same
    in both of the zip's lists, with nothing before, between or after them that another reader could take for something
    else. Raises ValueError with what is wrong."""
    if len(data) < 22 or data[-22:-18] != b"PK\x05\x06":
        raise ValueError("it does not end as a plain zip does (is there a comment, or something after it?)")
    disk, start, here, total, size, offset, comment = struct.unpack("<HHHHIIH", data[-18:])
    if (disk, start, comment) != (0, 0, 0) or here != total or offset + size + 22 != len(data):
        raise ValueError("its list of files is not where a plain zip has it")
    out, at, entry = {}, 0, offset
    for _ in range(total):
        head = data[entry:entry + 46]
        if len(head) < 46 or head[:4] != b"PK\x01\x02":
            raise ValueError("its list of files is broken")
        flags, method = struct.unpack("<HH", head[8:12])
        crc, packed, whole, n, extra, words = struct.unpack("<IIIHHH", head[16:34])
        where = struct.unpack("<I", head[42:46])[0]
        name = data[entry + 46:entry + 46 + n]
        entry += 46 + n + extra + words
        local = data[at:at + 30]
        if where != at or len(local) < 30 or local[:4] != b"PK\x03\x04" or flags & ~0x800 or method not in (0, 8) or extra or words:
            raise ValueError(f"{name!r} is not laid out as tools/pack-mod.py does")
        if struct.unpack("<HHxxxxIIIHH", local[6:30]) != (flags, method, crc, packed, whole, n, 0) or data[at + 30:at + 30 + n] != name:
            raise ValueError(f"{name!r} is told in two ways")
        body = data[at + 30 + n:at + 30 + n + packed]
        at += 30 + n + packed
        text = name.decode("utf-8")
        if text in out or text.endswith("/") or "\\" in text or text.startswith("/") or ".." in text.split("/"):
            raise ValueError(f"{text}: twice, or not the name of a file")
        if method == 8:
            unpacker = zlib.decompressobj(-15)
            body = unpacker.decompress(body, whole + 1)
            if not unpacker.eof or unpacker.unused_data:
                raise ValueError(f"{text}: there is something after it")
        if len(body) != whole or zlib.crc32(body) != crc:
            raise ValueError(f"{text} is damaged")
        out[text] = body
    if at != offset or entry != offset + size:
        raise ValueError("there is something between its files and its list")
    return out


def read(path):
    """The bytes of a pack and its files."""
    with open(path, "rb") as f:
        data = f.read()
    return data, unpack(data)


if __name__ == "__main__":
    # The checks, checked: a plain one is read, and each way of hiding something in one is refused.
    import io

    def made(names, comment=b""):
        out = io.BytesIO()
        with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
            for name, body in names:
                z.writestr(zipfile.ZipInfo(name), body, zipfile.ZIP_DEFLATED)
            z.comment = comment
        return out.getvalue()

    import warnings

    warnings.simplefilter("ignore")
    good = made([("manifest.json", b"{}"), ("main.luau", b"x" * 500)])
    assert unpack(good) == {"manifest.json": b"{}", "main.luau": b"x" * 500}
    second = good.index(b"PK\x03\x04", 4)
    renamed = bytearray(good)
    renamed[second + 30:second + 34] = b"evil"
    for bad in (made([("a", b"1"), ("a", b"2")]), made([("a", b"1")], b"hello"), b"junk" + good, good + b"junk", good[:second] + b"junk" + good[second:], bytes(renamed), made([("a/", b"")]), made([("../a", b"1")]), good[:-1], b""):
        try:
            unpack(bad)
        except ValueError:
            continue
        raise SystemExit("one that hides something was read")
    print("the checks hold")
