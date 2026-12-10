# Sharing a mod

1. **Make it** with the [KoHs API docs](https://kerlycanelita.github.io/kohs-bedrock-mods/) and play it
   from your own mods folder (`%LOCALAPPDATA%\KoHs Bedrock\mods`).
2. **Fork** this repository and put your mod's folder in `mods/` (its `manifest.json`, its script and
   its sounds, nothing else). The folder's name is your mod's name in lowercase, with dashes.
3. **Pack it and list it**: `py -3 tools/build-index.py` packs every mod into `packs/` and writes
   `index.json`.
4. **Check it**: `py -3 tools/check.py` must say `0 problems`. The pull request runs the same check.
5. **Add it to the table** in `README.md` and open the pull request, saying what the mod does and how
   you tested it.

## What a mod here must be

- **KoHs API 1**, with `id`, `name`, `version`, `author` and `description` in its manifest. Its `id`
  is unique in this hub (3 to 40 of `a-z`, `0-9` and `_`).
- **Fair**: nothing that aims, clicks, moves, places, attacks or acts for the player, and nothing that
  sends what the player does anywhere. The API has no such calls; a mod that looks for a way around
  that is closed.
- **Honest**: it does what its description says and nothing more; options say what they change.
- **Readable at every size**: try its page in a small window and in a big one; no word cut, no word
  over another.
- **Yours**: your own code and sounds, or ones you have the right to share (say whose they are).
- **Light**: within the client's limits (256 files, 4 MB, 2 MB a sound).

## Updating your mod

Change its files, raise its `version`, run `tools/build-index.py` and `tools/check.py`, and open a
pull request.
