<#
  Shows which XInput game controller slots (0-3) have a controller plugged in, and with -Watch which buttons you press on each (press some buttons while it runs).
  The slot numbers are the ones `local4.ps1 -Pads` uses:  -Pads -1,0,1,2  means player 1 = keyboard + mouse, player 2 = pad in slot 0, player 3 = slot 1, player 4 = slot 2.

    .\tools\pads.ps1
    .\tools\pads.ps1 -Watch 20        also print every button press for 20 seconds
#>
param([int]$Watch = 0)
Add-Type @'
using System; using System.Runtime.InteropServices;
public static class XI {
  [StructLayout(LayoutKind.Sequential)] public struct GAMEPAD { public ushort wButtons; public byte bLeftTrigger, bRightTrigger; public short sThumbLX, sThumbLY, sThumbRX, sThumbRY; }
  [StructLayout(LayoutKind.Sequential)] public struct STATE { public uint dwPacketNumber; public GAMEPAD Gamepad; }
  [StructLayout(LayoutKind.Sequential)] public struct CAPS { public byte Type, SubType; public ushort Flags; public GAMEPAD Gamepad; public ushort vl, vr; }
  [DllImport("xinput1_4.dll")] public static extern uint XInputGetState(uint idx, out STATE s);
  [DllImport("xinput1_4.dll")] public static extern uint XInputGetCapabilities(uint idx, uint flags, out CAPS c);
}
'@
$names = @{ 0x1 = 'Up'; 0x2 = 'Down'; 0x4 = 'Left'; 0x8 = 'Right'; 0x10 = 'Start'; 0x20 = 'Back'; 0x40 = 'L3'; 0x80 = 'R3'; 0x100 = 'LB'; 0x200 = 'RB'; 0x1000 = 'A'; 0x2000 = 'B'; 0x4000 = 'X'; 0x8000 = 'Y' }
$sub = @{ 1 = 'gamepad'; 2 = 'wheel'; 3 = 'arcade stick'; 4 = 'flight stick'; 5 = 'dance pad'; 6 = 'guitar'; 7 = 'guitar (alternate)'; 8 = 'drum kit'; 11 = 'guitar (bass)'; 19 = 'arcade pad'; 20 = 'fight pad' }
$connected = @()
for ($i = 0; $i -lt 4; $i++) {
  $s = New-Object XI+STATE
  if ([XI]::XInputGetState([uint32]$i, [ref]$s) -eq 0) {
    $c = New-Object XI+CAPS; [void][XI]::XInputGetCapabilities([uint32]$i, 0, [ref]$c)
    $st = [int]$c.SubType; $kind = if ($sub.ContainsKey($st)) { $sub[$st] } else { "type $st" }
    "slot ${i}: a controller is connected ($kind)"; $connected += $i
  } else { "slot ${i}: empty" }
}
if ($connected.Count -eq 0) { 'No XInput controller found. (A PlayStation controller is not XInput: use DS4Windows or Steam Input to make it look like an Xbox pad.)' }
if ($Watch -gt 0 -and $connected.Count -gt 0) {
  "Press buttons on the controllers ($Watch seconds)..."
  $last = @{}; foreach ($i in $connected) { $last[$i] = 0 }
  $end = (Get-Date).AddSeconds($Watch)
  while ((Get-Date) -lt $end) {
    foreach ($i in $connected) {
      $s = New-Object XI+STATE
      if ([XI]::XInputGetState([uint32]$i, [ref]$s) -ne 0) { continue }
      $b = [int]$s.Gamepad.wButtons
      $new = $b -band (-bnot $last[$i])
      foreach ($k in $names.Keys) { if ($new -band $k) { "slot ${i}: $($names[$k])" } }
      $last[$i] = $b
    }
    Start-Sleep -Milliseconds 30
  }
}
