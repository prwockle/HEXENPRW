# What is in this package, what is not, and why

This is an inventory, not legal advice. Where it says *no terms found*, that means: nothing found in the files or on the authors' public pages states that the work may be redistributed, so it is not shipped and you supply it yourself. The exception is section 2: two files that their maintainer allowed us to include.

## 1. Not included: you supply these (see `upstream\README.txt`)

| What | Author / owner | Why it is not in the package |
|---|---|---|
| `HEXEN.WAD`, `HERETIC.WAD`, `DOOM2.WAD` | Raven Software / id Software (their current rights holders) | commercial game data; never redistributable |
| `ANW.pk3` A New World | ArgonianLord | no terms found |
| `realmsofcronos.pk3` Realms of Cronos | whirledtsar and eight other authors | its credits file lists material from Heretic, Hexen II, Quake, Shadowcaster, Blood and others and states no terms |
| `shadowsofcronos.wad` Shadows of Cronos ("Shadows of Chronos", Kaiser, 2014) | Kaiser | its idgames text file asks that the contents not be used "as a base for modification or reuse" without the authors' permission. The setup does not touch it unless you pass `-IncludeShadows` |
| the built `dist\*.pk3` files | | they are the merged contents of the mod files and the packs above |
| the UZDoom release (`uzdoom.exe` and the packs around it) | the UZDoom / GZDoom / ZDoom authors | the engine is GPL, but its release also contains packs its own licence notes call "based on copyrighted game content and subject to some restrictions", and the game needs one of them to start, so the engine is not in the package: the setup downloads the official release from its GitHub page (and checks its SHA-256), or uses the zip you put into `upstream\` |

## 2. Included unchanged in the ready-to-play download (the zip of the release, not the source code on GitHub)

| What | Author / owner | Why it is in the zip |
|---|---|---|
| `upstream\woc_v7.0.1HexHer.pk3` Wrath of Cronos 7.0.1 | Thetis (original), ElPoder36 (version 7) | ElPoder36, who maintains these versions, told us they are freely distributable (apart from `HEXEN.WAD`) and suggested shipping them with the mod. The mod also contains art and sound from commercial games; his statement is what this inclusion rests on |
| `upstream\CultofDespairWOC4.1.pk3` Cult of Despair 4.1 for WoC 7 | Onox792 (campaign), ElPoder36 (WoC 7 version) | same; its own `CREDITS.txt` credits many sources |

These two files are copied unchanged (the release script checks their SHA-256), are **not** covered by the MIT licence and remain their authors' work. The setup only reads them. If an author asks for them to be taken out of the download, they will be: write to perrowack@pm.me or open an issue.

## 3. Included: Prwockle's own work (MIT licence)

Released under the MIT licence (see `LICENSE`), with one exception: the voice recordings are **not** under it (all rights reserved; they are here so the mod can play them).

| What | Where |
|---|---|
| The Shapeshifter class, the character screen, the equipment window, the shop window, the campaign chain, other changes of the mod, key bindings, cvars, the menu screens | `overlay\zscript\woccod\` (except the files in section 4), `overlay\KEYCONF.woccod`, `CVARINFO.woccod`, `MENUDEF.woccod`, `TEXTURES.woccod`, `TRNSLATE.woccod`, `ZSCRIPT.woccod`, `SNDINFO.woccod`, `SHAPEFP.txt`, `SHAPEWEAPONS.txt`, `Graphics\M_SBOX.png` |
| The build system and the co-op launchers | `build.ps1`, `setup.ps1`, `tools\`, `launchers\` |
| Documentation | `README.md`, `docs\`, `CREDITS.md`, this file |
| **Voice recordings** | `voice\*.ogg` (Prwockle's own recordings; all rights reserved) |

## 4. Included, but derived from the base mods

These are needed for the mod to build, so they are in the package, but they contain or are generated from the base mods' own code or text. They remain their authors' work and are **not** covered by the MIT licence. ElPoder36 has given this project the green light. **Any of these files will be removed at its author's request:** write to perrowack@pm.me or open an issue.

* **Edited copies of 20 files of Wrath of Cronos / Cult of Despair** in `overlay\`: `DECORATE.txt`, `GAMEINFO.txt`, `MAPINFO`, `MENUDEF.txt`, `ZscriptProyects\SpotZs.zs`, `Decorate.dir\Decoration\Decorations`, `Decorate.dir\Decoration\NPCs` and thirteen `Decorate.dir\Monster\*.txt` files.
* **`overlay\MAPINFO.cod`**: an edited copy of Cult of Despair's map definitions.
* **Generated from Wrath of Cronos' own data:** `overlay\zscript\woccod\char\CharDataGen.zs`, `overlay\zscript\woccod\shop\ShopDataGen.zs` and `overlay\zscript\woccod\shape\ShapeFormsGen.zs`.
* **`voice\`:** the recordings are Prwockle's performance, but the words are mostly the dialogue of Cult of Despair (by Onox792).

## 5. Credits

See `CREDITS.md`.
