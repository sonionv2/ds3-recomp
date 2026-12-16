<#
  Builds Dark Souls III's native code library (aot\libbbaot.so) for the Android app on this PC, the same way the app builds it on the
  phone: -O2, ARMv8.2, memory ordering "mono", DS3's catalogs, extra entry points and dispatch guards (for game 1.15, the 01.03 update,
  its own set from builds\). The compiled pieces are kept in <output>\.bbwork, so the next build only recompiles what changed.
  Every run's output goes to <output>\logs\build-<date>-<time>.log.

  Usage (or double-click "Build DS3 library.bat"):
    Build-DS3-Library.ps1 [-Game <folder with eboot.bin>] [-Out <output folder>] [-Build auto|0103|0100] [-Jobs N] [-Fresh]
#>
param(
  [string]$Game,
  [string]$Out,
  [ValidateSet('auto', '0103', '0100')][string]$Build = 'auto',
  [int]$Jobs = 0,
  [switch]$Fresh
)
$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$exe = Join-Path $here 'bb-recomp.exe'
if (-not (Test-Path $exe)) { throw "bb-recomp.exe is not next to this script ($here)." }

if (-not $Game) {
  Add-Type -AssemblyName System.Windows.Forms
  $dlg = New-Object System.Windows.Forms.FolderBrowserDialog
  $dlg.Description = 'Choose the Dark Souls III game folder (the one with eboot.bin, sce_module and sce_sys; the 01.03 update merged in)'
  if ($dlg.ShowDialog() -ne 'OK') { Write-Host 'No game folder chosen.'; exit 1 }
  $Game = $dlg.SelectedPath
}
$Game = (Resolve-Path $Game).Path
if (-not (Test-Path (Join-Path $Game 'eboot.bin'))) { throw "No eboot.bin in $Game" }
if (-not $Out) { $Out = Join-Path $here 'output' }
New-Item -ItemType Directory -Force -Path $Out | Out-Null
$Out = (Resolve-Path $Out).Path

# Which build of the game: 01.03 (game 1.15) has its own catalogs and entry points (builds\<image hash>\); 01.00 uses ds3\ and variants\.
$build0103 = Join-Path $here 'builds\0b1b913d716014f5eab596a5c0ae6b5db1361c53a557575487f27ccd83bb3c1e'
if ($Build -eq 'auto') {
  $sfo = Join-Path $Game 'sce_sys\param.sfo'
  $Build = '0100'
  if (Test-Path $sfo) {
    $text = [System.Text.Encoding]::ASCII.GetString([System.IO.File]::ReadAllBytes($sfo))
    if ($text -match '01\.03') { $Build = '0103' }
  }
  Write-Host "Game build: $Build (from param.sfo; -Build 0100 or -Build 0103 chooses it by hand)"
}
if ($Build -eq '0103') { $data = $build0103 } else { $data = $here }
$variants = Join-Path $data 'variants'
$entries = Join-Path $data 'ds3\extra_entries.txt'
$guards = Join-Path $data 'ds3\dispatch_guards.tsv'
foreach ($f in @($variants, $entries, $guards)) { if (-not (Test-Path $f)) { throw "Missing $f (the tool's folder is incomplete)" } }

$work = Join-Path $Out '.bbwork'
if ($Fresh -and (Test-Path $work)) { Remove-Item -Recurse -Force $work; Write-Host 'Cache cleared (-Fresh).' }

$logs = Join-Path $Out 'logs'
New-Item -ItemType Directory -Force -Path $logs | Out-Null
$log = Join-Path $logs ("build-{0}.log" -f (Get-Date -Format 'yyyyMMdd-HHmmss'))

$env:BB_SKIP_GAME_CHECK = '1'              # the tool's own game check is Bloodborne's
$env:BBR_DISPATCH_GUARDS = $guards        # as the app sets them for a phone build (AotBuild.ds3Env)
$env:BBR_DISPATCH_GUARD_BASE = 'reuse'
$argv = @('--game', $Game, '--out', $Out, '--cache', '-O2', '--variants', $variants, '--extra-entries', $entries, '--host', 'armv8.2', '--tso=mono')
if ($Jobs -gt 0) { $argv += @('--jobs', "$Jobs") }

Write-Host "Log: $log"
"bb-recomp.exe $($argv -join ' ')" | Out-File -FilePath $log -Encoding utf8
$ErrorActionPreference = 'Continue'
& $exe @argv 2>&1 | ForEach-Object { "$_" } | Tee-Object -FilePath $log -Append
$code = $LASTEXITCODE
if ($code -ne 0) {
  Write-Host ""
  Write-Host "The build failed (exit $code). Send the log: $log" -ForegroundColor Red
  exit $code
}
$aot = Join-Path $Out 'aot'
Write-Host ""
Write-Host "Done: $aot" -ForegroundColor Green
Write-Host "Copy the aot folder next to eboot.bin in the game folder on your phone (the folder the app uses), then start the game."
