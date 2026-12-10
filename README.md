# KoHs Bedrock Mod Hub

Mods for **KoHs Bedrock**, the KoHs client for Minecraft Bedrock (Windows, 1.26.52). Each mod is a
small script in [Rhai](https://rhai.rs) written against the **KoHs API 1**: it reads the game,
draws on the HUD or on its own page of the K menu, and changes what the API lets it change. Players
download a `.kohsmod` here; makers share theirs here.

## Get a mod

1. Download its `.kohsmod` from [`packs/`](packs).
2. Put it in your mods folder: `%LOCALAPPDATA%\KoHs Bedrock\mods`. The KoHs Bedrock launcher opens
   it for you: **Mods → Carpeta de mods**.
3. Switch it on in the launcher (**Mods**) or in the game (press **K**, then **MODS**). Its options
   are there too.

| Mod | Version | Author | What it does |
| --- | --- | --- | --- |
| [KoHs Crystal Tweaks](mods/kohs-crystal-tweaks) | 1.0 | KoHs | The End crystal your way: the colour of its three layers, its glow and the sound of its explosion, with no resource pack. |
| [KoHs Inventory Tweaks](mods/kohs-inventory-tweaks) | 1.2 | KoHs | The inventory and containers your way: their size, the colour of their panels and slots, and a plaque with their name, at once. |
| [FPS & Totems](mods/fps-totems) | 1.0 | KoHs | An FPS counter and your totems in a corner: the example mod of the KoHs API. |

The full list, with each file's size and SHA-256, is [`index.json`](index.json).

## Make a mod

Everything the API offers, the manifest, the sandbox rules and a worked example are on the
documentation site: **[kerlycanelita.github.io/kohs-bedrock-mods](https://kerlycanelita.github.io/kohs-bedrock-mods/)**.

## Share yours

Send a pull request with your mod's folder in `mods/`: see [CONTRIBUTING.md](CONTRIBUTING.md). Every
mod is read by a person before it goes in.

## Fair play

KoHs mods never play for the player. The API has no way to aim, click, move, place or attack, and a
mod that tries to get around that is not accepted. Mods change what the player sees and hears, never
what the server receives.

## Rights

Each mod belongs to its author, who sets its terms in its folder. KoHs's own mods here are free to
play; ask before you publish a changed copy of one.
