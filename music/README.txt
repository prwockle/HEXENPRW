OPTIONAL MUSIC (this package contains none)

Audio files you put here (.mp3 .ogg .flac .wav) are levelled to the loudness of the game's own music tracks by build.ps1 and packed into the asset pack as Music/<NAME>.wav.

Everwinter Village (the first village) has no music in this package: its original track was taken out. A file called VILLAGE1 (VILLAGE1.mp3 ...) becomes its music: that is the name the
map's own script asks for (setmusic("VILLAGE1") when the map opens), and build.ps1 also changes the map's "music" line in MAPINFO.cod to it.

  .\build.ps1 -Mode Code      the map line
  .\build.ps1 -Mode Assets    the music itself (a minute or so)

Use music you have the right to use.
