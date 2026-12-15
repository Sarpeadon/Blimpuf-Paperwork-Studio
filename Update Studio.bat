@echo off
rem Double-click to apply the newest Blimpuf-Paperwork-Studio*.zip from Downloads,
rem then rebuild the game data from the Blimpuf repo.
rem How this works: "powershell ... -File" runs the script. %~dp0 is the folder this .bat file
rem is in, so the script is found even when the window starts somewhere else. %* passes on
rem anything typed after the .bat name, for example:  "Update Studio.bat" -SkipSync
rem "pause" keeps the window open at the end so you can read the messages.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Update-Studio.ps1" %*
pause
