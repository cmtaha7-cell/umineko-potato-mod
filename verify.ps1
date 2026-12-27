# ============================================================
#  Umineko Potato Mod - verify
#  Post-install audit: compares every replaced sprite against
#  the PS3 backup. Checks canvas heights, content placement,
#  content height ratios, clipping, untouched files, mouths.
# ============================================================
param([string]$GamePath)

$ToolRoot = $PSScriptRoot
$Work     = Join-Path $ToolRoot 'work'
$Backup   = Join-Path $Work 'sprites-backup'
$MapFile  = Join-Path $Work 'sources_final.txt'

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
$GAME = Join-Path $GamePath 'sprites'
if (-not (Test-Path $GAME)) { Die "No sprites folder in: $GamePath" }
if (-not (Test-Path $Backup)) { Die "No backup found: $Backup`nRun INSTALL.bat first." }

# load map (work copy written by installer; fall back to packaged data)
if (-not (Test-Path $MapFile)) {
  $dataFile = Join-Path $ToolRoot 'data\sources_final.txt'
  if (-not (Test-Path $dataFile)) { Die "No sprite map found. Run INSTALL.bat first." }
  $txt = [System.IO.File]::ReadAllText($dataFile).Replace('<WORKDIR>', $Work)
  [System.IO.File]::WriteAllLines($MapFile, ($txt -split "`r?`n" | Where-Object { $_ -match '\S' }))
}

Add-Type -AssemblyName System.Drawing

function Get-Info([string]$path) {
  $bmp = New-Object System.Drawing.Bitmap($path)
  $w=$bmp.Width; $h=$bmp.Height
  $rect = New-Object System.Drawing.Rectangle(0,0,$w,$h)
  $data = $bmp.LockBits($rect,[System.Drawing.Imaging.ImageLockMode]::ReadOnly,[System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
  $stride=$data.Stride; $bytes=New-Object byte[] ($stride*$h)
  [System.Runtime.InteropServices.Marshal]::Copy($data.Scan0,$bytes,0,$bytes.Length)
  $bmp.UnlockBits($data); $bmp.Dispose()
  $minX=$w;$minY=$h;$maxX=-1;$maxY=-1
  for($y=0;$y -lt $h;$y+=2){ $row=$y*$stride
    for($x=0;$x -lt $w;$x+=2){ if($bytes[$row+$x*4+3] -gt 128){
      if($x -lt $minX){$minX=$x};if($x -gt $maxX){$maxX=$x};if($y -lt $minY){$minY=$y};if($y -gt $maxY){$maxY=$y} } } }
  if ($maxX -lt 0) { return @{empty=$true; w=$w; h=$h} }
  return @{empty=$false; w=$w; h=$h; x0=$minX; y0=$minY; x1=$maxX; y1=$maxY; cw=($maxX-$minX+1); ch=($maxY-$minY+1)}
}

$replaced = @{}
Get-Content $MapFile | ForEach-Object { $p = $_ -split "`t"; if ($p.Count -ge 2) { $replaced["$($p[0])/$($p[1])"] = $true } }
Say "Verifying $($replaced.Count) replaced sprites against the PS3 backup..."

$report = New-Object System.Collections.Generic.List[string]
$failCanvasH=0; $failOrigin=0; $failHeight=0; $failClip=0; $failEmpty=0; $failMissing=0
$pass=0; $widened=0; $maxWgrow=0; $warn=0
$ratios = New-Object System.Collections.Generic.List[double]
foreach ($key in ($replaced.Keys | Sort-Object)) {
  $p = $key -split '/', 2
  $char=$p[0]; $base=$p[1]
  $newPath = "$GAME\$char\1\$base.png"
  $bakPath = "$Backup\$char\1\$base.png"
  if (-not (Test-Path $newPath)) { $failMissing++; $report.Add("MISSING`t$key"); continue }
  if (-not (Test-Path $bakPath)) { $report.Add("NOBACKUP`t$key"); continue }
  try {
    $n = Get-Info $newPath; $b = Get-Info $bakPath
    if ($n.empty) { $failEmpty++; $report.Add("EMPTY`t$key"); continue }
    $issues = @(); $hard = $false
    if ($n.h -ne $b.h) { $failCanvasH++; $issues += "CANVASH new=$($n.h) old=$($b.h)"; $hard = $true }
    $dx = [Math]::Abs($n.x0 - $b.x0); $dy = [Math]::Abs($n.y0 - $b.y0)
    if ($dx -gt 2 -or $dy -gt 2) { $failOrigin++; $issues += "ORIGIN new=$($n.x0),$($n.y0) old=$($b.x0),$($b.y0)" }
    $r = [Math]::Round($n.ch / [double]$b.ch, 4)
    $ratios.Add($r)
    if ($r -lt 0.95 -or $r -gt 1.05) { $failHeight++; $issues += "CHGT ratio=$r new=$($n.ch) old=$($b.ch)"; $hard = $true }
    if ($n.x1 -ge $n.w -or $n.y1 -ge $n.h) { $failClip++; $issues += "CLIP content=$($n.x1),$($n.y1) canvas=$($n.w)x$($n.h)"; $hard = $true }
    if ($n.w -gt $b.w) { $widened++; $g = $n.w - $b.w; if ($g -gt $maxWgrow) { $maxWgrow = $g } }
    if ($issues.Count -eq 0) { $pass++ }
    elseif ($hard) { $report.Add("FAIL`t$key`t" + ($issues -join ' | ')) }
    else { $warn++; $pass++; $report.Add("WARN`t$key`t" + ($issues -join ' | ')) }
  } catch { $report.Add("ERROR`t$key`t$($_.Exception.Message)") }
}

$sorted = $ratios | Sort-Object
$p01 = $sorted[[int]($sorted.Count*0.01)]; $p50 = $sorted[[int]($sorted.Count*0.50)]; $p99 = $sorted[[int]($sorted.Count*0.99)]
Write-Host ''
Write-Host '  === GEOMETRY (replaced sprites) ===' -ForegroundColor Cyan
$color = if ($failCanvasH + $failHeight + $failClip + $failEmpty + $failMissing -eq 0) { 'Green' } else { 'Yellow' }
Write-Host "  PASS clean: $pass / $($replaced.Count)" -ForegroundColor $color
Write-Host "  canvas height mismatch: $failCanvasH | clipped: $failClip | empty: $failEmpty | missing: $failMissing"
Write-Host "  origin off >2px: $failOrigin | height ratio outside 0.95-1.05: $failHeight"
Write-Host "  height ratio: min=$($sorted[0]) p01=$p01 p50=$p50 p99=$p99 max=$($sorted[-1])"
Write-Host "  canvas widened (art wider than PS3): $widened sprites, max +${maxWgrow}px (harmless)"

# untouched sprites byte-identical to backup?
$untouched=0; $diff=0
foreach ($charDir in (Get-ChildItem $GAME -Directory)) {
  $char=$charDir.Name
  $d = Join-Path $charDir.FullName '1'
  if (-not (Test-Path $d)) { continue }
  foreach ($f in Get-ChildItem $d -Filter *.png) {
    $key = "$char/$($f.BaseName)"
    if ($replaced.ContainsKey($key)) { continue }
    $untouched++
    $bp = "$Backup\$char\1\$($f.BaseName).png"
    if (-not (Test-Path $bp)) { $diff++; $report.Add("UNTOUCHED-NOBAK`t$key"); continue }
    if ((Get-FileHash $f.FullName -Algorithm MD5).Hash -ne (Get-FileHash $bp -Algorithm MD5).Hash) { $diff++; $report.Add("UNTOUCHED-DIFFERS`t$key") }
  }
}
Write-Host ''
Write-Host '  === UNTOUCHED (keep PS3 art) ===' -ForegroundColor Cyan
Write-Host "  count: $untouched | differ from backup: $diff (must be 0)" -ForegroundColor $(if ($diff -eq 0) { 'Green' } else { 'Red' })

# mouths: blanked ones transparent, kept ones identical
$blankBad=0; $blankN=0; $keptBad=0; $keptN=0; $orphN=0
foreach ($charDir in (Get-ChildItem $GAME -Directory)) {
  $char=$charDir.Name
  $f2 = Join-Path $charDir.FullName '2'
  if (-not (Test-Path $f2)) { continue }
  foreach ($f in Get-ChildItem $f2 -Filter *.png) {
    $key = "$char/$($f.BaseName)"
    $bp = "$Backup\$char\2\$($f.BaseName).png"
    # orphan mouth: no sprite with this name in 1\ - the game never loads it
    if (-not (Test-Path (Join-Path $charDir.FullName "1\$($f.BaseName).png"))) { $orphN++; $report.Add("ORPHAN-MOUTH`t$key"); continue }
    $isNew = Test-Path (Join-Path $Work "sprites-new\$char\2\$($f.BaseName).png")
    if ($isNew) {
      $blankN++
      $bmp = New-Object System.Drawing.Bitmap($f.FullName)
      $rect = New-Object System.Drawing.Rectangle(0,0,$bmp.Width,$bmp.Height)
      $data = $bmp.LockBits($rect,[System.Drawing.Imaging.ImageLockMode]::ReadOnly,[System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
      $stride=$data.Stride; $bytes=New-Object byte[] ($stride*$bmp.Height)
      [System.Runtime.InteropServices.Marshal]::Copy($data.Scan0,$bytes,0,$bytes.Length)
      $bmp.UnlockBits($data); $bmp.Dispose()
      $any=$false
      for ($i=3; $i -lt $bytes.Length; $i+=4) { if ($bytes[$i] -gt 8) { $any=$true; break } }
      if ($any) { $blankBad++; $report.Add("BLANK-NOT-TRANSPARENT`t$key") }
    } elseif (Test-Path $bp) {
      $keptN++
      if ((Get-FileHash $f.FullName -Algorithm MD5).Hash -ne (Get-FileHash $bp -Algorithm MD5).Hash) { $keptBad++; $report.Add("KEPT-MOUTH-DIFFERS`t$key") }
    }
  }
}
Write-Host ''
Write-Host '  === MOUTHS ===' -ForegroundColor Cyan
Write-Host "  blanked: $blankN (defective: $blankBad) | kept PS3: $keptN (differ: $keptBad) (both must be 0)" -ForegroundColor $(if ($blankBad + $keptBad -eq 0) { 'Green' } else { 'Red' })
if ($orphN -gt 0) { Write-Host "  orphan mouth files (no sprite, never loaded by the game): $orphN" -ForegroundColor DarkGray }

$out = Join-Path $Work 'verify_report.txt'
$report | Set-Content $out
Write-Host ''
$totFail = $failCanvasH + $failHeight + $failClip + $failEmpty + $failMissing + $diff + $blankBad + $keptBad
if ($totFail -eq 0 -and $pass -eq $replaced.Count) {
  Write-Host '  ============================================' -ForegroundColor Green
  Write-Host '   ALL CHECKS PASSED' -ForegroundColor Green
  if ($warn -gt 0) { Write-Host "   ($warn cosmetic origin warnings - listed in work\verify_report.txt)" -ForegroundColor DarkGray }
  Write-Host '  ============================================' -ForegroundColor Green
} else {
  Write-Host "  Issues flagged: $totFail geometry/integrity + $($report.Count) report lines" -ForegroundColor Yellow
  Write-Host "  Details: $out" -ForegroundColor Yellow
  Write-Host '  (Note: small origin/height flags on edge pixels can be' -ForegroundColor DarkGray
  Write-Host '   measurement artifacts - inspect before worrying.)' -ForegroundColor DarkGray
}
