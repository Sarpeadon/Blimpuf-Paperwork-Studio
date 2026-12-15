<#
  Update-Studio.ps1
  Applies an update zip to this Blimpuf Paperwork Studio folder, then rebuilds the
  game data.

  Put this script in the Studio folder (next to Blimpuf-Paperwork-Studio.html) and run it, or
  double-click "Update Studio.bat".

  What it does:
    1. Finds the update: the newest Blimpuf-Paperwork-Studio*.zip in Downloads, or the zip or
       folder you pass with -Source.
    2. Copies in only the project files listed in $projectFiles below. Anything else in the zip
       is listed and skipped, so stray files never end up in the project (or on GitHub).
    3. Backs up every file it replaces to
       %LOCALAPPDATA%\BlimpufPaperworkStudio\backups\<date-time>\ (outside the project folder).
    4. Runs Sync-BlimpufAssets.ps1. It downloads only the game files listed in game-files.txt
       (plus the small extras that script describes) from GitHub into the game-source folder.
       It reuses them on later runs, so this step is quick, and downloads again by itself when
       game-files.txt changes. It then writes blimpuf-assets.js and
       share\Blimpuf-Paperwork-Studio.html. The whole repo is never downloaded. Git must be
       installed.

  Run from PowerShell:
    powershell -ExecutionPolicy Bypass -File ".\Update-Studio.ps1"
  Optional:
    -Source "C:\path\to\update.zip"    use a specific zip (or an unzipped folder)
    -Refresh                           download the game files again (when Blimpuf has changed)
    -Branch "blimpuf-dev"              use a different GitHub branch (default: blimpuf-live)
    -Repo   "C:\path\to\repo"          read a local copy of the repo instead of downloading
    -SkipSync                          copy the files but do not rebuild the game data

  Works in Windows PowerShell 5.1.
#>
# How to read this script, for anyone new to PowerShell:
#   $name                  a variable (a named value), for example $Source
#   Write-Host "..."       prints a message in the window
#   throw "..."            stops the script with that error message
#   -notcontains           "this list does not include"
#   @( ... )               always a list, even when there is only one item
#   @{ ... }               a lookup table: name -> value
#   `                      a backtick at the end of a line continues the command on the next line
# The settings below can be given on the command line, for example:
#   powershell -ExecutionPolicy Bypass -File ".\Update-Studio.ps1" -Source "C:\Temp\update.zip"
param(
    [string]$Source = '',

    # These are handed to Sync-BlimpufAssets.ps1. Leave them out to use its defaults.
    [string]$Repo = '',
    [string]$Branch = '',
    [switch]$Refresh,

    [switch]$SkipSync
)

# Stop at the first error instead of carrying on with half the files copied.
$ErrorActionPreference = 'Stop'

# The Studio folder is wherever this script is.
$studio = Split-Path -Parent $MyInvocation.MyCommand.Path

# Every file that belongs in the project. Only these are ever copied from an update.
# Add a name here when a new project file is introduced.
$projectFiles = @(
    'Blimpuf-Paperwork-Studio.html'
    'Sync-BlimpufAssets.ps1'
    'Sync Game Files.bat'
    'game-files.txt'
    'Update-Studio.ps1'
    'Update Studio.bat'
    'Pack-ForGitHub.ps1'
    'Pack for GitHub.bat'
    'Publish-ToGitHub.ps1'
    'Publish to GitHub.bat'
    'README.txt'
    'CHANGELOG.md'
    'test_charges.js'
    'test_text_effects.js'
    '.gitignore'
)


# ============================================================================================
# 1. Find the update
# ============================================================================================
if (-not $Source) {
    $downloads = Join-Path $env:USERPROFILE 'Downloads'
    # Finds every Blimpuf-Paperwork-Studio*.zip in Downloads, sorts them newest first, and takes the
    # first one.
    $newest = Get-ChildItem -LiteralPath $downloads -Filter 'Blimpuf-Paperwork-Studio*.zip' -File `
            -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTime -Descending |
        Select-Object -First 1
    if (-not $newest) {
        throw ("No Blimpuf-Paperwork-Studio*.zip found in $downloads. " +
               "Pass -Source with the path to the update.")
    }
    $Source = $newest.FullName
}
if (-not (Test-Path -LiteralPath $Source)) { throw "Update not found: $Source" }
Write-Host "Update: $Source" -ForegroundColor Cyan
Write-Host "Studio: $studio" -ForegroundColor Cyan

# A zip is unpacked to a temporary folder first; a folder is used as it is.
$tmp = $null
if ((Get-Item -LiteralPath $Source).PSIsContainer) {
    $from = $Source
} else {
    $tmp = Join-Path $env:TEMP ('bps_update_' + [guid]::NewGuid().ToString('N'))
    Expand-Archive -LiteralPath $Source -DestinationPath $tmp
    $from = $tmp
}


# ============================================================================================
# 2 and 3. Copy the project files, backing up anything replaced
# ============================================================================================
try {
    # The zip may hold the files at the top or inside one folder, so search all of it and
    # match by file name.
    $found = @(Get-ChildItem -LiteralPath $from -Recurse -File -Force)

    $stamp  = Get-Date -Format 'yyyy-MM-dd_HHmmss'
    $backup = Join-Path $env:LOCALAPPDATA "BlimpufPaperworkStudio\backups\$stamp"
    $copied = 0

    foreach ($file in $found) {
        if ($projectFiles -notcontains $file.Name) {
            Write-Host "  skipped (not a project file): $($file.Name)" -ForegroundColor DarkGray
            continue
        }

        $target = Join-Path $studio $file.Name

        # Same content already in place: nothing to do.
        # A hash is a fingerprint of a file's contents. If the new and old files have the same
        # fingerprint, they are identical, so there is nothing to copy.
        $newHash = (Get-FileHash -LiteralPath $file.FullName).Hash
        if ((Test-Path -LiteralPath $target) -and
            (Get-FileHash -LiteralPath $target).Hash -eq $newHash) {
            Write-Host "  unchanged: $($file.Name)"
            continue
        }

        if (Test-Path -LiteralPath $target) {
            New-Item -ItemType Directory -Force -Path $backup | Out-Null
            Copy-Item -LiteralPath $target -Destination $backup
            Write-Host "  updated:   $($file.Name)" -ForegroundColor Green
        } else {
            Write-Host "  added:     $($file.Name)" -ForegroundColor Green
        }
        Copy-Item -LiteralPath $file.FullName -Destination $target -Force
        $copied++
    }
}
finally {
    if ($tmp) { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
}

Write-Host ""
Write-Host "$copied file(s) copied into the Studio folder."
if (Test-Path -LiteralPath $backup) { Write-Host "Replaced files were backed up to: $backup" }


# ============================================================================================
# 4. Rebuild the game data
# ============================================================================================
if ($SkipSync) {
    Write-Host "Skipping the game data rebuild (-SkipSync)."
    return
}

$sync = Join-Path $studio 'Sync-BlimpufAssets.ps1'
if (-not (Test-Path -LiteralPath $sync)) {
    Write-Warning ("Sync-BlimpufAssets.ps1 is not in the Studio folder, " +
                   "so the game data was not rebuilt.")
    return
}
Write-Host ""
Write-Host "Rebuilding the game data ..." -ForegroundColor Cyan

# Only pass on the options that were given, so Sync-BlimpufAssets.ps1 keeps its own defaults.
# @syncArgs (with @ instead of $) hands every entry of this table to the sync script as a
# command-line option. Example: with -Branch blimpuf-dev given here, it runs the sync script as if
# you had typed: Sync-BlimpufAssets.ps1 -Branch blimpuf-dev
$syncArgs = @{}
if ($Repo)    { $syncArgs['Repo'] = $Repo }
if ($Branch)  { $syncArgs['Branch'] = $Branch }
if ($Refresh) { $syncArgs['Refresh'] = $true }
& $sync @syncArgs
