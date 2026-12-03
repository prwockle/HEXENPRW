@echo off
rem Hexen: Wrath of Cronos V7 + Cult of Despair V4 (Prwockle Mod), single player (the game's own menu: New Game, class...).
for %%I in ("%~dp0..") do set "ROOT=%%~fI\"
powershell -NoProfile -ExecutionPolicy Bypass -File "%ROOT%tools\play.ps1" -Mode Single
