# ============================================================
#  Umineko Potato Mod - play launcher
#  Shows your current art mode, optionally switches, then
#  starts the game. One double-click from "I want to play".
# ============================================================
param([switch]$NoLaunch, [string]$GamePath)

$ToolRoot = $PSScriptRoot
$Work     = Join-Path $ToolRoot 'work'
$Backup   = Join-Path $Work 'sprites-backup'
$Stage    = Join-Path $Work 'sprites-new'

function Say([string]$m) { Write-Host $m -ForegroundColor Cyan }
function Die([string]$m) { Write-Host "`n  FATAL: $m" -ForegroundColor Red; Write-Host "`nPress Enter to close."; [void](Read-Host); exit 1 }

# locate game: tool root, parent, sibling folders (tool extracted next to game)
if (-not $GamePath) {
  $parent = Split-Path $ToolRoot
  $candidates = @($ToolRoot, $parent)
  if (Test-Path $parent) { $candidates += (Get-ChildItem $parent -Directory -ErrorAction SilentlyContinue | ForEach-Object { $_.FullName }) }
  foreach ($c in $candidates) {
    if (Test-Path (Join-Path $c 'onscripter-ru.exe')) { $GamePath = $c; break }
  }
}
if (-not $GamePath) {
  Write-Host '  Could not find the game automatically.' -ForegroundColor Yellow
  for ($t = 0; $t -lt 3; $t++) {
    $GamePath = Read-Host 'Type the full path to your game folder (the one containing onscripter-ru.exe)'
    $GamePath = "$GamePath".Trim().Trim('"')
    if ($GamePath -and (Test-Path (Join-Path $GamePath 'onscripter-ru.exe'))) { break }
    $GamePath = ''
    Write-Host '  No onscripter-ru.exe there - try again.' -ForegroundColor Yellow
  }
}
if (-not $GamePath) { Die 'No valid game folder given.' }

# already running? no double instances
if (Get-Process onscripter-ru -ErrorAction SilentlyContinue) {
  Write-Host '  The game is already running - switch to it (or close it first to change art).' -ForegroundColor Yellow
  Write-Host ''
  Write-Host 'Press Enter to close.'
  [void](Read-Host)
  exit 0
}

# detect current art mode via sentinel sprite checksum
function Get-Mode {
  $mapFile = Join-Path $Work 'sources_final.txt'
  if (-not (Test-Path $mapFile)) { $mapFile = Join-Path $ToolRoot 'data\sources_final.txt' }
  if (-not (Test-Path $mapFile)) { return @{mode='unknown'; why='no sprite map'} }
  if (-not (Test-Path $Backup)) { return @{mode='unknown'; why='no backup (run INSTALL.bat first)'} }
  if (-not (Test-Path $Stage))  { return @{mode='unknown'; why='no converted sprites (run INSTALL.bat first)'} }
  $first = (Get-Content $mapFile | Where-Object { $_ -match '\S' } | Select-Object -First 1) -split "`t"
  if ($first.Count -lt 3) { return @{mode='unknown'; why='map unreadable'} }
  $char = $first[0]; $base = $first[1]
  $g = "$GamePath\sprites\$char\1\$base.png"
  $b = "$Backup\$char\1\$base.png"
  $s = "$Stage\$char\1\$base.png"
  foreach ($p in @($g, $b, $s)) { if (-not (Test-Path $p)) { return @{mode='unknown'; why='sentinel missing'} } }
  $hg = (Get-FileHash $g -Algorithm MD5).Hash
  if ($hg -eq (Get-FileHash $s -Algorithm MD5).Hash) { return @{mode='potato'; why=''} }
  if ($hg -eq (Get-FileHash $b -Algorithm MD5).Hash) { return @{mode='ps3'; why=''} }
  return @{mode='unknown'; why='sprites differ from both sources'}
}

function Get-Label([string]$m) {
  if ($m -eq 'potato') { return 'RYUKISHI (potato) sprites' }
  if ($m -eq 'ps3')    { return 'ORIGINAL PS3 sprites' }
  return 'unknown (not installed yet)'
}

$det = Get-Mode
Say ''
Write-Host "  Art mode: $(Get-Label $det.mode)" -ForegroundColor $(if ($det.mode -eq 'potato') { 'Green' } elseif ($det.mode -eq 'ps3') { 'Cyan' } else { 'Yellow' })
if ($det.mode -eq 'unknown' -and $det.why) { Write-Host "  ($($det.why))" -ForegroundColor DarkGray }
if ($det.mode -ne 'unknown') {
  Write-Host '  [Enter] Play   [P] Switch to Ryukishi   [S] Switch to PS3   [Q] Quit'
} else {
  Write-Host '  [Enter] Play anyway   [Q] Quit'
}

$choice = ''
for ($t = 0; $t -lt 3; $t++) {
  $ans = Read-Host '  Choice'
  $ans = "$ans".Trim().ToLower()
  if ($ans -eq '' -and $det.mode -ne 'unknown') { $choice = 'play'; break }
  if ($ans -eq '' -and $det.mode -eq 'unknown') { $choice = 'play'; break }
  if ($ans -eq 'p' -and $det.mode -ne 'unknown') { $choice = 'potato'; break }
  if ($ans -eq 's' -and $det.mode -ne 'unknown') { $choice = 'ps3'; break }
  if ($ans -eq 'q') { $choice = 'quit'; break }
  Write-Host '  Please press Enter, P, S or Q.' -ForegroundColor Yellow
}
if ($choice -eq '' -or $choice -eq 'quit') {
  Write-Host ''
  Write-Host 'Press Enter to close.'
  [void](Read-Host)
  exit 0
}

if ($choice -eq 'potato' -or $choice -eq 'ps3') {
  Say "Switching art to $choice ..."
  '' | powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $ToolRoot 'switch-art.ps1') -Mode $choice -GamePath $GamePath
  $det = Get-Mode
  Write-Host ''
  Write-Host "  Art mode now: $(Get-Label $det.mode)" -ForegroundColor Green
}

if ($NoLaunch) {
  Write-Host "  [dry run] would start: $(Join-Path $GamePath 'onscripter-ru.exe')" -ForegroundColor DarkGray
  exit 0
}

Say 'Launching Umineko - enjoy the potato art!'
Start-Process -FilePath (Join-Path $GamePath 'onscripter-ru.exe') -WorkingDirectory $GamePath
exit 0
