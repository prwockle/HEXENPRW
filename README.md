# ***<img src="screenshots/banner.png">***

# ***HEXEN PRWOCKLE v1.1***

### ***WRATH OF CRONOS V7 + CULT OF DESPAIR V4***

A mod pack for Hexen that combines the RPG overhaul Wrath of Cronos with the Cult of Despair campaign and builds on both: a new Shapeshifter class, mouse-friendly game screens, voiced NPCs, and co-op that is easy to start - **online** OR **split-screen on one PC**.



For UZDoom 5.0.3 on Windows.



***\_\_\_\_\_FEATURE OVERVIEW***

*<img src="screenshots/gif1.gif"><img src="screenshots/gif2.gif"><img src="screenshots/gif3.gif">*

* **The Shapeshifter** - A new class with the ability to learn the shape of every creature you kill (75 shapes). Fight fire with fire!
* **Mouse-friendly character progression menus** - stats, skill tree, specialisation path, alchemy and equipment, replacing Wrath of Cronos' keyboard-only text menus.
* **Equipment menu** - your character, 8 armour slots, 2 accessory slots and your bag.
* **Shop windows** - merchants open a proper shop with tabs, item pictures, one-click buying and selling.
* **Easy co-op** - the HEXENPRW Launcher starts single player, split-screen (2 to 4 players on one PC, borderless windows tiled over your screen, one Xbox-type controller each for players 2 to 4) and online co-op (host or join, up to 8 players). Pick your class and name in the launcher, or pick *Choose in game* and decide once the game is running: until you have, the others see you as a glowing green bolt.
* **More content** - Cult of Despair has no ending of its own, so after its final fight, the host is asked whether to continue into *A New World*, then *Shadows of Cronos*, then *Realms of Cronos* (see Features from other mods). Your character, equipment and levels come along; campaigns you have not installed are skipped.
* **Voiced NPCs** - recorded voices for the villagers of Everwinter Village, the merchants, and the soldier, monk and Arabelle of the Merchant Cave. Villagers now have names of their own. (voices can be toggled off)
* **Extra options** - Infinite Lives (**on** by default), Monster Infighting (**on**), Randomize Enemies (off), Choose your class in multiplayer mid-game.
* **Hidden secrets** - for those who own the right games (see Features from other mods).
* **Fixes to the base mods** - WoC \& CoD originally had various issues with multiplayer: A start-up crash, serious co-op desyncs, and on-screen message spam. These are fixed.



***\_\_\_\_\_SHAPESHIFTER***

*<img src="screenshots/shapeshifter.png">*

You start as a small, unarmed human who knows one shape, the Ettin. Land the killing blow on a creature to learn its shape - 75 in all, from Cult of Despair's monsters to chickens, pigs and sheep - and take any shape you know from the shape menu. A shape has its creature's size, toughness, resistances, attacks and voice (some special attacks are simplified), tinted with your player colour. Ranged and magic attacks cost mana (blue, green, or the yellow Magick bar); with none left you can only melee.



**You cannot die when shapeshifted -** A deadly blow tears it off instead: you are human again at half health, untouchable for a moment, and cannot shift for 30 seconds. Only your human form can die.



Three skill trees of its own (Shape Mastery to Shape Intensity, Method Acting to One Of Us, Inner Strength to Unobtrusive). More in [docs/SHAPESHIFTER.md](docs/SHAPESHIFTER.md).



**Controls**

|**V**|open the shape menu (Human is its first entry)|
|-|-|
|**Attack / Alt-attack**|the shape's two attacks (bind Alt-attack under Options, Customize Controls, if you have not)|
|**C**|the character screen: stats and skill trees|
|**I**|the equipment page|
|**Left stick click** (controller)|the Hexen Prwockle menu: shapes, equipment, stats, class, next campaign|



***\_\_\_\_\_INSTALL / HOW TO PLAY***

Download the latest release (the .zip) and unzip it somewhere you can write to (not *Program Files*). It already holds ElPoder36's Wrath of Cronos 7.0.1 and Cult of Despair 4.1 in its /upstream folder, included unchanged with his permission. A one-time setup builds the playable mod from them on your PC. Your original files are only read, never changed.



To play this mod, you only need to add:

1. Your own legal copy of HEXEN.WAD, placed in the /upstream folder

Then run **Setup.bat** (once; it takes a few minutes, and it downloads the [UZDoom 5.0.3](https://github.com/UZDoom/UZDoom/releases/tag/5.0.3) engine for you and checks it), then just run the **HEXENPRW Launcher** to play!

If you downloaded the source code from GitHub instead of the release, the /upstream folder starts empty: [upstream/README.txt](upstream/README.txt) lists the files to put there, including ElPoder36's [CultofDespairWOC4.1.pk3](https://www.moddb.com/mods/wrath-of-cronos-hard-unofficial-version/downloads/cultofdespairwoc41) and [woc\_v7.0.1HexHer.pk3](https://www.moddb.com/mods/wrath-of-cronos-hard-unofficial-version/downloads/cultofdespairwoc41).

If Windows warns you about running a downloaded script, every script is in this repository for you to read. Windows only.



The launcher's buttons:

* **Play Singleplayer** - starts the game; choose *New Game* and your class as usual.
* **Play Split-Screen** - 2-4 players on one PC; pick each player's class and name. Player 1 uses keyboard and mouse, players 2-4 use Xbox-type controllers (PlayStation controllers need DS4Windows or Steam Input). Quit from player 1's window to close them all, or use `launchers\Local Killswitch.bat` ([details](docs/LOCAL4.md)).
* **Host Online Co-Op** - up to 8 players; pick the number of players, your class and name. Your address is shown for the others.
* **Join Online Co-Op** - type the host's address, pick your class and name.



For online co-op everyone needs the same version of this mod (and, if you added campaign packs, the same ones). The game uses UDP port 5029: allow it through your firewall, and for play over the internet the host also needs it forwarded.



***\_\_\_\_\_FEATURES FROM OTHER MODS***

Add these to /upstream **before you run Setup.bat** and HEXEN PRWOCKLE will hook in new features.



|ArgonianLord's [ANW.pk3](https://www.moddb.com/games/hexen/addons/a-new-world-v10a)|Extra levels after the end of the Cult of Despair campaign: *A New World*|
|-|-|
|Kaiser's [shadowsofcronos.wad](https://www.doomworld.com/idgames/levels/hexen/j-l/kaiser_28) (aka kaiser\_28.wad)|Extra levels after the end of *A New World*: *Shadows of Cronos*. Run `Setup.bat -IncludeShadows` to use it, because its author asks that it not be modified without permission|
|RoC team's [realmsofcronos.pk3](https://www.moddb.com/games/hexen/addons/realms-of-cronos)|Extra levels after the end of *Shadows of Cronos* (or of *A New World*, if Shadows is not installed): *Realms of Cronos*|
|Raven Software's HERETIC.WAD|Hidden secrets to be found!|
|id Software's DOOM2.WAD|More hidden secrets to be found!|



The campaigns were adapted so that they load and connect. Please report anything that is broken.



***\_\_\_\_\_CREDITS / SPECIAL THANKS***

This mod is based off of the incredible efforts of Thetis, who made the original Wrath of Cronos mod, Onox792, who made the Cult of Despair campaign, and ElPoder36, who continues to update WoC constantly and created the CoDWoC merge pack.



Also: ArgonianLord (*A New World*, and part of *Realms of Cronos*), Kaiser (*Shadows of Cronos*), Dynamite Kaitorn, Gokuma, Lippeth, mty, Neoworm, Razumen, Shadesmaster and whirledtsar (*Realms of Cronos*), Raven Software and id Software (Hexen, Heretic, Doom II), and the authors of UZDoom, GZDoom and ZDoom. The full list is in [CREDITS.md](CREDITS.md).



This mod was made by prwockle with AI assistance.

https://github.com/prwockle/HEXENPRW



To discuss this mod, report bugs, or make suggestions for new features, DM me on Discord!

https://discord.com/users/103656897713807360



***\_\_\_\_\_LICENSE***

The code, tools, launcher and documentation written for this mod pack are released under the [MIT licence](LICENSE). Not covered by it: the voice recordings in /voice (all rights reserved; they are here so the mod can play them) and everything that comes from Wrath of Cronos and Cult of Despair: the two files in /upstream (included unchanged in the release zip) and the few files edited or generated from them, which remain their authors' work ([THIRD-PARTY.md](THIRD-PARTY.md) lists them).

ElPoder36 has given this project the green light. **Any file will be removed at its author's request.** Write to perrowack@pm.me for any reason!

