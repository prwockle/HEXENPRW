# Helpers for tools\import-packs.ps1 (dot-sourced). Nothing here touches the upstream files.
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

function Read-ZipBytes($entry) { $s = $entry.Open(); $ms = New-Object IO.MemoryStream; $s.CopyTo($ms); $s.Close(); Write-Output -NoEnumerate $ms.ToArray() }
function Read-ZipText($entry) { [Text.Encoding]::UTF8.GetString((Read-ZipBytes $entry)) }
function Add-ZipBytes($zip, [string]$name, [byte[]]$bytes) { $e = $zip.CreateEntry($name, [IO.Compression.CompressionLevel]::Optimal); $s = $e.Open(); $s.Write($bytes, 0, $bytes.Length); $s.Close() }
function Add-ZipText($zip, [string]$name, [string]$text) { Add-ZipBytes $zip $name ([Text.Encoding]::UTF8.GetBytes($text)) }

function Get-WadDir([byte[]]$b) {
  $n = [BitConverter]::ToInt32($b, 4); $o = [BitConverter]::ToInt32($b, 8); $d = New-Object System.Collections.Generic.List[object]
  for ($i = 0; $i -lt $n; $i++) { $p = $o + 16 * $i; $d.Add([pscustomobject]@{ i = $i; name = ([Text.Encoding]::ASCII.GetString($b, $p + 8, 8)).Trim([char]0); pos = [BitConverter]::ToInt32($b, $p); size = [BitConverter]::ToInt32($b, $p + 4) }) }
  , $d.ToArray()
}
function Get-WadLumpText([byte[]]$b, $dir, [string]$name) { $l = $dir | Where-Object name -eq $name | Select-Object -First 1; if ($l) { [Text.Encoding]::GetEncoding(28591).GetString($b, $l.pos, $l.size) } else { '' } }

# ---- what the base game (Hexen + Wrath of Cronos + Cult of Despair) already has: a pack must not replace any of it ----
$script:Base = $null
function Get-BaseInfo([string]$root) {
  if ($script:Base) { return $script:Base }
  $ci = [StringComparer]::OrdinalIgnoreCase
  $BI = @{ SpriteNames = (New-Object 'System.Collections.Generic.HashSet[string]' $ci); SpritePrefix = (New-Object 'System.Collections.Generic.HashSet[string]' $ci)
          Lumps = (New-Object 'System.Collections.Generic.HashSet[string]' $ci); Textures = (New-Object 'System.Collections.Generic.HashSet[string]' $ci)
          SoundNames = (New-Object 'System.Collections.Generic.HashSet[string]' $ci); Classes = (New-Object 'System.Collections.Generic.HashSet[string]' $ci); Lights = (New-Object 'System.Collections.Generic.HashSet[string]' $ci) }
  # the game file: sprites, flats, textures, and every lump name (sound lumps have no folder)
  $iwad = Join-Path $root 'uzdoom\HEXEN.WAD'
  if (Test-Path $iwad) {
    $wbytes = [IO.File]::ReadAllBytes($iwad); $dir = Get-WadDir $wbytes; $inSpr = $false; $inFlat = $false; $inPatch = $false
    foreach ($l in $dir) {
      switch -Regex ($l.name) { '^S_START$|^SS_START$' { $inSpr = $true; continue } '^S_END$|^SS_END$' { $inSpr = $false; continue } '^F_START$|^FF_START$' { $inFlat = $true; continue } '^F_END$|^FF_END$' { $inFlat = $false; continue } '^P_START$|^PP_START$' { $inPatch = $true; continue } '^P_END$|^PP_END$' { $inPatch = $false; continue } }
      [void]$BI.Lumps.Add($l.name)
      if ($inSpr -and $l.size -gt 0) { [void]$BI.SpriteNames.Add($l.name); if ($l.name.Length -ge 4) { [void]$BI.SpritePrefix.Add($l.name.Substring(0, 4)) } }
      if (($inFlat -or $inPatch) -and $l.size -gt 0) { [void]$BI.Textures.Add($l.name) }
    }
    foreach ($tn in 'TEXTURE1', 'TEXTURE2') { $t = $dir | Where-Object name -eq $tn | Select-Object -First 1; if ($t -and $t.size -gt 4) { $cnt = [BitConverter]::ToInt32($wbytes, $t.pos); for ($i = 0; $i -lt $cnt; $i++) { $off = [BitConverter]::ToInt32($wbytes, $t.pos + 4 + 4 * $i); [void]$BI.Textures.Add(([Text.Encoding]::ASCII.GetString($wbytes, $t.pos + $off, 8)).Trim([char]0)) } } }
    $BI.IwadSndinfo = Get-WadLumpText $wbytes $dir 'SNDINFO'
  } else { $BI.IwadSndinfo = '' }
  # the mod's files (WoC + CoD merged) and the engine's own definitions
  $BI.Sndinfo = New-Object System.Collections.Generic.List[string]
  $BI.SndinfoCore = New-Object System.Collections.Generic.List[string]            # the same without the engine's files for OTHER games (filter/game-doomchex/sndinfo.txt ...; Hexen's own stays): what is really defined in this game
  foreach ($pk in 'dist\HEXENPRW_assets.pk3', 'dist\HEXENPRW_code.pk3', 'uzdoom\uzdoom.pk3') {
    $path = Join-Path $root $pk; if (-not (Test-Path $path)) { continue }
    $z = [IO.Compression.ZipFile]::OpenRead($path)
    foreach ($e in $z.Entries) {
      if (-not $e.Name) { continue }
      $full = $e.FullName; $base = [IO.Path]::GetFileNameWithoutExtension($e.Name)
      [void]$BI.Lumps.Add($base)
      if ($full -imatch '^sprites/') { [void]$BI.SpriteNames.Add($base); if ($base.Length -ge 4) { [void]$BI.SpritePrefix.Add($base.Substring(0, 4)) } }
      elseif ($full -imatch '^(textures|flats|patches|graphics)/') { [void]$BI.Textures.Add($base) }
      elseif ($full -imatch '^sounds/') { [void]$BI.SoundNames.Add($base) }
      if ($full -imatch '(^|/)sndinfo' -and $e.Length -lt 4MB) { $st = Read-ZipText $e; $BI.Sndinfo.Add($st); if ($full -notmatch '^filter/' -or $full -match '^filter/game-hexen/') { $BI.SndinfoCore.Add($st) } }
      elseif ($e.Length -lt 3MB -and $full -notmatch '\.(png|jpg|ogg|mp3|wav|wad|dll|exe|md3|md2|mid|flac|dat|bin|ttf|otf|spv|vk|pdf)$' -and $full -notmatch '^(sprites|sounds|music|textures|flats|patches|graphics|models|maps)/') {
        # text lumps: actor names and TEXTURES definitions
        $t = Read-ZipText $e
        foreach ($m in [regex]::Matches($t, '(?im)^\s*(?:actor|class)\s+([A-Za-z_][A-Za-z_0-9]*)')) { [void]$BI.Classes.Add($m.Groups[1].Value) }
        foreach ($m in [regex]::Matches($t, '(?im)^\s*(?:pointlight|pulselight|flickerlight2|flickerlight|sectorlight)\s+"?([A-Za-z0-9_\-]+)')) { [void]$BI.Lights.Add($m.Groups[1].Value) }
        foreach ($m in [regex]::Matches($t, '(?im)^\s*(?:texture|sprite|flat|graphic|walltexture)\s+"?([A-Za-z0-9_\-\[\]\\]+)"?')) { [void]$BI.Textures.Add($m.Groups[1].Value) }
      }
    }
    $z.Dispose()
  }
  # logical sound names already defined (SNDINFO lumps of the game, the engine and the mod)
  $BI.Logical = New-Object 'System.Collections.Generic.HashSet[string]' $ci
  $BI.LogicalCore = New-Object 'System.Collections.Generic.HashSet[string]' $ci
  foreach ($set in @(@($BI.Logical, (@($BI.IwadSndinfo) + $BI.Sndinfo)), @($BI.LogicalCore, (@($BI.IwadSndinfo) + $BI.SndinfoCore)))) {
    foreach ($txt in $set[1]) {
      foreach ($line in ($txt -split "`r?`n")) {
        $l = $line -replace '[;].*$', ''; $l = $l.Trim(); if (-not $l) { continue }
        if ($l -match '^\$(?:random|alias|limit|pitchshift|pitchshiftrange|volume|rolloff|attenuation|playeralias|playercompat|playersounddup|playersound)\s+(\S+)') { [void]$set[0].Add($Matches[1]) }
        elseif ($l -match '^([^\s\$\{\}]+)\s+\S+') { [void]$set[0].Add($Matches[1]) }
      }
    }
  }
  $script:Base = $BI
  $BI
}

# ---- DECORATE: split into top-level blocks (braces in comments and strings do not count) ----
function Split-DecorateBlocks([string]$t) {
  $blocks = New-Object System.Collections.Generic.List[object]
  $depth = 0; $start = 0; $i = 0; $n = $t.Length
  while ($i -lt $n) {
    $c = $t[$i]
    if ($c -eq '/' -and $i + 1 -lt $n -and $t[$i + 1] -eq '/') { while ($i -lt $n -and $t[$i] -ne "`n") { $i++ }; continue }
    if ($c -eq '/' -and $i + 1 -lt $n -and $t[$i + 1] -eq '*') { $i += 2; while ($i + 1 -lt $n -and -not ($t[$i] -eq '*' -and $t[$i + 1] -eq '/')) { $i++ }; $i += 2; continue }
    if ($c -eq '"') { $i++; while ($i -lt $n -and $t[$i] -ne '"') { if ($t[$i] -eq '\') { $i++ }; $i++ }; $i++; continue }
    if ($c -eq '{') { $depth++ }
    elseif ($c -eq '}') { $depth--; if ($depth -eq 0) { $blocks.Add($t.Substring($start, $i + 1 - $start)); $start = $i + 1 } }
    $i++
  }
  $out = @()
  foreach ($b in $blocks) {
    # header: actor NAME [: PARENT] [replaces X] [ednum]  (comments before it are skipped)
    $clean = [regex]::Replace($b, '(?s)/\*.*?\*/|//[^\n]*', '')
    $m = [regex]::Match($clean, '(?is)^\s*actor\s+([\w@\-]+)\s*(?::\s*([\w@\-]+))?\s*(?:replaces\s+([\w@\-]+))?\s*(\d+)?')
    if ($m.Success) { $out += [pscustomobject]@{ name = $m.Groups[1].Value; parent = $m.Groups[2].Value; replaces = $m.Groups[3].Value; ednum = $m.Groups[4].Value; text = $b } }
    else { $out += [pscustomobject]@{ name = ''; parent = ''; replaces = ''; ednum = ''; text = $b } }
  }
  , $out
}

# the 4-letter sprite prefixes a piece of DECORATE uses in its states
function Get-SpritePrefixes([string]$t) {
  $set = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
  foreach ($m in [regex]::Matches($t, '(?im)^\s*([A-Z0-9]{4})\s+[A-Z\[\]\\]+\s+-?\d+')) { [void]$set.Add($m.Groups[1].Value) }
  , $set
}

# Hexen-format map: change every THINGS type through $typeMap (old -> new) and teleport-to-map levels through $levelOffset; returns counts
function Patch-HexenMap([byte[]]$b, [hashtable]$typeMap, [int]$levelOffset, [int]$maxLevel, [hashtable]$texMap, [string]$label) {
  $dir = Get-WadDir $b; $links = 0; $types = 0; $texs = 0; $seen = @{}
  $ld = $dir | Where-Object name -eq 'LINEDEFS' | Select-Object -First 1
  if ($ld) { for ($k = 0; $k -lt $ld.size / 16; $k++) { $p = $ld.pos + 16 * $k
      if ($b[$p + 6] -eq 74) { $old = $b[$p + 7]; $seen["$old"]++; if ($old -ge 1 -and $old -le $maxLevel) { $b[$p + 7] = [byte]($old + $levelOffset); $links++ } } } }
  $th = $dir | Where-Object name -eq 'THINGS' | Select-Object -First 1
  if ($th) { for ($k = 0; $k -lt $th.size / 20; $k++) { $p = $th.pos + 20 * $k
      $ty = [BitConverter]::ToInt16($b, $p + 10)
      if ($typeMap.ContainsKey("$ty")) { $nt = [int16]$typeMap["$ty"]; $bytes = [BitConverter]::GetBytes($nt); $b[$p + 10] = $bytes[0]; $b[$p + 11] = $bytes[1]; $types++ }
      if ($b[$p + 14] -eq 74) { $old = $b[$p + 15]; if ($old -ge 1 -and $old -le $maxLevel) { $b[$p + 15] = [byte]($old + $levelOffset); $links++ } } } }
  if ($texMap.Count) {
    $sd = $dir | Where-Object name -eq 'SIDEDEFS' | Select-Object -First 1
    $sc = $dir | Where-Object name -eq 'SECTORS' | Select-Object -First 1
    $fix = { param([int]$p) $nm = ([Text.Encoding]::ASCII.GetString($b, $p, 8)).Trim([char]0).ToUpper(); if ($texMap.ContainsKey($nm)) { $nb = [Text.Encoding]::ASCII.GetBytes($texMap[$nm].PadRight(8, [char]0)); [Array]::Copy($nb, 0, $b, $p, 8); 1 } else { 0 } }
    if ($sd) { for ($k = 0; $k -lt $sd.size / 30; $k++) { $p = $sd.pos + 30 * $k; foreach ($o in 4, 12, 20) { $texs += (& $fix ($p + $o)) } } }
    if ($sc) { for ($k = 0; $k -lt $sc.size / 26; $k++) { $p = $sc.pos + 26 * $k; foreach ($o in 4, 12) { $texs += (& $fix ($p + $o)) } } }
  }
  Write-Host ("    {0}: {1} map link(s), {2} thing type(s), {3} texture reference(s) rewritten  (old teleport targets: {4})" -f $label, $links, $types, $texs, ((($seen.GetEnumerator() | Sort-Object Name | ForEach-Object { "$($_.Key)x$($_.Value)" }) -join ' ')))
  Write-Output -NoEnumerate $b
}

# ---- WAD files ----
# builds a PWAD from (name, bytes) pairs
function New-WadBytes($lumps) {
  $ms = New-Object IO.MemoryStream; $bw = New-Object IO.BinaryWriter($ms)
  $bw.Write([Text.Encoding]::ASCII.GetBytes('PWAD')); $bw.Write([int]$lumps.Count); $bw.Write([int]0)
  $offs = @()
  foreach ($l in $lumps) { $offs += [int]$ms.Position; $bw.Write([byte[]]$l.bytes) }
  $dirPos = [int]$ms.Position
  for ($i = 0; $i -lt $lumps.Count; $i++) { $bw.Write([int]$offs[$i]); $bw.Write([int]$lumps[$i].bytes.Length); $nb = [Text.Encoding]::ASCII.GetBytes($lumps[$i].name.PadRight(8, [char]0)); $bw.Write($nb, 0, 8) }
  $bw.Flush(); $bytes = $ms.ToArray(); [BitConverter]::GetBytes($dirPos).CopyTo($bytes, 8)
  Write-Output -NoEnumerate $bytes
}
# the (name, bytes) lumps of a PWAD between two positions of the directory
function Get-WadLumps([byte[]]$b, $dir, [int]$from, [int]$to) {
  $r = @(); for ($i = $from; $i -le $to; $i++) { $l = $dir[$i]; $bytes = New-Object byte[] $l.size; if ($l.size -gt 0) { [Array]::Copy($b, $l.pos, $bytes, 0, $l.size) }; $r += [pscustomobject]@{ name = $l.name; bytes = $bytes } }
  , $r
}
# ---- TEXTURE1 / PNAMES ----
function Get-PNames([byte[]]$p) { $n = [BitConverter]::ToInt32($p, 0); $r = @(); for ($i = 0; $i -lt $n; $i++) { $r += ([Text.Encoding]::ASCII.GetString($p, 4 + 8 * $i, 8)).Trim([char]0).ToUpper() }; , $r }
# name -> signature (size, scale and the patches it is made of), so two definitions can be compared
function Get-TextureSigs([byte[]]$t, $pnames) {
  $sigs = @{}; if ($t.Length -lt 4) { return $sigs }
  $cnt = [BitConverter]::ToInt32($t, 0)
  for ($i = 0; $i -lt $cnt; $i++) {
    $off = [BitConverter]::ToInt32($t, 4 + 4 * $i); $nm = ([Text.Encoding]::ASCII.GetString($t, $off, 8)).Trim([char]0).ToUpper()
    $w = [BitConverter]::ToInt16($t, $off + 12); $h = [BitConverter]::ToInt16($t, $off + 14); $pc = [BitConverter]::ToInt16($t, $off + 20)
    $s = "$w,$h,$($t[$off + 10]),$($t[$off + 11])|"
    for ($k = 0; $k -lt $pc; $k++) { $q = $off + 22 + 10 * $k; $pi = [BitConverter]::ToInt16($t, $q + 4); $s += "$($pnames[$pi])@$([BitConverter]::ToInt16($t, $q)),$([BitConverter]::ToInt16($t, $q + 2));" }
    $sigs[$nm] = $s
  }
  $sigs
}
# a TEXTURE1 lump with only the entries in $keep (name -> new name) (entry size 22 + 10 per patch)
function New-Texture1([byte[]]$t, $keep) {
  $cnt = [BitConverter]::ToInt32($t, 0); $entries = New-Object System.Collections.Generic.List[byte[]]
  for ($i = 0; $i -lt $cnt; $i++) {
    $off = [BitConverter]::ToInt32($t, 4 + 4 * $i); $nm = ([Text.Encoding]::ASCII.GetString($t, $off, 8)).Trim([char]0).ToUpper()
    if (-not $keep.ContainsKey($nm)) { continue }
    $pc = [BitConverter]::ToInt16($t, $off + 20); $len = 22 + 10 * $pc; $e = New-Object byte[] $len; [Array]::Copy($t, $off, $e, 0, $len)
    $nb = [Text.Encoding]::ASCII.GetBytes($keep[$nm].PadRight(8, [char]0)); [Array]::Copy($nb, 0, $e, 0, 8); $entries.Add($e)
  }
  $ms = New-Object IO.MemoryStream; $bw = New-Object IO.BinaryWriter($ms); $bw.Write([int]$entries.Count)
  $pos = 4 + 4 * $entries.Count; foreach ($e in $entries) { $bw.Write([int]$pos); $pos += $e.Length }
  foreach ($e in $entries) { $bw.Write($e) }
  $bw.Flush(); Write-Output -NoEnumerate $ms.ToArray()
}
# ---- UDMF maps (text) ----
# Same changes as Patch-HexenMap for a UDMF map inside a nested wad: teleport-to-map lines (special 74: arg0 += $levelOffset when 1..$maxLevel), thing types through $typeMap,
# texture names through $texMap. Lumps named in $dropLumps (the map's own MAPINFO) are left out. Returns the new wad bytes.
function Patch-UdmfMap([byte[]]$b, [hashtable]$typeMap, [int]$levelOffset, [int]$maxLevel, [hashtable]$texMap, [string]$label, [string[]]$dropLumps = @('MAPINFO')) {
  $dir = Get-WadDir $b
  $lumps = Get-WadLumps $b $dir 0 ($dir.Count - 1)
  $tm = $lumps | Where-Object name -eq 'TEXTMAP' | Select-Object -First 1
  $text = [Text.Encoding]::UTF8.GetString($tm.bytes)
  $script:pu_links = 0; $script:pu_types = 0; $script:pu_texs = 0
  # teleport lines: only the blocks that have special 74 are touched
  $text = [regex]::Replace($text, '\{[^{}]*?\bspecial\s*=\s*74\s*;[^{}]*?\}', {
      param($m)
      [regex]::Replace($m.Value, '(\barg0\s*=\s*)(\d+)', { param($a) $n = [int]$a.Groups[2].Value; if ($n -ge 1 -and $n -le $maxLevel) { $script:pu_links++; $a.Groups[1].Value + ($n + $levelOffset) } else { $a.Value } })
    })
  if ($typeMap.Count) {
    $keys = ($typeMap.Keys | ForEach-Object { [regex]::Escape($_) }) -join '|'
    $text = [regex]::Replace($text, "(?m)^(\s*type\s*=\s*)($keys)(\s*;)", { param($m) $script:pu_types++; $m.Groups[1].Value + $typeMap[$m.Groups[2].Value] + $m.Groups[3].Value })
  }
  if ($texMap.Count) {
    $names = ($texMap.Keys | ForEach-Object { [regex]::Escape($_) }) -join '|'
    $text = [regex]::Replace($text, "(?i)((?:texturefloor|textureceiling|texturetop|texturebottom|texturemiddle)\s*=\s*"")($names)("")", { param($m) $script:pu_texs++; $m.Groups[1].Value + $texMap[$m.Groups[2].Value.ToUpper()] + $m.Groups[3].Value })
  }
  Write-Host ("    {0}: {1} map link(s), {2} thing type(s), {3} texture reference(s) rewritten (UDMF)" -f $label, $script:pu_links, $script:pu_types, $script:pu_texs)
  $tm.bytes = [Text.Encoding]::UTF8.GetBytes($text)
  $keep = @($lumps | Where-Object { $dropLumps -notcontains $_.name })
  Write-Output -NoEnumerate (New-WadBytes $keep)
}
# ---- Doom-format maps (Heretic): THINGS 10 bytes (type at +6), LINEDEFS 14 bytes (not touched: the engine's translator makes the specials), SIDEDEFS 30, SECTORS 26 ----
function Patch-DoomMap([byte[]]$b, [hashtable]$typeMap, [hashtable]$texMap, [string]$label) {
  $dir = Get-WadDir $b; $types = 0; $texs = 0
  $th = $dir | Where-Object name -eq 'THINGS' | Select-Object -First 1
  if ($th -and $typeMap.Count) { for ($k = 0; $k -lt $th.size / 10; $k++) { $p = $th.pos + 10 * $k
      $ty = [BitConverter]::ToInt16($b, $p + 6)
      if ($typeMap.ContainsKey("$ty")) { $by = [BitConverter]::GetBytes([int16]$typeMap["$ty"]); $b[$p + 6] = $by[0]; $b[$p + 7] = $by[1]; $types++ } } }
  if ($texMap.Count) {
    $sd = $dir | Where-Object name -eq 'SIDEDEFS' | Select-Object -First 1
    $sc = $dir | Where-Object name -eq 'SECTORS' | Select-Object -First 1
    $fix = { param([int]$p) $nm = ([Text.Encoding]::ASCII.GetString($b, $p, 8)).Trim([char]0).ToUpper(); if ($texMap.ContainsKey($nm)) { $nb = [Text.Encoding]::ASCII.GetBytes($texMap[$nm].PadRight(8, [char]0)); [Array]::Copy($nb, 0, $b, $p, 8); 1 } else { 0 } }
    if ($sd) { for ($k = 0; $k -lt $sd.size / 30; $k++) { $p = $sd.pos + 30 * $k; foreach ($o in 4, 12, 20) { $texs += (& $fix ($p + $o)) } } }
    if ($sc) { for ($k = 0; $k -lt $sc.size / 26; $k++) { $p = $sc.pos + 26 * $k; foreach ($o in 4, 12) { $texs += (& $fix ($p + $o)) } } }
  }
  Write-Host ("    {0}: {1} thing type(s), {2} texture reference(s) rewritten (Doom format)" -f $label, $types, $texs)
  Write-Output -NoEnumerate $b
}

# Heretic's editor numbers (the engine only registers them in the Heretic game): number -> class, from the engine's own mapinfo/heretic.txt
function Get-HereticEdnums([string]$root) {
  $z = [IO.Compression.ZipFile]::OpenRead((Join-Path $root 'uzdoom\uzdoom.pk3'))
  $txt = Read-ZipText $z.GetEntry('mapinfo/heretic.txt'); $z.Dispose()
  $i = $txt.IndexOf('DoomEdNums'); $j = $txt.IndexOf('}', $i); $blk = $txt.Substring($i, $j - $i)
  $r = @{}; foreach ($m in [regex]::Matches($blk, '(?m)^\s*(\d+)\s*=\s*([A-Za-z_]\w*)\s*$')) { $r[$m.Groups[1].Value] = $m.Groups[2].Value }
  $r
}
# Doom's editor numbers (the engine only registers them in the Doom game): number -> class, from the engine's own mapinfo/doomitems.txt (names like "$Player5Start" and negative numbers are skipped)
function Get-DoomEdnums([string]$root) {
  $z = [IO.Compression.ZipFile]::OpenRead((Join-Path $root 'uzdoom\uzdoom.pk3'))
  $txt = Read-ZipText $z.GetEntry('mapinfo/doomitems.txt'); $z.Dispose()
  $i = $txt.IndexOf('DoomEdNums'); $j = $txt.IndexOf('}', $i); $blk = $txt.Substring($i, $j - $i)
  $r = @{}; foreach ($m in [regex]::Matches($blk, '(?m)^\s*(\d+)\s*=\s*([A-Za-z_]\w*)\s*$')) { $r[$m.Groups[1].Value] = $m.Groups[2].Value }
  $r
}
# ---- Doom-format pictures (patches, sprites, flats) to true-colour PNG with the picture's OWN palette (Heretic's palette is not Hexen's) ----
if (-not ('DoomGfx' -as [type])) {
Add-Type -TypeDefinition @"
using System; using System.IO; using System.IO.Compression;
public static class DoomGfx {
  static uint[] crcTable;
  static uint Crc(byte[] d, int o, int n, uint c) { if (crcTable == null) { crcTable = new uint[256]; for (uint i = 0; i < 256; i++) { uint v = i; for (int k = 0; k < 8; k++) v = (v & 1) != 0 ? 0xEDB88320u ^ (v >> 1) : v >> 1; crcTable[i] = v; } } for (int i = 0; i < n; i++) c = crcTable[(c ^ d[o + i]) & 0xFF] ^ (c >> 8); return c; }
  static void Chunk(Stream s, string type, byte[] data) {
    byte[] len = BitConverter.GetBytes((uint)data.Length); Array.Reverse(len); s.Write(len, 0, 4);
    byte[] t = System.Text.Encoding.ASCII.GetBytes(type); s.Write(t, 0, 4); s.Write(data, 0, data.Length);
    uint c = 0xFFFFFFFFu; c = Crc(t, 0, 4, c); c = Crc(data, 0, data.Length, c); c ^= 0xFFFFFFFFu;
    byte[] cb = BitConverter.GetBytes(c); Array.Reverse(cb); s.Write(cb, 0, 4);
  }
  static byte[] Be(int v) { byte[] b = BitConverter.GetBytes(v); Array.Reverse(b); return b; }
  static byte[] Png(byte[] rgba, int w, int h, bool grab, int lx, int ty) {
    MemoryStream ms = new MemoryStream();
    ms.Write(new byte[] { 137, 80, 78, 71, 13, 10, 26, 10 }, 0, 8);
    byte[] ihdr = new byte[13]; Array.Copy(Be(w), 0, ihdr, 0, 4); Array.Copy(Be(h), 0, ihdr, 4, 4); ihdr[8] = 8; ihdr[9] = 6; Chunk(ms, "IHDR", ihdr);
    if (grab) { byte[] g = new byte[8]; Array.Copy(Be(lx), 0, g, 0, 4); Array.Copy(Be(ty), 0, g, 4, 4); Chunk(ms, "grAb", g); }
    MemoryStream raw = new MemoryStream();
    for (int y = 0; y < h; y++) { raw.WriteByte(0); raw.Write(rgba, y * w * 4, w * 4); }
    // a zlib stream by hand (header + deflate + Adler-32): ZLibStream does not exist in Windows PowerShell 5.1 (.NET Framework), which is what the player's setup runs
    byte[] rawBytes = raw.ToArray();
    MemoryStream z = new MemoryStream();
    z.WriteByte(0x78); z.WriteByte(0x9C);
    using (DeflateStream zs = new DeflateStream(z, CompressionLevel.Optimal, true)) { zs.Write(rawBytes, 0, rawBytes.Length); }
    uint ada = 1, adb = 0; foreach (byte q in rawBytes) { ada = (ada + q) % 65521; adb = (adb + ada) % 65521; }
    byte[] adler = BitConverter.GetBytes((adb << 16) | ada); Array.Reverse(adler); z.Write(adler, 0, 4);
    Chunk(ms, "IDAT", z.ToArray()); Chunk(ms, "IEND", new byte[0]);
    return ms.ToArray();
  }
  // pal: 768 bytes (r,g,b) of the picture's palette. A patch: width, height, left, top, column offsets, posts.
  public static byte[] PatchToPng(byte[] p, byte[] pal, bool offsets) {
    int w = BitConverter.ToInt16(p, 0), h = BitConverter.ToInt16(p, 2), lo = BitConverter.ToInt16(p, 4), to = BitConverter.ToInt16(p, 6);
    byte[] px = new byte[w * h * 4];
    for (int x = 0; x < w; x++) {
      int off = BitConverter.ToInt32(p, 8 + 4 * x);
      while (off < p.Length) {
        int top = p[off++]; if (top == 255) break; int len = p[off++]; off++;
        for (int i = 0; i < len && off + i < p.Length; i++) { int y = top + i; if (y >= h) continue; int idx = p[off + i]; int o = (y * w + x) * 4; px[o] = pal[idx * 3]; px[o + 1] = pal[idx * 3 + 1]; px[o + 2] = pal[idx * 3 + 2]; px[o + 3] = 255; }
        off += len + 1;
      }
    }
    return Png(px, w, h, offsets, lo, to);
  }
  public static byte[] FlatToPng(byte[] f, byte[] pal) {
    int n = f.Length; int w = 64, h = n / 64; byte[] px = new byte[w * h * 4];
    for (int i = 0; i < w * h; i++) { int idx = f[i]; px[i * 4] = pal[idx * 3]; px[i * 4 + 1] = pal[idx * 3 + 1]; px[i * 4 + 2] = pal[idx * 3 + 2]; px[i * 4 + 3] = 255; }
    return Png(px, w, h, false, 0, 0);
  }
}
"@
}