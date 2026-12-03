@echo off
rem First-time setup of Hexen Prwockle: see README.md. Builds the playable mod from the original files you put into upstream\.
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0setup.ps1" %*
echo.
pause
