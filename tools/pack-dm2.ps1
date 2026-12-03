# Doom 2 easter-egg pack for tools\import-packs.ps1 (dot-sourced there; uses $root, $Out and the helpers of packlib.ps1 / packdoom.ps1).
#
# DOOM 2 (DOOM2.WAD): three maps as the second easter-egg campaign: MAP01 Entryway, MAP13 Downtown, MAP27 Monster Condo (D2M01, D2M13, D2M27), one after the other; the last one ends
# in the village (MAP10). Doom-format maps like the Heretic pack's, with the same ideas:
#   * the engine's Doom special translator (xlat/doom.txt) makes the doors, lifts and teleports; this pack uses its own copy (xlat/dm2.txt) that only moves the key doors to private
#     lock numbers, because the engine's Doom locks 129-131 are the numbers the Heretic pack gives its green / blue / yellow keys (the later pack would win)
#   * Doom's editor numbers (the engine only registers them in the Doom game) move to a private range; Wrath of Cronos replaces Doom's monsters, items and weapons itself
#   * everything the engine only defines for the Doom game has to come with the pack: animated flats and walls (nukage, blood, fire), switches (SW1 -> SW2), the sound definitions
#     and sound lumps (doors, lifts, switches, teleports), Doom's music
function Build-Dm2 {
  $src = Join-Path $root 'upstream\DOOM2.WAD'
  if (-not (Test-Path $src)) { Write-Host "Doom 2: upstream\DOOM2.WAD is missing, skipped."; return }
  $dst = Join-Path $Out 'pack_dm2.pk3'; if (Test-Path $dst) { Remove-Item $dst -Force }
  Write-Host "Doom 2 (MAP01, MAP13, MAP27) -> $dst"
  $BI = Get-BaseInfo $root
  $wb = [IO.File]::ReadAllBytes($src); $dir = Get-WadDir $wb
  $idx = @{}; foreach ($l in $dir) { if (-not $idx.ContainsKey($l.name)) { $idx[$l.name] = $l.i } }
  $maps = @(
    @{ src = 'MAP01'; id = 'D2M01'; title = 'ENTRYWAY';      sky = 'SKY1'; music = 'D_RUNNIN'; next = 'D2M13' },
    @{ src = 'MAP13'; id = 'D2M13'; title = 'DOWNTOWN';      sky = 'SKY2'; music = 'D_DOOM2';  next = 'D2M27' },
    @{ src = 'MAP27'; id = 'D2M27'; title = 'MONSTER CONDO'; sky = 'SKY3'; music = 'D_ROMER2'; next = 'MAP10' })
  # ---- which thing types do the maps use? (Doom's numbers are only known to the Doom game)
  $edTable = Get-DoomEdnums $root
  $used = @{}
  foreach ($m in $maps) { $th = $dir[$idx[$m.src] + 1]; for ($k = 0; $k -lt $th.size / 10; $k++) { $ty = [BitConverter]::ToInt16($wb, $th.pos + 10 * $k + 6); $used["$ty"]++ } }
  $plan = @{}; $n = 24800
  foreach ($k in ($used.Keys | Sort-Object { [int]$_ })) { if ($edTable.ContainsKey($k)) { $plan[$k] = @{ new = $n; cls = $edTable[$k] }; $n++ } }
  $unknown = @($used.Keys | Where-Object { -not $plan.ContainsKey($_) -and [int]$_ -gt 4 -and [int]$_ -ne 14 -and [int]$_ -ne 11 })
  Write-Host ("    thing types used by the 3 maps: {0}; {1} are Doom things (moved to 24800+); not in Doom's table and left alone: {2}" -f $used.Count, $plan.Count, (($unknown | Sort-Object { [int]$_ }) -join ' '))
  # ---- textures, flats, patches, sprites (Doom 2's own palette). Names other packs use (Heretic's SKY1, REDWALL ...; A New World's BLOOD flats) are renamed like the base game's.
  $clash = Get-OtherPackNames $root 'pack_dm2.pk3'
  $res = Convert-DoomResources $root $wb $dir $idx $BI @('X', 'W') $clash
  $tex = { param($n) if ($res.texMap.ContainsKey($n)) { $res.texMap[$n] } else { $n } }          # a texture / flat name as it is called in the pack
  # ---- write the pack
  $fs = [IO.File]::Open($dst, 'Create'); $zout = New-Object IO.Compression.ZipArchive($fs, [IO.Compression.ZipArchiveMode]::Create)
  foreach ($m in $maps) {
    $i = $idx[$m.src]; $lumps = Get-WadLumps $wb $dir $i ($i + 10)
    $tmap = @{}; foreach ($k in $plan.Keys) { $tmap[$k] = $plan[$k].new }
    $nested = Patch-DoomMap (New-WadBytes $lumps) $tmap $res.mapTex $m.src
    Add-ZipBytes $zout ("maps/{0}.wad" -f $m.id) $nested
    $mus = $dir | Where-Object name -eq $m.music | Select-Object -First 1
    if ($mus) { $by = New-Object byte[] $mus.size; [Array]::Copy($wb, $mus.pos, $by, 0, $mus.size); Add-ZipBytes $zout ("music/{0}.lmp" -f $m.music) $by } else { Write-Host "    WARNING: no music lump $($m.music)" }
  }
  Write-DoomResources $zout $wb $dir $idx $BI $res @() -FrameSafe
  # ---- sounds: Doom's sound lumps the base game lacks, and the engine's own Doom sound definitions (they only apply to the Doom game) for every name nobody else defines
  $nSnd = 0
  foreach ($l in $dir) { if ($l.name -match '^DS' -and $l.size -gt 0 -and -not $BI.Lumps.Contains($l.name)) { $by = New-Object byte[] $l.size; [Array]::Copy($wb, $l.pos, $by, 0, $l.size); Add-ZipBytes $zout ("sounds/{0}.lmp" -f $l.name) $by; $nSnd++ } }
  $z = [IO.Compression.ZipFile]::OpenRead((Join-Path $root 'uzdoom\uzdoom.pk3')); $snd = Read-ZipText $z.GetEntry('filter/game-doomchex/sndinfo.txt'); $z.Dispose()
  $snd = (($snd -split "`r?`n") | Where-Object { $_ -notmatch '^\s*\$(playersound|playersounddup|playercompat|playeralias|pitchshiftrange|rumble|rumbledef)\b' }) -join "`r`n"      # no player voices, no global settings
  $sndOut = Convert-Sndinfo $snd @{ Logical = $BI.LogicalCore }
  Add-ZipText $zout 'SNDINFO' ("// Generated by tools\import-packs.ps1: the Doom game's sound definitions (engine file filter/game-doomchex/sndinfo.txt) for the names nobody else defines`r`n" + $sndOut)
  Write-Host "    sounds: $nSnd Doom sound lumps added (the base game lacks them)"
  # ---- animated flats / walls and switches (the engine's Boom lump ANIMATED and the Doom switch list only apply to the Doom game): Doom 2's own table, with renamed pictures
  $order = Get-TextureOrder $wb $dir
  $flatNames = @($res.flats | ForEach-Object { $_.name })
  $anim = "// Generated by tools\import-packs.ps1: Doom 2's animated flats, animated walls and switches`r`n"
  $nAnim = 0
  foreach ($a in @(@('NUKAGE1', 'NUKAGE3'), @('FWATER1', 'FWATER4'), @('SWATER1', 'SWATER4'), @('LAVA1', 'LAVA4'), @('BLOOD1', 'BLOOD3'), @('RROCK05', 'RROCK08'), @('SLIME01', 'SLIME04'), @('SLIME05', 'SLIME08'), @('SLIME09', 'SLIME12'))) {
    $names = @(); $s = $a[0]; $e = $a[1]
    # flats: a numbered run (the name without its last digits counts up)
    $stem = $s -replace '\d+$', ''; $d0 = [int]($s -replace '^\D+', ''); $d1 = [int]($e -replace '^\D+', ''); $w = ($s -replace '^\D+', '').Length
    for ($d = $d0; $d -le $d1; $d++) { $nm = $stem + $d.ToString().PadLeft($w, '0'); if ($flatNames -contains $nm) { $names += $nm } }
    if ($names.Count -lt 2) { continue }
    $anim += "flat $(& $tex $names[0])`r`n"; foreach ($nm in $names) { $anim += "`tpic $(& $tex $nm) tics 8`r`n" }; $anim += "`r`n"; $nAnim++
  }
  # walls: every texture from the first to the last name in TEXTURE1's order, like the original program did
  foreach ($a in @(@('BLODGR1', 'BLODGR4'), @('SLADRIP1', 'SLADRIP3'), @('BLODRIP1', 'BLODRIP4'), @('FIREWALA', 'FIREWALL'), @('GSTFONT1', 'GSTFONT3'), @('FIRELAV3', 'FIRELAVA'), @('FIREMAG1', 'FIREMAG3'), @('FIREBLU1', 'FIREBLU2'), @('ROCKRED1', 'ROCKRED3'), @('BFALL1', 'BFALL4'), @('SFALL1', 'SFALL4'), @('DBRAIN1', 'DBRAIN4'))) {
    $i0 = [Array]::IndexOf($order, $a[0]); $i1 = [Array]::IndexOf($order, $a[1]); if ($i0 -lt 0 -or $i1 -le $i0) { continue }
    $anim += "texture $(& $tex $order[$i0])`r`n"; for ($i = $i0; $i -le $i1; $i++) { $anim += "`tpic $(& $tex $order[$i]) tics 8`r`n" }; $anim += "`r`n"; $nAnim++
  }
  $nSw = 0
  foreach ($sw in 'BRCOM', 'BRN1', 'BRN2', 'BRNGN', 'BROWN', 'COMM', 'COMP', 'DIRT', 'EXIT', 'GRAY', 'GRAY1', 'METAL', 'PIPE', 'SLAD', 'STARG', 'STON1', 'STON2', 'STONE', 'STRTN', 'BLUE', 'CMT', 'GARG', 'GSTON', 'HOT', 'LION', 'SATYR', 'SKIN', 'VINE', 'WOOD', 'PANEL', 'ROCK', 'MET2', 'WDMET', 'BRIK', 'MOD1', 'ZIM', 'STON6', 'TEK', 'MARB', 'SKULL') {
    if ($order -contains "SW1$sw" -and $order -contains "SW2$sw") { $anim += "switch $(& $tex "SW1$sw") on pic $(& $tex "SW2$sw") tics 0`r`n"; $nSw++ }
  }
  Add-ZipText $zout 'ANIMDEFS' $anim
  Write-Host "    ANIMDEFS: $nAnim animations, $nSw switches"
  # ---- key doors: the translator (a copy of the engine's with private lock numbers) and the locks
  $xl = @"
// Generated by tools\import-packs.ps1: the engine's Doom translator with the key doors moved to the pack's own locks 141 (red), 142 (blue), 143 (yellow).
// (The engine's own Doom locks are 129-131; the Heretic pack uses those numbers for its green / blue / yellow keys.)
include "xlat/doom.txt"

 26 = USE|REP,		Door_LockedRaise (0, D_SLOW, VDOORWAIT, 142, tag)
 27 = USE|REP,		Door_LockedRaise (0, D_SLOW, VDOORWAIT, 143, tag)
 28 = USE|REP,		Door_LockedRaise (0, D_SLOW, VDOORWAIT, 141, tag)
 32 = USE|MONST,	Door_LockedRaise (0, D_SLOW, 0, 142, tag)
 33 = USE|MONST,	Door_LockedRaise (0, D_SLOW, 0, 141, tag)
 34 = USE|MONST,	Door_LockedRaise (0, D_SLOW, 0, 143, tag)
 99 = USE|REP,		Door_LockedRaise (tag, D_FAST, 0, 142)
133 = USE,		Door_LockedRaise (tag, D_FAST, 0, 142)
134 = USE|REP,		Door_LockedRaise (tag, D_FAST, 0, 141)
135 = USE,		Door_LockedRaise (tag, D_FAST, 0, 141)
136 = USE|REP,		Door_LockedRaise (tag, D_FAST, 0, 143)
137 = USE,		Door_LockedRaise (tag, D_FAST, 0, 143)
"@
  Add-ZipText $zout 'xlat/dm2.txt' $xl
  $lock = @"
// Doom's keys: a door of a colour opens with the card or the skull of that colour (Doom 2's rule)
Lock 141
{
	Any { RedCard RedSkull }
	Message "You need a red key to open this door"
	RemoteMessage "You need a red key to activate this object"
	Mapcolor 255 0 0
}

Lock 142
{
	Any { BlueCard BlueSkull }
	Message "You need a blue key to open this door"
	RemoteMessage "You need a blue key to activate this object"
	Mapcolor 0 0 255
}

Lock 143
{
	Any { YellowCard YellowSkull }
	Message "You need a yellow key to open this door"
	RemoteMessage "You need a yellow key to activate this object"
	Mapcolor 255 255 0
}
"@
  Add-ZipText $zout 'LOCKDEFS' $lock
  # ---- MAPINFO
  $mi = "// Generated by tools\import-packs.ps1: Doom 2's MAP01, MAP13 and MAP27 in the hub cluster of Cult of Despair, level numbers 261-263. The last map, D2M27, leads back to the village (MAP10).`r`n"
  $ln = 261
  foreach ($m in $maps) {
    $mi += "map $($m.id) `"$($m.title)`"`r`n{`r`n`tlevelnum = $ln`r`n`tcluster = 1`r`n`ttranslator = `"xlat/dm2.txt`"`r`n`tsky1 = `"$(& $tex $m.sky)`", 0`r`n`tmusic = `"$($m.music)`"`r`n`tnext = `"$($m.next)`"`r`n`tsecretnext = `"$($m.next)`"`r`n`tnointermission`r`n}`r`n`r`n"
    $ln++
  }
  $mi += "DoomEdNums`r`n{`r`n"
  foreach ($k in ($plan.Keys | Sort-Object { [int]$_ })) { $mi += "`t$($plan[$k].new) = `"$($plan[$k].cls)`"`r`n" }
  $mi += "}`r`n"
  Add-ZipText $zout 'MAPINFO' $mi
  $zout.Dispose(); $fs.Close()
  Write-Host "  done: $([math]::Round((Get-Item $dst).Length / 1MB, 1)) MB"
}
