# Credits

This mod is built on the work of a lot of people. Nothing here would exist without them.

**The mod itself (Hexen: Wrath of Cronos V7 + Cult of Despair V4, the Prwockle Mod)** was made by **Prwockle**, built off of the base mods listed below (Wrath of Cronos V7 and Cult of Despair V4).
What **Prwockle** made on top of them: the **Shapeshifter** class (its 75 shapes, three skill trees, shape menu and rules), the **equipment screen**, the **character UI** (stats, skills, path and alchemy on one screen), the **shop window**,
the **level pack transitions** that chain the campaigns one after another (Cult of Despair, A New World, Shadows of Cronos, Realms of Cronos) and the work of adapting those packs to follow each other, the hidden secrets, the **voice acting**,
the **launcher** and the local and network co-op tools, the combined build, and **other modifications** to the base mods (the main ones are described in the README).
The original files in `upstream\` are never touched: all of it is carried on top of the base mods, which are the work of the people in the next table.

### The mods it is made of

| What | By | Notes |
|---|---|---|
| **Wrath of Cronos** (the RPG overhaul of Hexen: classes, skills, items, monsters, alchemy, the shop) | **Thetis** (the original developer; some forum posts and Cult of Despair's own credits spell the name "Tethis") | the original mod (community posts give 3.1.4 as the last version Thetis released) |
| **Wrath of Cronos 7.0.1** (the updated version of Wrath of Cronos that this mod uses: `woc_v7.0.1HexHer.pk3`) | **ElPoder36** | the version everything here is built on |
| **Cult of Despair** (the campaign: 31 maps, Everwinter Village to the Wasteland and the Dark Patriarchs) | **Onox792** | made by Onox792; needs Wrath of Cronos; see its own credits below |
| **Cult of Despair 4.1 for Wrath of Cronos 7** (the version this mod uses: `CultofDespairWOC4.1.pk3`) | **ElPoder36** | the version of Cult of Despair this mod is built on, adapted to the updated Wrath of Cronos |

Cult of Despair's own credits file says: z0k (mapping some areas, especially Map01); phobosdm256 (extra help and advice); Tethis (for making WoC); Realm667 (sprites and textures); Not Jabba, 129thVisplane and NeuralStunner (extra textures);
NeoWorm (extra sprites); Ettingrinder (extra sprites and textures); Darkstar Archangel (inspired the boss arena of the Swamp Temple); Mehnrues (sprites taken from the Empire Revolt mod); the Freedoom project (extra sprites);
Seidolon (Snake Familiar sprites); Ichor and TravyB (extra sprites and textures); Kinsie (sprites taken from the MetaDoom mod).

### The campaigns that follow Cult of Despair (the campaign chain)

| Pack | By | Notes |
|---|---|---|
| **A New World v1.0A** ("HeXen: A New World", ANW; 8 maps, "Cronos: Sentinel Island" and the Vardorzal maps) | **ArgonianLord** | |
| **Shadows of Cronos** (the six-map Hexen hub published as "Shadows of Chronos", `kaiser_28.wad`, 2014) | **Kaiser** | see the note below |
| **Realms of Cronos v1** (a 10-map community hub) | **ArgonianLord**, **Dynamite Kaitorn**, **Gokuma**, **Lippeth**, **mty**, **Neoworm**, **Razumen**, **Shadesmaster** and **whirledtsar** | who made which map is listed below |

Realms of Cronos' maps (the author of each is written in its own MAPINFO): the title map, *Ruins of Kchar* and *Arcanum Labs* by **whirledtsar**; *The Alchemist's Castle* and *The City of Metzlicasa* by **ArgonianLord**; *Castle Klattacus 2.0* by **Dynamite Kaitorn**;
*Fire Temple* and *Sunken Village* by **ShadesMaster**; *Path of Hei'an* by **mty**; *Guillotine of the Gods* by **Gokuma**; *Felstoy Abbey* by **Razumen**.
Its credits file adds: Monsters: the Acolyte by ArgonianLord (voice from Take No Prisoners, sounds from Heretic), the Lava Golem by Ben2k9/Virtue (Heretic lava balls, Mageslayer sounds), the Piranha (sprite from Mars 3D, sounds from Heretic II, code by whirledtsar),
the Scimitar by Neoworm (sprite) with Mageslayer sounds, the Wolfman from Shadowcaster (extra death sprites by Jazzmaster). Props: angel and lion statues, Olmec heads, palm and snowy trees by Necrodome; the anvil from Daggerfall; banners, bust, corpse and log variants,
swamp fern and tree variants by Ettingrinder; bone pile, decanter, globe and hourglass from Shadowcaster; candle and quill by NotJabba; crystal ball from Blood; dragon, panda and other models by MTY; frog by zrrion the insect; gargoyle statue and hanging plant by Morladim;
hanging brazier from Powerslave and Gothic (edited); hay and pitchfork by Neoworm; mummy from Serpent's Wake (hervoheebo); pharaoh statue from an unreleased Hellraiser game (Magnet Interactive); serpent torch by Captain Toenail. Puzzle items: alchemic keys, ruby key and Chinese keys by Neoworm,
Korax idol by Ettingrinder, the others from Hexen 2. Textures: FORESTOP by Mikolah; GUILLNEW and GUILLMES by Gokuma; MARBSTU3 from Quake; SANDSTN2 from Hexen 2 / Baker's Legacy (edited); VINESZ by Zrrion the Insect; ZGRASS from Quake (Dissolution of Eternity); title font by Ichor.
Music: casa4 and meso3 from Hexen 2, the rest by Lippeth.

These packs were adapted so that they can follow Cult of Despair (maps renamed and re-numbered, clashing class names dropped, links and endings rewired; the base game always wins any clash). The authors' art, sounds and maps are theirs.
*Note on Shadows of Cronos:* its idgames text file asks that its contents not be used "as a base for modification or reuse" without the authors' permission. Adapting it to join the campaign chain is a modification of that kind. It is not in this package; the setup only uses a copy you supply, and only when you pass `-IncludeShadows`.

### The games

* **Hidden secrets** are built from your own `HERETIC.WAD` (**Raven Software / id Software**) and `DOOM2.WAD` (**id Software**). The game files are not part of this package: you supply your own copy.
* **Hexen** itself (the game this all runs on; you need your own `HEXEN.WAD`): **Raven Software / id Software**.

### Music

Everwinter Village's original track was taken out. See `music\README.txt` to give it music of your own.

### The engine

**UZDoom** 5.0.3 (a continuation of GZDoom, under the GPL; its licence files are in `uzdoom\licenses.zip`), built on **GZDoom** (Christoph "Graf Zahl" Oelckers and contributors), **ZDoom** (Randy Heit and contributors) and the Doom source code released by **id Software**.

### What is not listed

Wrath of Cronos itself uses art, sounds and ideas from many games and community resources (Heretic, Doom, Strife, Hexen II, Quake, Realm667...). Its own files do not carry a list of them, so this one cannot give it; if you know it, please say.
