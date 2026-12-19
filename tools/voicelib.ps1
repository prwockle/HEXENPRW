# Helpers for the voice-over: read a WAD, take one map out of it, write a small WAD, and put a voice = "..." line in front of every spoken line of a Strife-style (USDF) DIALOGUE lump.
# Dot-source it:  . "$PSScriptRoot\voicelib.ps1"        (PowerShell 5.1 and 7)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

function Read-WadDirectory([byte[]]$d) {
  $n = [BitConverter]::ToInt32($d, 4); $off = [BitConverter]::ToInt32($d, 8)
  $list = New-Object System.Collections.ArrayList
  for ($i = 0; $i -lt $n; $i++) {
    $p = $off + 16 * $i
    [void]$list.Add([pscustomobject]@{
      Name = [Text.Encoding]::ASCII.GetString($d, $p + 8, 8).TrimEnd([char]0)
      Pos  = [BitConverter]::ToInt32($d, $p)
      Size = [BitConverter]::ToInt32($d, $p + 4) })
  }
  , $list.ToArray()
}

# the lumps of one UDMF map (its marker lump up to ENDMAP) as @{Name; Data}
function Get-MapLumps([byte[]]$d, [string]$map) {
  $dir = Read-WadDirectory $d
  $i = 0; while ($i -lt $dir.Count -and $dir[$i].Name -ne $map) { $i++ }
  if ($i -ge $dir.Count) { throw "map $map is not in this wad" }
  $out = New-Object System.Collections.ArrayList
  for ($j = $i; $j -lt $dir.Count; $j++) {
    $e = $dir[$j]
    $data = New-Object byte[] $e.Size
    if ($e.Size -gt 0) { [Array]::Copy($d, $e.Pos, $data, 0, $e.Size) }
    [void]$out.Add([pscustomobject]@{ Name = $e.Name; Data = $data })
    if ($e.Name -eq 'ENDMAP') { break }
  }
  , $out.ToArray()
}

function New-Wad($lumps) {
  $ms = New-Object IO.MemoryStream; $bw = New-Object IO.BinaryWriter($ms)
  $bw.Write([Text.Encoding]::ASCII.GetBytes('PWAD')); $bw.Write([int]$lumps.Count); $bw.Write([int]0)
  $entries = @()
  foreach ($l in $lumps) {
    $pos = [int]$ms.Position
    if ($l.Data.Length -gt 0) { $bw.Write([byte[]]$l.Data) }
    $entries += , @($pos, [int]$l.Data.Length, [string]$l.Name)
  }
  $dirPos = [int]$ms.Position
  foreach ($e in $entries) {
    $bw.Write([int]$e[0]); $bw.Write([int]$e[1])
    $nm = New-Object byte[] 8; $b = [Text.Encoding]::ASCII.GetBytes($e[2]); [Array]::Copy($b, $nm, $b.Length); $bw.Write($nm)
  }
  $bw.Flush(); $out = $ms.ToArray(); [BitConverter]::GetBytes($dirPos).CopyTo($out, 8)
  , $out
}

function Read-ZipEntryBytes([string]$pk3, [string]$entry) {
  $z = [IO.Compression.ZipFile]::OpenRead($pk3)
  try {
    $e = $z.GetEntry($entry); if (-not $e) { throw "$entry is not in $pk3" }
    $s = $e.Open(); $ms = New-Object IO.MemoryStream; $s.CopyTo($ms); $s.Dispose()
    , $ms.ToArray()
  } finally { $z.Dispose() }
}

# Walks a USDF dialogue script (conversation { actor = "X"; page { name = "..."; dialog = "..."; choice {...} } page {...} }) and puts   voice = "<id>";   in front of each dialog = "..." line.
#   $voiceFor  { param($actor, $page) ... } returns the sound name for that page, or $null for none.
#   $nameFor   { param($actor) ... } (optional) returns a new name for the tag above the text (the name = "..." of every page of that actor), or $null to leave it.
# Returns the new text and the list of spoken pages (Actor, Page, Speaker, Text), in script order.
function Update-Dialogue([string]$text, [scriptblock]$voiceFor, [scriptblock]$nameFor = $null) {
  $tok = [regex]'(?s)//[^\r\n]*|/\*.*?\*/|"(?:[^"\\]|\\.)*"|[A-Za-z_][A-Za-z0-9_]*|\S'
  $t = @()
  foreach ($m in $tok.Matches($text)) { if ($m.Value.StartsWith('//') -or $m.Value.StartsWith('/*')) { continue }; $t += $m }
  $actor = $null; $page = 0; $speaker = ''; $pages = @(); $ins = @(); $lastReply = ''; $replyTo = @{}
  for ($k = 0; $k -lt $t.Count; $k++) {
    $v = $t[$k].Value.ToLower()
    $isEq = ($k + 2 -lt $t.Count -and $t[$k + 1].Value -eq '=' -and $t[$k + 2].Value.StartsWith('"'))
    if ($v -eq 'conversation') { $actor = $null; $page = 0 }
    elseif ($v -eq 'actor' -and $isEq) { $actor = $t[$k + 2].Value.Trim('"') }
    elseif ($v -eq 'page') { $page++; $speaker = '' }
    elseif ($v -eq 'name' -and $isEq) {
      $speaker = $t[$k + 2].Value.Trim('"')
      if ($nameFor -and $actor) {                                                                        # a new name for the tag above the text (the old tag's colour code is kept)
        $nn = & $nameFor $actor
        if ($nn) {
          $oldTok = $t[$k + 2].Value; $pre = ''
          if ($oldTok.Substring(1, $oldTok.Length - 2) -match '^(\\c(\[[^\]]*\]|.))') { $pre = $Matches[1] }
          $ins += [pscustomobject]@{ At = $t[$k + 2].Index; Len = $oldTok.Length; Text = '"' + $pre + $nn + '"' }
          $speaker = $pre + $nn
        }
      }
    }
    elseif ($v -eq 'text' -and $isEq) { $lastReply = $t[$k + 2].Value.Trim('"') }                      # what you answer (a choice)...
    elseif ($v -eq 'nextpage' -and $k + 2 -lt $t.Count -and $t[$k + 1].Value -eq '=' -and $t[$k + 2].Value -match '^\d+$') { $replyTo[$actor + '|' + $t[$k + 2].Value] = $lastReply }   # ...and the page it leads to
    elseif ($v -eq 'dialog' -and $isEq -and $actor) {
      $line = $t[$k + 2].Value; $line = $line.Substring(1, $line.Length - 2)
      $pages += [pscustomobject]@{ Actor = $actor; Page = $page; Speaker = ($speaker -replace '\\c(\[[^\]]*\]|.)', ''); Text = ($line -replace '\\c(\[[^\]]*\]|.)', '' -replace '\\n', ' '); Reply = '' }
      $snd = & $voiceFor $actor $page
      if ($snd) { $ins += [pscustomobject]@{ At = $t[$k].Index; Len = 0; Text = 'voice = "' + $snd + '"; ' } }
    }
  }
  foreach ($p in $pages) { $key = $p.Actor + '|' + $p.Page; if ($replyTo.ContainsKey($key)) { $p.Reply = $replyTo[$key] } }
  $sb = New-Object Text.StringBuilder($text)
  foreach ($x in ($ins | Sort-Object At -Descending)) { if ($x.Len -gt 0) { [void]$sb.Remove($x.At, $x.Len) }; [void]$sb.Insert($x.At, $x.Text) }
  [pscustomobject]@{ Text = $sb.ToString(); Pages = $pages }
}

# ---- the voice-over of the mod ---------------------------------------------------------------------------------------------------------------------------------
# The recordings are plain files in the "voice" folder (next to build.ps1), named after the line they say (villager01_1.wav, street_greet.ogg ...). The build puts them in the code pk3 and writes the rest:
#   SNDINFO.voice      a sound called  vo/<id>  for every recorded file
#   VillageVoice.wad   MAP10 of Cult of Despair (Everwinter Village) with   voice = "vo/<id>";   added to every page that has a recording; it loads after the original wad and takes its place.
#   CaveVoice.wad      the same for MAP08 (the Merchant Cave): only Aaladorn (cave_soldier_N before his quest, cave_soldier_reward_N after it), the Monk and Arabelle (cave_monk_N, cave_arabelle_N).
#   SkullyVoice22.wad, SkullyVoice01.wad   the same for Skully Bonefield's two maps: MAP22 (the cave: skully_cave_N) and MAP01 (three meetings: skully_field1_N, skully_field2_N, skully_field3_N); each only when one of its lines is recorded.
#                      (the villagers' conversations are Strife-style dialogue scripts inside the map, which the engine already knows how to voice; a page with no recording gets nothing added.)
# The merchants are played by Shop.zs, which asks for  vo/street_*  and  vo/ettin_*  (nothing happens for a sound that does not exist), and the three welcomes of the Merchant Cave (vo/cave_welcome_1..3) from the merchants who stand there.
$script:VoiceExt = @('.wav', '.ogg', '.flac', '.mp3')
$script:VoiceLevelDb = -9.0        # the speech level the build gives every voice (dBFS; build.ps1 -VoiceLevel overrides it, -RawVoices = off). The music tracks measure about -17 to -20; a lower level such as -11 squashes the voices less.
$script:VoiceCeilingDb = -1.0      # nothing in a levelled voice goes above this (dBFS)
$script:MusicLevelDb = -19.0       # the level music from .\music is brought to (the game's own tracks measure -14 to -20)
$script:VoiceCompThr = -6.0        # compressor threshold, relative to the file's own speech level (dB)
$script:VoiceCompRatio = 4.0       # compressor ratio
$script:VoiceSkipActors = @('Locator3_')       # a diary you read, not a person
$script:VillageMap = 'MAP10'
# The Merchant Cave (MAP08, "MERCHANT CAVE"): the people whose conversations are recorded, and the start of their file names. They are NOT named after the actor class like the village's (Villager11 stands in the village AND in the cave, with other words).
$script:CaveMap = 'MAP08'
$script:CaveNpc = @{ 'villager11' = 'cave_soldier'; 'villager14' = 'cave_soldier_reward'; 'villager19' = 'cave_monk'; 'femalewitch' = 'cave_arabelle' }   # (Villager14 = the same soldier after the quest: the map swaps Villager11 for Villager14)
$script:CaveNpcOrder = @('Villager11', 'Villager14', 'Villager19', 'FemaleWitch')
# Skully Bonefield, the talking skull: the cave where you free him (MAP22) and the three meetings with him in MAP01 (a different actor class for each meeting). Map|actor class (lower case) -> the start of the file names.
$script:SkullyMaps = @('MAP22', 'MAP01')
$script:SkullyNpc = @{ 'MAP22|skullybonefield' = 'skully_cave'; 'MAP01|skullybonefield' = 'skully_field1'; 'MAP01|skullybonefield02' = 'skully_field2'; 'MAP01|skullybonefield03' = 'skully_field3' }
$script:SkullyHeads = [ordered]@{
  'skully_cave'   = 'The cave (map 22): you set him free'
  'skully_field1' = 'Spaurus Field (map 1), first meeting: he sends you to the Swamp Temple for the Flame Mask'
  'skully_field2' = 'Spaurus Field (map 1), second meeting: you have the Flame Mask'
  'skully_field3' = 'Spaurus Field (map 1), third meeting: the fortress'
}

# tools\npc-names.txt: the names shown over the conversations -> hashtable 'MAP10|villager01' = 'Geddin' (map upper case, actor class lower case)
$script:NpcNames = @{}
function Read-NpcNames([string]$root) {
  $res = @{}
  $f = Join-Path $root 'tools\npc-names.txt'
  if (Test-Path $f) {
    foreach ($ln in (Get-Content $f)) {
      if (-not $ln.Trim() -or $ln.TrimStart().StartsWith('#')) { continue }
      $a = $ln -split '\|'
      if ($a.Count -ge 3) { $res[$a[0].Trim().ToUpper() + '|' + $a[1].Trim().ToLower()] = $a[2].Trim() }
    }
  }
  $res
}

# tools\voice-lines.txt: the descriptions of the villagers and the merchants' lines
function Read-VoiceData([string]$root) {
  $res = [pscustomobject]@{ Npc = @{}; Shop = @(); Cave = @(); CaveNpc = @{} }
  foreach ($ln in (Get-Content (Join-Path $root 'tools\voice-lines.txt'))) {
    if (-not $ln.Trim() -or $ln.TrimStart().StartsWith('#')) { continue }
    $a = $ln -split '\|'
    if ($a[0] -eq 'npc') { $res.Npc[$a[1].Trim()] = $a[2].Trim() }
    elseif ($a[0] -eq 'shop') { $res.Shop += [pscustomobject]@{ Id = $a[1].Trim(); Speaker = $a[2].Trim(); When = $a[3].Trim(); Text = $a[4].Trim() } }
    elseif ($a[0] -eq 'cnpc') { $res.CaveNpc[$a[1].Trim()] = $a[2].Trim() }
    elseif ($a[0] -eq 'cave') { $res.Cave += [pscustomobject]@{ Id = $a[1].Trim(); Where = $a[2].Trim(); Text = $a[3].Trim() } }
  }
  $res
}

# the files in the voice folder: id (lower case, no extension) -> file. Only the extensions the engine plays; two files with the same id: the first by name.
function Get-RecordedVoices([string]$root, [string]$dir = '') {
  $res = @{}
  if (-not $dir) { $dir = Join-Path $root 'voice' }
  if (Test-Path $dir) {
    foreach ($f in (Get-ChildItem $dir -File | Sort-Object Name)) {
      if ($script:VoiceExt -notcontains $f.Extension.ToLower()) { continue }
      $id = $f.BaseName.ToLower()
      if (-not $res.ContainsKey($id)) { $res[$id] = $f }
    }
  }
  $res
}

# (PowerShell: the helpers above that return an array hand it back as ONE object, so assign it to a variable before piping; the two below return their items one by one, collect them with @(...))
# every spoken page of the village: Id (villager01_1), Actor, Page, Speaker, Text, Reply (what you answer to get to this page)
function Get-VillagePages([byte[]]$codWad) {
  $lumps = Get-MapLumps $codWad $script:VillageMap          # (assigned first: the function hands back one array, a pipe would see it as a single object)
  $d = $lumps | Where-Object { $_.Name -eq 'DIALOGUE' } | Select-Object -First 1
  $r = Update-Dialogue ([Text.Encoding]::GetEncoding(28591).GetString($d.Data)) { $null } { param($a) $script:NpcNames[$script:VillageMap + '|' + $a.ToLower()] }
  $out = @()
  foreach ($p in $r.Pages) {
    if ($script:VoiceSkipActors -contains $p.Actor) { continue }
    $p | Add-Member -NotePropertyName Id -NotePropertyValue ($p.Actor.ToLower() + '_' + $p.Page)
    $out += $p
  }
  $out
}

# every spoken page of the Merchant Cave's three people (the Soldier, the Monk, Arabelle): Id (cave_soldier_1), Actor, Page, Speaker, Text, Reply
function Get-CavePages([byte[]]$codWad) {
  $lumps = Get-MapLumps $codWad $script:CaveMap
  $d = $lumps | Where-Object { $_.Name -eq 'DIALOGUE' } | Select-Object -First 1
  $r = Update-Dialogue ([Text.Encoding]::GetEncoding(28591).GetString($d.Data)) { $null } { param($a) $script:NpcNames[$script:CaveMap + '|' + $a.ToLower()] }
  $out = @()
  foreach ($p in $r.Pages) {
    $pre = $script:CaveNpc[$p.Actor.ToLower()]
    if (-not $pre) { continue }
    $p | Add-Member -NotePropertyName Id -NotePropertyValue ($pre + '_' + $p.Page)
    $out += $p
  }
  $out
}

# every spoken page of Skully Bonefield: Id (skully_cave_1), Map, Actor, Page, Speaker, Text, Reply
function Get-SkullyPages([byte[]]$codWad) {
  $out = @()
  foreach ($map in $script:SkullyMaps) {
    $lumps = Get-MapLumps $codWad $map
    $d = $lumps | Where-Object { $_.Name -eq 'DIALOGUE' } | Select-Object -First 1
    $r = Update-Dialogue ([Text.Encoding]::GetEncoding(28591).GetString($d.Data)) { $null }
    foreach ($p in $r.Pages) {
      $pre = $script:SkullyNpc[$map + '|' + $p.Actor.ToLower()]
      if (-not $pre) { continue }
      $p | Add-Member -NotePropertyName Id -NotePropertyValue ($pre + '_' + $p.Page)
      $p | Add-Member -NotePropertyName Map -NotePropertyValue $map
      $out += $p
    }
  }
  $out
}

# a copy of one map of the Cult of Despair wad (all its lumps) in which only the DIALOGUE lump is changed: $voiceFor { param($actor, $page) } gives the sound for a page (see Update-Dialogue)
function Write-VoiceWad([byte[]]$wad, [string]$map, [scriptblock]$voiceFor, [string]$file, [scriptblock]$nameFor = $null) {
  $latin = [Text.Encoding]::GetEncoding(28591)
  $lumps = Get-MapLumps $wad $map
  foreach ($l in $lumps) {
    if ($l.Name -ne 'DIALOGUE') { continue }
    $r = Update-Dialogue $latin.GetString($l.Data) $voiceFor $nameFor
    $l.Data = $latin.GetBytes($r.Text)
  }
  [IO.File]::WriteAllBytes($file, (New-Wad $lumps))
}

# what the build adds to the pk3s: @{Path; File} for every piece. Nothing at all when the voice folder holds no recording (then the game is exactly as it was).
#   $levelDb: every recording is packed as a WAV copy whose speech level is $levelDb dBFS (a compressor, a make-up gain and a peak limiter at $script:VoiceCeilingDb dBFS; see WocSnd.LevelToWav). The voices were drowned by the music, and
#             nothing in the engine can play a sound above its own volume, so the louder copy is made here. The files in the voice folder are never touched. $null/NaN = pack them as they are.
function Get-VoicePlan([string]$root, [string]$codPk3, [string]$tmp, [string]$voiceDir = '', [double]$levelDb = [double]::NaN) {
  $rec = Get-RecordedVoices $root $voiceDir
  $script:NpcNames = Read-NpcNames $root
  $vNames = @($script:NpcNames.Keys | Where-Object { $_ -like ($script:VillageMap + '|*') }).Count
  $cNames = @($script:NpcNames.Keys | Where-Object { $_ -like ($script:CaveMap + '|*') }).Count
  if ($rec.Count -eq 0 -and $vNames -eq 0 -and $cNames -eq 0) { return }        # nothing recorded and nobody renamed: the game is exactly as it was
  New-Item -ItemType Directory $tmp -Force | Out-Null
  $out = @()
  $dll = Join-Path $root 'uzdoom'
  $level = -not [double]::IsNaN($levelDb)
  $boost = $level -and (Test-Path (Join-Path $dll 'sndfile.dll'))
  if ($level -and -not $boost) { Write-Warning 'voice-over: uzdoom\sndfile.dll was not found, so the voices are packed as recorded' }
  $sn = New-Object Text.StringBuilder
  [void]$sn.AppendLine('// generated by the build from the files in the voice folder')
  $n = 0; $maxComp = 0.0; $worst = $null; $avgSum = 0.0
  foreach ($id in ($rec.Keys | Sort-Object)) {
    $path = 'voice/' + $rec[$id].Name.ToLower(); $file = $rec[$id].FullName
    if ($boost) {
      $wav = Join-Path $tmp ('level_' + $id + '.wav')
      $r = Write-LeveledWav $dll $rec[$id].FullName $wav $levelDb $script:VoiceCeilingDb $script:VoiceCompThr $script:VoiceCompRatio
      if ($r) {
        $path = 'voice/' + $id + '.wav'; $file = $wav; $n++; $avgSum += $r.AvgLimiting
        if ($r.Compression -gt $maxComp) { $maxComp = $r.Compression }
        if (-not $worst -or $r.AvgLimiting -gt $worst.AvgLimiting) { $worst = [pscustomobject]@{ Id = $id; AvgLimiting = $r.AvgLimiting } }
      } else { Write-Warning "voice-over: voice\$($rec[$id].Name) could not be read, so it is packed as recorded" }
    }
    [void]$sn.AppendLine('vo/' + $id + ' "' + $path + '"')
    $out += [pscustomobject]@{ Path = $path; File = $file }
  }
  if ($n -gt 0) {
    Write-Host ('voice-over: {0} recordings levelled to a speech level of {1:0.#} dBFS (peaks under {2:0.#}); the compressor took off up to {3:0.#} dB, the limiter {4:0.0} dB on average over the speech (most on {5}: {6:0.0} dB)' -f $n, $levelDb, $script:VoiceCeilingDb, $maxComp, ($avgSum / $n), $worst.Id, $worst.AvgLimiting)
    if ($worst.AvgLimiting -gt 4.5) { Write-Warning ('voice-over: at {0:0.#} dBFS the limiter squashes {1} by {2:0.0} dB on average: expect distortion (a lower -VoiceLevel is cleaner)' -f $levelDb, $worst.Id, $worst.AvgLimiting) }
  }
  if ($rec.Count -gt 0) {
    $sf = Join-Path $tmp 'SNDINFO.voice'; [IO.File]::WriteAllText($sf, $sn.ToString(), (New-Object Text.ASCIIEncoding))
    $out += [pscustomobject]@{ Path = 'SNDINFO.voice'; File = $sf }
  }
  $wad = Read-ZipEntryBytes $codPk3 'CultofDespairMaps.wad'
  # one patched copy of the map per place that has recorded conversation pages (a page with no recording gets nothing added)
  $nVillage = @(Get-VillagePages $wad | Where-Object { $rec.ContainsKey($_.Id) }).Count
  if ($nVillage -gt 0 -or $vNames -gt 0) {
    $wf = Join-Path $tmp 'VillageVoice.wad'
    Write-VoiceWad $wad $script:VillageMap { param($a, $p) $i = $a.ToLower() + '_' + $p; if ($script:VoiceSkipActors -notcontains $a -and $rec.ContainsKey($i)) { 'vo/' + $i } } $wf { param($a) $script:NpcNames[$script:VillageMap + '|' + $a.ToLower()] }
    $out += [pscustomobject]@{ Path = 'VillageVoice.wad'; File = $wf }
  }
  $nCave = @(Get-CavePages $wad | Where-Object { $rec.ContainsKey($_.Id) }).Count
  if ($nCave -gt 0 -or $cNames -gt 0) {
    $wf = Join-Path $tmp 'CaveVoice.wad'
    Write-VoiceWad $wad $script:CaveMap { param($a, $p) $pre = $script:CaveNpc[$a.ToLower()]; if ($pre -and $rec.ContainsKey($pre + '_' + $p)) { 'vo/' + $pre + '_' + $p } } $wf { param($a) $script:NpcNames[$script:CaveMap + '|' + $a.ToLower()] }
    $out += [pscustomobject]@{ Path = 'CaveVoice.wad'; File = $wf }
  }
  # Skully Bonefield: a patched copy of each map he talks in (SkullyVoice22.wad, SkullyVoice01.wad), only when one of his lines is recorded
  foreach ($map in $script:SkullyMaps) {
    $nSk = @(Get-SkullyPages $wad | Where-Object { $_.Map -eq $map -and $rec.ContainsKey($_.Id) }).Count
    if ($nSk -eq 0) { continue }
    $wf = Join-Path $tmp ('SkullyVoice' + $map.Substring(3) + '.wad')
    Write-VoiceWad $wad $map { param($a, $p) $pre = $script:SkullyNpc[$map + '|' + $a.ToLower()]; if ($pre -and $rec.ContainsKey($pre + '_' + $p)) { 'vo/' + $pre + '_' + $p } } $wf
    $out += [pscustomobject]@{ Path = ('SkullyVoice' + $map.Substring(3) + '.wad'); File = $wf }
  }
  $out
}

# ---- reading and writing sound files with the game's own sndfile.dll ---------------------------------------------------------------------------------------------------
# (uzdoom\sndfile.dll reads everything the game plays: ogg, wav, flac, mp3.) Used to measure how loud a recording is (Measure-Voice).
function Initialize-WocSnd {
  if ('WocSnd' -as [type]) { return }
  Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class WocSnd {
  [StructLayout(LayoutKind.Sequential)] public struct Info { public long frames; public int samplerate; public int channels; public int format; public int sections; public int seekable; }
  [DllImport("kernel32.dll", CharSet = CharSet.Unicode)] static extern bool SetDllDirectory(string p);
  [DllImport("sndfile.dll", CallingConvention = CallingConvention.Cdecl)] static extern IntPtr sf_open([MarshalAs(UnmanagedType.LPStr)] string path, int mode, ref Info info);
  [DllImport("sndfile.dll", CallingConvention = CallingConvention.Cdecl)] static extern long sf_readf_float(IntPtr h, float[] buf, long frames);
  [DllImport("sndfile.dll", CallingConvention = CallingConvention.Cdecl)] static extern int sf_close(IntPtr h);
  static double Db(double x) { return x <= 1e-6 ? -99.0 : 20.0 * Math.Log10(x); }
  static float[] Read(string dir, string path, out Info info) {
    SetDllDirectory(dir);
    info = new Info();
    IntPtr h = sf_open(path, 0x10, ref info);
    if (h == IntPtr.Zero) return null;
    float[] buf = new float[info.frames * info.channels];
    sf_readf_float(h, buf, info.frames);
    sf_close(h);
    return buf;
  }
  public static double[] Measure(string dir, string path) {
    Info info; float[] buf = Read(dir, path, out info);
    if (buf == null) return null;
    double peak = 0, sum = 0; long cnt = 0; double thr = Math.Pow(10.0, -50.0 / 20.0);
    for (long i = 0; i < buf.Length; i++) { double v = Math.Abs(buf[i]); if (v > peak) peak = v; if (v > thr) { sum += v * v; cnt++; } }
    return new double[] { Db(peak), cnt > 0 ? Db(Math.Sqrt(sum / cnt)) : -99.0, (double)info.frames / info.samplerate };
  }
  // ---- levelling: the same sound as a 16-bit WAV whose speech level is `targetDb` (dBFS, measured like Measure(): the samples above -50 dBFS), peaks never above ceilingDb.
  // Chain: a compressor (threshold = the file's own speech level + thrOffsetDb, ratio, 6 dB soft knee, 3 ms attack, 80 ms release; all channels together) brings the loud syllables down,
  // then a make-up gain, found by bisection so that the result really has the target level, then a peak limiter (5 ms look-ahead, 60 ms release) at ceilingDb.
  // (the speech level is of the parts that were above -50 dBFS in the original.)
  // Returns { speech level before, speech level after, make-up gain, most the compressor took off, most the limiter took off, peak after (dBFS), seconds, the limiter's average take-off over the speech } or null.
  static void MinFilter(float[] r, long frames, int L, float[] m, int[] dq) {
    // m[j] = min r[j..j+L], by a sliding minimum over the reversed signal
    int head = 0, tail = 0;
    for (long k = 0; k < frames; k++) {
      float v = r[frames - 1 - k];
      while (tail > head && r[frames - 1 - dq[tail - 1]] >= v) tail--;
      dq[tail++] = (int)k;
      while (dq[head] < k - L) head++;
      m[frames - 1 - k] = r[frames - 1 - dq[head]];
    }
  }
  static void Limit(float[] c, double g, int ch, long frames, int L, double rel, double ceil, float[] r, float[] m, int[] dq, double[] pre, float[] s) {
    for (long f = 0; f < frames; f++) {
      double pk = 0; for (int k = 0; k < ch; k++) { double v = Math.Abs((double)c[f * ch + k]) * g; if (v > pk) pk = v; }
      r[f] = pk > ceil ? (float)(ceil / pk) : 1f;
    }
    MinFilter(r, frames, L, m, dq);
    pre[0] = 0; for (long j = 0; j < frames; j++) pre[j + 1] = pre[j] + m[j];
    double sPrev = 1.0;
    for (long i = 0; i < frames; i++) {
      long a = Math.Max(0, i - L);
      double gi = (pre[i + 1] - pre[a]) / (double)(i - a + 1);     // the mean of m over the last L+1 frames: never above r[i]
      double si = Math.Min(gi, sPrev + (1.0 - sPrev) * rel);
      sPrev = si; s[i] = (float)si;
    }
  }
  // the level of c*g*s over the samples that were speech in the ORIGINAL x (above -50 dBFS there): measured that way, boosting the quiet tails and pauses cannot drag the number down
  static double Level(float[] x, float[] c, double g, float[] s, int ch, long frames) {
    double thr = Math.Pow(10.0, -50.0 / 20.0), sum = 0; long cnt = 0;
    for (long f = 0; f < frames; f++) { double gs = g * s[f]; for (int k = 0; k < ch; k++) { if (Math.Abs((double)x[f * ch + k]) > thr) { double v = (double)c[f * ch + k] * gs; sum += v * v; cnt++; } } }
    return cnt > 0 ? Db(Math.Sqrt(sum / cnt)) : -99.0;
  }
  public static double[] LevelToWav(string dir, string path, string outPath, double targetDb, double ceilingDb, double thrOffsetDb, double ratio) {
    Info info; float[] x = Read(dir, path, out info);
    if (x == null || info.frames < 2) return null;
    int ch = info.channels, rate = info.samplerate; long frames = info.frames;
    double ceil = Math.Pow(10.0, ceilingDb / 20.0);
    float[] unity = new float[frames]; for (long i = 0; i < frames; i++) unity[i] = 1f;
    double l0 = Level(x, x, 1.0, unity, ch, frames);
    if (l0 < -90) return null;
    float[] xf = x;
    // compressor
    double atk = 1.0 - Math.Exp(-1.0 / (rate * 0.003)), rls = 1.0 - Math.Exp(-1.0 / (rate * 0.080));
    double thr = l0 + thrOffsetDb, knee = 6.0, slope = 1.0 - 1.0 / ratio, env = 0, minCg = 1.0;
    float[] c = new float[x.Length];
    for (long f = 0; f < frames; f++) {
      double d = 0; for (int k = 0; k < ch; k++) { double v = Math.Abs((double)xf[f * ch + k]); if (v > d) d = v; }
      env += (d - env) * (d > env ? atk : rls);
      double eDb = env > 1e-6 ? 20.0 * Math.Log10(env) : -120.0, over = eDb - thr, gr;
      if (over <= -knee / 2) gr = 0; else if (over >= knee / 2) gr = over * slope; else gr = slope * (over + knee / 2) * (over + knee / 2) / (2.0 * knee);
      double cg = Math.Pow(10.0, -gr / 20.0); if (cg < minCg) minCg = cg;
      for (int k = 0; k < ch; k++) c[f * ch + k] = (float)(xf[f * ch + k] * cg);
    }
    // make-up gain by bisection (the limiter is inside the loop: the level is what comes out of it)
    int L = Math.Max(1, (int)Math.Round(rate * 0.005)); double rel = 1.0 - Math.Exp(-1.0 / (rate * 0.060));
    float[] r = new float[frames], m = new float[frames], s = new float[frames]; int[] dq = new int[frames + 1]; double[] pre = new double[frames + 1];
    double lo = -30.0, hi = 50.0;
    for (int it = 0; it < 18; it++) {
      double mid = 0.5 * (lo + hi);
      Limit(c, Math.Pow(10.0, mid / 20.0), ch, frames, L, rel, ceil, r, m, dq, pre, s);
      if (Level(x, c, Math.Pow(10.0, mid / 20.0), s, ch, frames) < targetDb) lo = mid; else hi = mid;
    }
    double mk = hi, gl = Math.Pow(10.0, mk / 20.0);
    Limit(c, gl, ch, frames, L, rel, ceil, r, m, dq, pre, s);
    double after = Level(x, c, gl, s, ch, frames), minS = 1.0, outPeak = 0, limSum = 0; long limCnt = 0; double gthr = Math.Pow(10.0, -50.0 / 20.0);
    byte[] data = new byte[frames * ch * 2];
    for (long i = 0; i < frames; i++) {
      if (s[i] < minS) minS = s[i];
      { bool sp = false; for (int k = 0; k < ch; k++) if (Math.Abs((double)x[i * ch + k]) > gthr) sp = true; if (sp) { limSum += -Db(s[i]); limCnt++; } }
      for (int k = 0; k < ch; k++) {
        double v = (double)c[i * ch + k] * gl * s[i];
        double q = Math.Round(v * 32767.0); if (q > 32767) q = 32767; if (q < -32768) q = -32768;
        if (Math.Abs(q) / 32767.0 > outPeak) outPeak = Math.Abs(q) / 32767.0;
        short sh = (short)q; long o = (i * ch + k) * 2; data[o] = (byte)(sh & 0xFF); data[o + 1] = (byte)((sh >> 8) & 0xFF);
      }
    }
    using (System.IO.FileStream fs = new System.IO.FileStream(outPath, System.IO.FileMode.Create))
    using (System.IO.BinaryWriter w = new System.IO.BinaryWriter(fs)) {
      short chs = (short)ch;
      w.Write(new byte[] { 82, 73, 70, 70 }); w.Write((int)(36 + data.Length)); w.Write(new byte[] { 87, 65, 86, 69 });
      w.Write(new byte[] { 102, 109, 116, 32 }); w.Write((int)16); w.Write((short)1); w.Write(chs); w.Write(rate); w.Write(rate * ch * 2); w.Write((short)(ch * 2)); w.Write((short)16);
      w.Write(new byte[] { 100, 97, 116, 97 }); w.Write((int)data.Length); w.Write(data);
    }
    return new double[] { l0, after, mk, -Db(minCg), -Db(minS), Db(outPeak), (double)frames / rate, limCnt > 0 ? limSum / limCnt : 0.0 };
  }
}
'@
}

# How loud a recording is: the loudest peak and the level of the speech itself (the samples above -50 dBFS, so pauses do not count), both in dBFS (0 = as loud as a file can be).
# Returns $null when the library or the file cannot be read.
function Measure-Voice([string]$dllDir, [string]$path) {
  Initialize-WocSnd
  try { $r = [WocSnd]::Measure($dllDir, $path) } catch { return $null }
  if (-not $r) { return $null }
  [pscustomobject]@{ Peak = $r[0]; Speech = $r[1]; Seconds = $r[2] }
}

# A copy of a recording as a WAV file whose speech level is $targetDb dBFS (compressor, make-up gain, limiter at $ceilingDb; see WocSnd.LevelToWav). Returns @{Before; After; Makeup; Compression; Limiting; Peak} or $null.
function Write-LeveledWav([string]$dllDir, [string]$src, [string]$dst, [double]$targetDb, [double]$ceilingDb, [double]$thrOffsetDb, [double]$ratio) {
  Initialize-WocSnd
  try { $r = [WocSnd]::LevelToWav($dllDir, $src, $dst, $targetDb, $ceilingDb, $thrOffsetDb, $ratio) } catch { return $null }
  if (-not $r) { return $null }
  [pscustomobject]@{ Before = $r[0]; After = $r[1]; Makeup = $r[2]; Compression = $r[3]; Limiting = $r[4]; Peak = $r[5]; AvgLimiting = $r[7] }
}
