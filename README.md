# KoHs Bedrock Mod Hub

Mods for **[KoHs Bedrock](https://kerlycanelita.github.io/kohs-bedrock/)**, the KoHs client for
Minecraft Bedrock (Windows, 1.26.60). Each mod is a small script in [Rhai](https://rhai.rs) or
[Luau](https://luau.org) written against the **KoHs API 2**: it reads the game, draws on the HUD or
on its own page of the K menu, and changes what the API lets it change. Makers share theirs here,
players get them on **[the website](https://kerlycanelita.github.io/kohs-bedrock-mod-hub/)**, which
shows what is in this repository, and the client looks here to tell a player that a mod of theirs has
a newer version.

## Get a mod

1. Download it from [its page](https://kerlycanelita.github.io/kohs-bedrock-mod-hub/).
2. Put it in your mods folder: `%LOCALAPPDATA%\KoHs Bedrock\mods`. The KoHs Bedrock launcher opens
   it for you: **Mods → MODS FOLDER**.
3. Switch it on in the launcher (**Mods**) or in the game (press **K**, then **MODS**). Its options
   are there too.

When there is a newer version, the mod's card in the K menu says **UPDATE**. Press it to see what
changed, and if you accept it changes there and then: you stay in your server or your world. The
version you had is kept in the folder `previous`.

| Mod | Version | Author | What it does |
| --- | --- | --- | --- |
| [KoHs Crystal Tweaks](mods/kohs-crystal-tweaks) ([changes](changes/kohs-crystal-tweaks/CHANGELOG.md)) | 1.2 | KoHs | The end crystal your way: its three layers painted over the texture or solid, how it spins and floats, and the sound of its explosion, with no resource pack. |
| [KoHs Death Effects](mods/kohs-death-effects) ([changes](changes/kohs-death-effects/CHANGELOG.md)) | 0.5 | KoHs | The Java mod's Ragdoll: whoever dies leaves a loose body that flies the way they were hit, with their skin and armour. Experimental. |
| [KoHs Inventory Tweaks](mods/kohs-inventory-tweaks) ([changes](changes/kohs-inventory-tweaks/CHANGELOG.md)) | 1.3 | KoHs | The inventory and containers your way: their size, the colour painted over their panels and slots (never the items) and a plate with their name. |
| [FPS & Totems](mods/fps-totems) | 1.0 | KoHs | An FPS counter and your totems in a corner: the example mod of the KoHs API. |

The full list, with each file's size and SHA-256, is [`index.json`](index.json).

## Make a mod

Everything the API offers, in Rhai and in Luau, with the manifest, the limits and samples that run:
**[kerlycanelita.github.io/kohs-bedrock/api.html](https://kerlycanelita.github.io/kohs-bedrock/api.html)**.

## Share yours

Send a pull request with your mod's folder in `mods/`: see [CONTRIBUTING.md](CONTRIBUTING.md). Every
mod is read by a person before it goes in. Once it is in, the website shows it by itself, with a page
of its own.

## The website

It is this repository, served as it is: `index.html`, `site/` and a page for each mod in `m/`, which
`tools/build-index.py` writes. It reads `index.json`, the notes in `changes/`, and from GitHub how
many times each release was downloaded and the profile of who made it. After approving a mod or a
version, `tools/releases.py` puts it in a release, which is what counts its downloads. It is a beta,
on free hosting.

## Fair play

KoHs mods never play for the player. The API has no way to aim, click, move, place or attack, and a
mod that tries to get around that is not accepted. Mods change what the player sees and hears, never
what the server receives.

## Rights

Each mod belongs to its author, who sets its terms in its folder. KoHs's own mods here are free to
play; ask before you publish a changed copy of one.
