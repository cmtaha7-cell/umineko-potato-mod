# ============================================================
#  Umineko Potato Mod - switch art mode
#  Toggles your game between Ryukishi (potato) sprites and the
#  original PS3 sprites. Uses the install backup (PS3) and the
#  converted staging tree (Ryukishi) - both made by INSTALL.bat.
# ============================================================
param([ValidateSet('toggle','potato','ps3')] [string]$Mode = 'toggle', [string]$GamePath)

$ToolRoot = $PSScriptRoot
$Work     = Join-Path $ToolRoot 'work'
$Backup   = Join-Path $Work 'sprites-backup'
$Stage    = Join-Path $Work 'sprites-new'

function Say([string]$m) { Write-Host $m -ForegroundColor Cyan }
function Ok([string]$m)  { Write-Host "  [OK] $m" -ForegroundColor Green }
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
$GAME = Join-Path $GamePath 'sprites'
if (-not (Test-Path $GAME)) { Die "No sprites folder in: $GamePath" }
if (-not (Test-Path $Backup)) { Die "No PS3 backup: $Backup`nRun INSTALL.bat first." }
if (-not (Test-Path $Stage))  { Die "No converted sprites: $Stage`nRun INSTALL.bat first." }
if (Get-Process onscripter-ru -ErrorAction SilentlyContinue) { Die 'The game is running - close it first, then try again. Switching while playing can leave sprites half-copied.' }

# sentinel: first sprite in the map (a replaced file present in game+backup+stage)
$mapFile = Join-Path $Work 'sources_final.txt'
if (-not (Test-Path $mapFile)) { $mapFile = Join-Path $ToolRoot 'data\sources_final.txt' }
$first = (Get-Content $mapFile | Where-Object { $_ -match '\S' } | Select-Object -First 1) -split "`t"
if ($first.Count -lt 3) { Die 'Sprite map unreadable. Run INSTALL.bat first.' }
$char = $first[0]; $base = $first[1]
$sentGame   = "$GAME\$char\1\$base.png"
$sentBackup = "$Backup\$char\1\$base.png"
$sentStage  = "$Stage\$char\1\$base.png"
foreach ($s in @($sentGame, $sentBackup, $sentStage)) { if (-not (Test-Path $s)) { Die "Sentinel missing: $s`nRun INSTALL.bat first." } }

$hGame   = (Get-FileHash $sentGame -Algorithm MD5).Hash
$hBackup = (Get-FileHash $sentBackup -Algorithm MD5).Hash
$hStage  = (Get-FileHash $sentStage -Algorithm MD5).Hash
if ($hGame -eq $hBackup -and $hGame -eq $hStage) { Die 'Backup and staging are identical - nothing to switch.' }
if ($hGame -eq $hStage)      { $current = 'potato' }
elseif ($hGame -eq $hBackup) { $current = 'ps3' }
else                         { $current = 'unknown' }

$target = $Mode
if ($Mode -eq 'toggle') {
  if ($current -eq 'potato')   { $target = 'ps3' }
  elseif ($current -eq 'ps3')  { $target = 'potato' }
  else {
    Write-Host '  Could not detect current mode (sprites differ from both sources).' -ForegroundColor Yellow
    $ans = Read-Host '  Switch to [P]otato (Ryukishi) or [S]PS3 original?'
    if ($ans -match '^(p|P)') { $target = 'potato' } else { $target = 'ps3' }
  }
}

if ($target -eq $current) { Ok "Already in $target mode - nothing to do."; Write-Host 'Press Enter to close.'; [void](Read-Host); exit 0 }

Say "Switching: $current -> $target ..."
$src = if ($target -eq 'potato') { $Stage } else { $Backup }
$sw = [System.Diagnostics.Stopwatch]::StartNew()
robocopy $src $GAME /E /NFL /NDL /NJH /NJS /R:2 /W:2 | Out-Null
$code = $LASTEXITCODE
$sw.Stop()
if ($code -ge 8) { Die "Copy failed (robocopy code $code)" }

# verify with the sentinel again
$hNew = (Get-FileHash $sentGame -Algorithm MD5).Hash
$expect = if ($target -eq 'potato') { $hStage } else { $hBackup }
$verified = ($hNew -eq $expect)
Write-Host ''
Write-Host '  ============================================' -ForegroundColor $(if ($verified) { 'Green' } else { 'Red' })
if ($target -eq 'potato') {
  Write-Host '   Art mode: RYUKISHI (potato) sprites' -ForegroundColor Green
} else {
  Write-Host '   Art mode: ORIGINAL PS3 sprites' -ForegroundColor Green
}
Write-Host "   switched in $([math]::Round($sw.Elapsed.TotalSeconds,1))s | verified: $verified" -ForegroundColor Green
Write-Host '  ============================================' -ForegroundColor Green
Write-Host ''
Write-Host '   Your saves are safe - switching art never touches them (they live in ProgramData).'
Write-Host '   Start (or restart) the game to see the change.'
if (-not $verified) { Write-Host '   WARNING: verification failed - run VERIFY.bat.' -ForegroundColor Yellow }
Write-Host ''
Write-Host 'Press Enter to close.'
[void](Read-Host)
