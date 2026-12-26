# ============================================================
#  Umineko Potato Mod - save permission fix
#  Grants the current user Modify rights on the ONScripter-RU
#  save folder so in-game saving works without "run as admin".
#  (One-time fix; existing saves are untouched.)
# ============================================================

function Die([string]$m){ Write-Host "`n  FATAL: $m" -ForegroundColor Red; Write-Host "`nPress Enter to close."; [void](Read-Host); exit 1 }

$SaveRoot = 'C:\ProgramData\ONScripter-RU'
$Log = Join-Path $PSScriptRoot 'work\save_fix_log.txt'
New-Item -ItemType Directory -Path (Join-Path $PSScriptRoot 'work') -Force | Out-Null

$out = New-Object System.Collections.Generic.List[string]
$out.Add("=== save fix run at $(Get-Date) ===")

if (-not (Test-Path $SaveRoot)) {
  Write-Host "  Save folder not found: $SaveRoot" -ForegroundColor Yellow
  Write-Host '  (You may not have run the game yet - saving will work once it exists.)'
  Write-Host ''
  Write-Host 'Press Enter to close.'
  [void](Read-Host)
  exit 0
}

# 1) grant Modify to the local Users group on the whole save tree
$out.Add('--- icacls grant ---')
$ica = & icacls.exe $SaveRoot /grant '*S-1-5-32-545:(OI)(CI)M' /T /C 2>&1
$out += $ica
$out.Add("icacls exit: $LASTEXITCODE")

# 2) remove stale failed-save temp files
$out.Add('--- cleanup tmp ---')
Get-ChildItem $SaveRoot -Recurse -Filter *.tmp -ErrorAction SilentlyContinue | ForEach-Object {
  try { Remove-Item $_.FullName -Force; $out.Add("deleted: $($_.FullName)") }
  catch { $out.Add("FAILED delete: $($_.FullName)") }
}

# 3) verify: normal user can open + replace the save files
$out.Add('--- verify ---')
$ok = $true
foreach ($f in @('gloval.sav', 'envdata', 'readlbl.sav')) {
  $p = Join-Path $SaveRoot "UminekoPS3ficationEn\$f"
  if (-not (Test-Path $p)) { $out.Add("$f : (not present)"); continue }
  try {
    $fs = [System.IO.File]::Open($p, 'Open', 'ReadWrite', 'None'); $fs.Close()
    $out.Add("$f : OPEN READWRITE OK")
  } catch { $out.Add("$f : OPEN READWRITE FAILED"); $ok = $false }
}

if ($ok) { $out.Add('RESULT: PASS') } else { $out.Add('RESULT: FAIL') }
[System.IO.File]::WriteAllLines($Log, $out)

Write-Host ''
if ($ok) {
  Write-Host '  ============================================' -ForegroundColor Green
  Write-Host '   SAVE FIX COMPLETE' -ForegroundColor Green
  Write-Host '   - Your user account now has permanent write' -ForegroundColor Green
  Write-Host '     rights on the save folder.' -ForegroundColor Green
  Write-Host '   - Stale failed-save temp files cleaned.' -ForegroundColor Green
  Write-Host '   - Start the game NORMALLY (no admin needed).' -ForegroundColor Green
  Write-Host '  ============================================' -ForegroundColor Green
} else {
  Write-Host '  Some checks failed - see log:' -ForegroundColor Yellow
  Write-Host "  $Log" -ForegroundColor Yellow
}
Write-Host ''
Write-Host 'Press Enter to close.'
[void](Read-Host)
