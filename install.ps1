# ============================================================
#  Umineko Potato Mod - portable installer
#  Converts 07th-mod's Ryukishi ("potato") sprites into
#  Umineko Project (PS3) format and installs them.
#  Original PS3 sprites are backed up first. Fully revertible.
# ============================================================
param([string]$GamePath)

$ToolRoot = $PSScriptRoot
$Work     = Join-Path $ToolRoot 'work'
$DataFile = Join-Path $ToolRoot 'data\sources_final.txt'

$QA_URL   = 'https://github.com/07th-mod/patch-releases/releases/download/umineko-question-v1.0/Umineko-Upscaled-Potato-v3.7z'
$AA_URL   = 'https://github.com/07th-mod/patch-releases/releases/download/umineko-answer-v1.0/UminekoChiru-Upscaled-Potato-v4.7z'
$QA_SIZE  = 524040068
$AA_SIZE  = 504005383

function Say([string]$msg) { Write-Host $msg -ForegroundColor Cyan }
function Ok([string]$msg)  { Write-Host "  [OK] $msg" -ForegroundColor Green }
function Warn([string]$msg){ Write-Host "  [!] $msg" -ForegroundColor Yellow }
function Die([string]$msg) { Write-Host "`n  FATAL: $msg" -ForegroundColor Red; Write-Host "`nPress Enter to close."; [void](Read-Host); exit 1 }

# ---------- 1. locate the game ----------
Say 'STEP 1/8 - Locating your Umineko Project game folder...'
if (-not $GamePath) {
  $parent = Split-Path $ToolRoot
  $candidates = @($ToolRoot, $parent)
  if (Test-Path $parent) { $candidates += (Get-ChildItem $parent -Directory -ErrorAction SilentlyContinue | ForEach-Object { $_.FullName }) }
  foreach ($c in $candidates) {
    if (Test-Path (Join-Path $c 'onscripter-ru.exe')) { $GamePath = $c; break }
  }
}
if (-not $GamePath) {
  Warn 'Could not find onscripter-ru.exe automatically.'
  $GamePath = Read-Host 'Type the full path to your game folder (the one containing onscripter-ru.exe)'
}
$GamePath = $GamePath.Trim().Trim('"')
if (-not (Test-Path (Join-Path $GamePath 'onscripter-ru.exe'))) { Die "No onscripter-ru.exe in: $GamePath" }
if (-not (Test-Path (Join-Path $GamePath 'sprites')))           { Die "No sprites folder in: $GamePath" }
$gameSprites = Join-Path $GamePath 'sprites'
$UP_COUNT = (Get-ChildItem $gameSprites -Directory | ForEach-Object { $d = Join-Path $_.FullName '1'; if (Test-Path $d) { (Get-ChildItem $d -Filter *.png).Count } } | Measure-Object -Sum).Sum
Ok "Game: $GamePath ($UP_COUNT sprites)"
if (Get-Process onscripter-ru -ErrorAction SilentlyContinue) { Die 'The game is running - close Umineko first, then run INSTALL again.' }
if ($UP_COUNT -ne 2946) { Warn "Expected 2946 sprites for Umineko Project; found $UP_COUNT. Continuing - missing targets will be skipped." }

New-Item -ItemType Directory -Path $Work -Force | Out-Null

# ---------- 2. download the 07th-mod packs ----------
Say 'STEP 2/8 - Downloading Ryukishi sprite packs from 07th-mod (official GitHub, ~1 GB total)...'
function Get-Pack([string]$url, [string]$out, [long]$expected, [string]$label) {
  if ((Test-Path $out) -and ((Get-Item $out).Length -eq $expected)) { Ok "$label already downloaded"; return }
  $curl = Get-Command curl.exe -ErrorAction SilentlyContinue
  if ($curl) {
    $attempts = 0
    while ($attempts -lt 12) {
      $attempts++
      & curl.exe -L -C - --retry 5 --retry-delay 3 --silent --show-error -o $out $url
      if ((Test-Path $out) -and ((Get-Item $out).Length -eq $expected)) { break }
      Write-Host "    resuming download... (attempt $attempts, have $((Get-Item $out -ErrorAction SilentlyContinue).Length) of $expected bytes)" -ForegroundColor DarkGray
      Start-Sleep -Seconds 3
    }
  } else {
    Invoke-WebRequest -Uri $url -OutFile $out -UseBasicParsing
  }
  if (-not (Test-Path $out)) { Die "Download failed: $url" }
  $len = (Get-Item $out).Length
  if ($len -ne $expected) { Die "Download corrupt: $label is $len bytes (expected $expected). Delete the file and rerun." }
  Ok "$label downloaded ($len bytes)"
}
Get-Pack $QA_URL (Join-Path $Work 'Umineko-Upscaled-Potato-v3.7z')      $QA_SIZE 'Question pack'
Get-Pack $AA_URL (Join-Path $Work 'UminekoChiru-Upscaled-Potato-v4.7z') $AA_SIZE 'Answer pack'

# ---------- 3. extract ----------
Say 'STEP 3/8 - Extracting archives...'
function Find-7z {
  foreach ($p in @('C:\Program Files\7-Zip\7z.exe', 'C:\Program Files (x86)\7-Zip\7z.exe')) { if (Test-Path $p) { return $p } }
  $g = Get-Command 7z.exe -ErrorAction SilentlyContinue
  if ($g) { return $g.Source }
  return $null
}
$sevenZip = Find-7z
if (-not $sevenZip) { Die '7-Zip not found. Install it from https://www.7-zip.org and rerun this script.' }
if (-not (Test-Path (Join-Path $Work 'extracted-QA\big'))) {
  & $sevenZip x (Join-Path $Work 'Umineko-Upscaled-Potato-v3.7z') "-o$Work\extracted-QA" -y | Out-Null
  if ($LASTEXITCODE -gt 1) { Die "7-Zip failed extracting Question pack (code $LASTEXITCODE)" }
  Ok 'Question pack extracted'
} else { Ok 'Question pack already extracted' }
if (-not (Test-Path (Join-Path $Work 'extracted-AA\sprites'))) {
  & $sevenZip x (Join-Path $Work 'UminekoChiru-Upscaled-Potato-v4.7z') "-o$Work\extracted-AA" -y | Out-Null
  if ($LASTEXITCODE -gt 1) { Die "7-Zip failed extracting Answer pack (code $LASTEXITCODE)" }
  Ok 'Answer pack extracted'
} else { Ok 'Answer pack already extracted' }

# ---------- 4. backup BEFORE touching anything ----------
Say 'STEP 4/8 - Backing up your original PS3 sprites...'
$Backup = Join-Path $Work 'sprites-backup'
if (-not (Test-Path $Backup)) {
  robocopy $gameSprites $Backup /E /NFL /NDL /NJH /NJS /R:2 /W:2 | Out-Null
  if ($LASTEXITCODE -ge 8) { Die "Backup failed (robocopy code $LASTEXITCODE)" }
  $bCount = (Get-ChildItem $Backup -Recurse -Filter *.png).Count
  if ($bCount -lt $UP_COUNT) { Die "Backup incomplete ($bCount of $UP_COUNT). Delete $Backup and rerun." }
  Ok "Backed up $bCount sprites to work\sprites-backup"
} else {
  Ok "Backup already exists ($((Get-ChildItem $Backup -Recurse -Filter *.png).Count) files) - keeping it"
}

# ---------- 5. build the local source map ----------
Say 'STEP 5/8 - Preparing sprite mapping...'
if (-not (Test-Path $DataFile)) { Die "Missing data\sources_final.txt" }
Add-Type -AssemblyName System.Drawing
# special source: s55 exists only in the gallery tree as full-body art (with a magic
# circle) - crop it at install time to the standard sprite framing, so no game asset
# ever ships inside this package
$extraDir = Join-Path $Work 'sources-extra'
$s55full  = Join-Path $Work 'extracted-AA\big\bmp\r_click\cha_tati\ep8_2\s55.png'
$s55upper = Join-Path $extraDir 's55_upper.png'
if (-not (Test-Path $s55upper) -and (Test-Path $s55full)) {
  New-Item -ItemType Directory -Path $extraDir -Force | Out-Null
  $s55bmp = New-Object System.Drawing.Bitmap($s55full)
  $s55rect = New-Object System.Drawing.Rectangle(0, 0, $s55bmp.Width, [int]($s55bmp.Height * 0.60))
  $s55crop = $s55bmp.Clone($s55rect, $s55bmp.PixelFormat)
  $s55bmp.Dispose()
  $s55crop.Save($s55upper, [System.Drawing.Imaging.ImageFormat]::Png)
  $s55crop.Dispose()
}
$mapText = [System.IO.File]::ReadAllText($DataFile).Replace('<WORKDIR>', $Work)
$localMap = Join-Path $Work 'sources_final.txt'
$outLines = @($mapText -split "`r?`n" | Where-Object { $_ -match '\S' })
if (-not (Test-Path $s55upper)) {
  $outLines = @($outLines | Where-Object { ($_ -split "`t")[0] -ne 's55' })
  Warn 's55 special source unavailable - that sprite keeps PS3 art'
}
[System.IO.File]::WriteAllLines($localMap, $outLines)
$mapLines = Get-Content $localMap
Ok "$($mapLines.Count) sprite mappings ready"

# ---------- 6. convert ----------
Say 'STEP 6/8 - Converting sprites (this takes ~5 minutes)...'
Add-Type -AssemblyName System.Drawing
$STAGE = Join-Path $Work 'sprites-new'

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

$map = @{}; $xpose = @{}; $near = @{}
foreach ($line in $mapLines) {
  $p = $line -split "`t"
  if ($p.Count -ge 3) {
    $k = "$($p[0])/$($p[1])"
    $map[$k] = $p[2]
    if ($p.Count -ge 4 -and ($p[3] -eq 'xpose' -or $p[3] -eq 'nearest')) { $xpose[$k] = $true }
    if ($p.Count -ge 4 -and $p[3] -eq 'nearest') { $near[$k] = $true }
  }
}

$ratios = @{}
foreach ($key in $map.Keys) {
  if ($xpose.ContainsKey($key)) { continue }
  $parts = $key -split '/', 2
  $char = $parts[0]; $base = $parts[1]
  if ($base -notmatch '^(.+)_([a-z]\d\d)_(.+)$') { continue }
  $tp = Join-Path $Backup "$char\1\$base.png"
  if (-not (Test-Path $tp)) { continue }
  try { $upI = Get-Info $tp; $srcI = Get-Info $map[$key] } catch { continue }
  if ($upI.empty -or $srcI.empty) { continue }
  $g = "$char/$($Matches[2])"
  if (-not $ratios.ContainsKey($g)) { $ratios[$g] = New-Object System.Collections.Generic.List[double] }
  $ratios[$g].Add([double]$upI.ch / [double]$srcI.ch)
}
$scale = @{}
foreach ($g in $ratios.Keys) {
  $sorted = $ratios[$g] | Sort-Object
  $mid = [int]($sorted.Count / 2)
  $scale[$g] = if ($sorted.Count % 2 -eq 1) { $sorted[$mid] } else { ($sorted[$mid-1] + $sorted[$mid]) / 2 }
}

$done=0; $failed=0; $skippedNoTarget=0; $failList = @()
foreach ($key in ($map.Keys | Sort-Object)) {
  $parts = $key -split '/', 2
  $char = $parts[0]; $base = $parts[1]
  $srcPath = $map[$key]
  $finalOut = Join-Path $STAGE "$char\1\$base.png"
  if (Test-Path $finalOut) { $done++; continue }
  $tp = Join-Path $Backup "$char\1\$base.png"
  if (-not (Test-Path $tp)) { $skippedNoTarget++; continue }   # their game version lacks this sprite
  try {
    $upI = Get-Info $tp
    if ($upI.empty) { throw "target empty" }
    if (-not (Test-Path $srcPath)) { throw "source missing: $srcPath" }
    $srcI = Get-Info $srcPath
    if ($srcI.empty) { throw "source empty" }
    $pose = if ($base -match '^(.+)_([a-z]\d\d)_(.+)$') { $Matches[2] } else { 'zz' }
    if ($xpose.ContainsKey($key)) { $s = [double]$upI.ch / [double]$srcI.ch }
    elseif ($scale.ContainsKey("$char/$pose")) { $s = $scale["$char/$pose"] }
    else { $s = [double]$upI.ch / [double]$srcI.ch }
    if ($s -le 0 -or $s -gt 10 -or $s -lt 0.05) { $s = [double]$upI.ch / [double]$srcI.ch }
    $newW = [int][Math]::Ceiling($srcI.cw * $s)
    $newH = [int][Math]::Ceiling($srcI.ch * $s)
    $outW = [Math]::Max($upI.w, $upI.x0 + $newW + 4)
    $outH = $upI.h
    $srcBmp = New-Object System.Drawing.Bitmap($srcPath)
    $rectS = New-Object System.Drawing.Rectangle($srcI.x0, $srcI.y0, $srcI.cw, $srcI.ch)
    $content = $srcBmp.Clone($rectS, $srcBmp.PixelFormat)
    $srcBmp.Dispose()
    $out = New-Object System.Drawing.Bitmap($outW, $outH, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g2 = [System.Drawing.Graphics]::FromImage($out)
    $g2.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g2.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
    $g2.DrawImage($content, (New-Object System.Drawing.Rectangle($upI.x0, $upI.y0, $newW, $newH)))
    $g2.Dispose(); $content.Dispose()
    $dstDir = Join-Path $STAGE "$char\1"
    if (-not (Test-Path $dstDir)) { New-Item -ItemType Directory -Path $dstDir -Force | Out-Null }
    $out.Save((Join-Path $dstDir "$base.png"), [System.Drawing.Imaging.ImageFormat]::Png)
    $out.Dispose()
    $done++
  } catch {
    $failed++; $failList += "$key : $($_.Exception.Message)"
  }
  if (($done + $failed) % 500 -eq 0) { Write-Host "    progress: $done ok, $failed failed" -ForegroundColor DarkGray }
}
if ($failed -gt 0) { Die "$failed conversions failed. First errors:`n$($failList[0..([Math]::Min(4,$failList.Count-1))] -join "`n")" }
Ok "Converted: $done sprites ($skippedNoTarget targets not present in your game version)"

# ---------- 7. blank lip-sync mouths for replaced sprites ----------
Say 'STEP 7/8 - Preparing lip-sync mouth overlays...'
$replaced = @{}
foreach ($key in $map.Keys) { $replaced[$key] = $true }
$blanked = 0
foreach ($charDir in (Get-ChildItem $gameSprites -Directory)) {
  $char = $charDir.Name
  $f2 = Join-Path $charDir.FullName '2'
  if (-not (Test-Path $f2)) { continue }
  foreach ($f in Get-ChildItem $f2 -Filter *.png) {
    $key = "$char/$($f.BaseName)"
    if (-not $replaced.ContainsKey($key)) { continue }
    $orig = New-Object System.Drawing.Bitmap($f.FullName)
    $w = $orig.Width; $h = $orig.Height
    $orig.Dispose()
    $blank = New-Object System.Drawing.Bitmap($w, $h, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $dstDir = Join-Path $STAGE "$char\2"
    if (-not (Test-Path $dstDir)) { New-Item -ItemType Directory -Path $dstDir -Force | Out-Null }
    $blank.Save((Join-Path $dstDir "$($f.BaseName).png"), [System.Drawing.Imaging.ImageFormat]::Png)
    $blank.Dispose()
    $blanked++
  }
}
Ok "$blanked mouth overlays blanked (sprites keeping PS3 art keep their PS3 mouths)"

# ---------- 8. install ----------
Say 'STEP 8/8 - Installing into your game...'
$staged = (Get-ChildItem $STAGE -Recurse -Filter *.png).Count
if ($staged -lt ($map.Count - $skippedNoTarget - 5)) { Die "Staging incomplete ($staged files). Rerun this script." }
robocopy $STAGE $gameSprites /E /NFL /NDL /NJH /NJS /R:2 /W:2 | Out-Null
if ($LASTEXITCODE -ge 8) { Die "Install failed (robocopy code $LASTEXITCODE). Your originals are in work\sprites-backup." }

$finalCount = (Get-ChildItem $gameSprites -Directory | ForEach-Object { $d = Join-Path $_.FullName '1'; if (Test-Path $d) { (Get-ChildItem $d -Filter *.png).Count } } | Measure-Object -Sum).Sum

# ---------- install report ----------
$keptList = @()
foreach ($charDir in (Get-ChildItem $gameSprites -Directory)) {
  $d1 = Join-Path $charDir.FullName '1'
  if (-not (Test-Path $d1)) { continue }
  foreach ($f in Get-ChildItem $d1 -Filter *.png) {
    $k = "$($charDir.Name)/$($f.BaseName)"
    if (-not $map.ContainsKey($k)) { $keptList += $k }
  }
}
$xposeCount = 0
foreach ($k in $map.Keys) { if ($xpose.ContainsKey($k)) { $xposeCount++ } }
$nearCount = 0
foreach ($k in $map.Keys) { if ($near.ContainsKey($k)) { $nearCount++ } }
$rep = New-Object System.Collections.Generic.List[string]
$rep.Add('=== Umineko Potato Mod - install report ===')
$rep.Add("date    : $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')")
$rep.Add("game    : $GamePath")
$rep.Add("converted (Ryukishi art) : $done  (of $($map.Count) mapped; $($skippedNoTarget) targets not present in this game version)")
$rep.Add("  exact sources           : $($done - $xposeCount)")
$rep.Add("  cross-pose sources      : $($xposeCount - $nearCount) (flagged xpose)")
$rep.Add("  nearest-expression fills: $nearCount (flagged nearest)")
$rep.Add("kept PS3 art              : $($keptList.Count)")
$rep.Add("mouth overlays blanked    : $blanked")
$rep.Add("PS3 backup                : $Backup")
$rep.Add('')
$rep.Add('--- sprites keeping PS3 art (no Ryukishi art exists for these) ---')
foreach ($k in ($keptList | Sort-Object)) { $rep.Add($k) }
$reportPath = Join-Path $Work 'install-report.txt'
[System.IO.File]::WriteAllLines($reportPath, $rep)

Write-Host ''
Write-Host '  ============================================' -ForegroundColor Green
Write-Host "   INSTALL COMPLETE!" -ForegroundColor Green
Write-Host "   Ryukishi sprites installed : $done" -ForegroundColor Green
Write-Host "   Sprites keeping PS3 art    : $($finalCount - $done)" -ForegroundColor Green
Write-Host "   Game sprite total          : $finalCount (unchanged)" -ForegroundColor Green
Write-Host '  ============================================' -ForegroundColor Green
Write-Host ''
Write-Host '   - Start the game normally (no admin needed).'
Write-Host '   - Speech mouths are static on replaced sprites (normal).'
Write-Host '   - Your saves are safe: they live in ProgramData and are never touched.'
Write-Host '   - Report: work\install-report.txt (what changed, what kept PS3 art).'
Write-Host '   - VERIFY.bat audits the install. SWITCH-ART.bat toggles Ryukishi/PS3.'
Write-Host '   - To revert: run REVERT.bat (originals are in work\sprites-backup).'
Write-Host ''
Write-Host 'Press Enter to close.'
[void](Read-Host)
