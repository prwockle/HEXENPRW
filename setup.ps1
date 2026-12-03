<#
  First-time setup of Hexen Prwockle. Builds the playable mod from the original files YOU supply (see upstream\README.txt); nothing of theirs is modified.

    Setup.bat                                   (double-click)   or
    powershell -ExecutionPolicy Bypass -File .\setup.ps1

  Steps: check the files in upstream\ (names and SHA-256 checksums: a different version only gets a warning) -> unpack the engine into uzdoom\ and copy HEXEN.WAD next to it
         -> build.ps1 (the code pack, then the asset pack: a few minutes) -> tools\import-packs.ps1 for the optional campaign packs that are present.

    -NoPacks           build only the base mod (no campaign packs, no hidden episodes)
    -IncludeShadows    also use shadowsofcronos.wad (its author asks that it not be modified without permission: see THIRD-PARTY.md)
    -SkipBuild         only check the files and unpack the engine
#>
param([switch]$NoPacks, [switch]$IncludeShadows, [switch]$SkipBuild)
$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
Set-Location $root
$up = Join-Path $root 'upstream'
function Say([string]$m) { Write-Host $m }
function Step([string]$m) { Write-Host ''; Write-Host "== $m" -ForegroundColor Cyan }
function Stop-Here([string]$m) { Write-Host ''; Write-Host $m -ForegroundColor Yellow; Write-Host ''; exit 1 }

$known = @(
  @{ Name = 'woc_v7.0.1HexHer.pk3';             Sha = 'DD393075A2B83137639F2EA834074431C9BFCDCCF1A01668B49EDBE4EADFBDDB'; Need = $true;  What = 'Wrath of Cronos 7.0.1' },
  @{ Name = 'CultofDespairWOC4.1.pk3';          Sha = '68F97D8D10555BC5BA7452867470DBFE68A3E096B1B03E40016382C585B3750D'; Need = $true;  What = 'Cult of Despair 4.1 for WoC 7' },
  @{ Name = 'Windows-UZDoom-Release-x86_64.zip'; Sha = '3A41131845415BC4BB5474F8DE301A77736BD858E2AB489926325A2675E8263F'; Need = $false; What = 'UZDoom 5.0.3 (the official release zip; not needed if uzdoom\uzdoom.exe is already there)' },
  @{ Name = 'HEXEN.WAD';                        Sha = 'F74B857076B3FFE2597D0E05BDECC687496E6E8A9582D7A47DB681E0E78E4001'; Need = $false; What = 'Hexen (needed here or in uzdoom\)' },
  @{ Name = 'ANW.pk3';                          Sha = 'BEA43FD1B03C013157B3DDD9565164A1D4E9890E33294E7B6AFD68E6D8224ABA'; Need = $false; What = 'A New World (optional)' },
  @{ Name = 'realmsofcronos.pk3';               Sha = '14A22C09C1BB9607EA416B9EEC8B274AC24C0CBF2A5B70DF6632ABF1DD6CB065'; Need = $false; What = 'Realms of Cronos (optional)' },
  @{ Name = 'shadowsofcronos.wad';              Sha = 'EDB21A0980DCB2872050B1AB71A28024934C3041E59587318F2A322AED75711D'; Need = $false; What = 'Shadows of Cronos (optional, -IncludeShadows)' },
  @{ Name = 'HERETIC.WAD';                      Sha = '12541F82E1D326B456B89411F8C54B895E775A611580F66B78558E898B2EAAFA'; Need = $false; What = 'Heretic (optional: hidden episode)' },
  @{ Name = 'DOOM2.WAD';                        Sha = '5E701C806A8D3A03700F7FEF97B7AD62D0AED50FD240DFAC26CDF39AC3D0A8D5'; Need = $false; What = 'Doom II (optional: hidden episode)' }
)

Step 'Checking upstream\'
# Shadows of Cronos is published as kaiser_28.wad: take it under that name too (a copy; the file you put there stays as it is)
$soc = Join-Path $up 'shadowsofcronos.wad'; $socAsPublished = Join-Path $up 'kaiser_28.wad'
if (-not (Test-Path $soc) -and (Test-Path $socAsPublished)) { Copy-Item $socAsPublished $soc; Say '  copied kaiser_28.wad to shadowsofcronos.wad' }
$missing = @()
foreach ($k in $known) {
  $p = Join-Path $up $k.Name
  if (-not (Test-Path $p)) {
    if ($k.Need) { $missing += $k.Name; Say ("  MISSING   {0,-36} {1}" -f $k.Name, $k.What) } else { Say ("  not there {0,-36} {1}" -f $k.Name, $k.What) }
    continue
  }
  $h = (Get-FileHash $p -Algorithm SHA256).Hash
  if ($h -eq $k.Sha) { Say ("  ok        {0,-36} {1}" -f $k.Name, $k.What) }
  else { Say ("  DIFFERENT {0,-36} {1}: not the version this was built with (carrying on; if something fails, that is why)" -f $k.Name, $k.What) }
}
if ($missing.Count) { Stop-Here ("Put these files into upstream\ and run the setup again: " + ($missing -join ', ') + "`r`n(upstream\README.txt says which versions and where they come from.)") }

Step 'The engine'
$uz = Join-Path $root 'uzdoom'
if (-not (Test-Path (Join-Path $uz 'uzdoom.exe'))) {
  $zip = Join-Path $up 'Windows-UZDoom-Release-x86_64.zip'
  if (-not (Test-Path $zip)) { Stop-Here 'uzdoom\uzdoom.exe is missing and upstream\Windows-UZDoom-Release-x86_64.zip is not there: download the official UZDoom 5.0.3 Windows release (https://zdoom.org/downloads), put the zip into upstream\ and run the setup again.' }
  New-Item -ItemType Directory $uz -Force | Out-Null
  Expand-Archive -Path $zip -DestinationPath $uz -Force
  Say '  unpacked the UZDoom release into uzdoom\'
} else { Say '  uzdoom\uzdoom.exe is already there' }
$iwad = Join-Path $uz 'HEXEN.WAD'
if (-not (Test-Path $iwad)) {
  $src = Join-Path $up 'HEXEN.WAD'
  if (-not (Test-Path $src)) { Stop-Here 'HEXEN.WAD is missing: copy it from your own Hexen installation into upstream\ (or into uzdoom\) and run the setup again.' }
  Copy-Item $src $iwad
  Say '  copied HEXEN.WAD into uzdoom\'
} else { Say '  uzdoom\HEXEN.WAD is already there' }

if ($SkipBuild) { Say ''; Say 'Done (-SkipBuild).'; exit 0 }

Step 'Building the mod (the code pack, then the asset pack: this takes a few minutes)'
& (Join-Path $root 'build.ps1') -Mode Code
& (Join-Path $root 'build.ps1') -Mode Assets

if (-not $NoPacks) {
  Step 'Building the campaign packs and the hidden episodes that are present'
  $packs = @(
    @{ Pack = 'anw'; File = 'ANW.pk3' }, @{ Pack = 'roc'; File = 'realmsofcronos.pk3' },
    @{ Pack = 'her'; File = 'HERETIC.WAD' }, @{ Pack = 'dm2'; File = 'DOOM2.WAD' }
  )
  if ($IncludeShadows) { $packs += @{ Pack = 'soc'; File = 'shadowsofcronos.wad' } }
  foreach ($pk in $packs) {
    if (Test-Path (Join-Path $up $pk.File)) { & (Join-Path $root 'tools\import-packs.ps1') -Pack $pk.Pack }
    else { Say ("  {0}: upstream\{1} is not there, skipped" -f $pk.Pack, $pk.File) }
  }
  if (-not $IncludeShadows -and (Test-Path (Join-Path $up 'shadowsofcronos.wad'))) { Say '  Shadows of Cronos: skipped (run the setup with -IncludeShadows to use it; see THIRD-PARTY.md)' }
}

Step 'The launcher'
try { & (Join-Path $root 'tools\make-launcher.ps1') | ForEach-Object { Say "  $_" } } catch { Say "  not built ($($_.Exception.Message)): the files in launchers\ do the same job" }

Step 'Done'
Say '  Start the game with "HEXENPRW Launcher.exe", or with the files in launchers\ :'
Say '    HEXENPRW Singleplayer.bat   HEXENPRW Host.bat   HEXENPRW Join.bat   HEXENPRW Splitscreen.bat (split-screen co-op on one PC)'
Say '  For network co-op every player needs the same release, set up with the same versions of the original files.'
