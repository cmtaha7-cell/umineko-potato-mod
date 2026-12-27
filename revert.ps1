# ============================================================
#  Umineko Potato Mod - revert
#  Restores the original PS3 sprites from the install backup.
# ============================================================

function Say([string]$m){ Write-Host $m -ForegroundColor Cyan }
function Ok([string]$m) { Write-Host "  [OK] $m" -ForegroundColor Green }
function Die([string]$m){ Write-Host "`n  FATAL: $m" -ForegroundColor Red; Write-Host "`nPress Enter to close."; [void](Read-Host); exit 1 }

$Backup = Join-Path $PSScriptRoot 'work\sprites-backup'

Say 'STEP 1/2 - Locating game and backup...'
# locate game: tool root, parent, sibling folders (tool extracted next to game)
$parent = Split-Path $PSScriptRoot
$candidates = @($PSScriptRoot, $parent)
if (Test-Path $parent) { $candidates += (Get-ChildItem $parent -Directory -ErrorAction SilentlyContinue | ForEach-Object { $_.FullName }) }
foreach ($c in $candidates) {
  if (Test-Path (Join-Path $c 'onscripter-ru.exe')) { $GamePath = $c; break }
}
if (-not $GamePath) {
  Write-Host '  Could not find the game automatically.' -ForegroundColor Yellow
  for ($t = 0; $t -lt 3; $t++) {
    $GamePath = Read-Host '  Type the full path to your game folder (the one containing onscripter-ru.exe)'
    $GamePath = "$GamePath".Trim().Trim('"')
    if ($GamePath -and (Test-Path (Join-Path $GamePath 'onscripter-ru.exe'))) { break }
    $GamePath = ''
    Write-Host '  No onscripter-ru.exe there - try again.' -ForegroundColor Yellow
  }
}
if (-not $GamePath) { Die 'No valid game folder given.' }
if (-not (Test-Path (Join-Path $GamePath 'sprites'))) { Die "No sprites folder in: $GamePath" }
if (-not (Test-Path $Backup)) { Die "No backup found at: $Backup`n(If you deleted the work folder, the backup is gone - reinstall the mod to recreate it, or restore sprites another way.)" }
$bCount = (Get-ChildItem $Backup -Recurse -Filter *.png).Count
Ok "Backup: $Backup ($bCount files)"
if (Get-Process onscripter-ru -ErrorAction SilentlyContinue) { Die 'The game is running - close it first, then run REVERT again.' }

Say 'STEP 2/2 - Restoring original PS3 sprites...'
robocopy $Backup (Join-Path $GamePath 'sprites') /E /NFL /NDL /NJH /NJS /R:2 /W:2 | Out-Null
if ($LASTEXITCODE -ge 8) { Die "Restore failed (robocopy code $LASTEXITCODE)" }

$gCount = (Get-ChildItem (Join-Path $GamePath 'sprites') -Directory | ForEach-Object { $d = Join-Path $_.FullName '1'; if (Test-Path $d) { (Get-ChildItem $d -Filter *.png).Count } } | Measure-Object -Sum).Sum
Write-Host ''
Write-Host '  ============================================' -ForegroundColor Green
Write-Host '   REVERT COMPLETE - original PS3 sprites restored' -ForegroundColor Green
Write-Host "   Game sprite total: $gCount" -ForegroundColor Green
Write-Host '  ============================================' -ForegroundColor Green
Write-Host ''
Write-Host '   Your saves are safe - reverting art never touches them (they live in ProgramData).'
Write-Host '   To reinstall the mod, run INSTALL.bat again.'
Write-Host ''
Write-Host 'Press Enter to close.'
[void](Read-Host)
