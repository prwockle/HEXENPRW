<#
  LOCAL CO-OP ON ONE PC: 2-4 UZDoom windows, tiled so they fill the screen like split-screen, joined in one loopback co-op game.
  (UZDoom has no real split-screen: each window is a normal co-op player.)  Windows are BORDERLESS by default (their frame is removed after they open).

    .\tools\local4.ps1 -Ask                  asks how many players and which class each one plays, THEN opens the windows (this is what "HEXENPRW Splitscreen" does)
    .\tools\local4.ps1                       4 players, 2x2 tiles on the primary screen, MAP01
    .\tools\local4.ps1 -Players 2            2 players side by side
    .\tools\local4.ps1 -Players 3            2 on top, 1 along the bottom
    .\tools\local4.ps1 -Class Fighter,Cleric,Mage,Hunter -Map MAP02
    .\tools\local4.ps1 -Pads -1,0,1,2        game controllers: player 1 none (keyboard + mouse), player 2 = XInput pad 0, player 3 = pad 1, player 4 = pad 2 (this is the default)
    .\tools\local4.ps1 -Frame                keep the window frames (title bars)
    .\tools\local4.ps1 -MusicAll             music in every window (by default only player 1's window plays music: four copies of the same tune on top of each other are too much)

  To close everything: quit the game in the HOST window (player 1): Esc, Quit Game. (Or run "Local Killswitch".)
  Each player has an ini of their own in local4\ (seeded from your normal UZDoom ini the first time).  i_pauseinbackground is 0 (unfocused windows must keep running).
  LOGS: every window writes its console to local4\logs\p1.log ... p4.log (the previous run is kept as pN.prev.log), with one "L4" line per second (positions, health, monsters).
  Send those files with a problem report.
#>
param(
  [ValidateRange(2, 4)][int]$Players = 4,
  [string]$Map = '',                            # empty = where a normal new game starts (the campaign's first map); -Map MAP01 etc. to start somewhere else (the tests use MAP01)
  [string[]]$Class = @(),                       # a class per player ("Fighter,Cleric" is fine too); without it every window shows its own class menu (the test uses the Shapeshifter)
  [switch]$Ask,                                 # ask how many players and which class each one plays before anything opens
  [switch]$Gui,                                 # started by "HEXENPRW Launcher", which has asked already (-Players, -Class, -Name): ask nothing, show problems in a message box, remember the choices
  [string[]]$Name = @(),                        # a player name per window ("Ann,,Cat": an empty one keeps that window's own name)
  [int[]]$Pads = @(),                           # XInput pad (0-3) for each player, -1 = none. Default: -1,0,1,2
  [int]$ScreenW = 0, [int]$ScreenH = 0,        # the area to tile (default: the whole primary screen, over the taskbar)
  [int]$OriginX = 0, [int]$OriginY = 0,        # its top-left corner
  [switch]$Frame,                               # keep the window frames
  [switch]$MusicAll,                            # music in every window (default: only player 1's window has music; players 2-4 start with the music volume at 0)
  [switch]$KeepTaskbar,                          # tile only the area above the taskbar (default: the whole screen, windows on top of the taskbar, like full screen)
  [switch]$CoverTaskbar,                         # (the default now; kept so old command lines still work)
  [switch]$KeepConsole,                          # keep this console window visible (default: it hides itself once the game windows are up, so it never covers a tile)
  [switch]$NoPlace,                              # (debug) do not move or reshape the windows after they open
  [switch]$Test,
  [switch]$FocusCheck,                          # (with -Test) give player 1's window the focus for a second to prove the launcher can, then give it back to the window that had it
  [switch]$DrivePad,                            # (with -Test) create a temporary VIRTUAL Xbox pad (needs DS4Windows' ViGEm library), push its stick, and report which players moved: checks the pad routing for real
  [int]$PadSlot = -1,                           # (with -DrivePad) which XInput slot player 2 listens to; default: the virtual pad's slot. Give another slot to check that an unassigned pad moves nobody
  [int]$Fps = 60,
  [int]$TimeoutSec = 150,
  [string]$UZDir, [string[]]$Files,
  [string]$IniDir,                             # another folder for the players' inis and logs (default: local4\)
  [string[]]$ExtraArgs = @(),                  # more engine arguments for every window
  [switch]$NoFocus                             # do not give player 1's window the focus
)
$root = Split-Path -Parent $PSScriptRoot
if (-not $UZDir) { $UZDir = Join-Path $root 'uzdoom' }
if (-not $Files) { $Files = @((Join-Path $root 'dist\HEXENPRW_assets.pk3'), (Join-Path $root 'dist\HEXENPRW_code.pk3')) + @(Get-ChildItem (Join-Path $root 'dist') -Filter 'pack_*.pk3' -ErrorAction SilentlyContinue | Sort-Object Name | ForEach-Object { $_.FullName }) }      # the fan map packs (tools\import-packs.ps1) load after the mod when they are built
Add-Type -AssemblyName System.Windows.Forms, System.Drawing, System.IO.Compression.FileSystem
. (Join-Path $PSScriptRoot 'classpick.ps1')
$Class = @($Class | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })      # "Fighter,Cleric" arrives as one string from a .bat
$Name = @($Name | ForEach-Object { $_ -split ',' } | ForEach-Object { Format-PlayerName $_ })                   # (empty places are kept: they are players without a name given)
if (-not $KeepTaskbar) { $CoverTaskbar = $true }
if ($Gui) {
  # no console to write in: a problem goes into a message box
  try {
    foreach ($f in @((Join-Path $UZDir 'uzdoom.exe')) + $Files) { if (-not (Test-Path $f)) { throw "A file of the game is missing: $f" } }
    $Class = @($Class | ForEach-Object { Resolve-Class $_ })      # 0 = that player chooses after the game opens
  } catch { Show-Problem "Split-screen could not start: $($_.Exception.Message)"; exit 1 }
  $lastFile = Join-Path $root 'local4\last.txt'
  try { New-Item -ItemType Directory (Split-Path $lastFile) -Force | Out-Null; (@{ players = $Players; classes = $Class; names = $Name } | ConvertTo-Json -Compress) | Set-Content $lastFile -Encoding UTF8 } catch {}
}

# ---- -Ask: how many players, and which class each one plays (remembered for next time) -----------------------------------
if ($Ask -and -not $Test) {
  $lastFile = Join-Path $root 'local4\last.txt'
  $lastN = 4; $lastC = @('Fighter', 'Cleric', 'Mage', 'Hunter'); $lastNames = @()
  if (Test-Path $lastFile) { try { $j = Get-Content $lastFile -Raw -Encoding UTF8 | ConvertFrom-Json; if ($j.players -ge 2 -and $j.players -le 4) { $lastN = [int]$j.players }; if ($j.classes) { $lastC = @($j.classes) }; if ($j.names) { $lastNames = @($j.names) } } catch {} }
  Clear-Host
  Write-Host 'LOCAL CO-OP: up to four players on this PC'
  Write-Host '  Player 1 uses keyboard + mouse; players 2, 3 and 4 use the first, second and third game controller.'
  Write-Host '  (Press Enter to keep the choice in [brackets].)'
  Write-Host ''
  do { $n = ([string](Read-Host "How many players on this PC (2-4) [$lastN]")).Trim(); if (-not $n) { $n = "$lastN" } } until ($n -match '^[234]$')
  $Players = [int]$n
  Show-ClassList
  $picked = @()
  for ($i = 0; $i -lt $Players; $i++) {
    $def = if ($i -lt $lastC.Count) { [string]$lastC[$i] } else { $script:WoCoDClasses[$i % $script:WoCoDClasses.Count] }
    $picked += Read-PlayerClass "Player $($i + 1)" $def
  }
  $Class = $picked
  try { New-Item -ItemType Directory (Split-Path $lastFile) -Force | Out-Null; (@{ players = $Players; classes = $picked; names = $lastNames } | ConvertTo-Json -Compress) | Set-Content $lastFile -Encoding UTF8 } catch {}      # (the names the launcher window remembers are kept)
  Write-Host ''
  Write-Host 'Starting: the first window takes about half a minute to appear (the game files are large; longer on a slow disk). Please wait, and do not click the windows while they open.'
  Write-Host ''
}
# the area to tile: by default the whole primary screen, with the windows on top of the taskbar (like full screen); -KeepTaskbar tiles only the area above the taskbar
if ($ScreenW -le 0 -or $ScreenH -le 0) {
  if ($CoverTaskbar) { $b = [Windows.Forms.Screen]::PrimaryScreen.Bounds } else { $b = [Windows.Forms.Screen]::PrimaryScreen.WorkingArea }
  $ScreenW = $b.Width; $ScreenH = $b.Height; $OriginX = $b.X; $OriginY = $b.Y
}
if ($Pads.Count -eq 0) { $Pads = @(-1, 0, 1, 2) }

# ---- the tiles ---------------------------------------------------------------------------------------------------------
$hw = [int]($ScreenW / 2); $hh = [int]($ScreenH / 2)
$tiles = switch ($Players) {
  2 { @(@($OriginX, $OriginY, $hw, $ScreenH), @(($OriginX + $hw), $OriginY, ($ScreenW - $hw), $ScreenH)) }
  3 { @(@($OriginX, $OriginY, $hw, $hh), @(($OriginX + $hw), $OriginY, ($ScreenW - $hw), $hh), @($OriginX, ($OriginY + $hh), $ScreenW, ($ScreenH - $hh))) }
  default { @(@($OriginX, $OriginY, $hw, $hh), @(($OriginX + $hw), $OriginY, ($ScreenW - $hw), $hh), @($OriginX, ($OriginY + $hh), $hw, ($ScreenH - $hh)), @(($OriginX + $hw), ($OriginY + $hh), ($ScreenW - $hw), ($ScreenH - $hh))) }
}

Add-Type @'
using System; using System.Runtime.InteropServices;
public static class L4 {
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left, Top, Right, Bottom; }
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr h, out RECT r);
  [DllImport("kernel32.dll")] public static extern IntPtr GetConsoleWindow();
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
  [DllImport("user32.dll")] public static extern bool IsWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint flags, UIntPtr extra);
  [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr hdc, uint flags);
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int w, int hgt, uint flags);
  [DllImport("user32.dll", EntryPoint = "GetWindowLongPtrW")] public static extern IntPtr GetWindowLongPtr(IntPtr h, int idx);
  [DllImport("user32.dll", EntryPoint = "SetWindowLongPtrW")] public static extern IntPtr SetWindowLongPtr(IntPtr h, int idx, IntPtr val);
}
'@
function Place-Window([IntPtr]$h, $t, [bool]$borderless) {
  if ($borderless) {
    $style = [L4]::GetWindowLongPtr($h, -16).ToInt64()
    $style = ($style -band (-bnot 0x00CF0000L)) -bor 0x80000000L -bor 0x10000000L      # drop caption, border, sysmenu, thick frame, min/max boxes; make it a plain popup
    [void][L4]::SetWindowLongPtr($h, -16, [IntPtr]$style)
  }
  if ($CoverTaskbar) { $after = [IntPtr](-1) } else { $after = [IntPtr]::Zero }         # HWND_TOPMOST to cover the taskbar, else HWND_TOP
  [void][L4]::SetWindowPos($h, $after, $t[0], $t[1], $t[2], $t[3], 0x0060)              # SWP_FRAMECHANGED | SWP_SHOWWINDOW
}

# give a window the keyboard / mouse focus (Windows only allows this for the foreground process, so a tap on Alt is sent first)
function Focus-Window([IntPtr]$h) {
  [L4]::keybd_event(0x12, 0, 0, [UIntPtr]::Zero); [L4]::keybd_event(0x12, 0, 2, [UIntPtr]::Zero)
  [void][L4]::SetForegroundWindow($h)
}

# ---- game controllers: one XInput pad per player ----------------------------------------------------------------------
# Every UZDoom window reads EVERY pad. Each player's ini therefore switches all four XInput slots off except the one assigned to that player
# ([Joy:XI:n] Enabled=...), and lets the assigned pad work while its window is not the focused one (EnabledInBackground).
function Set-PadConfig([string]$ini, [int]$pad) {
  $lines = if (Test-Path $ini) { @(Get-Content $ini) } else { @() }
  $out = New-Object System.Collections.ArrayList; $skip = $false
  foreach ($l in $lines) {
    if ($l -match '^\[') { $skip = ($l -match '^\[Joy:XI:\d+\]') }
    if (-not $skip) { [void]$out.Add($l) }
  }
  for ($n = 0; $n -lt 4; $n++) {
    [void]$out.Add("[Joy:XI:$n]")
    [void]$out.Add("Enabled=$(if ($n -eq $pad) { '1' } else { '0' })")                 # the engine reads these with atoi: 1 / 0 (the words true / false would both read as 0)
    [void]$out.Add("EnabledInBackground=$(if ($n -eq $pad) { '1' } else { '0' })")
    [void]$out.Add('')
  }
  [IO.File]::WriteAllLines($ini, [string[]]$out, (New-Object Text.UTF8Encoding($false)))      # no BOM (Windows PowerShell's -Encoding UTF8 writes one)
}

$vpad = $null; $vclient = $null
if ($Test -and $DrivePad) {
  Add-Type -Path 'C:\Program Files (x86)\DS4Windows\Nefarius.ViGEm.Client.dll'
  Add-Type @'
using System; using System.Runtime.InteropServices;
public static class XIs { [StructLayout(LayoutKind.Sequential)] public struct G { public ushort b; public byte lt, rt; public short lx, ly, rx, ry; } [StructLayout(LayoutKind.Sequential)] public struct S { public uint pkt; public G g; } [DllImport("xinput1_4.dll")] public static extern uint XInputGetState(uint i, out S s); }
'@
  function Used-Slots { @(0..3 | Where-Object { $s = New-Object XIs+S; [XIs]::XInputGetState([uint32]$_, [ref]$s) -eq 0 }) }
  $before = Used-Slots
  $vclient = New-Object Nefarius.ViGEm.Client.ViGEmClient
  $vpad = $vclient.CreateXbox360Controller(); $vpad.Connect(); Start-Sleep 2
  $virt = @(Used-Slots | Where-Object { $before -notcontains $_ })
  if ($virt.Count -eq 0) { throw 'the virtual pad did not show up in any XInput slot' }
  "virtual pad is in XInput slot $($virt[0]) (real pads: $($before -join ', '))"
  if ($PadSlot -lt 0) { $PadSlot = $virt[0] }
  $Pads = @(-1, $PadSlot, -1, -1)
}

# ---- the probe pk3: a log line per second + game controller button presses (always on), plus the world census in test mode ----
$tmp = Join-Path $env:TEMP 'woc_cod_local4'
if (Test-Path $tmp) { Remove-Item $tmp -Recurse -Force }
New-Item -ItemType Directory $tmp | Out-Null
$zs = @'
version "4.10"
class L4Log : EventHandler
{
	override void WorldLoaded(WorldEvent e)
	{
		Console.PrintfEx(PRINT_HIGH | PRINT_NONOTIFY,"L4 world loaded: %s", level.MapName);
	}
	int mF[64], mS[64], mY[64], mB[64];   // MAXPLAYERS is 64       // the biggest move / turn / buttons each player pressed this second (every machine sees every player's ticcmd)
	// ---- the machines check each other ----
	// Every 7 game tics each machine sends a fingerprint of ITS world (players, monsters, everything else that interacts) through the game's own network messages and compares what arrives with
	// what it had itself at that tic. The first tic where two machines disagree is logged ("L4 DESYNC"), and every machine then lists all its actors at one agreed tic ("L4D" lines) so the logs show WHAT parted.
	int hT[128]; int hA[128]; int hB[128];
	int nrep; int dumpAt; bool reported;
	int Hq(double v) { return int(v * 32.0); }
	override void NetworkProcess(ConsoleEvent e)
	{
		if (e.Name != "l4a") return;
		int t = e.Args[0];
		int k = t & 127;
		if (hT[k] != t) return;
		if (hA[k] == e.Args[1] && hB[k] == e.Args[2]) return;
		nrep++;
		if (nrep <= 20) Console.PrintfEx(PRINT_HIGH | PRINT_NONOTIFY,"L4 DESYNC: this machine (player %d) disagrees with player %d about tic %d (noticed at tic %d)", consoleplayer, e.Player, t, level.time);
		if (reported) return;
		reported = true;
		dumpAt = ((t / 128) + 2) * 128;
		Console.PrintfEx(PRINT_HIGH | PRINT_NONOTIFY,"L4 first disagreement at tic %d; actor dump scheduled for tic %d", t, dumpAt);
	}
	void Dump()
	{
		Console.PrintfEx(PRINT_HIGH | PRINT_NONOTIFY,"L4D BEGIN level.time=%d", level.time);
		let it = ThinkerIterator.Create("Actor");
		Actor x;
		while (x = Actor(it.Next()))
		{
			if (x.bNoInteraction) continue;
			String tg = "-";
			if (x.target) tg = x.target.GetClassName();
			Console.PrintfEx(PRINT_HIGH | PRINT_NONOTIFY,"L4D %s tid%d pos %.2f,%.2f,%.2f vel %.2f,%.2f,%.2f hp%d tics%d tgt %s", x.GetClassName(), x.tid, x.pos.x, x.pos.y, x.pos.z, x.vel.x, x.vel.y, x.vel.z, x.health, x.tics, tg);
		}
		Console.PrintfEx(PRINT_HIGH | PRINT_NONOTIFY,"L4D END");
	}
	int fpP, fpM, fpO;
	void Fingerprint()
	{
		int hp = 0, hm = 0, ho = 0, hi = 0;
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			if (!playeringame[i] || !players[i].mo) continue;
			let m = players[i].mo;
			hp += (i + 1) * (Hq(m.pos.x) * 3 + Hq(m.pos.y) * 5 + Hq(m.pos.z) * 7 + Hq(m.vel.x) * 11 + Hq(m.vel.y) * 13 + Hq(m.vel.z) * 17 + Hq(m.angle) * 19 + m.health * 23);
			for (let iv = m.Inv; iv; iv = iv.Inv) hi += iv.Amount * 3 + 1;
		}
		let it = ThinkerIterator.Create("Actor");
		Actor a;
		while (a = Actor(it.Next()))
		{
			if (a.player || a.bNoInteraction) continue;      // (cosmetic things such as WoC's damage numbers are placed to face the local player: on purpose different on every machine)
			int v = Hq(a.pos.x) * 3 + Hq(a.pos.y) * 5 + Hq(a.pos.z) * 7 + Hq(a.vel.x) * 11 + Hq(a.vel.y) * 13 + Hq(a.vel.z) * 17 + a.health * 23;
			if (a.bIsMonster) hm += v; else ho += v + 1;
		}
		fpP = hp; fpM = hm; fpO = ho * 31 + hi;
	}
	override void WorldTick()
	{
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			if (!playeringame[i]) continue;
			mF[i] = max(mF[i], abs(players[i].cmd.forwardmove));
			mS[i] = max(mS[i], abs(players[i].cmd.sidemove));
			mY[i] = max(mY[i], abs(players[i].cmd.yaw));
			mB[i] |= players[i].cmd.buttons;
		}
		if (dumpAt > 0 && level.time == dumpAt) Dump();
		if (level.time % 7 == 0)
		{
			Fingerprint();
			int k = level.time & 127;
			hT[k] = level.time; hA[k] = fpP * 3 + fpM; hB[k] = fpO;
			EventHandler.SendNetworkEvent("l4a", level.time, hA[k], hB[k]);
		}
		if (level.time % 35 != 0) return;
		String inp = "";
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			if (playeringame[i] && (mF[i] != 0 || mS[i] != 0 || mY[i] != 0 || mB[i] != 0)) inp = inp .. String.Format(" p%d[fwd %d side %d yaw %d buttons %d]", i, mF[i], mS[i], mY[i], mB[i]);
			mF[i] = 0; mS[i] = 0; mY[i] = 0; mB[i] = 0;
		}
		if (inp != "") Console.PrintfEx(PRINT_HIGH | PRINT_NONOTIFY,"L4in t=%d input this second:%s", level.time, inp);
		String ps = "";
		int pc = 0;
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			if (!playeringame[i] || !players[i].mo) continue;
			let m = players[i].mo;
			pc++;
			ps = ps .. String.Format(" p%d[%s hp%d at %d,%d,%d]", i, m.GetClassName(), m.health, int(m.pos.x), int(m.pos.y), int(m.pos.z));
		}
		int mons = 0, hash = 0;
		let it = ThinkerIterator.Create("Actor");
		Actor a;
		while (a = Actor(it.Next()))
		{
			if (a.bIsMonster && a.health > 0) { mons++; hash += int(a.pos.x) * 3 + int(a.pos.y) * 5 + int(a.pos.z) * 7 + a.health; }
		}
		Console.PrintfEx(PRINT_HIGH | PRINT_NONOTIFY,"L4 t=%d players=%d mons=%d hash=%d fp=%d/%d/%d%s", level.time, pc, mons, hash, fpP, fpM, fpO, ps);
	}
	// how often THIS window draws a picture (the log line "L4fps ..." every 2 seconds): a window that is not in front can be slowed down by the engine
	ui int frames, uiTics;
	override void RenderOverlay(RenderEvent e) { frames++; }
	override void UiTick()
	{
		uiTics++;
		if (uiTics % 70 != 0) return;
		Console.PrintfEx(PRINT_HIGH | PRINT_NONOTIFY,"L4fps uitic=%d frames drawn in the last 2 s: %d", uiTics, frames);
		frames = 0;
	}
	override void PlayerDied(PlayerEvent e)
	{
		Console.PrintfEx(PRINT_HIGH | PRINT_NONOTIFY,"L4 t=%d player %d died", level.time, e.PlayerNumber);
	}
	// which game controller buttons reach THIS window (to check that each pad drives only its own player)
	override bool InputProcess(InputEvent e)
	{
		if (e.Type == InputEvent.Type_KeyDown)
		{
			String nm = KeyBindings.NameKeys(e.KeyScan, 0);
			if (nm.IndexOf("Joy") >= 0 || nm.IndexOf("Pad") >= 0) Console.PrintfEx(PRINT_HIGH | PRINT_NONOTIFY,"L4 pad button %s", nm);
		}
		return false;
	}
}
'@
$handlers = '"L4Log"'
if ($Test) { $zs = (Get-Content (Join-Path $PSScriptRoot 'diag\ZSCRIPT.zcs') -Raw) + "`n" + ($zs -replace '^version "4.10"', ''); $handlers = '"ReplDiag", "L4Log"' }
Set-Content (Join-Path $tmp 'ZSCRIPT.zcs') $zs -Encoding ascii
Set-Content (Join-Path $tmp 'MAPINFO') "GameInfo { AddEventHandlers = $handlers }" -Encoding ascii
$probePk = Join-Path $env:TEMP 'woc_cod_local4.pk3'
if (Test-Path $probePk) { Remove-Item $probePk -Force }
[IO.Compression.ZipFile]::CreateFromDirectory($tmp, $probePk)

# ---- one ini and one log per player ----------------------------------------------------------------------------------------
if (-not $IniDir) { if ($Test) { $IniDir = Join-Path $root 'logs\local4test' } else { $IniDir = Join-Path $root 'local4' } }
$logDir = Join-Path $iniDir 'logs'
New-Item -ItemType Directory -Path $logDir -Force | Out-Null
$seed = Join-Path $env:USERPROFILE 'Documents\My Games\UZDoom\uzdoom.ini'
if ($Test) { Get-ChildItem $iniDir -Filter '*.ini' | Remove-Item -Force }
$pidFile = Join-Path $iniDir 'pids.txt'

# the music volume players 2-4 get when -MusicAll is used: the one player 1's settings have (its ini is the one the host window saves to), else the normal UZDoom one, else the engine's default.
# (They are told the volume on the command line every time, because a window that ran muted saves the 0 in its own ini.)
function Get-MusicVolume {
  foreach ($f in @((Join-Path $iniDir 'p1.ini'), $seed)) {
    if ($f -and (Test-Path $f)) { $m = Select-String -Path $f -Pattern '^snd_musicvolume=(.+)$' | Select-Object -First 1; if ($m) { return $m.Matches[0].Groups[1].Value.Trim() } }
  }
  return '0.5'
}
$procs = @(); $logs = @()
for ($i = 0; $i -lt $Players; $i++) {
  $ini = Join-Path $iniDir ("p{0}.ini" -f ($i + 1))
  # Player 1 plays with YOUR settings: its ini is a fresh copy of your normal UZDoom ini at every start, so the key bindings (C, the ability keys...), mouse and every option are the ones of a single-player game.
  # Players 2-4 keep the ini of their own, made from yours the first time.
  if (-not $Test -and (Test-Path $seed) -and ($i -eq 0 -or -not (Test-Path $ini))) { Copy-Item $seed $ini -Force }
  $pad = -1; if ($i -lt $Pads.Count) { $pad = $Pads[$i] }
  if (-not $Test -or $DrivePad) { Set-PadConfig $ini $pad }        # (the plain test leaves the engine's defaults alone)
  if ($Class.Count) { $cls = $Class[[math]::Min($i, $Class.Count - 1)] } elseif ($Test) { $cls = 'Shapeshifter' } else { $cls = '' }
  $t = $tiles[$i]
  $a = @()
  if ($i -eq 0) { $a += @('-host', "$Players") } else { $a += @('-join', '127.0.0.1') }
  $a += @('-file') + $Files + @($probePk)
  $iwadArg = if (Test-Path (Join-Path $UZDir 'HEXEN.WAD')) { Join-Path $UZDir 'HEXEN.WAD' } else { 'Hexen' }      # the full path when the game file sits in the engine folder (the share build), else let the engine look for it
  $a += @('-iwad', $iwadArg, '-config', $ini, '-stdout', '+set', 'i_pauseinbackground', '0', '+set', 'vid_activeinbackground', '1', '+set', 'vid_lowerinbackground', '0', '+set', 'vid_maxfps', "$Fps", '+vid_fullscreen', '0',
          '+win_x', "$($t[0])", '+win_y', "$($t[1])", '+win_w', "$($t[2])", '+win_h', "$($t[3])")
  if ($cls -or -not $Test) { $a += @(Get-ClassArgs $cls) }           # no class given = this window opens the in-game class menu
  if ($i -lt $Name.Count) { $a += @(Get-NameArgs $Name[$i]) }
  if ($Test) { $a += @('-nosound') }
  if ($i -gt 0) { $a += @('+snd_musicvolume', $(if ($MusicAll) { Get-MusicVolume } else { '0' })) }
  $mapArg = if ($Map) { $Map } elseif ($Test) { 'MAP01' } else { '' }
  if ($i -eq 0 -and $mapArg) { $a += @('+map', $mapArg) }
  $a += $ExtraArgs
  $lg = Join-Path $logDir ("p{0}.log" -f ($i + 1)); $logs += $lg
  if (Test-Path $lg) { Move-Item $lg (Join-Path $logDir ("p{0}.prev.log" -f ($i + 1))) -Force }
  try { $procs += Start-Process "$UZDir\uzdoom.exe" -WorkingDirectory $UZDir -ArgumentList (ConvertTo-ArgList $a) -RedirectStandardOutput $lg -RedirectStandardError "$lg.err" -PassThru -ErrorAction Stop }
  catch { if ($Gui) { Show-Problem "Player $($i + 1)'s window could not be started: $($_.Exception.Message)"; exit 1 }; throw }
  $padText = 'keyboard + mouse'; if ($pad -ge 0) { $padText = "XInput pad $pad" }
  $clsText = '(picks a class when the game opens)'; if ($cls) { $clsText = $cls }
  $musText = if ($i -eq 0 -or $MusicAll) { 'music on' } else { 'music off' }
  "player $($i + 1): $clsText  tile $($t -join ' x ')  controls: $padText  $musText"
  Start-Sleep -Seconds $(if ($i -eq 0) { 6 } else { 3 })
}
Set-Content -Path $pidFile -Value ($procs | ForEach-Object { $_.Id }) -Encoding ascii

# ---- take the frames off and put every window exactly on its tile (the engine may move a window while it loads, so every window is placed three times, 3 s apart) --
# A window of a player can change while the game starts: the host shows a small LOBBY window first and opens its game window when everybody has joined, so what is placed is each player's CURRENT window
# (when a new one appears, it is placed three times again). Up to 60 s are allowed for the windows to appear (a slow disk or a busy PC can need it).
$sw = [Diagnostics.Stopwatch]::StartNew()
$lastWin = @([IntPtr]::Zero) * $Players; $rounds = @(0) * $Players
while ($sw.Elapsed.TotalSeconds -lt 60 -and @($rounds | Where-Object { $_ -lt 3 }).Count -gt 0) {
  for ($i = 0; $i -lt $Players; $i++) {
    $procs[$i].Refresh()
    $w = $procs[$i].MainWindowHandle
    if ($w -eq [IntPtr]::Zero) { continue }
    if ($w -ne $lastWin[$i]) { $lastWin[$i] = $w; $rounds[$i] = 0 }
    if ($rounds[$i] -lt 3) { if (-not $NoPlace) { Place-Window $w $tiles[$i] (-not $Frame) }; $rounds[$i]++ }
  }
  Start-Sleep -Seconds 3
}
$procs[0].Refresh(); $hostWindow = $procs[0].MainWindowHandle
if (-not $Test -and -not $NoFocus -and $hostWindow -ne [IntPtr]::Zero) { Focus-Window $hostWindow }

if (-not $Test) {
  # This console must not cover a tile: it hides itself now. To close everything, quit the game in the HOST window (player 1): Esc, Quit Game. When the host's window is gone, every other window closes with it.
  # (A client that quits alone just leaves the game; the others carry on.)  With -KeepConsole the console stays and Enter closes every window.
  if ($KeepConsole) { 'All windows are up. Press Enter here, or quit the game in the host window (player 1), to close every window.' }
  else { $con = [L4]::GetConsoleWindow(); if ($con -ne [IntPtr]::Zero) { [void][L4]::ShowWindow($con, 0) } }
  $noWindow = 0
  while ($true) {
    if ($KeepConsole -and [Console]::KeyAvailable) { [void][Console]::ReadKey($true); break }
    $procs[0].Refresh()
    if ($procs[0].HasExited) { break }
    # The host's window is looked up again every round: the one found at the start can be its small lobby window, which is closed when the game begins.
    # "Gone" = the process has had no window at all for 10 s (it has normally exited by then, which is checked first; this only matters if it lingers).
    if ($procs[0].MainWindowHandle -ne [IntPtr]::Zero) { $noWindow = 0 } elseif ($hostWindow -ne [IntPtr]::Zero) { $noWindow++ }
    if ($noWindow -ge 20) { break }
    if (@($procs | Where-Object { -not $_.HasExited }).Count -eq 0) { break }
    Start-Sleep -Milliseconds 500
  }
  foreach ($p in $procs) { try { if (-not $p.HasExited) { $p.Kill() } } catch {} }
  Remove-Item $pidFile -Force -ErrorAction SilentlyContinue
  return
}

# ---- test mode: wait for every machine's census, compare, photograph the tiles --------------------------------------------
$deadline = [Diagnostics.Stopwatch]::StartNew(); $done = @($false) * $Players
while ($deadline.Elapsed.TotalSeconds -lt $TimeoutSec -and @($done | Where-Object { -not $_ }).Count -gt 0) {
  Start-Sleep 2
  for ($i = 0; $i -lt $Players; $i++) { if (-not $done[$i]) { $done[$i] = ((Get-Content $logs[$i] -Raw -ErrorAction SilentlyContinue) -match 'REPLDIAG END') } }
}
if ($Test -and $FocusCheck) {
  $prev = [L4]::GetForegroundWindow()
  Focus-Window $hostWindow; Start-Sleep -Milliseconds 800
  $now = [L4]::GetForegroundWindow()
  "focus check: the launcher " + $(if ($now -eq $hostWindow) { 'DID' } else { 'did NOT' }) + " give player 1's window the focus"
  if ($prev -ne [IntPtr]::Zero) { Focus-Window $prev }
}
if ($vpad) {
  $fg = [L4]::GetForegroundWindow(); $fgWho = 'none of the game windows'; for ($i = 0; $i -lt $Players; $i++) { if ($procs[$i].MainWindowHandle -eq $fg) { $fgWho = "player $($i + 1)'s window" } }
  "the window with the focus is: $fgWho (player 2 reads the pad while NOT being the focused window when it is not player 2's)"
  $axis = [Nefarius.ViGEm.Client.Targets.Xbox360.Xbox360Axis]::LeftThumbY
  Start-Sleep 3
  $vpad.SetAxisValue($axis, [int16]32767); Start-Sleep 5; $vpad.SetAxisValue($axis, [int16]0)
  Start-Sleep 3
  $vpad.Disconnect(); $vclient.Dispose()
  $moved = @{}
  foreach ($lg in $logs) { foreach ($l in (Get-Content $lg | Where-Object { $_ -match '^L4in' })) { foreach ($m in [regex]::Matches($l, 'p(\d)\[fwd (\d+)')) { if ([int]$m.Groups[2].Value -gt 0) { $moved[[int]$m.Groups[1].Value] = $true } } } }
  "players that received FORWARD movement while the virtual pad's stick was pushed (as seen in the logs): " + $(if ($moved.Count) { (($moved.Keys | Sort-Object | ForEach-Object { "player $($_ + 1)" }) -join ', ') } else { 'NOBODY' })
  "expected: " + $(if ($PadSlot -eq $virt[0]) { 'player 2 only' } else { 'nobody (player 2 listens to slot ' + $PadSlot + ', which is not the virtual pad)' })
}
# CPU: how much of a core each window uses over the next 10 seconds (the world is idle but running)
$cpu0 = @($procs | ForEach-Object { $_.Refresh(); $_.TotalProcessorTime.TotalSeconds }); $mem = @($procs | ForEach-Object { [math]::Round($_.WorkingSet64 / 1MB) })
Start-Sleep 10
$cpu1 = @($procs | ForEach-Object { $_.Refresh(); $_.TotalProcessorTime.TotalSeconds })
"CPU while the world idles at $Fps fps (percent of one core, over 10 s): " + ((0..($Players - 1) | ForEach-Object { "{0:N0}%" -f (($cpu1[$_] - $cpu0[$_]) * 10) }) -join ', ') + "   memory (MB): " + ($mem -join ', ')
if (Get-Process -Name LogonUI -ErrorAction SilentlyContinue) { 'NOTE: this PC is LOCKED, so the windows are not drawn to the screen: the photo will be black and the CPU figure is lower than in real play.' }
Start-Sleep 2
$shots = @()
for ($i = 0; $i -lt $Players; $i++) {
  $procs[$i].Refresh(); $h = $procs[$i].MainWindowHandle
  if ($h -eq [IntPtr]::Zero) { continue }
  $r = New-Object L4+RECT; [void][L4]::GetWindowRect($h, [ref]$r); $c = New-Object L4+RECT; [void][L4]::GetClientRect($h, [ref]$c)
  $style = [L4]::GetWindowLongPtr($h, -16).ToInt64()
  "window $($i + 1): at ($($r.Left),$($r.Top)) size $($r.Right - $r.Left)x$($r.Bottom - $r.Top), client $($c.Right)x$($c.Bottom), title bar: $(if ($style -band 0x00C00000L) { 'YES' } else { 'no (borderless)' })"
  $bmp = New-Object Drawing.Bitmap(($r.Right - $r.Left), ($r.Bottom - $r.Top))
  $g = [Drawing.Graphics]::FromImage($bmp); $hdc = $g.GetHdc(); [void][L4]::PrintWindow($h, $hdc, 2); $g.ReleaseHdc($hdc); $g.Dispose()
  $shots += , $bmp
}
if ($shots.Count -gt 0) {
  $cell = 480; $cols = 2; $rows = [math]::Ceiling($shots.Count / 2)
  $sheet = New-Object Drawing.Bitmap(($cell * $cols), ($cell * 9 / 16 * $rows)); $g = [Drawing.Graphics]::FromImage($sheet); $g.Clear([Drawing.Color]::Black)
  for ($k = 0; $k -lt $shots.Count; $k++) { $dx = ($k % 2) * $cell; $dy = [int][math]::Floor($k / 2) * ($cell * 9 / 16); $g.DrawImage($shots[$k], $dx, $dy, $cell, ($cell * 9 / 16)) }
  $g.Dispose(); $sheet.Save((Join-Path $root 'logs\local4_tiles.png')); $sheet.Dispose()
  foreach ($s in $shots) { $s.Dispose() }
  'photo of the tiles: logs\local4_tiles.png'
}
foreach ($p in $procs) { try { if (-not $p.HasExited) { $p.Kill(); [void]$p.WaitForExit(8000) } } catch {} }
Remove-Item $pidFile -Force -ErrorAction SilentlyContinue
function Get-Counts($f) { $o = @{}; Get-Content $f | ForEach-Object { if ($_ -match 'REPLDIAG (\S+) = (\d+)') { $o[$Matches[1]] = [int]$Matches[2] } }; $o }
if (@($done | Where-Object { -not $_ }).Count -gt 0) { "COULD NOT TEST: only $(@($done | Where-Object { $_ }).Count) of $Players machines finished their census (logs in $logDir)"; return }
$counts = @(foreach ($lg in $logs) { , (Get-Counts $lg) })
for ($i = 0; $i -lt $Players; $i++) { "machine $($i + 1): $(($counts[$i].Values | Measure-Object -Sum).Sum) actors in $($counts[$i].Count) classes;  " + ((Get-Content $logs[$i] | Where-Object { $_ -match 'REPLPLAYER' } | Select-Object -First $Players | ForEach-Object { ($_ -replace '^.*REPLPLAYER ', '') }) -join ' | ') }
$bad = 0
for ($i = 1; $i -lt $Players; $i++) { $d = @($counts[0].Keys + $counts[$i].Keys | Sort-Object -Unique | Where-Object { $counts[0][$_] -ne $counts[$i][$_] }); if ($d.Count) { $bad++; "machine $($i + 1) differs from the host in $($d.Count) classes: " + (($d | Select-Object -First 8) -join ', ') } }
if ($bad -eq 0) { "RESULT: IN SYNC (all $Players machines spawned exactly the same actors)" } else { "RESULT: DESYNC" }
# the per-second L4 lines must also agree between the machines (positions, health, monsters): the first line that differs would be where they parted
$l4 = @(foreach ($lg in $logs) { , @(Get-Content $lg | Where-Object { $_ -match '^L4 t=\d+ players' } | ForEach-Object { ($_ -replace '^L4 ', '') }) })
$n = ($l4 | ForEach-Object { $_.Count } | Measure-Object -Minimum).Minimum
$first = -1
for ($k = 0; $k -lt $n -and $first -lt 0; $k++) { for ($i = 1; $i -lt $Players; $i++) { if ($l4[$i][$k] -ne $l4[0][$k]) { $first = $k } } }
"per-second state lines compared: $n per machine; " + $(if ($first -lt 0) { 'all identical on every machine.' } else { "FIRST DIFFERENCE at line $first : '$($l4[0][$first])' vs '$($l4[1][$first])'" })
