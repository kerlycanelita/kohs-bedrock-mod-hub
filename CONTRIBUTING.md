# Sharing a mod

1. **Make it** with the [KoHs API](https://kerlycanelita.github.io/kohs-bedrock/api.html) and play it
   from your own mods folder (`%LOCALAPPDATA%\KoHs Bedrock\mods`).
2. **Fork** this repository and put your mod's folder in `mods/` (its `manifest.json`, its script and
   its sounds and pictures, nothing else). The folder's name is your mod's name in lowercase, with
   dashes.
3. **Say what it brings** in `changes/<the same folder>/CHANGELOG.md` (see below).
4. **Give it a page** on [the website](https://kerlycanelita.github.io/kohs-bedrock-mod-hub/), in that
   same folder of `changes/` (see below).
5. **Pack it and list it**: `py -3 tools/build-index.py` packs every mod into `packs/`, writes
   `index.json` and makes the page.
6. **Check it**: `py -3 tools/check.py` must say `0 problems`. The pull request runs the same check.
7. **Add it to the table** in `README.md` and open the pull request, saying what the mod does and how
   you tested it.

## What a mod here must be

- **KoHs API 1 or 2**, or 3 for KoHs Bedrock 0.9.0 and newer, with `id`, `name`, `version`, `author` and
  `description` in its manifest. Its `id` is unique in this hub (3 to 40 of `a-z`, `0-9` and `_`).
- **Fair**: nothing that aims, clicks, moves, places, attacks or acts for the player, and nothing that
  sends what the player does anywhere. The API has no such calls; a mod that looks for a way around
  that is closed.
- **Honest**: it does what its description says and nothing more; options say what they change.
- **Readable at every size**: try its page in a small window and in a big one; no word cut, no word
  over another.
- **Yours**: your own code and sounds, or ones you have the right to share (say whose they are).
- **Light**: within the client's limits (256 files, 4 MB, 2 MB a sound).

## Its page

All of it goes in `changes/<folder>/`, and all of it can be left out:

- `page.json`: `{"tags": ["hud"], "color": "#ffd24a", "github": "your-account", "links": {"discord":
  "https://discord.gg/..."}}`. Up to four tags, of
  `crystals`, `combat`, `inventory`, `hud`, `effects`, `sound`, `utility` and `example`; the colour its
  page takes, not a dark one; and your GitHub account: the page shows your picture, your name, your
  bio and the links of your profile, as GitHub says them that day. `links` is for anything else of yours:
  `website`, `discord`, `youtube`, `tiktok`, `modrinth` or `donate`, each an `https` address. The website
  and the client show them as buttons.
- `ABOUT.md`, and `ABOUT.es.md` in Spanish: what it does and how it is used, in Markdown like the notes.
  Links go to `https` only.
- `icon.png`: square, 512 pixels at most. Without it, the page shows the `icon.png` of your mod.
- A `clip.mp4` beside a `clip.gif` that your words show: the website plays it in the GIF's place, 8 MB
  at most.

The page also lists your mod's options by itself, from its manifest.

## What the client shows of it

Players find it on the website and in the launcher, and from KoHs Bedrock 0.9.0 on in the game too: K menu,
MODS, **FIND MODS**. What they see comes from `index.json`, the list that `tools/build-index.py` writes: your
mod's name, its icon, who made it, its version and its day, its description, what it needs, and its links.
**INSTALL** brings the pack to their mods folder.

`index.json` is public, for whoever wants to read it from a program:
`https://raw.githubusercontent.com/kerlycanelita/kohs-bedrock-mod-hub/main/index.json`. For each mod:

| Field | What it is |
| --- | --- |
| `id`, `name`, `version`, `author` | as in its manifest |
| `description`, `description_es` | in English, and in Spanish if it has it |
| `needs` | `api`, the KoHs API it was written for, and `client`, the first KoHs Bedrock that has it |
| `minecraft` | the versions of Minecraft it is played on |
| `links` | `page`, `source`, `github` and whatever its maker adds |
| `icon`, `pictures`, `notes`, `file` | files of this repository, each with its size and its SHA-256 |
| `page` | its tags, its colour, the day of its last version and the language of its script |

## Updating your mod

Change its files, raise its `version`, write what changed, run `tools/build-index.py` and
`tools/check.py`, and open a pull request.

Every player who has your mod sees **UPDATE** on its card, and pressing it opens what you wrote in
`changes/<folder>/`:

- `CHANGELOG.md` in English, and `CHANGELOG.es.md` in Spanish if you can. Each version goes under a
  heading of its own, the newest first: `## 1.1 (2026-12-22)`. A player reads only the versions after
  the one they have.
- It is Markdown: headings, lists (and boxes to tick), **bold**, *italics*, ~~struck~~, `code`, quotes,
  rules and pictures. A link shows its words only.
- Pictures go in the same folder and are shown with `![what it is](picture.gif)`: PNG (not
  interlaced), JPEG or GIF, moving ones too. **5 MB each at most**, 2048 pixels on a side, 16 for each
  mod.

The mod starts again in place with the player's options and what it had saved. If the new one does
not start, the one they had goes on: try it on the version before yours.
