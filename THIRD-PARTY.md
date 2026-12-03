# What is in this package, what is not, and why

This is an inventory, not legal advice. Where it says *no terms found*, that means: nothing found in the files or on the authors' public pages states that the work may be redistributed, so it is not shipped and you supply it yourself.

## 1. Not included: you supply these (see `upstream\README.txt`)

| What | Author / owner | Why it is not in the package |
|---|---|---|
| `woc_v7.0.1HexHer.pk3` Wrath of Cronos 7.0.1 | Thetis (original), ElPoder36 (version 7) | no licence or redistribution terms found; the mod also contains art and sound from commercial games |
| `CultofDespairWOC4.1.pk3` Cult of Despair 4.1 for WoC 7 | Onox792 (campaign), ElPoder36 (WoC 7 version) | its `CREDITS.txt` credits many sources and states no redistribution terms |
| `HEXEN.WAD`, `HERETIC.WAD`, `DOOM2.WAD` | Raven Software / id Software (their current rights holders) | commercial game data; never redistributable |
| `ANW.pk3` A New World | ArgonianLord | no terms found |
| `realmsofcronos.pk3` Realms of Cronos | whirledtsar and eight other authors | its credits file lists material from Heretic, Hexen II, Quake, Shadowcaster, Blood and others and states no terms |
| `shadowsofcronos.wad` Shadows of Cronos ("Shadows of Chronos", Kaiser, 2014) | Kaiser | its idgames text file asks that the contents not be used "as a base for modification or reuse" without the authors' permission. The setup does not touch it unless you pass `-IncludeShadows` |
| the built `dist\*.pk3` files | | they are the merged contents of the above |
| the UZDoom release (`uzdoom.exe` and the packs around it) | the UZDoom / GZDoom / ZDoom authors | the engine is GPL, but its release also contains packs its own licence notes call "based on copyrighted game content and subject to some restrictions", and the game needs one of them to start, so the engine is taken from the official release you download |

## 2. Included: Prwockle's own work (MIT licence)

Released under the MIT licence (see `LICENSE`), with one exception: the voice recordings are **not** under it (all rights reserved; they are here so the mod can play them).

| What | Where |
|---|---|
| The Shapeshifter class, the character screen, the equipment window, the shop window, the campaign chain, other changes of the mod, key bindings, cvars, the menu screens | `overlay\zscript\woccod\` (except the files in section 3), `overlay\KEYCONF.woccod`, `CVARINFO.woccod`, `MENUDEF.woccod`, `TEXTURES.woccod`, `TRNSLATE.woccod`, `ZSCRIPT.woccod`, `SNDINFO.woccod`, `SHAPEFP.txt`, `SHAPEWEAPONS.txt`, `Graphics\M_SBOX.png` |
| The build system and the co-op launchers | `build.ps1`, `setup.ps1`, `tools\`, `launchers\` |
| Documentation | `README.md`, `docs\`, `CREDITS.md`, this file |
| **Voice recordings** | `voice\*.ogg` (Prwockle's own recordings; all rights reserved) |

## 3. Included, but derived from the base mods: the permission of their authors is not documented

These are needed for the mod to build, so they are in the package, but they contain or are generated from the base mods' own code or text. They remain their authors' work and are **not** covered by the MIT licence. Attempts were made to contact the authors. **Any of these files will be removed at its author's request:** write to perrowack@pm.me or open an issue.

* **Edited copies of 20 files of Wrath of Cronos / Cult of Despair** in `overlay\`: `DECORATE.txt`, `GAMEINFO.txt`, `MAPINFO`, `MENUDEF.txt`, `ZscriptProyects\SpotZs.zs`, `Decorate.dir\Decoration\Decorations`, `Decorate.dir\Decoration\NPCs` and thirteen `Decorate.dir\Monster\*.txt` files.
* **`overlay\MAPINFO.cod`**: an edited copy of Cult of Despair's map definitions.
* **Generated from Wrath of Cronos' own data:** `overlay\zscript\woccod\char\CharDataGen.zs`, `overlay\zscript\woccod\shop\ShopDataGen.zs` and `overlay\zscript\woccod\shape\ShapeFormsGen.zs`.
* **`voice\`:** the recordings are Prwockle's performance, but the words are mostly the dialogue of Cult of Despair (by Onox792).

## 4. Credits

See `CREDITS.md`.
