# Heretic episode 1 for tools\import-packs.ps1 (dot-sourced there; uses $root, $Out and the helpers of packlib.ps1 / packdoom.ps1).
#
# HERETIC EPISODE 1 (HERETIC.WAD, the nine maps E1M1-E1M9: The Docks ... Hell's Maw, and the secret Graveyard) as the easter-egg campaign. Doom-format maps: the engine's own
# Heretic special translator (xlat/heretic.txt; the Hexen game already uses it for such maps) makes the doors, lifts, teleports, scrollers and winds. This script adds what the
# Hexen game lacks: Heretic's editor numbers (private numbers here), its textures / flats / patches / music, and locks for its key doors (the translator asks for locks 129-131).
# The last map ends in the village (MAP10), the way back from the easter egg. Heretic's monsters, items and weapons are spawned as the base Heretic classes, which Wrath of Cronos
# replaces with its own (spawners, scaled monsters, its weapon pickups).
function Build-Her {
  $src = Join-Path $root 'upstream\HERETIC.WAD'
  if (-not (Test-Path $src)) { Write-Host "Heretic: upstream\HERETIC.WAD is missing, skipped."; return }
  $dst = Join-Path $Out 'pack_her.pk3'; if (Test-Path $dst) { Remove-Item $dst -Force }
  Write-Host "Heretic episode 1 -> $dst"
  $BI = Get-BaseInfo $root
  $wb = [IO.File]::ReadAllBytes($src); $dir = Get-WadDir $wb
  $idx = @{}; foreach ($l in $dir) { if (-not $idx.ContainsKey($l.name)) { $idx[$l.name] = $l.i } }
  $titles = @('THE DOCKS', 'THE DUNGEONS', 'THE GATEHOUSE', 'THE GUARD TOWER', 'THE CITADEL', 'THE CATHEDRAL', 'THE CRYPTS', 'HELL''S MAW', 'THE GRAVEYARD')
  # ---- the maps: which thing types do they use? (Heretic's numbers are only known to the Heretic game)
  $edTable = Get-HereticEdnums $root
  $used = @{}
  for ($m = 1; $m -le 9; $m++) { $i = $idx["E1M$m"]; $th = $dir[$i + 1]; for ($k = 0; $k -lt $th.size / 10; $k++) { $ty = [BitConverter]::ToInt16($wb, $th.pos + 10 * $k + 6); $used["$ty"]++ } }
  $plan = @{}; $n = 24500
  foreach ($k in ($used.Keys | Sort-Object { [int]$_ })) { if ($edTable.ContainsKey($k)) { $plan[$k] = @{ new = $n; cls = $edTable[$k] }; $n++ } }
  $boss = @{ new = $n; cls = '_IronLich' }; $n++        # the boss of the last map: Wrath of Cronos' own Iron Lich, so the engine's boss-death action still fires
  $unknown = @($used.Keys | Where-Object { -not $plan.ContainsKey($_) -and [int]$_ -gt 4 -and [int]$_ -ne 14 -and [int]$_ -ne 11 })
  Write-Host ("    thing types used by the 9 maps: {0}; {1} are Heretic things (moved to 24500+); not in Heretic's table and left alone: {2}" -f $used.Count, $plan.Count, (($unknown | Sort-Object { [int]$_ }) -join ' '))
  # ---- textures, flats, patches (Heretic's own palette: its graphics are converted to true-colour PNG with it, because the Hexen game would read their colour numbers with HEXEN's palette)
  $res = Convert-DoomResources $root $wb $dir $idx $BI
  $sky = 'SKY1'; if ($res.texMap.ContainsKey('SKY1')) { $sky = $res.texMap['SKY1'] }
  # ---- write the pack
  $fs = [IO.File]::Open($dst, 'Create'); $zout = New-Object IO.Compression.ZipArchive($fs, [IO.Compression.ZipArchiveMode]::Create)
  for ($m = 1; $m -le 9; $m++) {
    $i = $idx["E1M$m"]; $lumps = Get-WadLumps $wb $dir $i ($i + 10)
    $nested = New-WadBytes $lumps
    $tmap = @{}; foreach ($k in $plan.Keys) { $tmap[$k] = $plan[$k].new }
    if ($m -eq 8) { $tmap['6'] = $boss.new }
    $nested = Patch-DoomMap $nested $tmap $res.mapTex "E1M$m"
    Add-ZipBytes $zout ("maps/HER{0:00}.wad" -f $m) $nested
    $mus = $dir | Where-Object name -eq "MUS_E1M$m" | Select-Object -First 1
    if ($mus) { $by = New-Object byte[] $mus.size; [Array]::Copy($wb, $mus.pos, $by, 0, $mus.size); Add-ZipBytes $zout "music/HEMUS_$m.lmp" $by }
  }
  # (BARLA0: the Hexen game file has a lump of that name that the engine cannot use as the Heretic barrel's picture, so the pack brings its own)
  Write-DoomResources $zout $wb $dir $idx $BI $res @('BARLA0')
  # locks for Heretic's key doors (the translator asks for 129-131; the Hexen game defines locks 1-11 only).
  # The order is the engine's own for the Heretic game (lockdefs.txt: "Lock 129 Heretic" = green, 130 = blue, 131 = yellow: Doom's red / blue / yellow slots, and
  # Heretic's third key sits in the red slot).
  # Wrath of Cronos replaces the Heretic keys with its own classes (NewKeyGreen : KeyGreen ...), and the engine's lock check wants the EXACT class, so
  # each lock accepts the Heretic key or WoC's.
  $lock = @"
Lock 129
{
	Any { KeyGreen NewKeyGreen }
	Message "You need a green key to open this door"
	RemoteMessage "You need a green key to activate this object"
	Mapcolor 0 255 0
}

Lock 130
{
	Any { KeyBlue NewKeyBlue }
	Message "You need a blue key to open this door"
	RemoteMessage "You need a blue key to activate this object"
	Mapcolor 0 0 255
}

Lock 131
{
	Any { KeyYellow NewKeyYellow }
	Message "You need a yellow key to open this door"
	RemoteMessage "You need a yellow key to activate this object"
	Mapcolor 255 255 0
}
"@
  Add-ZipText $zout 'LOCKDEFS' $lock
  # MAPINFO
  $mi = "// Generated by tools\import-packs.ps1: Heretic episode 1 (E1M1-E1M9) in the hub cluster of Cult of Despair, level numbers 251-259. The last map, HER08, leads back to the village (MAP10).`r`n"
  for ($m = 1; $m -le 9; $m++) {
    $nn = '{0:00}' -f $m
    $next = if ($m -lt 8) { "HER{0:00}" -f ($m + 1) } elseif ($m -eq 8) { 'MAP10' } else { 'HER07' }
    $secret = if ($m -eq 9) { 'HER07' } else { 'HER09' }
    $mi += "map HER$nn `"$($titles[$m - 1])`"`r`n{`r`n`tlevelnum = $(250 + $m)`r`n`tcluster = 1`r`n`ttranslator = `"xlat/heretic.txt`"`r`n`tsky1 = `"$sky`", 0`r`n`tmusic = `"HEMUS_$m`"`r`n`tnext = `"$next`"`r`n`tsecretnext = `"$secret`"`r`n"
    if ($m -eq 8) { $mi += "`tnointermission`r`n`tironlichspecial`r`n`tspecialaction_lowerfloortohighest`r`n" }
    $mi += "}`r`n`r`n"
  }
  $mi += "DoomEdNums`r`n{`r`n"
  foreach ($k in ($plan.Keys | Sort-Object { [int]$_ })) { $mi += "`t$($plan[$k].new) = `"$($plan[$k].cls)`"`r`n" }
  $mi += "`t$($boss.new) = `"$($boss.cls)`"`r`n}`r`n"
  Add-ZipText $zout 'MAPINFO' $mi
  $zout.Dispose(); $fs.Close()
  Write-Host "  done: $([math]::Round((Get-Item $dst).Length / 1MB, 1)) MB"
}
