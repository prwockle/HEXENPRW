# Split-screen on one PC

**In `HEXENPRW Launcher` press *Play Split-Screen***, choose the number of players (2 to 4) and each player's class and name, then *Start Game*. It opens one UZDoom window per player, joins them in one co-op game,
takes their frames off and tiles them over the screen. The game starts where a new game starts (Everwinter Village).

| Players | Layout |
|---|---|
| 2 | side by side |
| 3 | two on top, one along the bottom |
| 4 | 2 x 2 |

UZDoom has no real split-screen: every window is a normal co-op player.

## Quitting

**Quit the game in player 1's window** (Esc, Quit Game) and the other windows close with it. If anything is left running, double-click `launchers\Local Killswitch.bat`. Another player who quits alone just leaves the game and the others carry on.

## Settings and sound

* **Player 1 plays with your normal settings**: a fresh copy of your normal UZDoom settings at every start, so change keys and options in the normal game.
* Players 2 to 4 have a settings file of their own, made from yours the first time.
* **Music plays in player 1's window only.** `-MusicAll` gives every window its music.

## Game controllers

* Player 1 uses keyboard and mouse; players 2 to 4 use Xbox-type (XInput) controllers in slots 0, 1 and 2. Change that with `-Pads`, for example `-Pads 0,1,-1,-1` to give player 1 a controller as well.
* `.\tools\pads.ps1 -Watch 20` shows which slot each controller is in.
* PlayStation controllers need DS4Windows or Steam Input.
* A click of the left stick opens the Hexen Prwockle menu (equipment window, shape menu, RPG stats).

## From a command line

```
.\tools\local4.ps1 -Players 3 -Class Fighter,Cleric,Mage -Map MAP02     a class per player (without -Class every window opens its own class menu in the game)
.\tools\local4.ps1 -Pads -1,0,1,2                                       controllers: player 1 none, players 2 to 4 slots 0, 1, 2 (the default)
.\tools\local4.ps1 -KeepTaskbar                                         tile only the area above the taskbar
.\tools\local4.ps1 -Frame                                               keep the window frames
.\tools\local4.ps1 -MusicAll                                            music in every window
.\tools\local4.ps1 -Fps 40                                              cap each window's frame rate (default 60)
```

## Logs

Every window writes its console to `local4\logs\p1.log` to `p4.log`. Send those files with a problem report.
