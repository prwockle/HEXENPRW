@echo off
rem Closes every window opened by "HEXENPRW Splitscreen" (in case quitting from the host window did not close them all).
for %%I in ("%~dp0..") do set "ROOT=%%~fI\"
if not exist "%ROOT%local4\pids.txt" (
  echo No local co-op game is recorded as running.
  pause
  exit /b
)
for /f "usebackq" %%p in ("%ROOT%local4\pids.txt") do taskkill /f /pid %%p >nul 2>&1
del "%ROOT%local4\pids.txt" >nul 2>&1
echo Closed.
