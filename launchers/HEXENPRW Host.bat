@echo off
rem Host a co-op game over the network: asks how many players and your class, shows this PC's address for the others.
rem Everyone must run the SAME uzdoom folder and the SAME mod files in dist\ (copy the whole folder). The port is UDP 5029: allow uzdoom.exe through the Windows firewall when asked.
for %%I in ("%~dp0..") do set "ROOT=%%~fI\"
powershell -NoProfile -ExecutionPolicy Bypass -File "%ROOT%tools\play.ps1" -Mode Host
