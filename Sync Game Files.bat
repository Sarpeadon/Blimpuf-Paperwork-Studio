@echo off
rem Double-click to build blimpuf-assets.js and the shareable copy.
rem The first run downloads only the game files listed in game-files.txt from GitHub (Git must
rem be installed). Later runs reuse them, and download again if that list changes.
rem To download again anyway, run Sync-BlimpufAssets.ps1 with -Refresh.
rem To read a local copy of the repo instead, add:  -Repo "C:\path\to\repo"
rem How this works: "powershell ... -File" runs the script. %~dp0 is the folder this .bat file
rem is in, so the script is found even when the window starts somewhere else. %* passes on
rem anything typed after the .bat name, for example:  "Sync Game Files.bat" -Refresh
rem "pause" keeps the window open at the end so you can read the messages.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Sync-BlimpufAssets.ps1" %*
echo.
pause
