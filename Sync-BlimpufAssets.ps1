<#
  Sync-BlimpufAssets.ps1
  Builds the game data for Blimpuf Paperwork Studio. By default it downloads ONLY the game
  files the Studio needs from GitHub; it never downloads the whole repository.

  Outputs (next to this script):
    game-source\
        The downloaded files, organised like the repo (Resources\Fonts, Resources\Textures, and
        so on). Only the files the Studio uses are in it, a few MB in total. Git is told to
        ignore this folder.
    blimpuf-assets.js
        Game fonts, paper art, documents, and printer forms for your copy of the Studio.
    share\Blimpuf-Paperwork-Studio.html
        ONE self-contained file for friends. Everything is embedded, so they only need this file:
        no repo, no script, no other files.
    blimpuf-sync-report.txt
        Details of what was found, plus a few game source files for reference.

  Needs next to this script:
    game-files.txt
        The list of game files to download, one repo path per line. The comments at the top of
        that file explain how to edit it.

  Run from PowerShell:
    powershell -ExecutionPolicy Bypass -File ".\Sync-BlimpufAssets.ps1"

  Options:
    -List        Show what would be downloaded and stop. Only the repo's file list is
                 downloaded, not the files. Run this first to check the setup.
    -Refresh     Download the game files again. Without it, game-source is reused once it
                 exists, unless game-files.txt or -Branch changed (then it downloads again).
    -Branch      GitHub branch to use. Default: blimpuf-live. (The repo's own default is
                 blimpuf-dev.)
    -GitHubRepo  Repository as owner/name. Default: Blimpuf-Station/BlimpufStation.
    -Repo        Skip the download and read a local copy of the repo instead, for example
                 -Repo "C:\path\to\BlimpufStation-blimpuf-live". game-files.txt is not used.

  What needs to be installed: Git (https://git-scm.com/downloads). Nothing else.

  How the download works, so you can change it:
    1. Git fetches only the repo's file LIST (no file contents).
    2. The script picks files by name:
         - everything in game-files.txt;
         - every document (.txt under Resources/Documents/en-US) and every paper texture (.png
           under an Interface/Paper folder), because those sets are small;
         - the folder check: the other .yml and .ftl files in the folders that game-files.txt
           entries live in, so a new printer form next to an old one is found;
         - yml files with "font" in their name, which may define fonts.
    3. It asks for just those contents, in a few large requests.
    4. It reads the folder-check and font files and keeps only the ones that matter (printer
       forms, paper text, font definitions). Only kept files are copied into game-source.
    5. It warns about entries in game-files.txt that no longer exist in the repo, and about fonts
       the Studio uses that no font definition mentions.
    The picking rules are in Get-GameFiles ($ruleText and $FontFileRule). If Blimpuf moves a
    folder, those are the places to change.

  How the rest works, top to bottom:
    1. Get the game files (download them, or use a local repo).
    2. Fonts: read every font prototype and base64 the font file it points to.
    3. Paper textures, documents, locale text, and prototypes: collected once into $rest.
    4. Write blimpuf-assets.js with every font.
    5. Write the shareable HTML with only the fonts paper uses, embedded in place of the
       <script src="blimpuf-assets.js"> tag.
    6. Write the report.

  Works in Windows PowerShell 5.1; nothing newer is required.
#>
# How to read this script, for anyone new to PowerShell:
#   $name                  a variable (a named value), for example $Branch
#   # text                 a comment; PowerShell ignores it
#   Write-Host "..."       prints a message in the window
#   throw "..."            stops the script with that error message
#   if (...) { } else { }  do something only when a condition is true
#   foreach ($x in $list)  repeat for every item in a list
#   -eq -ne -lt -gt        equals, not equal, less than, greater than
#   -match '...'           "does this text fit this pattern" (a regular expression)
#   @( ... )               always a list, even when there is only one item (or none)
#   @{ ... }               a lookup table: name -> value
#   Join-Path $a 'b'       builds a file path: "C:\folder" + "b" = "C:\folder\b"
#   `                      a backtick at the end of a line continues the command on the next line
# Things you can safely change: the default $Branch and $GitHubRepo below, game-files.txt (the list
# of game files to download), and the font list in Get-RequiredFontIds.
#
# The settings below can be given on the command line, for example:
#   powershell -ExecutionPolicy Bypass -File ".\Sync-BlimpufAssets.ps1" -Branch blimpuf-dev -Refresh
param(
    # Read a local copy of the repo instead of downloading. Leave empty to download.
    [string]$Repo = '',

    # Where to download from: the GitHub repository (owner/name) and the branch.
    [string]$GitHubRepo = 'Blimpuf-Station/BlimpufStation',
    [string]$Branch = 'blimpuf-live',

    # Download the game files again even if game-source already has them.
    [switch]$Refresh,

    # Only list what would be downloaded, then stop.
    [switch]$List
)

# Stop at the first error, so a half-built blimpuf-assets.js is never left behind unnoticed.
$ErrorActionPreference = 'Stop'

# Output files are written next to this script.
$here     = Split-Path -Parent $MyInvocation.MyCommand.Path
$outJs    = Join-Path $here 'blimpuf-assets.js'
$outRpt   = Join-Path $here 'blimpuf-sync-report.txt'
$shareDir = Join-Path $here 'share'
# UTF-8 without a byte order mark, so the browser reads the files cleanly.
$utf8     = New-Object Text.UTF8Encoding($false)


# ============================================================================================
# Helpers
# ============================================================================================

# Turns a string into a JSON string literal (with the quotes). Backslashes and quotes are
# escaped, control characters become \uXXXX, and '<' is written as \u003c so the data can sit
# inside an HTML <script> tag without accidentally closing it.
function J([string]$s) {
    if ($null -eq $s) { return 'null' }
    $s = $s -replace '\\', '\\' -replace '"', '\"'
    $s = [regex]::Replace($s, '[\x00-\x1F\u2028\u2029]', {
        param($m) '\u{0:x4}' -f [int][char]$m.Value
    })
    $s = $s -replace '<', '\u003c'
    return '"' + $s + '"'
}

# Reads a text file as UTF-8.
function ReadText($p) { return [IO.File]::ReadAllText($p, [Text.Encoding]::UTF8) }

# Base64-encodes a file, used to embed fonts and images.
function B64($p) { return [Convert]::ToBase64String([IO.File]::ReadAllBytes($p)) }

# Makes a path relative to Resources with forward slashes, the way the game writes paths.
# Example: C:\...\Resources\Textures\Interface\Paper\paper_background.png
#       -> /Textures/Interface/Paper/paper_background.png
function RelRes($p) { return $p.Substring($res.Length).Replace('\', '/') }

# The report lists what was found and anything missing. It is written to
# blimpuf-sync-report.txt at the end.
$report = New-Object Collections.Generic.List[string]

# Fonts requested by [font=...] in documents. The shared copy keeps these in addition to the
# standard paper fonts.
$usedFonts = New-Object 'System.Collections.Generic.HashSet[string]'

# Records every font id that a document or locale text asks for with font=Name.
function NoteFonts([string]$text) {
    $pattern = 'font\s*=\s*"?([A-Za-z][A-Za-z0-9_]*)'
    foreach ($m in [regex]::Matches($text, $pattern)) {
        [void]$usedFonts.Add($m.Groups[1].Value)
    }
}

# Finds the fonts in a list of yml files. Font prototypes look like:
#   - type: font
#     id: Default
#     path: /Fonts/NotoSans/NotoSans-Regular.ttf
# Returns an ordered table of font id -> font path. If an id appears twice, the later one wins.
function Get-FontMap([string[]]$YmlFiles) {
    $block = '-\s*type:\s*font\s*\r?\n' +
             '\s*id:\s*(\S+)\s*\r?\n' +
             '\s*path:\s*"?([^"\r\n]+?)"?\s*(\r?\n|$)'
    $map = [ordered]@{}
    foreach ($y in $YmlFiles) {
        $txt = ReadText $y
        foreach ($m in [regex]::Matches($txt, $block)) {
            $map[$m.Groups[1].Value] = $m.Groups[2].Value.Trim()
        }
    }
    return $map
}

# Patterns used while downloading, to decide which yml and ftl files are worth keeping.
# (?m) makes ^ match at the start of every line. These must agree with the Select-String
# patterns used further down when the files are read back.
# What each pattern looks for:
#   $FontDeclPattern    a line like "- type: font" (a font definition)
#   $FormProtoPattern   a mention of a printer form or a document file in a prototype
#   $LocaleLinePattern  a line starting "doc-text-printer-" (printer form text) or "paper-"
#                       (paper button labels) in a translation file
$FontDeclPattern   = '(?m)^[ \t]*-[ \t]*type:[ \t]*font\b'
$FormProtoPattern  = 'doc-text-printer-|TextFilePaperContent'
$LocaleLinePattern = '(?m)^(doc-text-printer-|paper-)'


# ============================================================================================
# Download helpers (used only when the game files come from GitHub)
# ============================================================================================

# Runs git and stops with an error if it fails. Git's own messages show in the console.
function Invoke-Git([string[]]$GitArgs) {
    & git @GitArgs
    if ($LASTEXITCODE -ne 0) {
        throw "git $($GitArgs -join ' ') failed (exit code $LASTEXITCODE)."
    }
}

# Runs git and returns what it printed, one string per line. Callers wrap the call in @( )
# so a single line still comes back as an array.
function Get-GitOutput([string[]]$GitArgs) {
    $lines = & git @GitArgs
    if ($LASTEXITCODE -ne 0) {
        throw "git $($GitArgs -join ' ') failed (exit code $LASTEXITCODE)."
    }
    return $lines
}

# Downloads the contents of the listed files (paths inside the repo) into the cache folder.
#   $Paths   repo paths with forward slashes, for example Resources/Fonts/NotoSans/x.ttf
#   $OidOf   table of repo path -> blob id (the id git uses for that file's contents)
#
# The contents are requested first, a couple of hundred files at a time. Without that step git
# would ask the server for each file separately when it writes the files out, which takes
# many minutes for thousands of files. 200 ids per request keeps the command line far below
# the Windows limit.
function Get-GitFiles([string]$CacheDir, [string]$Commit, [string[]]$Paths, $OidOf) {
    if ($Paths.Count -eq 0) { return }

    $ids = New-Object Collections.Generic.List[string]
    foreach ($p in $Paths) { $ids.Add($OidOf[$p]) }

    $chunk = 200
    for ($i = 0; $i -lt $ids.Count; $i += $chunk) {
        $count = [Math]::Min($chunk, $ids.Count - $i)
        $batch = $ids.GetRange($i, $count).ToArray()
        $fetchArgs = @(
            '-C', $CacheDir,
            '-c', 'fetch.negotiationAlgorithm=noop',
            'fetch', '--quiet', 'origin',
            '--no-tags', '--no-write-fetch-head', '--recurse-submodules=no',
            '--filter=blob:none'
        ) + $batch
        Invoke-Git -GitArgs $fetchArgs
        Write-Host ("  {0} of {1}" -f ($i + $count), $ids.Count)
    }

    # Git now has the contents, so writing the files out needs no more downloads.
    # --literal-pathspecs means file names are taken exactly as written.
    $listFile = Join-Path $CacheDir 'wanted-paths.txt'
    [IO.File]::WriteAllText($listFile, (($Paths -join "`n") + "`n"), $utf8)
    Invoke-Git -GitArgs @(
        '-C', $CacheDir, '--literal-pathspecs',
        'checkout', '--quiet', $Commit, '--pathspec-from-file=wanted-paths.txt'
    )
}

# Reads game-files.txt: one repo path per line. Blank lines and lines starting with # are
# ignored. Returns the paths as strings (wrap the call in @( ) so a single path still gives an
# array).
function Read-KnownFiles([string]$ListFile) {
    if (-not (Test-Path -LiteralPath $ListFile)) {
        throw ("game-files.txt was not found next to this script ($ListFile). " +
               "It lists the game files to download, one per line.")
    }
    foreach ($raw in [IO.File]::ReadAllLines($ListFile)) {
        $line = $raw.Trim()
        if ($line -eq '' -or $line.StartsWith('#')) { continue }
        # Repo paths use forward slashes and start at the repo root. Be forgiving about
        # backslashes and a leading slash.
        $line.Replace('\', '/').TrimStart('/')
    }
}

# A fingerprint of game-files.txt. It is saved with the downloaded files, so editing the list
# makes the next run download again.
function Get-ListHash([string]$ListFile) {
    return (Get-FileHash -LiteralPath $ListFile -Algorithm SHA256).Hash
}

# The font ids the Studio looks for: the paper text fonts, Monospace, and the 16 DotMatrix
# variants that [dots] chooses between (duo, condensed, bold, italic).
function Get-RequiredFontIds {
    $ids = New-Object Collections.Generic.List[string]
    foreach ($id in 'Default', 'DefaultBold', 'DefaultItalic', 'DefaultBoldItalic', 'Monospace') {
        $ids.Add($id)
    }
    foreach ($duo in '', 'Duo') {
        foreach ($condensed in '', 'Condensed') {
            foreach ($bold in '', 'Bold') {
                foreach ($italic in '', 'Italic') {
                    $ids.Add("DotMatrix$duo$condensed$bold$italic")
                }
            }
        }
    }
    return $ids
}

# Downloads only the needed game files and copies them into $TargetDir (game-source).
#   $CacheDir   a small Git workspace kept between runs, so updates download only changes
#   $TargetDir  the finished folder, laid out like the repo
#   $Known      the repo paths listed in game-files.txt
#   $ListFile   game-files.txt itself; its fingerprint is saved so that editing it triggers a
#               new download
#   $ListOnly   when true, show what would be downloaded and stop
function Get-GameFiles([string]$GitHubRepo, [string]$Branch, [string]$CacheDir,
                       [string]$TargetDir, [string[]]$Known, [string]$ListFile,
                       [bool]$ListOnly) {

    if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
        throw ("Git is needed to download the game files. Install it from " +
               "https://git-scm.com/downloads, or pass -Repo with a local copy of the repo.")
    }
    $url = "https://github.com/$GitHubRepo.git"

    # Never wait for a password prompt; the repo is public.
    $env:GIT_TERMINAL_PROMPT = '0'

    # The download uses git features added in version 2.25 (January 2020).
    $versionText = @(Get-GitOutput -GitArgs @('--version'))[0]
    if ($versionText -match 'git version (\d+)\.(\d+)') {
        $major = [int]$Matches[1]
        $minor = [int]$Matches[2]
        if ($major -lt 2 -or ($major -eq 2 -and $minor -lt 25)) {
            throw ("Git 2.25 or newer is needed (found: $versionText). " +
                   "Update from https://git-scm.com/downloads")
        }
    }

    # ---- A. Get the commit and the repo's folder structure (no file contents yet) ----------

    # A leftover from an interrupted first run. The cache folder is only used by this script.
    $hasGit = Test-Path -LiteralPath (Join-Path $CacheDir '.git')
    if ((Test-Path -LiteralPath $CacheDir) -and -not $hasGit) {
        Remove-Item -LiteralPath $CacheDir -Recurse -Force
    }
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $CacheDir) | Out-Null

    try {
        if (-not (Test-Path -LiteralPath $CacheDir)) {
            Write-Host "Downloading the file list from $url (branch $Branch) ..."
            Invoke-Git -GitArgs @(
                'clone', '--quiet', '--depth', '1', '--filter=blob:none', '--no-checkout',
                '--branch', $Branch, $url, $CacheDir
            )
            # What the clone options mean, in plain terms:
            #   --depth 1           only the newest version, not the whole history
            #   --filter=blob:none  only the list of files and folders, not what is in them
            #   --no-checkout       do not write any files to disk yet
            # So the first step downloads a few MB of "table of contents" instead of the whole game.
            # The commit id (a 40-character code) names the exact version that was downloaded.
            $commit = @(Get-GitOutput -GitArgs @('-C', $CacheDir, 'rev-parse', 'HEAD'))[0]
        }
        else {
            Write-Host "Checking $url (branch $Branch) for changes ..."
            Invoke-Git -GitArgs @(
                '-C', $CacheDir, 'fetch', '--quiet', '--depth', '1', '--filter=blob:none',
                'origin', $Branch
            )
            # Later runs "fetch" instead: they only ask GitHub what changed since last time.
            $commit = @(Get-GitOutput -GitArgs @('-C', $CacheDir, 'rev-parse', 'FETCH_HEAD'))[0]
        }
    }
    catch {
        throw ("Could not download from $url (branch $Branch). Check your internet connection " +
               "and the -Branch name (the repo's own default branch is blimpuf-dev). " +
               "Details: $($_.Exception.Message)")
    }
    if ($commit -notmatch '^[0-9a-f]{40}$') { throw "Unexpected commit id from git: $commit" }

    # Keep every file exactly as stored: no Windows line-ending changes, long paths allowed.
    Invoke-Git -GitArgs @('-C', $CacheDir, 'config', 'core.autocrlf', 'false')
    Invoke-Git -GitArgs @('-C', $CacheDir, 'config', 'core.longpaths', 'true')
    $attrFile = Join-Path $CacheDir '.git\info\attributes'
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $attrFile) | Out-Null
    [IO.File]::WriteAllText($attrFile, "* -text`n", $utf8)

    # ---- B. Read the file list and decide which files to download -----------------------------

    Write-Host "Reading the file list for commit $($commit.Substring(0, 8)) ..."
    $tree = @(Get-GitOutput -GitArgs @(
        '-c', 'core.quotepath=false', '-C', $CacheDir, 'ls-tree', '-r', $commit
    ))

    # Every file in the repo: path -> blob id (the id git uses for that file's contents).
    # Each line of the file list looks like:  100644 blob <40-character id><TAB><path>
    # Only plain names are handled. Anything unusual is skipped and counted.
    $oidOf    = @{}
    $allPaths = New-Object Collections.Generic.List[string]
    $skipped  = 0
    foreach ($line in $tree) {
        $tab    = $line.IndexOf("`t")
        $blobAt = $line.IndexOf(' blob ')
        if ($tab -lt 0 -or $blobAt -lt 0 -or $blobAt -gt $tab) { continue }

        $path = $line.Substring($tab + 1)
        if ($path -cmatch '^[ -~]+$') {
            $oidOf[$path] = $line.Substring($blobAt + 6, 40)
            $allPaths.Add($path)
        }
        else {
            $skipped++
        }
    }

    # 1) The files listed in game-files.txt. Entries that are not in the repo any more are
    #    collected so they can be reported.
    $knownSet = New-Object 'System.Collections.Generic.HashSet[string]'
    $found    = New-Object Collections.Generic.List[string]
    $missing  = New-Object Collections.Generic.List[string]
    foreach ($p in $Known) {
        if (-not $knownSet.Add($p)) { continue }
        if ($oidOf.ContainsKey($p)) { $found.Add($p) } else { $missing.Add($p) }
    }

    # 2) Files found by name. These sets are small, so the rules cover the whole repo.
    #    Paths are inside the repo, with forward slashes. Change these if Blimpuf moves a folder.
    $ruleText = [ordered]@{
        'Documents'      = '^Resources/Documents/en-US/.+\.txt$'
        'Paper textures' = '^Resources/Textures/(.+/)?Interface/Paper/.+\.png$'
        'Source files'   = ('^Content\.(Client|Shared)/(.+/)?' +
                            '(DotsTagHandler|DotHeadTagHandler|FormattedMessageSanitizer|' +
                            'UserFormattableTags)\.cs$')
    }
    $ignoreCase = [Text.RegularExpressions.RegexOptions]::IgnoreCase
    $rules  = @{}
    $byRule = @{}
    foreach ($name in $ruleText.Keys) {
        $rules[$name]  = New-Object Text.RegularExpressions.Regex($ruleText[$name], $ignoreCase)
        $byRule[$name] = New-Object Collections.Generic.List[string]
    }

    # 3) The folder check. Every folder that holds a listed prototype (.yml) or locale (.ftl)
    #    file is watched: its other files of the same kind are looked at too, because a new
    #    printer form is usually added next to an old one.
    $watch = @{}
    foreach ($p in $found) {
        $dot = $p.LastIndexOf('.')
        $ext = if ($dot -ge 0) { $p.Substring($dot).ToLowerInvariant() } else { '' }
        if ($ext -eq '.yml' -or $ext -eq '.ftl') {
            $watch[$p.Substring(0, $p.LastIndexOf('/'))] = $ext
        }
    }

    # 4) Font definitions. Font prototypes ("- type: font") are not in game-files.txt, so yml
    #    files with "font" in their path are looked at. Upstream Space Station 14 and the
    #    Starlight forks keep theirs in Resources/Prototypes/fonts.yml.
    $FontFileRule = New-Object Text.RegularExpressions.Regex(
        '^Resources/Prototypes/.*font.*\.yml$', $ignoreCase)

    # One pass over the whole file list sorts every file into the groups above.
    $newInFolders   = New-Object Collections.Generic.List[string]
    $fontCandidates = New-Object Collections.Generic.List[string]
    foreach ($path in $allPaths) {
        if ($knownSet.Contains($path)) { continue }

        $byName = $false
        foreach ($name in $ruleText.Keys) {
            if ($rules[$name].IsMatch($path)) {
                $byRule[$name].Add($path)
                $byName = $true
                break
            }
        }
        if ($byName) { continue }

        $slash = $path.LastIndexOf('/')
        if ($slash -gt 0) {
            $dir = $path.Substring(0, $slash)
            if ($watch.ContainsKey($dir) -and
                $path.EndsWith($watch[$dir], [StringComparison]::OrdinalIgnoreCase)) {
                $newInFolders.Add($path)
                continue
            }
        }
        if ($FontFileRule.IsMatch($path)) { $fontCandidates.Add($path) }
    }

    Write-Host ""
    $summary = "game-files.txt: {0} listed, {1} found in the repo"
    Write-Host ($summary -f $knownSet.Count, $found.Count)
    foreach ($name in $ruleText.Keys) {
        Write-Host ("  extra {0,-15} found by name: {1}" -f $name, $byRule[$name].Count)
    }
    Write-Host ("  folder check: {0} other file(s) in {1} watched folder(s)" -f
                $newInFolders.Count, $watch.Count)
    Write-Host ("  font definition candidates: {0}" -f $fontCandidates.Count)
    if ($skipped -gt 0) {
        Write-Host "  ($skipped file(s) skipped because their names have unusual characters)"
    }

    if ($missing.Count -gt 0) {
        Write-Warning ("$($missing.Count) file(s) listed in game-files.txt are not in " +
                       "$GitHubRepo ($Branch). They may have been moved or deleted:")
        foreach ($m in ($missing | Select-Object -First 15)) { Write-Host "    $m" }
        if ($missing.Count -gt 15) { Write-Host "    ... and $($missing.Count - 15) more" }
    }

    # Safety net: a wrong branch or a big reorganisation would leave most entries missing.
    if ($found.Count -eq 0 -or $found.Count -lt ($knownSet.Count / 2)) {
        throw ("Only $($found.Count) of the $($knownSet.Count) files in game-files.txt exist in " +
               "$GitHubRepo ($Branch). Is this the right repository and branch? " +
               "(The repo's own default branch is blimpuf-dev.)")
    }

    if ($ListOnly) {
        Write-Host ""
        foreach ($p in ($newInFolders | Select-Object -First 20)) {
            Write-Host "  folder check would look at: $p"
        }
        foreach ($p in ($fontCandidates | Select-Object -First 20)) {
            Write-Host "  font definition candidate:  $p"
        }
        Write-Host ""
        Write-Host "List only: nothing was downloaded except the file list."
        return
    }

    # ---- C. Download the contents of those files, in a few large requests -------------------

    # Everything found in steps 1 to 4 above is downloaded together. Steps 3 and 4 only found
    # candidates; they are checked in part D below and thrown away if they turn out not to be
    # useful.
    $stage1 = New-Object Collections.Generic.List[string]
    $stage1.AddRange($found)
    foreach ($name in $ruleText.Keys) { $stage1.AddRange($byRule[$name]) }
    $stage1.AddRange($newInFolders)
    $stage1.AddRange($fontCandidates)

    Write-Host ""
    Write-Host "Downloading $($stage1.Count) files ..."
    Get-GitFiles -CacheDir $CacheDir -Commit $commit -Paths $stage1.ToArray() -OidOf $oidOf

    # ---- D. Read the ones that need checking and keep only what matters ---------------------

    Write-Host "Checking the folder-check and font definition files ..."

    # Everything listed or found by name is kept as it is.
    $keep = New-Object 'System.Collections.Generic.HashSet[string]'
    foreach ($p in $found) { [void]$keep.Add($p) }
    foreach ($name in $ruleText.Keys) {
        foreach ($p in $byRule[$name]) { [void]$keep.Add($p) }
    }

    $fontYml     = New-Object Collections.Generic.List[string]   # full paths of font definitions
    $newKept     = New-Object Collections.Generic.List[string]   # new files from the folder check
    $fontDefFile = New-Object Collections.Generic.List[string]   # font definitions found by name

    # A listed yml file could define fonts too.
    foreach ($p in $found) {
        if ($p.EndsWith('.yml', [StringComparison]::OrdinalIgnoreCase)) {
            $abs = Join-Path $CacheDir $p.Replace('/', '\')
            if ((ReadText $abs) -match $FontDeclPattern) { $fontYml.Add($abs) }
        }
    }

    # Folder check: keep a new locale file if it has printer form text or paper labels, and a
    # new prototype file if it defines fonts or names printer forms and documents.
    foreach ($p in $newInFolders) {
        $abs  = Join-Path $CacheDir $p.Replace('/', '\')
        $text = ReadText $abs
        if ($p.EndsWith('.ftl', [StringComparison]::OrdinalIgnoreCase)) {
            $useful = $text -match $LocaleLinePattern
        }
        else {
            $isFont = $text -match $FontDeclPattern
            $useful = $isFont -or ($text -match $FormProtoPattern)
            if ($isFont) { $fontYml.Add($abs) }
        }
        if ($useful) {
            [void]$keep.Add($p)
            $newKept.Add($p)
        }
    }

    # Files with "font" in the name: keep them only if they really define fonts.
    foreach ($p in $fontCandidates) {
        $abs = Join-Path $CacheDir $p.Replace('/', '\')
        if ((ReadText $abs) -match $FontDeclPattern) {
            [void]$keep.Add($p)
            $fontYml.Add($abs)
            $fontDefFile.Add($p)
        }
    }

    # Fonts named by the font definitions but not in game-files.txt. Emoji and Icon are large
    # and never used on paper. Engine fonts (/EngineFonts/...) are not in this repo; the script
    # downloads those separately, further down.
    $fontMap   = Get-FontMap -YmlFiles $fontYml.ToArray()
    $moreFonts = New-Object Collections.Generic.List[string]
    foreach ($id in $fontMap.Keys) {
        if ($id -in @('Emoji', 'Icon')) { continue }
        $fontPath = $fontMap[$id]
        if ($fontPath -like '/Fonts/*') {
            $repoPath = 'Resources' + $fontPath
            if ($keep.Contains($repoPath) -or $moreFonts.Contains($repoPath)) { continue }
            if ($oidOf.ContainsKey($repoPath)) {
                $moreFonts.Add($repoPath)
            }
            else {
                Write-Warning "Font file not found in the repo: $repoPath"
            }
        }
    }
    if ($moreFonts.Count -gt 0) {
        Write-Host "Downloading $($moreFonts.Count) more font files named by font definitions ..."
        Get-GitFiles -CacheDir $CacheDir -Commit $commit -Paths $moreFonts.ToArray() -OidOf $oidOf
        foreach ($f in $moreFonts) { [void]$keep.Add($f) }
    }

    # Warn about fonts the Studio uses that no font definition names. The Studio still works
    # (it draws stand-in fonts), but [dots] text would not look like the game.
    $lacking = @(Get-RequiredFontIds | Where-Object { -not $fontMap.Contains($_) })
    if ($lacking.Count -gt 0) {
        Write-Warning ("No font definition names these fonts, which the Studio uses: " +
                       ($lacking -join ', '))
        Write-Host "    The Studio will draw stand-in fonts for them. The file that declares them"
        Write-Host "    ('- type: font' lines) is probably named differently or lives elsewhere."
        Write-Host "    Add its path to game-files.txt, or use -Repo with a local copy of the repo."
    }

    # ---- E. Copy only the kept files into game-source ----------------------------------------

    # game-source is rebuilt from scratch each time, so it never holds files from an older
    # version. Check the name first, because this deletes the folder.
    if ((Split-Path -Leaf $TargetDir) -ne 'game-source') {
        throw "Refusing to replace an unexpected folder: $TargetDir"
    }
    if (Test-Path -LiteralPath $TargetDir) { Remove-Item -LiteralPath $TargetDir -Recurse -Force }

    foreach ($p in ($keep | Sort-Object)) {
        $from = Join-Path $CacheDir $p.Replace('/', '\')
        $to   = Join-Path $TargetDir $p.Replace('/', '\')
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $to) | Out-Null
        Copy-Item -LiteralPath $from -Destination $to -Force
    }

    # A .gitignore inside the folder stops Git from ever committing these game files.
    [IO.File]::WriteAllText((Join-Path $TargetDir '.gitignore'), "*`n", $utf8)

    # SOURCE.txt records where the files came from. The next run reads it to see whether the
    # files can be reused (same branch, same game-files.txt).
    [string[]]$note = @(
        "Repository: https://github.com/$GitHubRepo",
        "Branch:     $Branch",
        "Commit:     $commit",
        "List:       $(Get-ListHash $ListFile)",
        "Downloaded: $(Get-Date -Format s)",
        "Files:      $($keep.Count)",
        "Only the files Blimpuf Paperwork Studio uses. Update with Sync-BlimpufAssets.ps1 -Refresh."
    )
    [IO.File]::WriteAllLines((Join-Path $TargetDir 'SOURCE.txt'), $note, $utf8)

    # The Git workspace keeps what it downloaded (a few MB) so later updates are quick.
    # The checked-out copies are no longer needed.
    foreach ($dir in 'Resources', 'Content.Client', 'Content.Shared') {
        $leftover = Join-Path $CacheDir $dir
        if (Test-Path -LiteralPath $leftover) { Remove-Item -LiteralPath $leftover -Recurse -Force }
    }

    $bytes = (Get-ChildItem -LiteralPath $TargetDir -Recurse -File | Measure-Object Length -Sum).Sum
    Write-Host ""
    Write-Host ("Saved {0} files ({1:N1} MB) to {2}" -f $keep.Count, ($bytes / 1MB), $TargetDir)
    if ($fontDefFile.Count -gt 0) {
        Write-Host "Font definitions found in: $($fontDefFile -join ', ')"
    }
    if ($newKept.Count -gt 0) {
        Write-Host "New files found by the folder check (not in game-files.txt):"
        foreach ($p in $newKept) { Write-Host "    $p" }
    }
}


# ============================================================================================
# 1. Get the game files
#    Default: download only the files the Studio needs from GitHub into game-source.
#    With -Repo: read a local copy of the repo instead (game-files.txt is not used).
# ============================================================================================
# Where things go:
#   game-source\     the downloaded game files, laid out like the repo (not uploaded to GitHub)
#   git-cache        Git's own copy, kept in %LOCALAPPDATA%\BlimpufPaperworkStudio so later runs
#                    only download changes
$sourceDir = Join-Path $here 'game-source'
$listFile  = Join-Path $here 'game-files.txt'

# The Git workspace lives outside the project folder, so OneDrive does not sync it.
if ($env:LOCALAPPDATA) {
    $gitCache = Join-Path $env:LOCALAPPDATA 'BlimpufPaperworkStudio\git-cache'
}
else {
    $gitCache = Join-Path $here 'git-cache'
}

if ($Repo) {
    $sourceNote = "local repo $Repo"
}
else {
    $known = @(Read-KnownFiles -ListFile $listFile)
    if ($known.Count -eq 0) { throw "game-files.txt has no file paths in it: $listFile" }
    $listHash = Get-ListHash $listFile

    # game-source can be reused if it exists and was downloaded from the same branch using the
    # same game-files.txt.
    $haveSource = $false
    $sourceFile = Join-Path $sourceDir 'SOURCE.txt'
    if (Test-Path -LiteralPath $sourceFile) {
        $sourceLines = @(Get-Content -LiteralPath $sourceFile)
        $branchLine  = '^Branch:\s+' + [regex]::Escape($Branch) + '\s*$'
        $listLine    = '^List:\s+' + $listHash + '\s*$'
        $branchOk = @($sourceLines | Where-Object { $_ -match $branchLine }).Count -gt 0
        $listOk   = @($sourceLines | Where-Object { $_ -match $listLine }).Count -gt 0
        $haveSource = $branchOk -and $listOk
        if (-not $haveSource) {
            Write-Host "game-files.txt or the branch changed since the last download."
        }
    }

    # Download when: -List was given (only shows what would be downloaded), -Refresh was given, or
    # the files in game-source are missing or out of date. Otherwise the files already there are
    # used.
    if ($List -or $Refresh -or -not $haveSource) {
        Get-GameFiles -GitHubRepo $GitHubRepo -Branch $Branch -CacheDir $gitCache `
                      -TargetDir $sourceDir -Known $known -ListFile $listFile `
                      -ListOnly $List.IsPresent
        if ($List) { return }
    }
    else {
        Write-Host "Using the game files already in game-source (add -Refresh to download again)."
    }

    $Repo = $sourceDir
    $sourceNote = "GitHub $GitHubRepo, branch $Branch (see game-source\SOURCE.txt)"
}

# GitHub zip downloads sometimes nest a second folder with the same name, so look one level
# down if Resources is not directly inside $Repo. (Only matters with -Repo.)
if (-not (Test-Path (Join-Path $Repo 'Resources'))) {
    $inner = Get-ChildItem $Repo -Directory -ErrorAction SilentlyContinue |
        Where-Object { Test-Path (Join-Path $_.FullName 'Resources') } |
        Select-Object -First 1

    if ($inner) {
        $Repo = $inner.FullName
    } else {
        throw "Resources folder not found under $Repo. Pass -Repo with the correct path."
    }
}
$res = Join-Path $Repo 'Resources'
Write-Host "Game files: $sourceNote"
$report.Add("Blimpuf sync report  $(Get-Date -Format s)  source=$sourceNote")


# ============================================================================================
# 2. Fonts: every font prototype except the large emoji and icon fonts
# ============================================================================================
Write-Host "Fonts..."

# YAML files that declare at least one "- type: font" prototype.
$fontYml = @(
    Get-ChildItem (Join-Path $res 'Prototypes') -Recurse -Filter *.yml |
        Select-String -Pattern '^\s*-\s*type:\s*font\b' -List |
        ForEach-Object Path
)

# Font id -> font path.
$fontMap = Get-FontMap -YmlFiles $fontYml

# Engine fonts (paths starting with /EngineFonts/) live in the RobustToolbox submodule, which
# neither the download above nor GitHub zip downloads include. They are downloaded once from
# RobustToolbox and kept in the engine-fonts folder next to this script.
$engineUrl = 'https://raw.githubusercontent.com/space-wizards/RobustToolbox/master/Resources'
$cache = Join-Path $here 'engine-fonts'

# One entry per font found: its id, file size, and the JSON text written into the output.
# Created with ::new() on purpose. In Windows PowerShell 5.1, a List[object] made with New-Object
# can throw "Argument types do not match" when it is wrapped in @( ).
$fontEntries = [System.Collections.Generic.List[object]]::new()
foreach ($id in $fontMap.Keys) {
    # Emoji and Icon are large and never used on paper.
    if ($id -in @('Emoji', 'Icon')) { continue }

    $path = $fontMap[$id]
    $file = $null

    # Where to look, in order: Resources, the RobustToolbox submodule, then the download cache.
    $local = Join-Path $res ($path.TrimStart('/').Replace('/', '\'))
    if (Test-Path -LiteralPath $local) {
        $file = $local
    }
    elseif ($path -like '/EngineFonts/*') {
        $sub = Join-Path $Repo ('RobustToolbox\Resources' + $path.Replace('/', '\'))
        if (Test-Path -LiteralPath $sub) {
            $file = $sub
        }
        else {
            $dest = Join-Path $cache (Split-Path $path -Leaf)
            if (-not (Test-Path -LiteralPath $dest)) {
                New-Item -ItemType Directory -Force -Path $cache | Out-Null
                [IO.File]::WriteAllText((Join-Path $cache '.gitignore'), "*`n", $utf8)
                try {
                    Invoke-WebRequest -Uri ($engineUrl + $path) -OutFile $dest -UseBasicParsing
                    Write-Host "  downloaded engine font $path"
                }
                catch {
                    Write-Warning "Could not download engine font $path ($($_.Exception.Message))"
                }
            }
            if (Test-Path -LiteralPath $dest) { $file = $dest }
        }
    }

    if (-not $file) {
        $report.Add("FONT MISSING: $id -> $path")
        continue
    }

    # JSON shape: "FontId":{"path":"/Fonts/...","b64":"..."}
    $fontEntries.Add([pscustomobject]@{
        Id   = $id
        Size = (Get-Item -LiteralPath $file).Length
        Json = (J $id) + ':{"path":' + (J $path) + ',"b64":"' + (B64 $file) + '"}'
    })
}
$report.Add(
    "Fonts found: $($fontEntries.Count) of $($fontMap.Count) prototypes (Emoji and Icon skipped)")


# ============================================================================================
# 3. Everything after the fonts. It is the same for both outputs, so it is built once here.
#    $rest ends up holding JSON like:
#      "textures":{...},"documents":[...],"locale":[...],"prototypes":[...]};
# ============================================================================================
# How the output is built: blimpuf-assets.js is one long line of JavaScript that sets
# window.BLIMPUF_ASSETS to all the game data, written as JSON text. A shortened example:
#   window.BLIMPUF_ASSETS={"source":"...","fonts":{"Default":{"path":"/Fonts/...","b64":"..."}},
#     "textures":{"/Textures/.../paper.png":"iVBOR..."},"documents":[{"path":"...","text":"..."}],
#     "locale":[...],"prototypes":[...]};
# Images and fonts are stored as base64 (binary files written as plain letters and digits). A
# StringBuilder is used to join many pieces of text quickly. $first tracks whether a comma is needed
# before the next item, because JSON lists must not end with a trailing comma.
$rest = New-Object Text.StringBuilder

# ---- Paper textures: every PNG under Textures\...\Interface\Paper\ ----
Write-Host "Paper textures..."
$tex = @(
    Get-ChildItem (Join-Path $res 'Textures') -Recurse -Filter *.png |
        Where-Object { $_.FullName -match '\\Interface\\Paper\\' }
)
[void]$rest.Append('"textures":{')
$first = $true
foreach ($t in $tex) {
    if (-not $first) { [void]$rest.Append(',') }
    $first = $false
    # "/Textures/.../name.png":"<base64>"
    [void]$rest.Append((J (RelRes $t.FullName)) + ':"' + (B64 $t.FullName) + '"')
}
[void]$rest.Append('},')
$report.Add("Paper textures: $($tex.Count)")

# ---- Document text files under Resources\Documents\en-US ----
Write-Host "Documents..."
$docRoot = Join-Path $res 'Documents\en-US'
$docs = @(Get-ChildItem $docRoot -Recurse -File -Filter *.txt -ErrorAction SilentlyContinue)
[void]$rest.Append('"documents":[')
$first = $true
foreach ($d in $docs) {
    $text = ReadText $d.FullName
    NoteFonts $text
    if (-not $first) { [void]$rest.Append(',') }
    $first = $false
    # {"path":"Folder\name.txt","text":"..."}  (path is relative to Documents\en-US)
    $relPath = $d.FullName.Substring($docRoot.Length + 1)
    [void]$rest.Append('{"path":' + (J $relPath) + ',"text":' + (J $text) + '}')
}
[void]$rest.Append('],')
$report.Add("Documents: $($docs.Count)")

# ---- Locale: printer form text and paper button labels ----
# Only .ftl files with lines starting doc-text-printer- or paper- are included.
Write-Host "Locale..."
$ftl = @(
    Get-ChildItem (Join-Path $res 'Locale\en-US') -Recurse -Filter *.ftl `
        -ErrorAction SilentlyContinue |
        Select-String -Pattern '^doc-text-printer-|^paper-' -List |
        ForEach-Object Path
)
[void]$rest.Append('"locale":[')
$first = $true
foreach ($f in $ftl) {
    $text = ReadText $f
    NoteFonts $text
    if (-not $first) { [void]$rest.Append(',') }
    $first = $false
    [void]$rest.Append('{"path":' + (J (RelRes $f)) + ',"text":' + (J $text) + '}')
}
[void]$rest.Append('],')
$report.Add("Locale files: $($ftl.Count)")
foreach ($f in $ftl) { $report.Add("  $(RelRes $f)") }

# ---- Prototypes that name printer forms and document files ----
# The Studio reads these to match printer forms and document files to their in-game names.
$protos = @(
    Get-ChildItem (Join-Path $res 'Prototypes') -Recurse -Filter *.yml |
        Select-String -Pattern 'doc-text-printer-|TextFilePaperContent' -List |
        ForEach-Object Path
)
[void]$rest.Append('"prototypes":[')
$first = $true
foreach ($p in $protos) {
    if (-not $first) { [void]$rest.Append(',') }
    $first = $false
    [void]$rest.Append('{"path":' + (J (RelRes $p)) + ',"text":' + (J (ReadText $p)) + '}')
}
# This closes the whole BLIMPUF_ASSETS object.
[void]$rest.Append(']};')
$report.Add("Prototype files: $($protos.Count)")
$restText = $rest.ToString()

# Builds the BLIMPUF_ASSETS script text: the given fonts first, then the textures, documents,
# locale files, and prototypes collected above. $label is added to the "source" line that the
# Studio shows, for example " (embedded)".
function BuildJs($entries, [string]$label) {
    $fonts  = ($entries | ForEach-Object { $_.Json }) -join ','
    $source = "$(Split-Path $Repo -Leaf) synced $(Get-Date -Format 'yyyy-MM-dd HH:mm')$label"
    return 'window.BLIMPUF_ASSETS={"source":' + (J $source) +
           ',"fonts":{' + $fonts + '},' + $restText
}


# ============================================================================================
# 4. Full data for your own copy (every font)
# ============================================================================================
# Writes blimpuf-assets.js for your own copy. The Studio HTML loads it from the same folder.
$fullJs = BuildJs $fontEntries ''
[IO.File]::WriteAllText($outJs, $fullJs, $utf8)


# ============================================================================================
# 5. Shareable single file: only the fonts paper actually uses
# ============================================================================================

# Paper text, bold/italic, mono, and [dots] fonts, plus any font named by [font=...] in the
# documents. Other [font] names fall back to the default font in the preview.
# The shared copy keeps only the fonts that paper uses, so the file stays small enough to send. This
# pattern matches the font ids Default, DefaultBold, DefaultItalic, DefaultBoldItalic, Monospace,
# and every DotMatrix font.
$paperFont = '^(Default(Bold|Italic|BoldItalic)?|Monospace|DotMatrix\w*)$'
$slim = @($fontEntries | Where-Object { $_.Id -match $paperFont -or $usedFonts.Contains($_.Id) })
if (-not ($slim | Where-Object { $_.Id -eq 'Default' })) {
    Write-Warning ("The 'Default' font was not found under that name, " +
                   "so the shared copy will include every font.")
    $slim = $fontEntries.ToArray()
}
$report.Add("Fonts in shared copy: $(($slim | ForEach-Object Id) -join ', ')")

# Find the app next to this script, or the newest Blimpuf-Paperwork-Studio*.html when a download
# was renamed (for example "Blimpuf-Paperwork-Studio (1).html").
$htmlPath = Join-Path $here 'Blimpuf-Paperwork-Studio.html'
if (-not (Test-Path -LiteralPath $htmlPath)) {
    $cand = Get-ChildItem $here -Filter 'Blimpuf-Paperwork-Studio*.html' -File |
        Sort-Object LastWriteTime -Descending |
        Select-Object -First 1
    $htmlPath = if ($cand) { $cand.FullName } else { $null }
}

$sharePath = $null
if (-not $htmlPath) {
    Write-Warning ("No Blimpuf-Paperwork-Studio.html next to this script, " +
                   "so no shareable copy was made.")
}
else {
    $html = ReadText $htmlPath
    # The tag that loads the data file: <script src="blimpuf-assets.js"></script>
    $tagPattern = '<script\s+src\s*=\s*["'']blimpuf-assets\.js["'']\s*>\s*</script>'
    $m = [regex]::Match($html, $tagPattern)

    if (-not $m.Success) {
        Write-Warning ("Could not find the blimpuf-assets.js script tag in " +
                       "$(Split-Path $htmlPath -Leaf), so no shareable copy was made.")
    }
    else {
        # Replace the script tag that loads blimpuf-assets.js with the data itself, so the
        # shared copy is one self-contained file.
        $inline = "<script>`n" + (BuildJs $slim ' (embedded)') + "`n</script>"
        $out = $html.Substring(0, $m.Index) + $inline + $html.Substring($m.Index + $m.Length)

        New-Item -ItemType Directory -Force -Path $shareDir | Out-Null
        $sharePath = Join-Path $shareDir 'Blimpuf-Paperwork-Studio.html'
        [IO.File]::WriteAllText($sharePath, $out, $utf8)
    }
}


# ============================================================================================
# 6. Report, with the game's markup source files appended for reference
# ============================================================================================
# blimpuf-sync-report.txt: what was found and anything missing (see the lines above), followed by
# copies of the game's C# files that define paper markup. Those are there for reference, so changes
# in the game's markup rules can be checked against the Studio.
$report.Add("")
$report.Add("##### SOURCE FOR REVIEW #####")

# The C# files that define which paper tags exist and how [dots] and [dothead] render.
$cs = Get-ChildItem (Join-Path $Repo 'Content.Client'), (Join-Path $Repo 'Content.Shared') `
    -Recurse -Filter *.cs -ErrorAction SilentlyContinue
$wantNames = @('DotsTagHandler.cs', 'DotHeadTagHandler.cs', 'FormattedMessageSanitizer.cs')
$want  = @($cs | Where-Object { $_.Name -in $wantNames })
$want += @(
    $cs |
        Select-String -Pattern 'class\s+UserFormattableTags' -List |
        ForEach-Object { Get-Item $_.Path }
)

foreach ($w in ($want | Sort-Object FullName -Unique)) {
    $relName = $w.FullName.Substring($Repo.Length + 1)
    $report.Add("")
    $report.Add("=================== FILE: $relName ===================")
    foreach ($line in (Get-Content -LiteralPath $w.FullName -Encoding UTF8)) {
        $report.Add([string]$line)
    }
}
$report | Set-Content -LiteralPath $outRpt -Encoding UTF8


# ============================================================================================
# Summary
# ============================================================================================
Write-Host ""
Write-Host "Done."
$jsMB = (Get-Item $outJs).Length / 1MB
$summary = "  {0}  ({1:N1} MB): {2} fonts, {3} textures, {4} documents"
Write-Host ($summary -f $outJs, $jsMB, $fontEntries.Count, $tex.Count, $docs.Count)
if ($sharePath) {
    $shareMB = (Get-Item $sharePath).Length / 1MB
    Write-Host ("  {0}  ({1:N1} MB, {2} fonts)" -f $sharePath, $shareMB, $slim.Count)
    Write-Host "  Send that one file to friends. They just double-click it."
}
Write-Host "Reload Blimpuf-Paperwork-Studio.html in your browser to use the game files."

# Open Explorer with the shared file selected. The path is quoted so folders with spaces
# (like OneDrive - Syscon Inc) open correctly.
if ($sharePath) {
    Start-Process explorer.exe -ArgumentList ('/select,"{0}"' -f $sharePath)
}
