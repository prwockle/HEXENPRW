# Shared by local4.ps1 (local co-op) and play.ps1 (single player / host / join): asks which class a player wants.
# The names are the ones the game's own class menu shows. 0 = "choose after the game opens": a network game has no class screen of its own,
# so the mod opens its class menu in that player's game (zscript\woccod\pick\ClassPick.zs).
$script:WoCoDClasses = @('Fighter', 'Cleric', 'Mage', 'Hunter', 'Necromancer', 'Assassin', 'Shapeshifter')

function Show-ClassList {
  Write-Host ''
  Write-Host '  Classes:'
  for ($i = 0; $i -lt $script:WoCoDClasses.Count; $i++) { Write-Host ('    {0}  {1}' -f ($i + 1), $script:WoCoDClasses[$i]) }
  Write-Host '    0  choose after the game opens (a class menu pops up in the game)'
  Write-Host ''
}

# ---- answers handed over by the launcher window (play.ps1 / local4.ps1 with -Gui) --------------------------------------------------

# A class as it arrives: a class name, or 0 / "choose" / nothing for "choose after the game opens" (returned as ''). Anything else is refused.
function Resolve-Class([string]$Answer) {
  $a = $Answer.Trim()
  if (-not $a -or $a -eq '0' -or $a -ieq 'choose') { return '' }
  $m = @($script:WoCoDClasses | Where-Object { $_ -ieq $a })
  if ($m.Count -ne 1) { throw "'$a' is not a class. The classes: $($script:WoCoDClasses -join ', ')." }
  $m[0]
}

# A player name that is safe to hand to the engine on its command line (a quote or a semicolon would break it, and a leading - would read as a switch):
# letters, digits, spaces, - _ . and at most 15 characters.
function Format-PlayerName([string]$Name) {
  $n = ($Name -replace '[^\p{L}\p{Nd} _.\-]', '').Trim().TrimStart('-', ' ')
  if ($n.Length -gt 15) { $n = $n.Substring(0, 15).Trim() }
  $n
}

# The engine arguments for a name; nothing when there is none (the game keeps the name it already has).
function Get-NameArgs([string]$Name) {
  $n = Format-PlayerName $Name
  if ($n) { @('+name', $n) } else { @() }
}

# A problem, when there is no console window to write it in.
function Show-Problem([string]$Message) {
  Add-Type -AssemblyName System.Windows.Forms
  [void][System.Windows.Forms.MessageBox]::Show($Message, 'HEXENPRW Launcher', 'OK', 'Warning')
}

# The engine arguments for the answer: the class, or the switch that opens the in-game class menu. The switch is passed both ways, so an old value cannot linger.
function Get-ClassArgs([string]$Class) {
  if ($Class) { @('+playerclass', $Class, '+set', 'woccod_classpick', '0') } else { @('+set', 'woccod_classpick', '1') }
}

# $Who = "Player 2", $Default = the answer used when the player just presses Enter ('' = 0). Returns the class name, or '' for "choose after the game opens".
function Read-PlayerClass([string]$Who, [string]$Default = '') {
  while ($true) {
    $shown = if ($Default) { " [$Default]" } else { ' [0]' }
    $a = ([string](Read-Host "$Who class (number or name)$shown")).Trim()
    if (-not $a) { return $Default }
    if ($a -match '^\d+$') {
      $n = [int]$a
      if ($n -eq 0) { return '' }
      if ($n -ge 1 -and $n -le $script:WoCoDClasses.Count) { return $script:WoCoDClasses[$n - 1] }
    } else {
      $m = @($script:WoCoDClasses | Where-Object { $_ -like "$a*" })
      if ($m.Count -eq 1) { return $m[0] }
    }
    Write-Host '   Not a class: type a number from the list, a class name, or 0 to choose after the game opens.'
  }
}

# Start-Process in Windows PowerShell 5.1 does not put quotes around arguments that contain spaces (a folder such as "C:\Users\Jo Smith\Desktop\WoCoD"): do it here.
function ConvertTo-ArgList([string[]]$List) {
  @($List | ForEach-Object { if ($_ -match '\s' -and $_ -notmatch '^".*"$') { '"' + $_ + '"' } else { $_ } })
}
