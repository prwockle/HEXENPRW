# Shared by pack-her.ps1 (Heretic) and pack-dm2.ps1 (Doom 2); dot-sourced by import-packs.ps1 after packlib.ps1.
# Turns the pictures of a Doom-format game file into what the Hexen game can load: textures, flats, patches and sprites as true-colour PNG with the game file's OWN palette
# (Heretic's and Doom's palettes are not Hexen's), TEXTURE1/PNAMES with the clashing names renamed, and the rename tables the maps need.

# Names that other built packs (dist\pack_*.pk3, except $except) already use for textures, flats, patches and graphics: a second pack must not define a different picture
# under the same name (the later pack would win in BOTH packs' maps). Returns a case-insensitive set.
function Get-OtherPackNames([string]$root, [string]$except) {
  $set = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
  foreach ($f in (Get-ChildItem (Join-Path $root 'dist') -Filter 'pack_*.pk3' -ErrorAction SilentlyContinue)) {
    if ($f.Name -ieq $except) { continue }
    $z = [IO.Compression.ZipFile]::OpenRead($f.FullName)
    try {
      foreach ($e in $z.Entries) { if ($e.Name -and $e.FullName -imatch '^(textures|flats|patches|graphics)/') { [void]$set.Add([IO.Path]::GetFileNameWithoutExtension($e.Name)) } }
      $pe = $z.GetEntry('PNAMES'); $pn = @(); if ($pe) { $pn = Get-PNames (Read-ZipBytes $pe) }
      foreach ($tn in 'TEXTURE1', 'TEXTURE2') { $te = $z.GetEntry($tn); if ($te) { foreach ($k in (Get-TextureSigs (Read-ZipBytes $te) $pn).Keys) { [void]$set.Add($k) } } }
    } finally { $z.Dispose() }
  }
  , $set
}

# the texture names of a game file in the order of its TEXTURE1 / TEXTURE2 lumps (the original program's animations ran from the first to the last name of a range IN THIS ORDER)
function Get-TextureOrder([byte[]]$wb, $dir) {
  $r = New-Object System.Collections.Generic.List[string]
  foreach ($tn in 'TEXTURE1', 'TEXTURE2') {
    $l = $dir | Where-Object name -eq $tn | Select-Object -First 1; if (-not $l -or $l.size -lt 8) { continue }
    $cnt = [BitConverter]::ToInt32($wb, $l.pos)
    for ($i = 0; $i -lt $cnt; $i++) { $off = [BitConverter]::ToInt32($wb, $l.pos + 4 + 4 * $i); $r.Add(([Text.Encoding]::ASCII.GetString($wb, $l.pos + $off, 8)).Trim([char]0).ToUpper()) }
  }
  , $r.ToArray()
}

# $rn: the first letters renamed names get (primary, fallback) - each pack has its own, so two packs never rename two different pictures to the same name.
# $clash: extra names (see Get-OtherPackNames) that count as taken, like the base game's own.
function Convert-DoomResources([string]$root, [byte[]]$wb, $dir, $idx, $BI, [string[]]$rn = @('Z', 'Y'), $clash = $null) {
  $R1 = $rn[0]; $R2 = $rn[1]
  $taken = { param($n) $BI.Textures.Contains($n) -or ($null -ne $clash -and $clash.Contains($n)) }
  $ppl = $dir | Where-Object name -eq 'PLAYPAL' | Select-Object -First 1; $pal = New-Object byte[] 768; [Array]::Copy($wb, $ppl.pos, $pal, 0, 768)
  # ---- textures: the game file's TEXTURE1/TEXTURE2/PNAMES; entries identical to Hexen's are dropped, other names the base game has get a new name
  $pn = $dir | Where-Object name -eq 'PNAMES' | Select-Object -First 1; $pnb = New-Object byte[] $pn.size; [Array]::Copy($wb, $pn.pos, $pnb, 0, $pn.size)
  $pnames = Get-PNames $pnb
  $iw = [IO.File]::ReadAllBytes((Join-Path $root 'uzdoom\HEXEN.WAD')); $idir = Get-WadDir $iw
  $ip = $idir | Where-Object name -eq 'PNAMES' | Select-Object -First 1; $ipb = New-Object byte[] $ip.size; [Array]::Copy($iw, $ip.pos, $ipb, 0, $ip.size); $ipn = Get-PNames $ipb
  $baseSigs = @{}
  foreach ($tn in 'TEXTURE1', 'TEXTURE2') { $it = $idir | Where-Object name -eq $tn | Select-Object -First 1; if ($it -and $it.size -gt 8) { $ib = New-Object byte[] $it.size; [Array]::Copy($iw, $it.pos, $ib, 0, $it.size); $sg = Get-TextureSigs $ib $ipn; foreach ($k in $sg.Keys) { $baseSigs[$k] = $sg[$k] } } }
  $texMap = @{}; $texLumps = @{}; $own = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
  $sigsAll = @{}
  foreach ($tn in 'TEXTURE1', 'TEXTURE2') {
    $tl = $dir | Where-Object name -eq $tn | Select-Object -First 1; if (-not $tl -or $tl.size -lt 8) { continue }
    $tb = New-Object byte[] $tl.size; [Array]::Copy($wb, $tl.pos, $tb, 0, $tl.size); $texLumps[$tn] = $tb
    $sg = Get-TextureSigs $tb $pnames; foreach ($k in $sg.Keys) { $sigsAll[$k] = $sg[$k]; [void]$own.Add($k) }
  }
  $same = 0
  foreach ($tn in @($texLumps.Keys)) {
    $keep = @{}; $sg = Get-TextureSigs $texLumps[$tn] $pnames
    foreach ($nm in ($sg.Keys | Sort-Object)) {
      if ($baseSigs.ContainsKey($nm) -and $baseSigs[$nm] -eq $sg[$nm]) { $same++; continue }
      if (& $taken $nm) {
        $new = $R1 + $nm.Substring(1); $k = 0
        while ((& $taken $new) -or $own.Contains($new)) { $k++; $new = $R1 + $k + $nm.Substring(2) }
        [void]$own.Add($new); $texMap[$nm] = $new; $keep[$nm] = $new
      } else { $keep[$nm] = $nm }
    }
    $texLumps[$tn] = New-Texture1 $texLumps[$tn] $keep
  }
  # ---- flats and patches
  $flats = @(); for ($i = $idx['F_START'] + 1; $i -lt $idx['F_END']; $i++) { if ($dir[$i].size -gt 0 -and $dir[$i].name -ne 'F_SKY1') { $flats += $dir[$i] } }
  $flatMap = @{}
  foreach ($fl in $flats) { if (& $taken $fl.name) { $new = $R1 + $fl.name.Substring(1); if ((& $taken $new) -or $own.Contains($new)) { $new = $R2 + $fl.name.Substring(1) }; $flatMap[$fl.name.ToUpper()] = $new.ToUpper(); $texMap[$fl.name.ToUpper()] = $new.ToUpper() } }
  $patchMap = @{}; $patchLumps = @{}
  foreach ($pnm in ($pnames | Sort-Object -Unique)) {
    $pl = $dir | Where-Object { $_.name -ieq $pnm -and $_.size -gt 0 } | Select-Object -First 1; if (-not $pl) { continue }
    $new = $pl.name
    if ((& $taken $pl.name) -or $BI.Lumps.Contains($pl.name)) {
      $new = $R1 + $pl.name.Substring(1); $k = 0
      while ((& $taken $new) -or $own.Contains($new) -or $patchLumps.ContainsKey($new)) { $k++; $new = $R1 + $k + $pl.name.Substring(2) }
      $patchMap[$pl.name.ToUpper()] = $new.ToUpper()
    }
    $patchLumps[$new] = $pl
  }
  Write-Host ("    TEXTURE1/2: {0} textures; {1} identical to Hexen's (dropped), {2} renamed (first ones: {3}); {4} flats ({5} renamed), {6} patches ({7} renamed)" -f $sigsAll.Count, $same, ($texMap.Count - $flatMap.Count), (($texMap.GetEnumerator() | Where-Object { -not $flatMap.ContainsKey($_.Key) } | Sort-Object Name | Select-Object -First 12 | ForEach-Object { "$($_.Key)->$($_.Value)" }) -join ' '), $flats.Count, $flatMap.Count, $patchLumps.Count, $patchMap.Count)
  # PNAMES with the renamed patches
  $pb = New-Object byte[] $pnb.Length; [Array]::Copy($pnb, $pb, $pnb.Length)
  for ($i = 0; $i -lt $pnames.Count; $i++) { if ($patchMap.ContainsKey($pnames[$i])) { $nb = [Text.Encoding]::ASCII.GetBytes($patchMap[$pnames[$i]].PadRight(8, [char]0)); [Array]::Copy($nb, 0, $pb, 4 + 8 * $i, 8) } }
  # the maps' texture names: sidedefs and sectors; Heretic's / Doom's sky marker flat F_SKY1 is called F_SKY in the Hexen game
  $mapTex = @{}; foreach ($k in $texMap.Keys) { $mapTex[$k] = $texMap[$k] }; $mapTex['F_SKY1'] = 'F_SKY'
  @{ pal = $pal; texLumps = $texLumps; pnames = $pb; patchLumps = $patchLumps; flats = $flats; flatMap = $flatMap; texMap = $texMap; mapTex = $mapTex; sigs = $sigsAll }
}

# patches, flats, TEXTURE1/2, PNAMES and sprites into the pack. Sprites: the base game has Wrath of Cronos' own versions of most monsters and items, so only what it lacks is added.
#   -FrameSafe: a sprite is also skipped when the base game already defines that FRAME (same four letters + frame letter) under other lump names, because two sets for one frame
#               (single picture here, rotations there) is an error; Heretic's pack never needed it, Doom's does (WoC has its own Imp, Demon, Mancubus ... sets).
function Write-DoomResources($zout, [byte[]]$wb, $dir, $idx, $BI, $res, [string[]]$forceSprites = @(), [switch]$FrameSafe) {
  $pal = $res.pal
  foreach ($tn in $res.texLumps.Keys) { Add-ZipBytes $zout $tn $res.texLumps[$tn] }
  Add-ZipBytes $zout 'PNAMES' $res.pnames
  foreach ($nm in $res.patchLumps.Keys) { $pl = $res.patchLumps[$nm]; $by = New-Object byte[] $pl.size; [Array]::Copy($wb, $pl.pos, $by, 0, $pl.size); Add-ZipBytes $zout "patches/$nm.png" ([DoomGfx]::PatchToPng($by, $pal, $false)) }
  foreach ($fl in $res.flats) { $nm = $fl.name; if ($res.flatMap.ContainsKey($nm.ToUpper())) { $nm = $res.flatMap[$nm.ToUpper()] }; $by = New-Object byte[] $fl.size; [Array]::Copy($wb, $fl.pos, $by, 0, $fl.size); Add-ZipBytes $zout "flats/$nm.png" ([DoomGfx]::FlatToPng($by, $pal)) }
  # sprites: without a sprite an actor is invisible (a solid one an invisible wall) or the engine shows its "unknown thing" mark. Every sprite the base game does not have is added, with its offsets.
  $baseFrames = $null
  if ($FrameSafe) { $baseFrames = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase); foreach ($n in $BI.SpriteNames) { if ($n.Length -ge 6) { [void]$baseFrames.Add($n.Substring(0, 5)) }; if ($n.Length -ge 8) { [void]$baseFrames.Add($n.Substring(0, 4) + $n[6]) } } }
  $nSpr = 0; $nName = 0; $nFrame = 0; $framePfx = @{}
  for ($i = $idx['S_START'] + 1; $i -lt $idx['S_END']; $i++) {
    $sl = $dir[$i]; if ($sl.size -lt 8) { continue }
    if ($BI.SpriteNames.Contains($sl.name) -and ($forceSprites -notcontains $sl.name)) { $nName++; continue }
    if ($FrameSafe -and ($forceSprites -notcontains $sl.name)) {
      $f1 = $sl.name.Substring(0, 5); $f2 = $null; if ($sl.name.Length -ge 8) { $f2 = $sl.name.Substring(0, 4) + $sl.name[6] }
      if ($baseFrames.Contains($f1) -or ($f2 -and $baseFrames.Contains($f2))) { $nFrame++; $framePfx[$sl.name.Substring(0, 4)] = 1; continue }
    }
    $by = New-Object byte[] $sl.size; [Array]::Copy($wb, $sl.pos, $by, 0, $sl.size)
    Add-ZipBytes $zout "sprites/$($sl.name).png" ([DoomGfx]::PatchToPng($by, $pal, $true)); $nSpr++
  }
  Write-Host ("    sprites: {0} added (the base game lacks them), {1} skipped (it has a lump of that name){2}" -f $nSpr, $nName, $(if ($FrameSafe) { ", $nFrame skipped (it defines that frame under other names: $(($framePfx.Keys | Sort-Object) -join ' '))" } else { '' }))
}
