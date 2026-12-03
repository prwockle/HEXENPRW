<#
  Builds "HEXENPRW Launcher.exe" (the window with the four ways of playing) from tools\launcher\Launcher.cs, with the C# compiler that is part of Windows (.NET Framework):
  nothing to install. It goes into the project folder, or where -Out says; it starts the .bat files of the "launchers" folder beside itself. With hex.ico in the project
  folder the program gets that icon.

    .\tools\make-launcher.ps1
#>
param([string]$Out)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
if (-not $Out) { $Out = Join-Path $root 'HEXENPRW Launcher.exe' }
$csc = @('Framework64', 'Framework') | ForEach-Object { Join-Path $env:WINDIR "Microsoft.NET\$_\v4.0.30319\csc.exe" } | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $csc) { throw 'The .NET Framework C# compiler (csc.exe) was not found on this PC. The .bat files in the "launchers" folder do the same job.' }
$a = @('/nologo', '/target:winexe', '/optimize+', "/out:$Out", '/reference:System.dll', '/reference:System.Drawing.dll', '/reference:System.Windows.Forms.dll', '/reference:System.Web.Extensions.dll')
$icon = Join-Path $root 'hex.ico'
if (Test-Path $icon) { $a += "/win32icon:$icon" }
$a += Join-Path $PSScriptRoot 'launcher\Launcher.cs'
& $csc @a
if ($LASTEXITCODE -ne 0) { throw "The launcher did not build (csc exit code $LASTEXITCODE). If it is open, close it first." }
"built $Out"
