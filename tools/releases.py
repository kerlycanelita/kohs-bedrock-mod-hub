"""Each version of each mod as a release of this repository, `<folder>-<version>`, with its pack: GitHub counts how many times it
is downloaded, and the website's button brings it from there (until then, from packs/, uncounted). Run it after approving a
mod or a new version of one, once it is on the main branch:

    py -3 tools/releases.py            says which ones are missing, and puts them up
    py -3 tools/releases.py --count    how many times each one was downloaded

Needs `gh`, signed in with leave to write here.
"""
import json
import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
REPO = "kerlycanelita/kohs-bedrock-mod-hub"


def gh(*args, text=None):
    return subprocess.run(["gh", *args], check=True, capture_output=True, text=True, encoding="utf-8", input=text).stdout


def notes(folder, version):
    """What the changelog says of that version, for the release's own page: its pictures are not beside it there."""
    with open(os.path.join(ROOT, "changes", folder, "CHANGELOG.md"), encoding="utf-8") as f:
        part = re.search(r"^##\s+" + re.escape(version) + r"\b[^\n]*\n(.*?)(?=^##\s|\Z)", f.read(), re.M | re.S)
    return re.sub(r"!\[[^\]]*\]\([^)]*\)\n*", "", part.group(1)).strip() if part else ""


def main():
    there = {r["tag_name"]: r for r in json.loads(gh("api", f"repos/{REPO}/releases?per_page=100"))}
    if sys.argv[1:] == ["--count"]:
        for tag, r in sorted(there.items()):
            print(f"{tag:<36} {sum(a['download_count'] for a in r['assets']):>6}  since {r['published_at'][:10]}")
        return 0
    with open(os.path.join(ROOT, "index.json"), encoding="utf-8") as f:
        mods = json.load(f)["mods"]
    head = subprocess.run(["git", "-C", ROOT, "status", "--porcelain"], capture_output=True, text=True).stdout.strip()
    ahead = subprocess.run(["git", "-C", ROOT, "rev-list", "--count", "origin/main..HEAD"], capture_output=True, text=True).stdout.strip()
    if head or ahead != "0":
        print("Something here is not on GitHub yet: push it first, so that what is put up is what was approved.")
        return 1
    missing = [m for m in mods if f"{m['source'].split('/')[1]}-{m['version']}" not in there]
    for m in missing:
        folder = m["source"].split("/")[1]
        tag = f"{folder}-{m['version']}"
        said = f"{notes(folder, m['version'])}\n\nHow to put it in: https://kerlycanelita.github.io/kohs-bedrock-mod-hub/m/{folder}/\n\nSHA-256: `{m['sha256']}`\n".strip() + "\n"
        gh("release", "create", tag, os.path.join(ROOT, m["file"]), "--repo", REPO, "--target", "main", "--title", f"{m['name']} {m['version']}", "--notes-file", "-", text=said)
        print(f"{tag}: up")
    if not missing:
        print("Every version is up.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
