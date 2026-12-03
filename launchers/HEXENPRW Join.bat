@echo off
rem Join a co-op game over the network: asks for the host's address and your class. Must use the same uzdoom folder and the same mod files in dist\ as the host.
for %%I in ("%~dp0..") do set "ROOT=%%~fI\"
powershell -NoProfile -ExecutionPolicy Bypass -File "%ROOT%tools\play.ps1" -Mode Join
