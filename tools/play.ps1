<#
  Starts the game for the .bat launchers and the launcher window:  Single (menu, as normal), Host (a network co-op game), Join (join a host).
  Host and Join need to know which class you play before the game opens, so it starts straight on your class.
  Without -Gui it asks in this console window; with -Gui ("HEXENPRW Launcher" has asked already) the answers are the parameters and a problem is shown in a message box.

    .\tools\play.ps1 -Mode Single
    .\tools\play.ps1 -Mode Host
    .\tools\play.ps1 -Mode Join
    .\tools\play.ps1 -Mode Join -Gui -HostAddress 192.168.1.20 -Class Mage -PlayerName Ann
#>
param(
  [ValidateSet('Single', 'Host', 'Join')][string]$Mode = 'Single',
  [switch]$Gui,                                    # ask nothing (see above)
  [string]$Class = '',                             # -Gui: your class, or 0 / empty = choose after the game opens
  [string]$PlayerName = '',                        # -Gui: your name in the game (empty = the one the game already has)
  [int]$PlayerCount = 2,                           # -Gui, Host: players in total (2-8)
  [string]$HostAddress = '',                       # -Gui, Join: the host's address
  [string[]]$Extra = @(),                          # more engine arguments, e.g. +map MAP05
  [string]$UZDir, [string[]]$Files
)
$root = Split-Path -Parent $PSScriptRoot
if (-not $UZDir) { $UZDir = Join-Path $root 'uzdoom' }
if (-not $Files) { $Files = @((Join-Path $root 'dist\HEXENPRW_assets.pk3'), (Join-Path $root 'dist\HEXENPRW_code.pk3')) + @(Get-ChildItem (Join-Path $root 'dist') -Filter 'pack_*.pk3' -ErrorAction SilentlyContinue | Sort-Object Name | ForEach-Object { $_.FullName }) }      # the fan map packs (tools\import-packs.ps1) load after the mod when they are built
. (Join-Path $PSScriptRoot 'classpick.ps1')
function Stop-Here([string]$msg) { if ($Gui) { Show-Problem $msg; exit 1 }; Write-Host ''; Write-Host $msg; Write-Host ''; Read-Host 'Press Enter to close this window' | Out-Null; exit 1 }

$exe = Join-Path $UZDir 'uzdoom.exe'
$iwad = Join-Path $UZDir 'HEXEN.WAD'
if (-not (Test-Path $exe)) { Stop-Here "uzdoom.exe was not found in $UZDir. Keep the folders of this package together." }
if (-not (Test-Path $iwad)) { Stop-Here "HEXEN.WAD is missing: copy it from your Hexen installation into $UZDir and start again." }
foreach ($f in $Files) { if (-not (Test-Path $f)) { Stop-Here "A mod file is missing: $f" } }

$a = @('-file') + $Files + @('-iwad', $iwad)
$lastFile = Join-Path $root 'play-last.txt'
$last = @{}
if (Test-Path $lastFile) { try { (Get-Content $lastFile -Raw -Encoding UTF8 | ConvertFrom-Json).PSObject.Properties | ForEach-Object { $last[$_.Name] = [string]$_.Value } } catch {} }

$cls = ''
if ($Gui -and $Mode -ne 'Single') {
  try { $cls = Resolve-Class $Class } catch { Stop-Here $_.Exception.Message }
  $last['name'] = Format-PlayerName $PlayerName
  $a += @(Get-ClassArgs $cls) + @(Get-NameArgs $PlayerName)
}

switch ($Mode) {
  'Host' {
    if ($Gui) {
      if ($PlayerCount -lt 2 -or $PlayerCount -gt 8) { Stop-Here 'A game can have 2 to 8 players.' }
      $last['players'] = "$PlayerCount"
      $a += @('-host', "$PlayerCount")
      break
    }
    Clear-Host
    Write-Host 'HOST A NETWORK CO-OP GAME'
    Write-Host '  The game starts when all the players have joined. Every other player runs "HEXENPRW Join" and types one of this PC''s addresses:'
    $ips = @(Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue | Where-Object { $_.IPAddress -notmatch '^(127\.|169\.254\.)' } | ForEach-Object { $_.IPAddress })
    if ($ips.Count) { $ips | ForEach-Object { Write-Host "      $_" } } else { Write-Host '      (run "ipconfig" to see it)' }
    Write-Host '  (Windows may ask you to allow uzdoom.exe through the firewall: say yes. The game uses UDP port 5029.)'
    Write-Host ''
    do { $n = ([string](Read-Host 'How many players in total, you included (2-8)')).Trim() } until ($n -match '^[2-8]$')
    Show-ClassList
    $cls = Read-PlayerClass 'Your' $(if ($last.ContainsKey('class')) { $last['class'] } else { 'Fighter' })
    $a += @(Get-ClassArgs $cls)
    $a += @('-host', $n)
    Write-Host ''
    Write-Host "Starting. A small window titled UZDoom opens first: it is the LOBBY. It lists the players as they join, and the game itself starts on its own"
    Write-Host "when all $n players are in (the other $([int]$n - 1) player(s) run HEXENPRW Join). Until then no game screen appears: that is normal."
  }
  'Join' {
    if ($Gui) {
      $h = $HostAddress.Trim()
      if ($h -notmatch '^[A-Za-z0-9.\-:\[\]]+$') { Stop-Here 'Type the host''s address (for example 192.168.1.20).' }
      $a += @('-join', $h)
      $last['host'] = $h
      break
    }
    Clear-Host
    Write-Host 'JOIN A NETWORK CO-OP GAME'
    Write-Host '  The host runs "HEXENPRW Host", which shows its address. You need the same package as the host (compare VERSION.txt).'
    Write-Host ''
    $def = if ($last.ContainsKey('host')) { $last['host'] } else { '' }
    do { $h = ([string](Read-Host "Host address (for example 192.168.1.20)$(if ($def) { " [$def]" })")).Trim(); if (-not $h) { $h = $def } } until ($h)
    Show-ClassList
    $cls = Read-PlayerClass 'Your' $(if ($last.ContainsKey('class')) { $last['class'] } else { 'Cleric' })
    $a += @(Get-ClassArgs $cls)
    $a += @('-join', $h)
    $last['host'] = $h
    Write-Host ''
    Write-Host "Starting and connecting to $h ..."
    Write-Host 'A small window titled UZDoom (the lobby) opens first; the game screen appears when the host''s game starts, once all the players have joined.'
  }
  default {
    Write-Host 'Starting the game. Choose New Game in the menu, as usual.'
  }
}
if ($Mode -ne 'Single') { $last['class'] = $cls; try { ($last | ConvertTo-Json -Compress) | Set-Content $lastFile -Encoding UTF8 } catch {} }
Write-Host 'The game window appears in about half a minute (the game files are large; longer on a slow disk). Please wait.'
Write-Host ''
$a += $Extra
$p = Start-Process $exe -WorkingDirectory $UZDir -ArgumentList (ConvertTo-ArgList $a) -PassThru -Wait
if ($p.ExitCode -ne 0) { Stop-Here "The game closed with code $($p.ExitCode). If it showed an error message, that message says why." }
