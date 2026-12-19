<#
  Builds Hexen: Wrath of Cronos V7 + Cult of Despair V4 (Prwockle Mod) (internally "WoCoD").

  The two upstream pk3s are never modified. This script reads them, merges them
  (Cult of Despair loads "on top of" Wrath of Cronos exactly as it did when they were
  separate files), applies everything in .\overlay (your changes), and writes new pk3s.

  Modes
    Code    (default) dist\HEXENPRW_code.pk3    every text/script/config lump. Builds in seconds.
    Assets            dist\HEXENPRW_assets.pk3  sprites, sounds, music, graphics, textures, models, maps.
                                               Slow (minutes); only needed once or when upstream changes.
    Single            dist\HEXENPRW.pk3         both of the above in one file.
    Compat            dist\CoD_WoC7_compat.pk3 tiny patch (the overlay files listed in overlay\.compat) that makes the
                                               ORIGINAL CultofDespairWOC4.1.pk3 load with WoC 7.x. Load it right after
                                               CultOfDespairWOC4.1.pk3. Use this if you just want to play, not merge.

  Merge rules
    * Same path in both pk3s, in an asset folder (Sprites/, Sounds/ ...): Cult of Despair wins (as with load order).
    * Same root-level text lump (GLDEFS, MAPINFO, SNDINFO, ANIMDEFS, TERRAIN): both are kept; the Cult of Despair
      one is stored as "<NAME>.cod". The engine reads every lump with the same base name, so both still apply.
    * Everything in .\overlay replaces/adds the file at the same path. A folder named "Decorate.dir" in the overlay
      means "Decorate/" (Windows cannot hold a file called DECORATE next to a folder called Decorate).
    * Paths listed in .\overlay\.remove (one per line) are dropped from the result.
#>
param(
  [ValidateSet('Code', 'Assets', 'Single', 'Compat')][string]$Mode = 'Code',
  [string]$Upstream = (Join-Path $PSScriptRoot 'upstream'),   # where the original WoC and CoD pk3s live
  [string]$Woc = 'woc_v7.1.0HexHer.pk3',
  [string]$Cod = 'CultofDespairWOC4.1.pk3',
  [string]$OutDir = (Join-Path $PSScriptRoot 'dist'),
  [string]$VoiceDir = (Join-Path $PSScriptRoot 'voice'),      # where the voice recordings are
  [double]$VoiceLevel = [double]::NaN,                       # the speech level (dBFS) the build gives every voice, by compressing, raising and limiting them (peaks stay under -1 dBFS); default: see tools\voicelib.ps1 ($script:VoiceLevelDb). Louder than about -10 squashes the voices.
  [switch]$RawVoices                                         # pack the recordings exactly as they are (no levelling)
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$sw = [Diagnostics.Stopwatch]::StartNew()

function Resolve-Pk3($p) { if ([IO.Path]::IsPathRooted($p)) { $p } else { Join-Path $Upstream $p } }
function Test-Asset([string]$path) { $path -match '^(Sprites|Sounds|Graphics|Music|Textures|models|Former HuD|patches)/' -or ($path -match '\.wad$' -and $path -notmatch '^(VillageVoice|CaveVoice|SkullyVoice\d+)\.wad$') }   # (those are small and change with the recordings: they go with the code)
function Get-Method([string]$path) {
  if ($path -match '\.(png|jpg|jpeg|ogg|mp3|flac|wad|mpeg|mid|mus)$') { [IO.Compression.CompressionLevel]::NoCompression }
  elseif ($path -match '\.wav$') { [IO.Compression.CompressionLevel]::Fastest }
  else { [IO.Compression.CompressionLevel]::Optimal }
}

$wocPath = Resolve-Pk3 $Woc; $codPath = Resolve-Pk3 $Cod
foreach ($p in $wocPath, $codPath) { if (-not (Test-Path $p)) { throw "Missing: $p" } }
$wocZ = [IO.Compression.ZipFile]::OpenRead($wocPath)
$codZ = [IO.Compression.ZipFile]::OpenRead($codPath)

# ---- plan: key (lowercase path) -> @{Path; Entry; File}
$plan = [ordered]@{}
foreach ($e in $wocZ.Entries) { if ($e.Name) { $plan[$e.FullName.ToLower()] = @{ Path = $e.FullName; Entry = $e; File = $null } } }
$renamed = @(); $overridden = 0
foreach ($e in $codZ.Entries) {
  if (-not $e.Name) { continue }
  $k = $e.FullName.ToLower()
  if ($plan.Contains($k)) {
    if ($e.FullName -notmatch '/' -and -not (Test-Asset $e.FullName)) {
      $np = $e.FullName + '.cod'; $plan[$np.ToLower()] = @{ Path = $np; Entry = $e; File = $null }; $renamed += $np
    } else { $plan[$k] = @{ Path = $e.FullName; Entry = $e; File = $null }; $overridden++ }
  } else { $plan[$k] = @{ Path = $e.FullName; Entry = $e; File = $null } }
}

# ---- overlay
$ov = Join-Path $PSScriptRoot 'overlay'
$map = @{}
if (Test-Path "$ov\.pk3map") { Get-Content "$ov\.pk3map" | Where-Object { $_ -match '\|' } | ForEach-Object { $a = $_ -split '\|', 2; $map[$a[1]] = $a[0] } }
$ovCount = 0
if (Test-Path $ov) {
  Get-ChildItem $ov -Recurse -File -Force | Where-Object { $_.Name -notin '.pk3map', '.remove', '.compat' } | ForEach-Object {
    $rel = $_.FullName.Substring($ov.Length + 1).Replace('\', '/')
    foreach ($k in $map.Keys) { if ($rel -like "$k/*") { $rel = $map[$k] + $rel.Substring($k.Length) } }
    $plan[$rel.ToLower()] = @{ Path = $rel; Entry = $null; File = $_.FullName }; $ovCount++
  }
  if (Test-Path "$ov\.remove") { Get-Content "$ov\.remove" | Where-Object { $_.Trim() -and -not $_.StartsWith('#') } | ForEach-Object { $plan.Remove($_.Trim().ToLower()) } }
}

# ---- voice-over: the recordings in .\voice and what goes with them (SNDINFO.voice, VillageVoice.wad; see tools\voicelib.ps1). Nothing is added while the folder holds no recording.
$voiceN = 0
if ($Mode -in 'Code', 'Single') {
  . (Join-Path $PSScriptRoot 'tools\voicelib.ps1')
  if ($RawVoices) { $VoiceLevel = [double]::NaN } elseif ([double]::IsNaN($VoiceLevel)) { $VoiceLevel = $script:VoiceLevelDb }
  foreach ($v in @(Get-VoicePlan $PSScriptRoot $codPath (Join-Path $env:TEMP 'woccod_voice') $VoiceDir $VoiceLevel)) { $plan[$v.Path.ToLower()] = @{ Path = $v.Path; Entry = $null; File = $v.File }; $voiceN++ }
}

# ---- optional music: audio files in .\music (see music\README.txt) are levelled to the loudness of the game's own tracks and packed as Music/<NAME>.wav (assets pack);
#      a track called VILLAGE1 becomes the Everwinter Village music: the "music" line of that map in MAPINFO.cod (code pack) is changed to it. With no music folder nothing changes (the village stays silent).
$musicN = 0
$musicDir = Join-Path $PSScriptRoot 'music'
$musicFiles = @(); if (Test-Path $musicDir) { $musicFiles = @(Get-ChildItem $musicDir -File | Where-Object { $_.Extension -match '^\.(mp3|ogg|flac|wav)$' }) }
if ($musicFiles.Count -gt 0 -and $Mode -ne 'Compat') {
  if (-not (Get-Command Write-LeveledWav -ErrorAction SilentlyContinue)) { . (Join-Path $PSScriptRoot 'tools\voicelib.ps1') }
  $md = Join-Path $env:TEMP 'woccod_music'; New-Item -ItemType Directory $md -Force | Out-Null
  if ($Mode -in 'Assets', 'Single') {
    foreach ($m in $musicFiles) {
      $wav = Join-Path $md ($m.BaseName.ToUpper() + '.wav')
      $r = Write-LeveledWav (Join-Path $PSScriptRoot 'uzdoom') $m.FullName $wav $script:MusicLevelDb $script:VoiceCeilingDb 0 1      # ratio 1 = no compression: only a gain (and a limiter if a peak would pass the ceiling)
      if (-not $r) { Write-Warning "music\$($m.Name) could not be read: skipped"; continue }
      $pp = 'Music/' + $m.BaseName.ToUpper() + '.wav'; $plan[$pp.ToLower()] = @{ Path = $pp; Entry = $null; File = $wav }; $musicN++
      Write-Host ('music: {0} levelled to {1:0.#} dBFS (it was {2:0.#}), {3:+0.#;-0.#} dB' -f $m.Name, $r.After, $r.Before, $r.Makeup)
    }
  }
  if ($musicFiles | Where-Object { $_.BaseName -ieq 'VILLAGE1' }) {
    $mi = $plan['mapinfo.cod']
    if (-not $mi -or -not $mi.File) { throw 'music\VILLAGE1: overlay\MAPINFO.cod is not in the plan' }
    $txt = [IO.File]::ReadAllText($mi.File)
    $new = [regex]::Replace($txt, '(?s)(map 10 "EVERWINTER VILLAGE".*?\r?\n)music ""', '${1}music "VILLAGE1"', 1)
    if ($new -eq $txt) { throw 'music\VILLAGE1: the "music" line of map 10 was not found in overlay\MAPINFO.cod' }
    $mf = Join-Path $md 'MAPINFO.cod'; [IO.File]::WriteAllText($mf, $new, (New-Object Text.UTF8Encoding($false))); $mi.File = $mf
  }
}

# ---- co-op: Wrath of Cronos puts the health-bar text of whatever each player aims at into 64 "server" CVars, and in a network game the engine prints every change of a server CVar across the top of the
#      screen ("WOC_NAMETAGS0 changed to ..."). The script that writes them runs on every machine alike, so each machine can keep its own copy ("nosave"): same values, nothing sent, nothing printed.
#      (CVARINFO is changed as it is packed; the original file is not.)
if ($Mode -ne 'Compat' -and $plan.Contains('cvarinfo')) {
  $ci = $plan['cvarinfo']; $latin = [Text.Encoding]::GetEncoding(28591)
  if ($ci.Entry) { $s = $ci.Entry.Open(); $ms = New-Object IO.MemoryStream; $s.CopyTo($ms); $s.Dispose(); $txt = $latin.GetString($ms.ToArray()) } else { $txt = [IO.File]::ReadAllText($ci.File, $latin) }
  $rx = '(?m)^([ \t]*)server([ \t]+noarchive[ \t]+string[ \t]+WOC_(?:HEALTHNUMBERS|NAMETAGS)\d+\b)'
  $found = [regex]::Matches($txt, $rx).Count
  # experience loss on death: Wrath of Cronos takes a third of the level's progress at every death by default ("server int WoC_ExpDeath = 1"; 0 = off, 2 = a third of a whole level).
  # A new game starts with it off (the host can switch it on in the options menu; a value somebody has already saved in their settings file stays).
  $expRx = '(?m)^([ \t]*server[ \t]+int[ \t]+WoC_ExpDeath[ \t]*=[ \t]*)1([ \t]*;)'
  if ([regex]::Matches($txt, $expRx).Count -eq 1) { $txt = [regex]::Replace($txt, $expRx, '${1}0${2}'); Write-Host 'WoC_ExpDeath: default 0 (no experience loss on death)' }
  else { Write-Warning 'CVARINFO: the WoC_ExpDeath line (default 1) was not found; experience loss on death stays on by default' }
  if ($found -eq 0) { Write-Warning 'CVARINFO: the WOC_HEALTHNUMBERS / WOC_NAMETAGS lines were not found; co-op games will print their changes on screen' }
  else {
    $cd = Join-Path $env:TEMP 'woccod_cvars'; New-Item -ItemType Directory $cd -Force | Out-Null
    $cf = Join-Path $cd 'CVARINFO'; [IO.File]::WriteAllText($cf, [regex]::Replace($txt, $rx, '${1}nosave${2}'), $latin)
    $ci.Entry = $null; $ci.File = $cf
    Write-Host "co-op: $found of Wrath of Cronos' target-info CVars made local (no 'changed to' messages)"
  }
}

function Write-Pk3([string]$outFile, [scriptblock]$filter) {
  New-Item -ItemType Directory -Path (Split-Path $outFile) -Force | Out-Null
  if (Test-Path $outFile) { Remove-Item $outFile -Force }
  $fs = [IO.File]::Open($outFile, 'Create'); $zip = New-Object IO.Compression.ZipArchive($fs, 'Create')
  $n = 0
  foreach ($v in $plan.Values) {
    if (-not (& $filter $v.Path)) { continue }
    $ze = $zip.CreateEntry($v.Path, (Get-Method $v.Path)); $dst = $ze.Open()
    $src = if ($v.Entry) { $v.Entry.Open() } else { [IO.File]::OpenRead($v.File) }
    $src.CopyTo($dst); $src.Dispose(); $dst.Dispose(); $n++
  }
  $zip.Dispose(); $fs.Dispose()
  "{0}: {1:N0} files, {2:N1} MB" -f $outFile, $n, ((Get-Item $outFile).Length / 1MB)
}

"Plan: $($plan.Count) lumps  (CoD overrides: $overridden, root lumps kept as .cod: $($renamed -join ', '), overlay files: $ovCount, voice-over files: $voiceN, music files: $musicN)"
switch ($Mode) {
  'Code'   { Write-Pk3 (Join-Path $OutDir 'HEXENPRW_code.pk3')   { param($p) -not (Test-Asset $p) } }
  'Assets' { Write-Pk3 (Join-Path $OutDir 'HEXENPRW_assets.pk3') { param($p) Test-Asset $p } }
  'Single' { Write-Pk3 (Join-Path $OutDir 'HEXENPRW.pk3')        { param($p) $true } }
  'Compat' {
    $list = @(Get-Content "$ov\.compat" | Where-Object { $_.Trim() -and -not $_.StartsWith('#') } | ForEach-Object { $_.Trim().ToLower() })
    Write-Pk3 (Join-Path $OutDir 'CoD_WoC7_compat.pk3') { param($p) $list -contains $p.ToLower() }
  }
}
$wocZ.Dispose(); $codZ.Dispose()
"Done in {0:N1}s" -f $sw.Elapsed.TotalSeconds
