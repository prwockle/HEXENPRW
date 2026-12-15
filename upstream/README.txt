Put the original files here. They are never modified: the build only reads them.

(The ready-to-play download from the Releases page already has the two REQUIRED mod files in this folder; add HEXEN.WAD and run Setup.bat. This list is for everyone who builds from the
source code on GitHub, where this folder starts empty.)

REQUIRED
  woc_v7.0.1HexHer.pk3                   110,445,013 bytes   (Wrath of Cronos 7.0.1: Thetis, ElPoder36)
      https://www.moddb.com/mods/wrath-of-cronos-hard-unofficial-version/downloads/cultofdespairwoc41
      SHA-256 DD393075A2B83137639F2EA834074431C9BFCDCCF1A01668B49EDBE4EADFBDDB
  CultofDespairWOC4.1.pk3                244,387,398 bytes   (Cult of Despair 4.1 for WoC 7: Onox792, ElPoder36)
      https://www.moddb.com/mods/wrath-of-cronos-hard-unofficial-version/downloads/cultofdespairwoc41
      SHA-256 68F97D8D10555BC5BA7452867470DBFE68A3E096B1B03E40016382C585B3750D
  HEXEN.WAD                               20,083,672 bytes   (Hexen: from your own copy of the game)
      SHA-256 F74B857076B3FFE2597D0E05BDECC687496E6E8A9582D7A47DB681E0E78E4001

THE ENGINE (nothing to do: the setup downloads it)
  Windows-UZDoom-Release-x86_64.zip       29,337,585 bytes   (UZDoom 5.0.3, the official release)
      https://github.com/UZDoom/UZDoom/releases/tag/5.0.3
      SHA-256 3A41131845415BC4BB5474F8DE301A77736BD858E2AB489926325A2675E8263F
  The setup downloads this file from that page and checks the SHA-256. If you have no internet connection on that PC, or prefer to download it yourself,
  put the zip here (leave it zipped) before you run Setup.bat; Setup.bat -NoDownload never downloads anything.

OPTIONAL
  ANW.pk3                                 75,581,731 bytes   (A New World v1.0A: ArgonianLord)
      https://www.moddb.com/games/hexen/addons/a-new-world-v10a
      SHA-256 BEA43FD1B03C013157B3DDD9565164A1D4E9890E33294E7B6AFD68E6D8224ABA
  realmsofcronos.pk3                      31,090,001 bytes   (Realms of Cronos v1)
      https://www.moddb.com/games/hexen/addons/realms-of-cronos
      SHA-256 14A22C09C1BB9607EA416B9EEC8B274AC24C0CBF2A5B70DF6632ABF1DD6CB065
  shadowsofcronos.wad                      3,375,074 bytes   (Shadows of Cronos; a file called kaiser_28.wad is taken too)
      https://www.doomworld.com/idgames/levels/hexen/j-l/kaiser_28
      SHA-256 EDB21A0980DCB2872050B1AB71A28024934C3041E59587318F2A322AED75711D
      used only with  Setup.bat -IncludeShadows : see THIRD-PARTY.md
  HERETIC.WAD                             14,189,976 bytes   (your own copy: shareware or full)
      SHA-256 12541F82E1D326B456B89411F8C54B895E775A611580F66B78558E898B2EAAFA
  DOOM2.WAD                               14,943,400 bytes   (your own copy)
      SHA-256 5E701C806A8D3A03700F7FEF97B7AD62D0AED50FD240DFAC26CDF39AC3D0A8D5

These are the versions the mod was built and tested with. Another version may work or may not: setup.ps1 compares the checksums and warns, then carries on.
To check a file yourself:  Get-FileHash .\upstream\woc_v7.0.1HexHer.pk3
