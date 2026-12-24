$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

Write-Host 'Indexa - Build Desktop App (Indexa.exe)' -ForegroundColor White
Write-Host '--------------------------------------------' -ForegroundColor DarkGray
Write-Host ''

$batPath = $env:SCRIPT_PATH
if (-not $batPath -or -not (Test-Path -LiteralPath $batPath)) {
  throw 'Launcher script path was not provided.'
}

$outDir = $null
try {
  $regPath = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders'
  $regGuid = '{374DE290-123F-4565-9164-39C4925E467B}'
  $regVal = (Get-ItemProperty -Path $regPath -Name $regGuid -ErrorAction SilentlyContinue).$regGuid
  if (-not [string]::IsNullOrWhiteSpace([string]$regVal)) {
    $outDir = [Environment]::ExpandEnvironmentVariables([string]$regVal).Trim()
  }
} catch {}

if ([string]::IsNullOrWhiteSpace($outDir)) {
  $userProfile = $env:USERPROFILE
  if ([string]::IsNullOrWhiteSpace($userProfile)) {
    $userProfile = [Environment]::GetFolderPath('UserProfile')
  }
  if (-not [string]::IsNullOrWhiteSpace($userProfile)) {
    $outDir = Join-Path $userProfile 'Downloads'
  }
}
if ([string]::IsNullOrWhiteSpace($outDir)) {
  $outDir = Split-Path -Parent $batPath
}
if ([string]::IsNullOrWhiteSpace($outDir)) {
  $outDir = (Get-Location).Path
}
if (-not (Test-Path -LiteralPath $outDir -PathType Container)) {
  New-Item -ItemType Directory -Path $outDir -Force | Out-Null
}

$exePath = Join-Path $outDir 'Indexa.exe'

$cscCandidates = @(
  (Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'),
  (Join-Path $env:WINDIR 'Microsoft.NET\Framework\v4.0.30319\csc.exe')
)
$cscPath = $cscCandidates | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
if (-not $cscPath) {
  throw 'Built-in Windows .NET Framework 4.x compiler (csc.exe) was not found.'
}

function Extract-Section([string]$text, [string]$name) {
  $startTag = "#__${name}_START__"
  $endTag = "#__${name}_END__"
  $startIdx = $text.IndexOf($startTag, [System.StringComparison]::Ordinal)
  $endIdx = $text.IndexOf($endTag, [System.StringComparison]::Ordinal)
  if ($startIdx -lt 0 -or $endIdx -le $startIdx) {
    return $null
  }
  $slice = $text.Substring($startIdx + $startTag.Length, $endIdx - ($startIdx + $startTag.Length))
  return ($slice -replace '\s+', '')
}

function Regenerate-Icon([string]$icoPath) {
  Add-Type -AssemblyName System.Drawing
  $specs = @(
    @(16,  1, 0,  2,  8, 1,  3, 11,  8, 1, 13),
    @(24,  1, 0,  4, 10, 2,  5, 16, 12, 1, 19),
    @(32,  1, 0,  4, 12, 2,  6, 22, 16, 2, 26),
    @(48,  1, 1,  6, 18, 3,  9, 34, 24, 2, 39),
    @(64,  2, 1,  8, 24, 4, 12, 46, 32, 3, 52),
    @(128, 2, 3, 14, 46, 6, 25, 97, 62, 5, 105),
    @(256, 4, 6, 28, 92, 12, 51, 195, 124, 10, 210)
  )
  $pngList = New-Object System.Collections.Generic.List[object]
  foreach ($s in $specs) {
    $sz = [int]$s[0]; $b = [int]$s[1]; $ins = [int]$s[2]
    $sw = [int]$s[3]; $fw = [int]$s[4]; $fh = [int]$s[5]
    $ty = [int]$s[6]; $by = [int]$s[7]; $bw = [int]$s[8]; $bh = [int]$s[9]; $bary = [int]$s[10]
    $cx = [int]($sz / 2)
    $bmp = New-Object System.Drawing.Bitmap($sz, $sz)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    try {
      $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::None
      $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::Half
      $g.Clear([System.Drawing.Color]::Black)
      $pen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(46, 46, 46), $b)
      $g.DrawRectangle($pen, $ins, $ins, $sz - 1 - 2 * $ins, $sz - 1 - 2 * $ins)
      if ($sz -ge 128) {
        $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
        $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit
        $fpx = [int][Math]::Round(216 * ($sz / 256.0))
        $font = New-Object System.Drawing.Font('Times New Roman', $fpx, [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)
        $sf = New-Object System.Drawing.StringFormat
        $sf.Alignment = [System.Drawing.StringAlignment]::Center
        $sf.LineAlignment = [System.Drawing.StringAlignment]::Center
        $g.DrawString('I', $font, [System.Drawing.Brushes]::White, (New-Object System.Drawing.RectangleF(0, $ty - 4, $sz, ($by - $ty + 8))), $sf)
      } else {
        $g.FillRectangle([System.Drawing.Brushes]::White, [int]($cx - $fw / 2), $ty, $fw, $fh)
        $g.FillRectangle([System.Drawing.Brushes]::White, [int]($cx - $sw / 2), $ty, $sw, ($by - $ty + 1))
        $g.FillRectangle([System.Drawing.Brushes]::White, [int]($cx - $fw / 2), ($by - $fh + 1), $fw, $fh)
      }
      $g.FillRectangle([System.Drawing.Brushes]::White, [int]($cx - $bw / 2), $bary, $bw, $bh)
      $ms = New-Object System.IO.MemoryStream
      $bmp.Save($ms, [System.Drawing.Imaging.ImageFormat]::Png)
      $pngList.Add(@{ Size = $sz; Bytes = $ms.ToArray() })
    } finally {
      $g.Dispose()
      $bmp.Dispose()
    }
  }
  $fs = [System.IO.File]::Create($icoPath)
  $bwOut = New-Object System.IO.BinaryWriter($fs)
  try {
    $bwOut.Write([uint16]0)
    $bwOut.Write([uint16]1)
    $bwOut.Write([uint16]$pngList.Count)
    $offset = [uint32](6 + 16 * $pngList.Count)
    foreach ($item in $pngList) {
      $dim = if ($item.Size -ge 256) { [byte]0 } else { [byte]$item.Size }
      $bwOut.Write($dim); $bwOut.Write($dim); $bwOut.Write([byte]0); $bwOut.Write([byte]0)
      $bwOut.Write([uint16]1); $bwOut.Write([uint16]32)
      $bwOut.Write([uint32]$item.Bytes.Length); $bwOut.Write($offset)
      $offset += [uint32]$item.Bytes.Length
    }
    foreach ($item in $pngList) {
      $bwOut.Write($item.Bytes)
    }
  } finally {
    $bwOut.Close()
    $fs.Close()
  }
}

$raw = [System.IO.File]::ReadAllText($batPath, [System.Text.Encoding]::UTF8)
$tmpDir = Join-Path $env:TEMP ('indexa-build-' + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $tmpDir -Force | Out-Null

try {
  Write-Host 'Extracting embedded app bundle ...' -ForegroundColor Gray
  $csPath = Join-Path $tmpDir 'IndexaDesktop.cs'
  $zipPath = Join-Path $tmpDir 'app.zip'
  $icoPath = Join-Path $tmpDir 'indexa.ico'

  $csB64 = Extract-Section $raw 'CS_B64'
  $zipB64 = Extract-Section $raw 'APP_ZIP_B64'
  $icoB64 = Extract-Section $raw 'ICO_B64'

  if (-not $csB64) { throw 'Missing embedded C# host section (CS_B64).' }
  if (-not $zipB64) { throw 'Missing embedded app bundle section (APP_ZIP_B64).' }

  [System.IO.File]::WriteAllBytes($csPath, [Convert]::FromBase64String($csB64))
  [System.IO.File]::WriteAllBytes($zipPath, [Convert]::FromBase64String($zipB64))

  if ($icoB64) {
    try {
      [System.IO.File]::WriteAllBytes($icoPath, [Convert]::FromBase64String($icoB64))
    } catch {
      Write-Host 'Regenerating icon (embedded icon unreadable) ...' -ForegroundColor Yellow
      Regenerate-Icon $icoPath
    }
  } else {
    Write-Host 'Regenerating icon (1:1 monochrome I icon) ...' -ForegroundColor Yellow
    Regenerate-Icon $icoPath
  }

  $targetExe = $exePath
  $tmpExe = Join-Path $tmpDir 'Indexa.exe'

  Write-Host 'Compiling Indexa.exe ...' -ForegroundColor Gray
  $compileArgs = @(
    '/nologo',
    '/target:winexe',
    '/optimize+',
    "/out:$tmpExe",
    "/win32icon:$icoPath",
    "/resource:$zipPath,Indexa.app.zip",
    '/reference:System.dll',
    '/reference:System.Core.dll',
    '/reference:System.Drawing.dll',
    '/reference:System.Windows.Forms.dll',
    '/reference:System.IO.Compression.dll',
    '/reference:System.IO.Compression.FileSystem.dll',
    $csPath
  )
  $prevPref = $ErrorActionPreference
  $ErrorActionPreference = 'Continue'
  $output = & $cscPath @compileArgs 2>&1
  $compileExit = $LASTEXITCODE
  $ErrorActionPreference = $prevPref
  if ($compileExit -ne 0) {
    Write-Host ($output -join "`r`n") -ForegroundColor Red
    throw "csc.exe failed with exit code $compileExit"
  }

  $copied = $false
  try {
    Copy-Item -LiteralPath $tmpExe -Destination $targetExe -Force
    $copied = $true
  } catch {
    for ($n = 1; $n -le 20; $n++) {
      $suffix = if ($n -eq 1) { 'Indexa-new.exe' } else { "Indexa-new-$n.exe" }
      $fallbackExe = Join-Path $outDir $suffix
      try {
        Copy-Item -LiteralPath $tmpExe -Destination $fallbackExe -Force
        $targetExe = $fallbackExe
        $copied = $true
        Write-Host "Indexa.exe is currently running - saved updated build to $suffix." -ForegroundColor Yellow
        break
      } catch {}
    }
  }
  if (-not $copied) {
    throw "Could not write Indexa.exe to $outDir"
  }

  try { Start-Process -FilePath 'ie4uinit.exe' -ArgumentList '-show' -WindowStyle Hidden -ErrorAction SilentlyContinue } catch {}
  Write-Host ''
  Write-Host "Built: $targetExe" -ForegroundColor Green
  Write-Host 'Launching Indexa ...' -ForegroundColor Gray
  Start-Process -FilePath $targetExe -WorkingDirectory $outDir
} finally {
  Remove-Item -LiteralPath $tmpDir -Recurse -Force -ErrorAction SilentlyContinue
}
