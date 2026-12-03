@echo off
rem Local co-op on ONE PC: asks how many players and each player's class, then opens 2-4 UZDoom windows, borderless and tiled over the screen like split-screen.
rem (UZDoom has no real split-screen: every window is a normal co-op player.)  See docs\LOCAL4.md.
rem To close everything: quit the game in the HOST window (player 1): Esc, Quit Game. The question window hides itself once the game windows are up.
for %%I in ("%~dp0..") do set "ROOT=%%~fI\"
start "" powershell -NoProfile -ExecutionPolicy Bypass -File "%ROOT%tools\local4.ps1" -Ask %*
exit
