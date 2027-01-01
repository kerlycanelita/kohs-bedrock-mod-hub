"""What the website says of a mod besides its pack, all of it in `changes/<folder>/` and none of it needed:

- `page.json`: its tags (`TAGS`), the colour its page takes, who made it on GitHub, whose picture, words and links the page
  asks GitHub for, and other places of theirs (`LINKS`): {"tags": ["effects"], "color": "#ff4f70", "github": "kerlycanelita",
  "links": {"discord": "https://discord.gg/..."}}
- `ABOUT.md`, and `ABOUT.es.md` in Spanish: what it is, with pictures as in the notes
- `icon.png`: its icon, square; without it, the `icon.png` of the mod itself
- `<name>.mp4` beside a `<name>.gif`: the site plays the film in the GIF's place

And the page it makes of them: `m/<folder>/index.html`, `site/mod.html` with the words a chat shows for a link to it. Used by
build-index.py and check.py; nothing to install.
"""
import html
import json
import os
import re

import changes

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SITE = "https://kerlycanelita.github.io/kohs-bedrock-mod-hub/"
TAGS = ["crystals", "combat", "inventory", "hud", "effects", "sound", "utility", "example"]
ABOUT = {"en": "ABOUT.md", "es": "ABOUT.es.md"}
MOST_FILM = 8 << 20
REPO = "https://github.com/kerlycanelita/kohs-bedrock-mod-hub"
# What a mod may lead to besides its page, its source and its maker's GitHub, by name.
LINKS = ["website", "discord", "youtube", "tiktok", "modrinth", "donate"]
# The first KoHs Bedrock that has each KoHs API (of the ones that anybody can still have), and the versions of Minecraft the client plays.
CLIENT = {1: "0.4.3", 2: "0.4.3", 3: "0.9.0"}
# (The client of 26.60 is 0.8.0 still, which has API 2: take the exception in `facts` out when its last one is.)
MINECRAFT = ["26.70", "26.60"]


def good_link(url):
    """An address the client opens: https, a name with a dot, and nothing that is not in a plain address."""
    return isinstance(url, str) and len(url) <= 200 and re.fullmatch(r"https://[a-z0-9-]+(\.[a-z0-9-]+)+(/[A-Za-z0-9._~/?=&%+@-]*)?", url) is not None


def facts(folder, manifest, page, links):
    """What the client's window of mods tells of one before it is installed: what it needs, where it leads and its icon, with its size and its SHA-256."""
    import hashlib

    api = manifest.get("api", 1)
    out = {"needs": {"api": api, "client": CLIENT.get(api, "")}, "minecraft": [v for v in MINECRAFT if (v, api) != ("26.60", 3)],
           "links": {"page": f"{SITE}m/{folder}/", "source": f"{REPO}/tree/main/mods/{folder}"}}
    if page.get("github"):
        out["links"]["github"] = f"https://github.com/{page['github']}"
    out["links"].update(links)
    if page.get("icon"):
        with open(os.path.join(ROOT, page["icon"]), "rb") as f:
            data = f.read()
        out["icon"] = {"file": page["icon"], "size": len(data), "sha256": hashlib.sha256(data).hexdigest()}
    return out


def bright(color):
    """How light a colour is, from 0 to 1: on the site's dark, one under 0.12 is not seen."""
    part = [int(color[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    r, g, b = (p / 12.92 if p <= 0.04045 else ((p + 0.055) / 1.055) ** 2.4 for p in part)
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def words(value, lang):
    return value.get(lang, "") if isinstance(value, dict) else (value if lang == "en" else "")


def read(folder, manifest):
    """The mod's `page` for index.json, its links, and what is wrong with it."""
    base, page, problems = f"changes/{folder}", {}, []
    at = os.path.join(ROOT, base)
    try:
        with open(os.path.join(at, "page.json"), encoding="utf-8-sig") as f:
            said = json.load(f)
    except FileNotFoundError:
        said = {}
    except (OSError, ValueError) as e:
        said = {}
        problems.append(f"{base}/page.json does not read ({e})")
    tags, color = said.get("tags", []), said.get("color")
    if not isinstance(tags, list) or len(tags) > 4 or any(t not in TAGS for t in tags):
        problems.append(f"{base}/page.json: up to four tags of {', '.join(TAGS)}")
    elif tags:
        page["tags"] = tags
    if color is not None:
        if not isinstance(color, str) or not re.fullmatch(r"#[0-9a-fA-F]{6}", color):
            problems.append(f"{base}/page.json: a colour is written #rrggbb")
        elif bright(color) < 0.12:
            problems.append(f"{base}/page.json: {color} is too dark for the site: choose a lighter one")
        else:
            page["color"] = color.lower()
    links = said.get("links", {})
    if not isinstance(links, dict) or any(k not in LINKS or not good_link(v) for k, v in links.items()):
        problems.append(f"{base}/page.json: links are of {', '.join(LINKS)}, each an https address")
        links = {}
    who = said.get("github")
    if who is not None:
        if isinstance(who, str) and re.fullmatch(r"[A-Za-z0-9](?:[A-Za-z0-9-]{0,37}[A-Za-z0-9])?", who):
            page["github"] = who
        else:
            problems.append(f"{base}/page.json: github is the name of an account there")
    for path in (f"{base}/icon.png", f"mods/{folder}/{manifest.get('icon', 'icon.png')}"):
        if os.path.isfile(os.path.join(ROOT, path)):
            data, _ = changes.piece(path)
            size = changes.size_of(data)
            if isinstance(size, str) or size[0] != size[1] or size[0] > 512 or len(data) > 256 << 10:
                problems.append(f"{path}: an icon is a square PNG, 512 pixels a side and 256 KB at most")
            else:
                page["icon"] = path
            break
    about, seen, wrong = changes.read(folder, ABOUT)
    problems += wrong
    if about:
        page["about"] = {lang: piece["file"] for lang, piece in about.items()}
    _, noted, _ = changes.read(folder)
    shown = [p["file"] for p in seen + noted]
    films = sorted({p[:-4] + ".mp4" for p in shown if p.endswith(".gif") and os.path.isfile(os.path.join(ROOT, p[:-4] + ".mp4"))})
    for film in films:
        if os.path.getsize(os.path.join(ROOT, film)) > MOST_FILM:
            problems.append(f"{film}: {MOST_FILM >> 20} MB at most")
    if films:
        page["films"] = films
    still = [p for p in shown if not p.endswith((".gif", ".es.png", ".es.jpg"))]
    if still:
        page["picture"] = still[0]
    try:
        with open(os.path.join(at, "CHANGELOG.md"), encoding="utf-8") as f:
            dated = re.search(r"^##\s+" + re.escape(str(manifest.get("version", ""))) + r"\s*\((\d{4}-\d\d-\d\d)\)", f.read(), re.M)
        if dated:
            page["updated"] = dated.group(1)
    except OSError:
        pass
    page["script"] = "Luau" if str(manifest.get("main", "main.rhai")).endswith((".luau", ".lua")) else "Rhai"
    return page, links, problems


def written(folder, manifest, page):
    """The mod's own page, whole."""
    with open(os.path.join(ROOT, "site", "mod.html"), encoding="utf-8") as f:
        text = f.read()
    picture = page.get("picture")
    size = changes.size_of(changes.piece(picture)[0]) if picture else (1200, 630)
    say = {
        "FOLDER": folder,
        "NAME": str(manifest.get("name", folder)),
        "ABOUT": words(manifest.get("description", ""), "en"),
        "URL": f"{SITE}m/{folder}/",
        "PICTURE": SITE + (picture or "site/img/share.jpg"),
        "WIDE": str(size[0]),
        "TALL": str(size[1]),
        "COLOR": page.get("color", "#b056ff"),
    }
    return re.sub(r"\{\{([A-Z]+)\}\}", lambda m: html.escape(say[m.group(1)], quote=True), text)
