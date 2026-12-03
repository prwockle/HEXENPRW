<#
  Builds the fan map packs (upstream\ANW.pk3, upstream\shadowsofcronos.wad, upstream\realmsofcronos.pk3) into files the game can load next to Wrath of Cronos and
  Cult of Despair:   dist\pack_anw.pk3   dist\pack_soc.pk3   dist\pack_roc.pk3
  The upstream files are never modified. A pack cannot simply be loaded as it is: it uses the same map names and level numbers as Cult of Despair, and it brings
  actors, sprites, sounds and textures that would REPLACE Wrath of Cronos' own in every map. The rule used here: the base game always wins; the pack only keeps
  what is new. Everything that is changed is printed while the script runs. Needs dist\HEXENPRW_assets.pk3 and HEXENPRW_code.pk3 (build.ps1) and uzdoom\HEXEN.WAD.

    .\tools\import-packs.ps1               all packs that are built so far
    .\tools\import-packs.ps1 -Pack anw

  Common to every pack:
    maps         renamed (ANW01 ...), own level numbers (CoD owns 1-28 and 40-42), the teleport lines inside the maps (special 74) rewritten, all in hub cluster 1 like CoD
    DECORATE     an actor that already exists in the base game is dropped (the base one is used), duplicates inside the pack keep the last, "replaces" clauses are removed
                 (they would change every map), editor numbers move to a private range, monsters that are only re-skinned copies of a base monster become the base monster
    sprites      a sprite prefix the base game already has is renamed (ZNxx) if a kept actor uses it, otherwise its files are dropped
    sounds       sound files and logical sound names the base game already has are dropped
    textures     a texture the base game already has is renamed (same length, first letter Z) and the maps are rewritten to match
    GLDEFS       lights for dropped actors and light names the base game already has are removed
#>
param([string]$Pack = 'all', [string]$Out)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
if (-not $Out) { $Out = Join-Path $root 'dist' }
. (Join-Path $PSScriptRoot 'packlib.ps1')
. (Join-Path $PSScriptRoot 'packdoom.ps1')
. (Join-Path $PSScriptRoot 'pack-her.ps1')
. (Join-Path $PSScriptRoot 'pack-dm2.ps1')

# DECORATE written for an older engine: "NoDelay" only works on the first state right after "Spawn:" now (anything else is a script error that stops the game from starting)
function Fix-NoDelay([string]$text) {
  $out = New-Object System.Collections.Generic.List[string]; $prev = ''; $fixed = 0
  foreach ($line in ($text -split "`r?`n")) {
    if ($line -match '(?i)\bNoDelay\b' -and $prev -notmatch '(?i)^\s*Spawn\s*:\s*$') { $line = [regex]::Replace($line, '(?i)\s*\bNoDelay\b', ''); $fixed++ }
    $out.Add($line); if ($line.Trim()) { $prev = $line }
  }
  if ($fixed) { Write-Host "    DECORATE: $fixed misplaced NoDelay removed" }
  $out -join "`r`n"
}

# ---- the generic part: turns a pack's DECORATE / SNDINFO / GLDEFS / sprites / textures into base-safe ones ----
# $cfg: prefix (3 letters for private names), dropActors (names to drop on top of "already in the base game"), baseEdnums (old ednum -> base class the map thing becomes)
function Convert-Decorate($cfg, [string]$text, $BI) {
  $blocks = Split-DecorateBlocks $text
  $keep = New-Object System.Collections.Generic.List[object]; $dropped = New-Object System.Collections.Generic.List[string]
  $ednumToBase = @{}                                    # old editor number -> base class it should spawn now
  for ($i = 0; $i -lt $blocks.Count; $i++) {
    $b = $blocks[$i]; if (-not $b.name) { continue }
    # a later definition of the same actor inside the pack wins (the pack's own duplicates)
    $later = $false; for ($j = $i + 1; $j -lt $blocks.Count; $j++) { if ($blocks[$j].name -ieq $b.name) { $later = $true; break } }
    if ($later) { $dropped.Add("$($b.name) (duplicate)"); continue }
    $drop = $BI.Classes.Contains($b.name) -or ($cfg.dropActors -contains $b.name)
    if ($drop) {
      $dropped.Add($b.name)
      if ($b.ednum) { $ednumToBase[$b.ednum] = $(if ($BI.Classes.Contains($b.name)) { $b.name } else { $b.parent }) }
      continue
    }
    $keep.Add($b)
  }
  Write-Host ("    DECORATE: {0} actor(s) kept, {1} dropped: {2}" -f $keep.Count, $dropped.Count, (($dropped | Select-Object -First 40) -join ', '))
  @{ keep = $keep; ednumToBase = $ednumToBase }
}

# one number per editor number: kept actors keep their own class, dropped ones spawn a base class
function New-EdnumPlan($cfg, $keep, $ednumToBase) {
  $plan = @{}; $n = $cfg.ednumStart
  $all = @(); foreach ($b in $keep) { if ($b.ednum) { $all += [pscustomobject]@{ old = $b.ednum; cls = $b.name } } }
  foreach ($k in ($ednumToBase.Keys | Sort-Object { [int]$_ })) { $all += [pscustomobject]@{ old = $k; cls = $ednumToBase[$k] } }
  foreach ($a in ($all | Sort-Object { [int]$_.old })) { $plan[$a.old] = @{ new = $n; cls = $a.cls }; $n++ }
  $plan
}

function Convert-PackSprites($cfg, $keep, $BI, $names) {
  # $names: the pack's sprite file base names. Returns rename map (prefix -> new prefix) and the set of prefixes to drop
  $used = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
  foreach ($b in $keep) { foreach ($p in (Get-SpritePrefixes $b.text)) { [void]$used.Add($p) } }
  $mine = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
  foreach ($n in $names) { if ($n.Length -ge 4) { [void]$mine.Add($n.Substring(0, 4)) } }
  $rename = @{}; $drop = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase); $k = 0
  foreach ($p in ($mine | Sort-Object)) {
    if (-not $BI.SpritePrefix.Contains($p)) { continue }
    if ($used.Contains($p)) {
      do { $new = ('{0}{1:00}' -f $cfg.spritePrefix, $k); $k++ } while ($BI.SpritePrefix.Contains($new) -or $mine.Contains($new))
      $rename[$p.ToUpper()] = $new
    } else { [void]$drop.Add($p) }
  }
  Write-Host ("    sprites: {0} prefix(es) renamed ({1}), {2} dropped because the base game has them and no kept actor uses them ({3})" -f $rename.Count, (($rename.GetEnumerator() | Sort-Object Name | ForEach-Object { "$($_.Key)->$($_.Value)" }) -join ' '), $drop.Count, (($drop | Sort-Object) -join ' '))
  @{ rename = $rename; drop = $drop }
}

function Convert-Sndinfo([string]$text, $BI) {
  $out = New-Object System.Collections.Generic.List[string]; $dropped = 0; $inBlock = $false
  foreach ($line in ($text -split "`r?`n")) {
    $l = ($line -replace ';.*$', '').Trim()
    if ($inBlock) { if (-not $skipBlock) { $out.Add($line) }; if ($l -match '\}') { $inBlock = $false }; continue }
    if (-not $l) { $out.Add($line); continue }
    $name = $null
    if ($l -match '^\$(?:random|alias|limit|pitchshift|pitchshiftrange|volume|rolloff|attenuation)\s+(\S+)') { $name = $Matches[1] }
    elseif ($l -match '^\$') { $out.Add($line); continue }
    elseif ($l -match '^([^\s\{\}]+)\s+\S+') { $name = $Matches[1] }
    if ($name -and $BI.Logical.Contains($name)) {
      $dropped++
      if ($l -match '^\$random' -and $l -notmatch '\}') { $inBlock = $true; $skipBlock = $true } else { $inBlock = $false }
      continue
    }
    if ($l -match '^\$random' -and $l -notmatch '\}') { $inBlock = $true; $skipBlock = $false }
    $out.Add($line)
  }
  Write-Host "    SNDINFO: $dropped definition(s) dropped because the base game already defines that sound name"
  ($out -join "`r`n")
}

function Convert-Gldefs([string]$text, $keepNames, $spriteRename, $BI) {
  $removed = 0; $kept = 0
  # object blocks (one level of nested braces)
  $text = [regex]::Replace($text, '(?is)\bobject\s+("?)([\w@\-]+)\1\s*\{(?:[^{}]|\{[^{}]*\})*\}', {
      param($m) $nm = $m.Groups[2].Value
      if ($keepNames -contains $nm) { $script:gk++; $m.Value } else { $script:gr++; '' } })
  $text = [regex]::Replace($text, '(?is)\b(pointlight|pulselight|flickerlight2|flickerlight|sectorlight)\s+("?)([\w\-]+)\2\s*\{[^{}]*\}', {
      param($m) if ($BI.Lights.Contains($m.Groups[3].Value)) { $script:gr++; '' } else { $m.Value } })
  foreach ($k in $spriteRename.Keys) { $text = [regex]::Replace($text, "(?i)\b$k([A-Z0-9])\b", ($spriteRename[$k] + '$1')) }
  Write-Host "    GLDEFS: $script:gr light/object definition(s) removed (dropped actors or names the base game already has)"
  $text
}

# ====================================================================================================================================================
function Build-Anw {
  $src = Join-Path $root 'upstream\ANW.pk3'
  if (-not (Test-Path $src)) { Write-Host "A New World: upstream\ANW.pk3 is missing, skipped."; return }
  $dst = Join-Path $Out 'pack_anw.pk3'; if (Test-Path $dst) { Remove-Item $dst -Force }
  Write-Host "A New World -> $dst"
  $BI = Get-BaseInfo $root
  $cfg = @{ ednumStart = 24000; spritePrefix = 'ZN'
            # the pack's re-skinned copies of base monsters and torches: a map thing becomes the base monster (the base game then applies its own rules to it)
            dropActors = @('Weredragon', 'Iron_Lich', 'UndeadWarrior', 'GhostWarrior', 'Ophidian', 'Gargoyle', 'GargoyleLeader', 'ZFireBull1', 'BrassTorch1', 'ZTwinedTorch1', 'ZWallTorch1', 'ZWallTorchUnlit1', 'ZTwinedTorchUnlit1') }
  $zin = [IO.Compression.ZipFile]::OpenRead($src)
  $entries = @($zin.Entries | Where-Object { $_.Name })
  $mapsOrig = @{}
  # ---- DECORATE
  $decEntry = $entries | Where-Object { $_.FullName -ieq 'DECORATE.txt' }
  $dec = Convert-Decorate $cfg (Read-ZipText $decEntry) $BI
  $plan = New-EdnumPlan $cfg $dec.keep $dec.ednumToBase
  $typeMap = @{}; foreach ($k in $plan.Keys) { $typeMap[$k] = $plan[$k].new }
  Write-Host ("    editor numbers: " + (($plan.GetEnumerator() | Sort-Object { [int]$_.Key } | ForEach-Object { "$($_.Key)->$($_.Value.new)=$($_.Value.cls)" }) -join '  '))
  # ---- sprites
  $sprNames = @($entries | Where-Object { $_.FullName -imatch '^sprites/' } | ForEach-Object { [IO.Path]::GetFileNameWithoutExtension($_.Name) })
  $spr = Convert-PackSprites $cfg $dec.keep $BI $sprNames
  # ---- textures that the base game has too
  $texMap = @{}
  foreach ($e in ($entries | Where-Object { $_.FullName -imatch '^textures/' })) {
    $n = [IO.Path]::GetFileNameWithoutExtension($e.Name)
    if ($BI.Textures.Contains($n)) { $new = 'Z' + $n.Substring(1); $texMap[$n.ToUpper()] = $new.ToUpper() }
  }
  Write-Host ("    textures: {0} renamed ({1})" -f $texMap.Count, (($texMap.GetEnumerator() | Sort-Object Name | ForEach-Object { "$($_.Key)->$($_.Value)" }) -join ' '))
  # ---- write the pack
  $fs = [IO.File]::Open($dst, 'Create'); $zout = New-Object IO.Compression.ZipArchive($fs, [IO.Compression.ZipArchiveMode]::Create)
  $droppedFiles = 0
  foreach ($e in $entries) {
    $name = $e.FullName
    switch -Regex ($name) {
      '^(?i)MAPINFO\.txt$' { continue }                                               # generated below
      '^(?i)DECORATE\.txt$' { continue }                                              # written below
      '^(?i)GLDEFS\.txt$' { continue }
      '^(?i)SNDINFO\.txt$' { continue }
      '^(?i)maps/MAP(\d\d)\.wad$' {
        $nn = $Matches[1]
        $wb = Patch-HexenMap (Read-ZipBytes $e) $typeMap 100 9 $texMap "MAP$nn"
        Add-ZipBytes $zout "maps/ANW$nn.wad" $wb; continue }
      '^(?i)sprites/' {
        $base = [IO.Path]::GetFileNameWithoutExtension($e.Name); $ext = [IO.Path]::GetExtension($e.Name); $pfx = $base.Substring(0, [Math]::Min(4, $base.Length)).ToUpper()
        if ($spr.drop.Contains($pfx)) { $droppedFiles++; continue }
        if ($spr.rename.ContainsKey($pfx)) { Add-ZipBytes $zout ('sprites/' + $spr.rename[$pfx] + $base.Substring(4) + $ext) (Read-ZipBytes $e); continue }
        Add-ZipBytes $zout $name (Read-ZipBytes $e); continue }
      '^(?i)sounds/' {
        $base = [IO.Path]::GetFileNameWithoutExtension($e.Name)
        if ($BI.Lumps.Contains($base) -or $BI.SoundNames.Contains($base)) { $droppedFiles++; continue }
        Add-ZipBytes $zout $name (Read-ZipBytes $e); continue }
      '^(?i)textures/' {
        $base = [IO.Path]::GetFileNameWithoutExtension($e.Name); $ext = [IO.Path]::GetExtension($e.Name)
        if ($texMap.ContainsKey($base.ToUpper())) { Add-ZipBytes $zout ('textures/' + $texMap[$base.ToUpper()] + $ext) (Read-ZipBytes $e); continue }
        Add-ZipBytes $zout $name (Read-ZipBytes $e); continue }
      default { Add-ZipBytes $zout $name (Read-ZipBytes $e) }
    }
  }
  Write-Host "    $droppedFiles sprite/sound file(s) dropped (the base game has them)"
  # DECORATE: kept actors, editor numbers moved, sprite prefixes renamed
  $dtext = "// Generated by tools\import-packs.ps1 from A New World's DECORATE (see that script for what was changed)`r`n"
  foreach ($b in $dec.keep) {
    $t = $b.text
    if ($b.ednum) { $rx = New-Object Text.RegularExpressions.Regex('(?is)^(\s*(?://[^\n]*\n\s*)*actor\s+[\w@\-]+\s*(?::\s*[\w@\-]+)?\s*)(?:replaces\s+[\w@\-]+\s*)?\d+'); $t = $rx.Replace($t, ('${1}' + $plan[$b.ednum].new), 1) }
    else { $rx = New-Object Text.RegularExpressions.Regex('(?is)\s+replaces\s+[\w@\-]+'); $t = $rx.Replace($t, '', 1) }
    foreach ($k in $spr.rename.Keys) { $t = [regex]::Replace($t, "(?im)^(\s*)$k(\s+[A-Z\[\]\\]+\s+-?\d+)", ('${1}' + $spr.rename[$k] + '${2}')) }
    $dtext += $t + "`r`n`r`n"
  }
  Add-ZipText $zout 'DECORATE.txt' $dtext
  # SNDINFO / GLDEFS
  $script:gr = 0; $script:gk = 0
  $sentry = $entries | Where-Object { $_.FullName -ieq 'SNDINFO.txt' }; if ($sentry) { Add-ZipText $zout 'SNDINFO.txt' (Convert-Sndinfo (Read-ZipText $sentry) $BI) }
  $gentry = $entries | Where-Object { $_.FullName -ieq 'GLDEFS.txt' }
  if ($gentry) { Add-ZipText $zout 'GLDEFS.txt' (Convert-Gldefs (Read-ZipText $gentry) @($dec.keep | ForEach-Object { $_.name }) $spr.rename $BI) }
  # MAPINFO: the maps, and the editor numbers of dropped actors that now spawn base monsters
  $maps = @(
    @{ n = 1; title = 'Cronos: Sentinel Island';                    sky = 'SKYFOG'; music = 'MAP01' },
    @{ n = 2; title = 'Vardorzal: Nalderazan Outpost';              sky = 'SKY4';   music = 'MAP02' },
    @{ n = 3; title = 'Vardorzal: Eastern Alden-Wood';              sky = 'SKY10';  music = 'MAP03' },
    @{ n = 4; title = 'Vardorzal: Somna Temple District';           sky = 'SKY30';  music = 'MAP04' },
    @{ n = 5; title = 'Vardorzal: Tajiian Temple of the Moon';      sky = 'SKY10';  music = 'MAP05' },
    @{ n = 6; title = 'Vardorzal: Swamplorn Fortress';              sky = 'SKYFOG'; music = 'MAP06' },
    @{ n = 8; title = 'Vardorzal: Drathial Outpost';                sky = 'SKYFOG'; music = 'CHARTR' },
    @{ n = 9; title = 'Vardorzal: Dark Sanctum';                    sky = 'SKY1';   music = 'DARS' })
  $mi = "// Generated by tools\import-packs.ps1: A New World's maps in the hub cluster of Cult of Despair (cluster 1), level numbers 101-109.`r`n"
  foreach ($m in $maps) { $nn = '{0:00}' -f $m.n
    $mi += "map ANW$nn `"$($m.title)`"`r`n{`r`n`tlevelnum = $(100 + $m.n)`r`n`tcluster = 1`r`n`tsky1 = `"$($m.sky)`", 0`r`n`tmusic = `"$($m.music)`"`r`n`tnext = `"ANW$nn`"`r`n}`r`n`r`n" }
  $mi += "DoomEdNums`r`n{`r`n"
  foreach ($k in ($plan.Keys | Sort-Object { [int]$_ })) { if ($plan[$k].cls -notin @($dec.keep | ForEach-Object { $_.name })) { $mi += "`t$($plan[$k].new) = `"$($plan[$k].cls)`"`r`n" } }
  $mi += "}`r`n"
  # the kept actors' numbers are declared in DECORATE itself
  Add-ZipText $zout 'MAPINFO' $mi
  # animated flats that were renamed need their animation back (Heretic's water: FLTWAWA1-3)
  if ($texMap.ContainsKey('FLTWAWA1')) { Add-ZipText $zout 'ANIMDEFS' "flat $($texMap['FLTWAWA1'])`r`n`tpic $($texMap['FLTWAWA1']) tics 8`r`n`tpic $($texMap['FLTWAWA2']) tics 8`r`n`tpic $($texMap['FLTWAWA3']) tics 8`r`n" }
  $zout.Dispose(); $fs.Close(); $zin.Dispose()
  Write-Host "  done: $([math]::Round((Get-Item $dst).Length / 1MB, 1)) MB"
}


# ====================================================================================================================================================
# SHADOWS OF CRONOS: a classic Hexen PWAD (maps, patches, flats, TEXTURE1/PNAMES, 3 music lumps). No actors of its own: WoC treats its monsters like any Hexen map's.
# Converted to a pk3: every map its own nested wad (maps\SOCnn.wad), patches\ and flats\ folders, TEXTURE1/PNAMES at the root.
function Build-Soc {
  $src = Join-Path $root 'upstream\shadowsofcronos.wad'
  if (-not (Test-Path $src)) { Write-Host "Shadows of Cronos: upstream\shadowsofcronos.wad is missing, skipped."; return }
  $dst = Join-Path $Out 'pack_soc.pk3'; if (Test-Path $dst) { Remove-Item $dst -Force }
  Write-Host "Shadows of Cronos -> $dst"
  $BI = Get-BaseInfo $root
  $wb = [IO.File]::ReadAllBytes($src); $dir = Get-WadDir $wb
  $idx = @{}; foreach ($l in $dir) { if (-not $idx.ContainsKey($l.name)) { $idx[$l.name] = $l.i } }
  # ---- TEXTURE1: the pack carries a copy of most of Hexen's own textures. Entries identical to the game file's are dropped (the base game's are used: animations,
  #      replacements by Wrath of Cronos all keep working); entries that differ but share a name with the base game get a new name (same length, first letter Z).
  $texMap = @{}
  $t1 = $dir | Where-Object name -eq 'TEXTURE1' | Select-Object -First 1
  $t1b = New-Object byte[] $t1.size; [Array]::Copy($wb, $t1.pos, $t1b, 0, $t1.size)
  $pn = $dir | Where-Object name -eq 'PNAMES' | Select-Object -First 1; $pnb = New-Object byte[] $pn.size; [Array]::Copy($wb, $pn.pos, $pnb, 0, $pn.size)
  $packSigs = Get-TextureSigs $t1b (Get-PNames $pnb)
  $iw = [IO.File]::ReadAllBytes((Join-Path $root 'uzdoom\HEXEN.WAD')); $idir = Get-WadDir $iw
  $baseSigs = @{}
  $ip = $idir | Where-Object name -eq 'PNAMES' | Select-Object -First 1; $ipb = New-Object byte[] $ip.size; [Array]::Copy($iw, $ip.pos, $ipb, 0, $ip.size); $ipn = Get-PNames $ipb
  foreach ($tn in 'TEXTURE1', 'TEXTURE2') { $it = $idir | Where-Object name -eq $tn | Select-Object -First 1; if ($it -and $it.size -gt 8) { $ib = New-Object byte[] $it.size; [Array]::Copy($iw, $it.pos, $ib, 0, $it.size); $sg = Get-TextureSigs $ib $ipn; foreach ($k in $sg.Keys) { $baseSigs[$k] = $sg[$k] } } }
  $keep = @{}; $same = 0
  $own = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase); foreach ($k in $packSigs.Keys) { [void]$own.Add($k) }
  foreach ($nm in ($packSigs.Keys | Sort-Object)) {
    if ($baseSigs.ContainsKey($nm) -and $baseSigs[$nm] -eq $packSigs[$nm]) { $same++; continue }          # the same as the game file's: not needed
    if ($BI.Textures.Contains($nm)) {
      $new = 'Z' + $nm.Substring(1); $k = 0
      while ($BI.Textures.Contains($new) -or $own.Contains($new)) { $k++; $new = 'Z' + $k + $nm.Substring(2) }
      [void]$own.Add($new); $texMap[$nm] = $new; $keep[$nm] = $new
    } else { $keep[$nm] = $nm }
  }
  $t1b = New-Texture1 $t1b $keep
  Write-Host ("    TEXTURE1: {0} textures; {1} identical to Hexen's (dropped), {2} kept as they are, {3} renamed because the base game has a DIFFERENT one ({4})" -f $packSigs.Count, $same, ($keep.Count - $texMap.Count), $texMap.Count, (($texMap.GetEnumerator() | Sort-Object Name | Select-Object -First 30 | ForEach-Object { "$($_.Key)->$($_.Value)" }) -join ' '))
  # ---- patches and flats the base game has too would replace its own: report
  $clash = @(); foreach ($sec in @(@($idx['PP_START'], $idx['PP_END']), @($idx['FF_START'], $idx['F_END']))) { for ($i = $sec[0] + 1; $i -lt $sec[1]; $i++) { if ($BI.Textures.Contains($dir[$i].name) -and $dir[$i].size -gt 0) { $clash += $dir[$i].name } } }
  if ($clash.Count) { Write-Host "    WARNING: $($clash.Count) patch/flat lump(s) have the same name as one of the base game: $($clash -join ' ')" } else { Write-Host '    patches and flats: no name clashes with the base game' }
  # ---- write the pack
  $fs = [IO.File]::Open($dst, 'Create'); $zout = New-Object IO.Compression.ZipArchive($fs, [IO.Compression.ZipArchiveMode]::Create)
  $titles = @('CRONOS SANCTUARY', 'CENOTAPH', 'GARDEN OF GAEA', 'CHRONOS OUTPOST', 'FOREST OF TIME', 'DEPRESSED OLD LADIES')
  $skies = @(@('SKYWALL', 0, 'SKY1', 64, $false), @('SKYFOG2', 20, 'SKYFOG', 60, $true), @('SKYWALL2', 0, 'SKY2', 32, $false), @('SKY4', 0, 'SKY4', 0, $false), @('SKYWALL', 0, 'SKY1', 32, $false), @('SKY4', 0, 'SKY4', 0, $false))
  $nextMarker = @($idx['MAP01'], $idx['MAP02'], $idx['MAP03'], $idx['MAP04'], $idx['MAP05'], $idx['MAP06'], $idx['HISTORY'])
  for ($m = 0; $m -lt 6; $m++) {
    $lumps = Get-WadLumps $wb $dir $nextMarker[$m] ($nextMarker[$m + 1] - 1)
    $nested = New-WadBytes $lumps
    $nn = '{0:00}' -f ($m + 1)
    $nested = Patch-HexenMap $nested @{} 200 6 $texMap "MAP$nn"
    Add-ZipBytes $zout "maps/SOC$nn.wad" $nested
  }
  foreach ($sec in @(@($idx['PP_START'], $idx['PP_END'], 'patches'), @($idx['FF_START'], $idx['F_END'], 'flats'))) {
    for ($i = $sec[0] + 1; $i -lt $sec[1]; $i++) { if ($dir[$i].size -gt 0) { $by = New-Object byte[] $dir[$i].size; [Array]::Copy($wb, $dir[$i].pos, $by, 0, $dir[$i].size); Add-ZipBytes $zout "$($sec[2])/$($dir[$i].name).lmp" $by } }
  }
  foreach ($nm in 'CRONOS', 'CTOWER', 'TFORST') { $l = $dir | Where-Object name -eq $nm | Select-Object -First 1; if ($l) { $by = New-Object byte[] $l.size; [Array]::Copy($wb, $l.pos, $by, 0, $l.size); Add-ZipBytes $zout "music/$nm.lmp" $by } }
  Add-ZipBytes $zout 'TEXTURE1' $t1b
  foreach ($nm in 'TEXTURE2', 'PNAMES') { $l = $dir | Where-Object name -eq $nm | Select-Object -First 1; if ($l -and $l.size -gt 8) { $by = New-Object byte[] $l.size; [Array]::Copy($wb, $l.pos, $by, 0, $l.size); Add-ZipBytes $zout $nm $by } }
  $sn = $dir | Where-Object name -eq 'SNDINFO' | Select-Object -First 1
  if ($sn) { Add-ZipText $zout 'SNDINFO' (Convert-Sndinfo ([Text.Encoding]::GetEncoding(28591).GetString($wb, $sn.pos, $sn.size)) $BI) }
  $mi = "// Generated by tools\import-packs.ps1: Shadows of Cronos' maps in the hub cluster of Cult of Despair (cluster 1), level numbers 201-206.`r`n"
  for ($m = 0; $m -lt 6; $m++) { $nn = '{0:00}' -f ($m + 1); $s = $skies[$m]
    $mi += "map SOC$nn `"$($titles[$m])`"`r`n{`r`n`tlevelnum = $(201 + $m)`r`n`tcluster = 1`r`n`tsky1 = `"$($s[0])`", $($s[1])`r`n"
    if ($s[2] -ne $s[0] -or $s[3] -ne $s[1]) { $mi += "`tsky2 = `"$($s[2])`", $($s[3])`r`n`tdoublesky`r`n" }
    if ($s[4]) { $mi += "`tfadetable = `"fogmap`"`r`n" }
    $mi += "`tnext = `"SOC$nn`"`r`n}`r`n`r`n" }
  Add-ZipText $zout 'MAPINFO' $mi
  $zout.Dispose(); $fs.Close()
  Write-Host "  done: $([math]::Round((Get-Item $dst).Length / 1MB, 1)) MB"
}
# ====================================================================================================================================================
# REALMS OF CRONOS: ten maps (UDMF, one classic) around a hub (map01) with its own actors, scripts (a library loaded for every map: harmless, no OPEN scripts), keys (locks 12-25),
# 1200+ textures. Its own versions of Bishop (replaces Bishop) and Korax (replaces Korax) and a LavaGolem / palm trees that the base game has too are dropped: the base game's are used.
function Build-Roc {
  $src = Join-Path $root 'upstream\realmsofcronos.pk3'
  if (-not (Test-Path $src)) { Write-Host "Realms of Cronos: upstream\realmsofcronos.pk3 is missing, skipped."; return }
  $dst = Join-Path $Out 'pack_roc.pk3'; if (Test-Path $dst) { Remove-Item $dst -Force }
  Write-Host "Realms of Cronos -> $dst"
  $BI = Get-BaseInfo $root
  $cfg = @{ ednumStart = 24100; spritePrefix = 'ZR'; dropActors = @('BishopROC', 'Korax2') }
  $zin = [IO.Compression.ZipFile]::OpenRead($src)
  $entries = @($zin.Entries | Where-Object { $_.Name })
  $byName = @{}; foreach ($e in $entries) { $byName[$e.FullName.ToLower()] = $e }
  # ---- DECORATE: all the decorate.* lumps together
  $decEntries = @($entries | Where-Object { $_.FullName -imatch '^decorate' })
  $dec = Convert-Decorate $cfg (($decEntries | ForEach-Object { Read-ZipText $_ }) -join "`r`n") $BI
  $keepNames = @($dec.keep | ForEach-Object { $_.name })
  # ---- editor numbers: the pack's MAPINFO lists them (300-391), some actors carry one inline
  $miText = Read-ZipText $byName['mapinfo']
  $pairs = @{}                                              # old number -> class
  foreach ($b in $dec.keep) { if ($b.ednum) { $pairs[$b.ednum] = $b.name } }
  foreach ($k in $dec.ednumToBase.Keys) { $pairs[$k] = $dec.ednumToBase[$k] }
  $di = $miText.IndexOf('Doomednums', [StringComparison]::OrdinalIgnoreCase)
  foreach ($m in [regex]::Matches($miText.Substring($di), '(?m)^\s*(\d+)\s*=\s*"?([\w@\-]+)"?')) { $cls = $m.Groups[2].Value
    if ($keepNames -contains $cls) { $pairs[$m.Groups[1].Value] = $cls }
    elseif ($BI.Classes.Contains($cls)) { $pairs[$m.Groups[1].Value] = $cls }                       # a class the base game has too: the base one is spawned
    elseif ($cfg.dropActors -contains $cls) { Write-Host "    editor number $($m.Groups[1].Value) = $cls (dropped): its map things keep the base game's number" }
    else { Write-Host "    WARNING: editor number $($m.Groups[1].Value) names '$cls', which is not defined anywhere" } }
  $plan = @{}; $n = $cfg.ednumStart; foreach ($k in ($pairs.Keys | Sort-Object { [int]$_ })) { $plan[$k] = @{ new = $n; cls = $pairs[$k] }; $n++ }
  $typeMap = @{}; foreach ($k in $plan.Keys) { $typeMap[$k] = $plan[$k].new }
  Write-Host "    editor numbers: $($plan.Count) moved to $($cfg.ednumStart)-$($n - 1)"
  # ---- sprites / textures / sounds
  $sprNames = @($entries | Where-Object { $_.FullName -imatch '^sprites/' } | ForEach-Object { [IO.Path]::GetFileNameWithoutExtension($_.Name) })
  $spr = Convert-PackSprites $cfg $dec.keep $BI $sprNames
  $texMap = @{}
  foreach ($e in ($entries | Where-Object { $_.FullName -imatch '^(textures|flats)/' })) {
    $nm = [IO.Path]::GetFileNameWithoutExtension($e.Name)
    if ($BI.Textures.Contains($nm)) { $new = 'Z' + $nm.Substring(1); if ($BI.Textures.Contains($new)) { $new = 'Y' + $nm.Substring(1) }; $texMap[$nm.ToUpper()] = $new.ToUpper() }
  }
  Write-Host ("    textures/flats renamed: {0} ({1})" -f $texMap.Count, (($texMap.GetEnumerator() | Sort-Object Name | ForEach-Object { "$($_.Key)->$($_.Value)" }) -join ' '))
  # ---- write the pack
  $fs = [IO.File]::Open($dst, 'Create'); $zout = New-Object IO.Compression.ZipArchive($fs, [IO.Compression.ZipArchiveMode]::Create)
  $droppedFiles = 0
  foreach ($e in $entries) {
    $name = $e.FullName; $lower = $name.ToLower()
    if ($lower -match '^decorate' -or $lower -eq 'zscript' -or $lower -eq 'mapinfo' -or $lower -eq 'credits' -or $lower -eq 'mty stuff' -or $lower -eq 'maps/titlemap.wad') { continue }   # replaced below / not needed
    if ($lower -match '^maps/map(\d\d)\.wad$') {
      $nn = $Matches[1]; $mb = Read-ZipBytes $e
      $mdir = Get-WadDir $mb; $isUdmf = ($mdir.Count -gt 1 -and $mdir[1].name -eq 'TEXTMAP')      # the lump right after the map marker decides (map05 carries a stray TEXTMAP behind classic lumps)
      if ($isUdmf) { $wb = Patch-UdmfMap $mb $typeMap 230 12 $texMap "map$nn" } else { $wb = Patch-HexenMap $mb $typeMap 230 12 $texMap "map$nn" }
      Add-ZipBytes $zout "maps/ROC$nn.wad" $wb; continue }
    if ($lower -like 'sprites/*') {
      $base = [IO.Path]::GetFileNameWithoutExtension($e.Name); $ext = [IO.Path]::GetExtension($e.Name); $pfx = $base.Substring(0, [Math]::Min(4, $base.Length)).ToUpper()
      if ($spr.drop.Contains($pfx)) { $droppedFiles++; continue }
      if ($spr.rename.ContainsKey($pfx)) { Add-ZipBytes $zout ('sprites/' + $spr.rename[$pfx] + $base.Substring(4) + $ext) (Read-ZipBytes $e); continue }
      Add-ZipBytes $zout $name (Read-ZipBytes $e); continue }
    if ($lower -like 'sounds/*' -or $lower -like 'music/*') {
      $base = [IO.Path]::GetFileNameWithoutExtension($e.Name)
      if ($BI.Lumps.Contains($base) -or $BI.SoundNames.Contains($base)) { $droppedFiles++; continue }
      Add-ZipBytes $zout $name (Read-ZipBytes $e); continue }
    if ($lower -match '^(textures|flats)/') {
      $base = [IO.Path]::GetFileNameWithoutExtension($e.Name); $ext = [IO.Path]::GetExtension($e.Name); $dir2 = [IO.Path]::GetDirectoryName($name).Replace('\', '/')
      if ($texMap.ContainsKey($base.ToUpper())) { Add-ZipBytes $zout ("$dir2/" + $texMap[$base.ToUpper()] + $ext) (Read-ZipBytes $e); continue }
      Add-ZipBytes $zout $name (Read-ZipBytes $e); continue }
    if ($lower -like 'sndinfo*') { Add-ZipText $zout $name (Convert-Sndinfo (Read-ZipText $e) $BI); continue }
    if ($lower -like 'gldefs*') { $script:gr = 0; $script:gk = 0; Add-ZipText $zout $name (Convert-Gldefs (Read-ZipText $e) $keepNames $spr.rename $BI); continue }
    if ($lower -eq 'lockdefs') {
      # the base game has locks 1-11 (Hexen's own); only the pack's new keys, locks 12-25, are kept
      $lt = Read-ZipText $e; $out = ''
      foreach ($m in [regex]::Matches($lt, '(?is)\block\s+(\d+)\s+\w+\s*\{[^{}]*\}')) { if ([int]$m.Groups[1].Value -ge 12) { $out += $m.Value + "`r`n`r`n" } }
      Add-ZipText $zout $name $out; continue }
    if ($lower -eq 'modeldef') {
      $dropped = @($dec.ednumToBase.Values) + $cfg.dropActors
      $mt = Read-ZipText $e; $mt = [regex]::Replace($mt, '(?is)\bModel\s+([\w\-]+)\s*\{[^{}]*\}', { param($m) if ($BI.Classes.Contains($m.Groups[1].Value) -and ($keepNames -notcontains $m.Groups[1].Value)) { '' } else { $m.Value } })
      Add-ZipText $zout $name $mt; continue }
    if ($lower -in 'textures', 'textures.modelsprites', 'animdefs') {
      $tt = Read-ZipText $e
      foreach ($k in $texMap.Keys) { $tt = [regex]::Replace($tt, "(?i)(?<![\w])$k(?![\w])", $texMap[$k]) }
      foreach ($k in $spr.rename.Keys) { $tt = [regex]::Replace($tt, "(?i)(?<![\w])$k(?![\w])", $spr.rename[$k]) }
      Add-ZipText $zout $name $tt; continue }
    Add-ZipBytes $zout $name (Read-ZipBytes $e)
  }
  Write-Host "    $droppedFiles sprite/sound/music file(s) dropped (the base game has them)"
  # DECORATE (one lump): kept actors, inline editor numbers removed (MAPINFO gives them now), sprite prefixes renamed
  $dtext = "// Generated by tools\import-packs.ps1 from Realms of Cronos' decorate.* lumps (see that script for what was changed)`r`n"
  foreach ($b in $dec.keep) {
    $tx = $b.text
    $rx = New-Object Text.RegularExpressions.Regex('(?is)^(\s*(?://[^\n]*\n\s*)*actor\s+[\w@\-]+\s*(?::\s*[\w@\-]+)?\s*)(?:replaces\s+[\w@\-]+\s*)?(\d+)?')
    $tx = $rx.Replace($tx, '${1}', 1)
    foreach ($k in $spr.rename.Keys) { $tx = [regex]::Replace($tx, "(?im)^(\s*)$k(\s+[A-Z\[\]\\]+\s+-?\d+)", ('${1}' + $spr.rename[$k] + '${2}')) }
    $dtext += $tx + "`r`n`r`n"
  }
  Add-ZipText $zout 'DECORATE.txt' (Fix-NoDelay $dtext)
  # MAPINFO: the pack's maps renamed, hub cluster 1, level numbers 301-312; the editor numbers
  $mi = "// Generated by tools\import-packs.ps1: Realms of Cronos' maps in the hub cluster of Cult of Despair (cluster 1), level numbers 231-242.`r`n"
  foreach ($m in [regex]::Matches($miText, '(?is)\bmap\s+map(\d\d)\s+"([^"]*)"\s*(?://[^\n]*)?\s*\{(.*?)\}')) {
    $nn = $m.Groups[1].Value; $title = $m.Groups[2].Value
    $body = ($m.Groups[3].Value -split "`r?`n" | Where-Object { $_.Trim() -and $_ -notmatch '^\s*(cluster|next)\s*=' } | ForEach-Object { "`t" + $_.Trim() }) -join "`r`n"
    $next = switch ($nn) { '05' { '"ROC06"' } '11' { '"ROC12"' } '12' { 'EndTitle' } default { "`"ROC$nn`"" } }
    $mi += "map ROC$nn `"$title`"`r`n{`r`n`tlevelnum = $(230 + [int]$nn)`r`n$body`r`n`tcluster = 1`r`n`tnocrouch`r`n`tnext = $next`r`n}`r`n`r`n"
  }
  $mi += "DoomEdNums`r`n{`r`n"
  foreach ($k in ($plan.Keys | Sort-Object { [int]$_ })) { $mi += "`t$($plan[$k].new) = `"$($plan[$k].cls)`"`r`n" }
  $mi += "}`r`n"
  Add-ZipText $zout 'MAPINFO' $mi
  $zout.Dispose(); $fs.Close(); $zin.Dispose()
  Write-Host "  done: $([math]::Round((Get-Item $dst).Length / 1MB, 1)) MB"
}
switch ($Pack.ToLower()) {
  'anw' { Build-Anw }
  'soc' { Build-Soc }
  'roc' { Build-Roc }
  'her' { Build-Her }
  'dm2' { Build-Dm2 }
  'all' { Build-Anw; Build-Soc; Build-Roc; Build-Her; Build-Dm2 }
  default { Write-Host "unknown pack '$Pack'" }
}
