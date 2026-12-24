#!/usr/bin/env python3
"""Generate 1:1 Folio-matched crisp icons and sync self-contained native Rust Indexa.exe builder."""

from __future__ import annotations

import argparse
import base64
import struct
import sys
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
RUST_DIR = ROOT / "rust"
PUBLIC_DIR = ROOT / "public"
SVG_PATH = PUBLIC_DIR / "favicon.svg"
PNG_256_PATH = PUBLIC_DIR / "icon-256.png"
PUBLIC_ICO_PATH = PUBLIC_DIR / "favicon.ico"
RUST_ICO_PATH = RUST_DIR / "assets" / "icon.ico"
RUST_RGBA64_PATH = RUST_DIR / "assets" / "icon_64.rgba"

ROOT_BAT = ROOT / "build_indexa.bat"
PUBLIC_BAT = PUBLIC_DIR / "build_indexa.bat"
RUST_BAT = RUST_DIR / "build_indexa.bat"
TARGETS = (ROOT_BAT, PUBLIC_BAT, RUST_BAT)

MARKER = "REM ================== EMBEDDED REGENERATIVE PAYLOAD =================="

TEXT_FILES = [
    "Cargo.toml",
    "build.rs",
    "src/main.rs",
    "src/nbt.rs",
    "src/scanner.rs",
    "src/resolver.rs",
    "src/gui.rs",
]

B64_FILES = [
    "assets/icon.ico",
    "assets/icon_64.rgba",
]

# (size, border_px, inset_px, stem_w, serif_w, serif_h, top_y, bot_y, bar_w, bar_h, bar_y)
ICON_SPECS = (
    (16,  1, 0,  2,  6, 1,  3, 11,  8, 1, 13),
    (20,  1, 0,  2,  6, 1,  4, 14, 10, 1, 16),
    (24,  1, 0,  2,  8, 1,  5, 17, 12, 1, 20),
    (32,  1, 0,  4, 10, 2,  6, 23, 16, 2, 26),
    (40,  1, 0,  4, 12, 2,  8, 29, 20, 2, 33),
    (48,  1, 1,  4, 14, 2,  9, 36, 24, 2, 39),
    (64,  1, 1,  6, 16, 2, 13, 48, 32, 3, 52),
    (128, 2, 2, 11, 31, 3, 25, 96, 62, 5, 105),
    (256, 4, 4, 22, 62, 4, 51, 193, 124, 10, 210),
)

EXTRACT_PS = "\n".join(
    [
        "$ErrorActionPreference = 'Stop'",
        "$batPath = $env:INDEXA_SELF",
        "$dest = $env:BUILD_DIR",
        "if (-not (Test-Path -LiteralPath $dest)) { New-Item -ItemType Directory -Path $dest -Force | Out-Null }",
        "$bat = [System.IO.File]::ReadAllText($batPath, [System.Text.Encoding]::UTF8).Replace(\"`r`n\", \"`n\")",
        "$utf8 = [System.Text.UTF8Encoding]::new($false)",
        "$sha = [System.Security.Cryptography.SHA256]::Create()",
        "$changed = 0",
        "function Sync-Bytes([string]$rel, [byte[]]$wantBytes) {",
        "  $target = [System.IO.Path]::Combine($dest, $rel.Replace('/', '\\'))",
        "  $dir = [System.IO.Path]::GetDirectoryName($target)",
        "  if (-not [System.IO.Directory]::Exists($dir)) { [System.IO.Directory]::CreateDirectory($dir) | Out-Null }",
        "  $need = $true",
        "  if ([System.IO.File]::Exists($target)) {",
        "    $curBytes = [System.IO.File]::ReadAllBytes($target)",
        "    if ($curBytes.Length -eq $wantBytes.Length) {",
        "      $h1 = [System.BitConverter]::ToString($sha.ComputeHash($curBytes))",
        "      $h2 = [System.BitConverter]::ToString($sha.ComputeHash($wantBytes))",
        "      if ($h1 -eq $h2) { $need = $false }",
        "    }",
        "  }",
        "  if ($need) {",
        "    [System.IO.File]::WriteAllBytes($target, $wantBytes)",
        "    Write-Host ('      Synced ' + $rel)",
        "    $script:changed++",
        "  }",
        "}",
        "$p1 = '###__INDEXA_' + 'FILE_BEGIN:'",
        "$p2 = '###__INDEXA_' + 'FILE_END:'",
        "$i = 0",
        "while (($s = $bat.IndexOf($p1, $i)) -ge 0) {",
        "  $nl = $bat.IndexOf(\"`n\", $s)",
        "  if ($nl -lt 0) { break }",
        "  $rel = $bat.Substring($s + $p1.Length, $nl - $s - $p1.Length).Trim()",
        "  $e = $bat.IndexOf($p2 + $rel, $nl)",
        "  if ($e -lt 0) { throw ('Missing end marker for ' + $rel) }",
        "  $body = $bat.Substring($nl + 1, $e - $nl - 1).TrimEnd(\"`r\", \"`n\") + \"`n\"",
        "  Sync-Bytes $rel $utf8.GetBytes($body)",
        "  $i = $e + ($p2 + $rel).Length",
        "}",
        "$b1 = '###__INDEXA_' + 'B64_BEGIN:'",
        "$b2 = '###__INDEXA_' + 'B64_END:'",
        "$i = 0",
        "while (($s = $bat.IndexOf($b1, $i)) -ge 0) {",
        "  $nl = $bat.IndexOf(\"`n\", $s)",
        "  if ($nl -lt 0) { break }",
        "  $rel = $bat.Substring($s + $b1.Length, $nl - $s - $b1.Length).Trim()",
        "  $e = $bat.IndexOf($b2 + $rel, $nl)",
        "  if ($e -lt 0) { throw ('Missing end marker for ' + $rel) }",
        "  $b64 = ($bat.Substring($nl + 1, $e - $nl - 1) -replace '\\s', '')",
        "  Sync-Bytes $rel ([System.Convert]::FromBase64String($b64))",
        "  $i = $e + ($b2 + $rel).Length",
        "}",
        "Write-Host ('      Verified source tree (' + $changed + ' updated).')",
    ]
)

EXTRACT_B64 = base64.b64encode(EXTRACT_PS.encode("utf-16-le")).decode("ascii")

CACHE_PS = "\n".join(
    [
        "$ErrorActionPreference = 'SilentlyContinue'",
        "$dest = $env:BUILD_DIR",
        "$forceClean = ($env:INDEXA_CLEAN -eq '1')",
        "$metaPath = Join-Path $dest '.cache_meta'",
        "$targetDir = Join-Path $dest 'target'",
        "$sha = [System.Security.Cryptography.SHA256]::Create()",
        "function File-Hash([string]$p) {",
        "  if ([IO.File]::Exists($p)) { return [BitConverter]::ToString($sha.ComputeHash([IO.File]::ReadAllBytes($p))).Replace('-', '') }",
        "  return ''",
        "}",
        "$cargoHash = File-Hash (Join-Path $dest 'Cargo.toml')",
        "$buildRsHash = File-Hash (Join-Path $dest 'build.rs')",
        "$iconHash = File-Hash (Join-Path $dest 'assets\\icon.ico')",
        "$builds = 0; $oldCargo = ''; $oldBuildRs = ''; $oldIcon = ''; $lastPrune = [DateTime]::UtcNow.ToString('o')",
        "if (Test-Path -LiteralPath $metaPath) {",
        "  try {",
        "    $m = Get-Content -LiteralPath $metaPath -Raw | ConvertFrom-Json",
        "    $builds = [int]$m.builds",
        "    $oldCargo = [string]$m.cargoHash",
        "    $oldBuildRs = [string]$m.buildRsHash",
        "    $oldIcon = [string]$m.iconHash",
        "    if ($m.lastPrune) { $lastPrune = [string]$m.lastPrune }",
        "  } catch {}",
        "}",
        "$ageDays = 0",
        "try { $ageDays = ([DateTime]::UtcNow - [DateTime]::Parse($lastPrune).ToUniversalTime()).TotalDays } catch { $ageDays = 99 }",
        "$fullClean = $forceClean -or ($builds -ge 10) -or ($ageDays -ge 14) -or ($oldCargo -and $oldCargo -ne $cargoHash)",
        "if ($fullClean) {",
        "  if (Test-Path -LiteralPath $targetDir) {",
        "    $reason = if ($forceClean) { '--clean requested' } elseif ($oldCargo -ne $cargoHash) { 'Cargo.toml changed' } elseif ($builds -ge 10) { 'periodic 10-build refresh' } else { 'cache older than 14 days' }",
        "    Write-Host ('      Clearing full build cache (' + $reason + ')...')",
        "    Remove-Item -LiteralPath $targetDir -Recurse -Force",
        "  }",
        "  $builds = 0",
        "  $lastPrune = [DateTime]::UtcNow.ToString('o')",
        "} else {",
        "  # Always clean stale fallback builder dir if unlocked",
        "  $fbDir = Join-Path $targetDir 'indexa-builder'",
        "  if (Test-Path -LiteralPath $fbDir) { Remove-Item -LiteralPath $fbDir -Recurse -Force }",
        "  # Always drop stale incremental folder & refresh indexa resource/binary cache when build.rs or icon changed",
        "  $incDir = Join-Path $targetDir 'release\\incremental'",
        "  if (Test-Path -LiteralPath $incDir) { Remove-Item -LiteralPath $incDir -Recurse -Force }",
        "  if (($oldBuildRs -ne $buildRsHash) -or ($oldIcon -ne $iconHash)) {",
        "    Write-Host '      Refreshing embedded icon/resource cache...'",
        "    $relDir = Join-Path $targetDir 'release'",
        "    Get-ChildItem -LiteralPath (Join-Path $relDir 'build') -Filter 'indexa-*' | Remove-Item -Recurse -Force",
        "    Get-ChildItem -LiteralPath (Join-Path $relDir '.fingerprint') -Filter 'indexa-*' | Remove-Item -Recurse -Force",
        "    Get-ChildItem -LiteralPath (Join-Path $relDir 'deps') -Filter 'indexa*' | Remove-Item -Force",
        "    $oldExe = Join-Path $relDir 'indexa.exe'",
        "    if (Test-Path -LiteralPath $oldExe) { Remove-Item -LiteralPath $oldExe -Force }",
        "  }",
        "}",
        "$builds++",
        "$meta = @{ builds = $builds; cargoHash = $cargoHash; buildRsHash = $buildRsHash; iconHash = $iconHash; lastPrune = $lastPrune } | ConvertTo-Json -Compress",
        "[IO.File]::WriteAllText($metaPath, $meta, [Text.UTF8Encoding]::new($false))",
        "if (-not $fullClean) { Write-Host ('      Reusing dependency cache (build ' + $builds + '/10 before auto-clean).') }",
    ]
)

CACHE_B64 = base64.b64encode(CACHE_PS.encode("utf-16-le")).decode("ascii")

WAIT_CLOSE_PS = "\n".join(
    [
        "$ErrorActionPreference = 'SilentlyContinue'",
        "if ([Console]::IsInputRedirected) { exit 0 }",
        "Add-Type -TypeDefinition @'",
        "using System;",
        "using System.Runtime.InteropServices;",
        "public static class IndexaFocus {",
        "  [DllImport(\"kernel32.dll\")] public static extern IntPtr GetConsoleWindow();",
        "  [DllImport(\"user32.dll\")] public static extern IntPtr GetForegroundWindow();",
        "  [DllImport(\"user32.dll\")] public static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint pid);",
        "}",
        "'@",
        "$ancestors = [System.Collections.Generic.HashSet[uint32]]::new()",
        "[void]$ancestors.Add([uint32]$PID)",
        "try {",
        "  $procs = @{}",
        "  foreach ($p in (Get-CimInstance Win32_Process -Property ProcessId,ParentProcessId)) {",
        "    $procs[[uint32]$p.ProcessId] = [uint32]$p.ParentProcessId",
        "  }",
        "  $cur = [uint32]$PID",
        "  for ($k = 0; $k -lt 12 -and $cur -gt 0; $k++) {",
        "    [void]$ancestors.Add($cur)",
        "    if ($procs.ContainsKey($cur)) { $cur = $procs[$cur] } else { break }",
        "  }",
        "} catch {}",
        "function Test-Focused {",
        "  $fg = [IndexaFocus]::GetForegroundWindow()",
        "  if ($fg -eq [IntPtr]::Zero) { return $false }",
        "  $con = [IndexaFocus]::GetConsoleWindow()",
        "  if ($con -ne [IntPtr]::Zero -and $fg -eq $con) { return $true }",
        "  [uint32]$fgPid = 0",
        "  [void][IndexaFocus]::GetWindowThreadProcessId($fg, [ref]$fgPid)",
        "  return $ancestors.Contains($fgPid)",
        "}",
        "if (Test-Focused) {",
        "  Write-Host 'Press any key to close...'",
        "  try { $null = [Console]::ReadKey($true) } catch {}",
        "  exit 0",
        "}",
        "Write-Host 'Window is unfocused - auto-closing in 7s (focus window to keep open)...'",
        "$deadline = [DateTime]::UtcNow.AddSeconds(7)",
        "while ([DateTime]::UtcNow -lt $deadline) {",
        "  try { if ([Console]::KeyAvailable) { $null = [Console]::ReadKey($true); exit 0 } } catch {}",
        "  if (Test-Focused) {",
        "    Write-Host 'Window focused. Press any key to close...'",
        "    try { $null = [Console]::ReadKey($true) } catch {}",
        "    exit 0",
        "  }",
        "  Start-Sleep -Milliseconds 150",
        "}",
        "Write-Host 'Closing unfocused window.'",
    ]
)

WAIT_CLOSE_B64 = base64.b64encode(WAIT_CLOSE_PS.encode("utf-16-le")).decode("ascii")

BAT_HEADER = "\r\n".join(
    [
        "@echo off",
        "setlocal EnableExtensions EnableDelayedExpansion",
        "title Indexa - Build Native Desktop App (Indexa.exe)",
        'set "INDEXA_SELF=%~f0"',
        'set "BUILD_DIR=%TEMP%\\indexa_build"',
        'set "INDEXA_CLEAN=0"',
        'set "NO_PAUSE=0"',
        "for %%A in (%*) do (",
        '    if /i "%%~A"=="--clean" set "INDEXA_CLEAN=1"',
        '    if /i "%%~A"=="--no-pause" set "NO_PAUSE=1"',
        ")",
        "echo ============================================================",
        "echo   Indexa - Native Rust Desktop Builder",
        "echo ============================================================",
        "echo.",
        "echo [1/4] Extracting and verifying embedded Rust sources...",
        f"powershell -NoProfile -ExecutionPolicy Bypass -EncodedCommand {EXTRACT_B64}",
        "if errorlevel 1 (",
        "    echo [ERROR] Failed to extract embedded Rust sources.",
        "    goto :fail",
        ")",
        "echo [2/4] Checking Rust toolchain...",
        'set "PATH=%USERPROFILE%\\.cargo\\bin;%PATH%"',
        "where cargo >nul 2>&1",
        "if errorlevel 1 (",
        "    echo       Rust not found. Installing rustup automatically...",
        "    where winget >nul 2>&1",
        "    if not errorlevel 1 (",
        "        winget install -e --id Rustlang.Rustup --accept-package-agreements --accept-source-agreements --silent",
        '        set "PATH=%USERPROFILE%\\.cargo\\bin;%PATH%"',
        "    )",
        "    where cargo >nul 2>&1",
        "    if errorlevel 1 (",
        "        echo       Downloading rustup-init.exe...",
        "        powershell -NoProfile -ExecutionPolicy Bypass -Command \"$ErrorActionPreference='Stop'; [Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12; Invoke-WebRequest -UseBasicParsing -Uri 'https://win.rustup.rs/x86_64' -OutFile ($env:TEMP + '\\indexa_rustup_init.exe')\"",
        "        if errorlevel 1 (",
        "            echo [ERROR] Could not download rustup-init.exe. Check your internet connection.",
        "            goto :fail",
        "        )",
        '        "%TEMP%\\indexa_rustup_init.exe" -y --default-toolchain stable --profile minimal',
        "        if errorlevel 1 (",
        "            echo [ERROR] rustup-init.exe failed.",
        "            goto :fail",
        "        )",
        '        del /q "%TEMP%\\indexa_rustup_init.exe" >nul 2>&1',
        '        set "PATH=%USERPROFILE%\\.cargo\\bin;%PATH%"',
        "    )",
        ")",
        "where cargo >nul 2>&1",
        "if errorlevel 1 (",
        "    echo [ERROR] cargo is still unavailable after rustup setup.",
        "    goto :fail",
        ")",
        "rustc --version >nul 2>&1",
        "if errorlevel 1 (",
        "    rustup toolchain install stable --profile minimal",
        "    if errorlevel 1 goto :fail",
        "    rustup default stable",
        ")",
        "echo [3/4] Checking MSVC C++ Build Tools (linker)...",
        'set "HAS_VC="',
        "where link >nul 2>&1",
        'if not errorlevel 1 set "HAS_VC=1"',
        "if not defined HAS_VC (",
        '    set "VS_DIR="',
        '    if exist "%ProgramFiles(x86)%\\Microsoft Visual Studio\\Installer\\vswhere.exe" (',
        '        for /f "usebackq delims=" %%V in (`"%ProgramFiles(x86)%\\Microsoft Visual Studio\\Installer\\vswhere.exe" -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath`) do set "VS_DIR=%%V"',
        "    )",
        '    if not defined VS_DIR if exist "%ProgramFiles(x86)%\\Microsoft Visual Studio\\2022\\BuildTools\\VC\\Auxiliary\\Build\\vcvars64.bat" set "VS_DIR=%ProgramFiles(x86)%\\Microsoft Visual Studio\\2022\\BuildTools"',
        '    if not defined VS_DIR if exist "%ProgramFiles%\\Microsoft Visual Studio\\2022\\Community\\VC\\Auxiliary\\Build\\vcvars64.bat" set "VS_DIR=%ProgramFiles%\\Microsoft Visual Studio\\2022\\Community"',
        '    if not defined VS_DIR if exist "%ProgramFiles%\\Microsoft Visual Studio\\2022\\Professional\\VC\\Auxiliary\\Build\\vcvars64.bat" set "VS_DIR=%ProgramFiles%\\Microsoft Visual Studio\\2022\\Professional"',
        '    if not defined VS_DIR if exist "%ProgramFiles%\\Microsoft Visual Studio\\2022\\Enterprise\\VC\\Auxiliary\\Build\\vcvars64.bat" set "VS_DIR=%ProgramFiles%\\Microsoft Visual Studio\\2022\\Enterprise"',
        '    if defined VS_DIR if exist "!VS_DIR!\\VC\\Auxiliary\\Build\\vcvars64.bat" (',
        '        call "!VS_DIR!\\VC\\Auxiliary\\Build\\vcvars64.bat" >nul 2>&1',
        "        where link >nul 2>&1",
        '        if not errorlevel 1 set "HAS_VC=1"',
        "    )",
        ")",
        "if not defined HAS_VC (",
        "    echo       MSVC Build Tools not found. Installing VCTools automatically...",
        "    where winget >nul 2>&1",
        "    if not errorlevel 1 (",
        '        winget install -e --id Microsoft.VisualStudio.2022.BuildTools --override "--quiet --wait --norestart --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended" --accept-package-agreements --accept-source-agreements',
        "    ) else (",
        "        powershell -NoProfile -ExecutionPolicy Bypass -Command \"$ErrorActionPreference='Stop'; [Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12; Invoke-WebRequest -UseBasicParsing -Uri 'https://aka.ms/vs/17/release/vs_BuildTools.exe' -OutFile ($env:TEMP + '\\indexa_vs_buildtools.exe')\"",
        "        if errorlevel 1 goto :fail",
        '        "%TEMP%\\indexa_vs_buildtools.exe" --quiet --wait --norestart --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended',
        '        del /q "%TEMP%\\indexa_vs_buildtools.exe" >nul 2>&1',
        "    )",
        '    if exist "%ProgramFiles(x86)%\\Microsoft Visual Studio\\2022\\BuildTools\\VC\\Auxiliary\\Build\\vcvars64.bat" call "%ProgramFiles(x86)%\\Microsoft Visual Studio\\2022\\BuildTools\\VC\\Auxiliary\\Build\\vcvars64.bat" >nul 2>&1',
        ")",
        "echo [4/4] Building Indexa release binary (Indexa.exe)...",
        f"powershell -NoProfile -ExecutionPolicy Bypass -EncodedCommand {CACHE_B64}",
        'if defined NUMBER_OF_PROCESSORS set "CARGO_BUILD_JOBS=%NUMBER_OF_PROCESSORS%"',
        'set "CARGO_INCREMENTAL=0"',
        'pushd "%BUILD_DIR%" || goto :fail',
        'set "TARGET_DIR=%BUILD_DIR%\\target"',
        'set "INDEXA_RELEASE_EXE=%TARGET_DIR%\\release\\indexa.exe"',
        "powershell -NoProfile -Command \"if (Test-Path -LiteralPath $env:INDEXA_RELEASE_EXE) { try { $s = [IO.File]::Open($env:INDEXA_RELEASE_EXE, 'Open', 'ReadWrite', 'None'); $s.Dispose() } catch { exit 1 } }\"",
        "if errorlevel 1 (",
        "    echo       Previous release executable is locked. Using separate target dir...",
        '    set "TARGET_DIR=%BUILD_DIR%\\target\\indexa-builder"',
        ")",
        'cargo build --release --target-dir "!TARGET_DIR!"',
        "if errorlevel 1 (",
        "    echo       Online build failed, retrying with offline Cargo cache...",
        '    cargo build --release --offline --target-dir "!TARGET_DIR!"',
        "    if errorlevel 1 (",
        "        popd",
        "        goto :fail",
        "    )",
        ")",
        "popd",
        'set "RELEASE_EXE=%TARGET_DIR%\\release\\indexa.exe"',
        'if not exist "%RELEASE_EXE%" (',
        '    echo [ERROR] Build finished but "%RELEASE_EXE%" was not found.',
        "    goto :fail",
        ")",
        'set "OUT_DIR=%USERPROFILE%\\Downloads"',
        'for /f "tokens=2,*" %%A in (\'reg query "HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\Explorer\\User Shell Folders" /v "{374DE290-123F-4565-9164-39C4925E467B}" 2^>nul\') do (',
        '    call set "OUT_DIR=%%B"',
        ")",
        'if not exist "%OUT_DIR%" mkdir "%OUT_DIR%" >nul 2>&1',
        'set "OUT_EXE=%OUT_DIR%\\Indexa.exe"',
        'copy /Y "%RELEASE_EXE%" "%OUT_EXE%" >nul 2>&1',
        "if errorlevel 1 (",
        "    echo       Existing Indexa.exe is running. Saving updated build as Indexa-new.exe...",
        '    set "OUT_EXE=%OUT_DIR%\\Indexa-new.exe"',
        '    copy /Y "%RELEASE_EXE%" "!OUT_EXE!" >nul 2>&1',
        "    if errorlevel 1 (",
        '        echo [ERROR] Could not copy the new executable. Output remains at "%RELEASE_EXE%".',
        "        goto :fail",
        "    )",
        ")",
        "ie4uinit.exe -show >nul 2>&1",
        "echo.",
        "echo ============================================================",
        'echo   SUCCESS: "%OUT_EXE%"',
        "echo ============================================================",
        'if not "%NO_PAUSE%"=="1" powershell -NoProfile -ExecutionPolicy Bypass -EncodedCommand ' + WAIT_CLOSE_B64,
        "exit /b 0",
        ":fail",
        "echo.",
        "echo ============================================================",
        "echo   BUILD FAILED - Review the error message above.",
        "echo ============================================================",
        'if not "%NO_PAUSE%"=="1" powershell -NoProfile -ExecutionPolicy Bypass -EncodedCommand ' + WAIT_CLOSE_B64,
        "exit /b 1",
        MARKER,
        "",
    ]
)


def _bezier_x_for_y(y: float) -> float:
    lo, hi = 0.0, 1.0
    for _ in range(20):
        t = 0.5 * (lo + hi)
        mt = 1.0 - t
        by = (mt**3) * 177.0 + 3 * (mt**2) * t * 186.8 + 3 * mt * (t**2) * 190.0 + (t**3) * 190.0
        if by < y:
            lo = t
        else:
            hi = t
    t = 0.5 * (lo + hi)
    mt = 1.0 - t
    return (mt**3) * 139.0 + 3 * (mt**2) * t * 139.0 + 3 * mt * (t**2) * 143.5 + (t**3) * 159.0


def _glyph_half_width(y: float) -> float:
    if y < 51.0 or y > 194.0:
        return 0.0
    if y <= 55.0 or y >= 190.0:
        return 31.0
    if y <= 68.0:
        return _bezier_x_for_y(245.0 - y) - 128.0
    if y >= 177.0:
        return _bezier_x_for_y(y) - 128.0
    return 11.0


def _render_frame_lum(spec: tuple[int, ...]) -> bytes:
    sz, border, inset, stem_w, serif_w, serif_h, top_y, bot_y, bar_w, bar_h, bar_y = spec
    cx = sz // 2
    buf = bytearray(sz * sz)

    def fill(x0: int, y0: int, x1: int, y1: int, val: int) -> None:
        for yy in range(max(0, y0), min(sz, y1 + 1)):
            base = yy * sz
            for xx in range(max(0, x0), min(sz, x1 + 1)):
                buf[base + xx] = val

    # Exact #2E2E2E border matching Folio (4..7 and 248..251 at 256px)
    fill(inset, inset, sz - 1 - inset, sz - 1 - inset, 46)
    fill(inset + border, inset + border, sz - 1 - inset - border, sz - 1 - inset - border, 0)

    if sz >= 128:
        ss = 4
        scale = 256.0 / sz
        for y in range(sz):
            base = y * sz
            y0_ref = int(51 / scale) - 1
            y1_ref = int(194 / scale) + 1
            if y < y0_ref or y > y1_ref:
                continue
            for x in range(sz):
                hits = 0
                for sy in range(ss):
                    ry = (y + (sy + 0.5) / ss) * scale
                    hw = _glyph_half_width(ry)
                    if hw <= 0.0:
                        continue
                    for sx in range(ss):
                        rx = (x + (sx + 0.5) / ss) * scale
                        if abs(rx - 128.0) <= hw:
                            hits += 1
                if hits:
                    v = round(255 * hits / (ss * ss))
                    if v > buf[base + x]:
                        buf[base + x] = v
    else:
        sx0 = cx - stem_w // 2
        fx0 = cx - serif_w // 2
        fill(fx0, top_y, fx0 + serif_w - 1, top_y + serif_h - 1, 255)
        fill(sx0, top_y, sx0 + stem_w - 1, bot_y, 255)
        fill(fx0, bot_y - serif_h + 1, fx0 + serif_w - 1, bot_y, 255)

    bx0 = cx - bar_w // 2
    fill(bx0, bar_y, bx0 + bar_w - 1, bar_y + bar_h - 1, 255)
    return bytes(buf)


def _encode_png_rgb(size: int, lum: bytes) -> bytes:
    def chunk(tag: bytes, data: bytes) -> bytes:
        crc = zlib.crc32(tag + data) & 0xFFFFFFFF
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", crc)

    raw = bytearray()
    for y in range(size):
        raw.append(0)
        for v in lum[y * size : (y + 1) * size]:
            raw.extend((v, v, v))
    ihdr = struct.pack(">IIBBBBB", size, size, 8, 2, 0, 0, 0)
    return (
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", ihdr)
        + chunk(b"IDAT", zlib.compress(bytes(raw), 9))
        + chunk(b"IEND", b"")
    )


def _encode_bmp_dib_bgra32(size: int, lum: bytes) -> bytes:
    # Classic uncompressed 32-bit BGRA BMP DIB frame for sharpest Win32 Taskbar / Explorer rendering
    xor_size = size * size * 4
    and_row = ((size + 31) // 32) * 4
    and_size = and_row * size
    header = struct.pack(
        "<IIIHHIIIIII",
        40,
        size,
        size * 2,
        1,
        32,
        0,
        xor_size + and_size,
        0,
        0,
        0,
        0,
    )
    xor = bytearray(xor_size)
    p = 0
    for y in range(size - 1, -1, -1):
        base = y * size
        for x in range(size):
            v = lum[base + x]
            xor[p] = v
            xor[p + 1] = v
            xor[p + 2] = v
            xor[p + 3] = 255
            p += 4
    return header + bytes(xor) + bytes(and_size)


def _pack_ico(entries_data: list[tuple[int, bytes]]) -> bytes:
    header = struct.pack("<HHH", 0, 1, len(entries_data))
    offset = 6 + 16 * len(entries_data)
    dirs: list[bytes] = []
    blobs: list[bytes] = []
    for sz, blob in entries_data:
        dim = 0 if sz >= 256 else sz
        dirs.append(struct.pack("<BBBBHHII", dim, dim, 0, 0, 1, 32, len(blob), offset))
        blobs.append(blob)
        offset += len(blob)
    return header + b"".join(dirs) + b"".join(blobs)


def ensure_icons(force: bool = False) -> None:
    PUBLIC_DIR.mkdir(parents=True, exist_ok=True)
    RUST_ICO_PATH.parent.mkdir(parents=True, exist_ok=True)

    if force or not SVG_PATH.is_file():
        SVG_PATH.write_text(
            '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 256 256" width="256" height="256">\n'
            '  <rect width="256" height="256" fill="#000000" />\n'
            '  <rect x="6" y="6" width="244" height="244" fill="none" stroke="#2E2E2E" stroke-width="4" />\n'
            '  <path\n'
            '    fill="#FFFFFF"\n'
            '    d="M97 51H159V55H155C143.5 55 139 58.2 139 68V177C139 186.8 143.5 190 155 190H159V194H97V190H101C112.5 190 117 186.8 117 177V68C117 58.2 112.5 55 101 55H97Z"\n'
            '  />\n'
            '  <rect x="66" y="210" width="124" height="10" fill="#FFFFFF" />\n'
            '</svg>\n',
            encoding="utf-8",
        )

    need_raster = (
        force
        or not PNG_256_PATH.is_file()
        or not PUBLIC_ICO_PATH.is_file()
        or not RUST_ICO_PATH.is_file()
        or not RUST_RGBA64_PATH.is_file()
    )
    if not need_raster:
        return

    ico_entries: list[tuple[int, bytes]] = []
    rgba64 = bytearray()
    for spec in ICON_SPECS:
        sz = spec[0]
        lum = _render_frame_lum(spec)
        if sz == 256:
            PNG_256_PATH.write_bytes(_encode_png_rgb(sz, lum))
        if sz == 64:
            for v in lum:
                rgba64.extend((v, v, v, 255))
        if sz <= 48:
            ico_entries.append((sz, _encode_bmp_dib_bgra32(sz, lum)))
        else:
            ico_entries.append((sz, _encode_png_rgb(sz, lum)))

    ico_bytes = _pack_ico(ico_entries)
    PUBLIC_ICO_PATH.write_bytes(ico_bytes)
    RUST_ICO_PATH.write_bytes(ico_bytes)
    RUST_RGBA64_PATH.write_bytes(bytes(rgba64))


def build_payload() -> bytes:
    chunks: list[bytes] = [BAT_HEADER.encode("utf-8")]
    for rel in TEXT_FILES:
        p = RUST_DIR / rel
        if not p.is_file():
            raise FileNotFoundError(f"Missing Rust source file: {p}")
        text = p.read_text(encoding="utf-8").replace("\r\n", "\n").rstrip("\n")
        chunks.append(f"###__INDEXA_FILE_BEGIN:{rel}\r\n".encode("utf-8"))
        chunks.append(text.replace("\n", "\r\n").encode("utf-8"))
        chunks.append(b"\r\n")
        chunks.append(f"###__INDEXA_FILE_END:{rel}\r\n".encode("utf-8"))
    for rel in B64_FILES:
        p = RUST_DIR / rel
        if not p.is_file():
            raise FileNotFoundError(f"Missing binary asset: {p}")
        b64 = base64.b64encode(p.read_bytes()).decode("ascii")
        lines = [b64[i : i + 120] for i in range(0, len(b64), 120)]
        chunks.append(f"###__INDEXA_B64_BEGIN:{rel}\r\n".encode("utf-8"))
        chunks.append(("\r\n".join(lines) + "\r\n").encode("utf-8"))
        chunks.append(f"###__INDEXA_B64_END:{rel}\r\n".encode("utf-8"))
    return b"".join(chunks)


def verify_roundtrip(payload: bytes) -> None:
    stripped = payload.replace(b"\r\n", b"")
    if b"\n" in stripped or b"\r" in stripped:
        raise AssertionError("Generated build_indexa.bat contains non-CRLF line endings")
    norm = payload.decode("utf-8").replace("\r\n", "\n")
    for rel in TEXT_FILES:
        begin = f"###__INDEXA_FILE_BEGIN:{rel}\n"
        end = f"\n###__INDEXA_FILE_END:{rel}\n"
        s = norm.find(begin)
        if s < 0:
            raise AssertionError(f"Missing BEGIN for {rel}")
        e = norm.find(end, s + len(begin))
        if e < 0:
            raise AssertionError(f"Missing END for {rel}")
        extracted = norm[s + len(begin) : e] + "\n"
        disk_text = (RUST_DIR / rel).read_text(encoding="utf-8").replace("\r\n", "\n")
        if extracted != disk_text:
            raise AssertionError(f"Round-trip text mismatch for {rel}")
    for rel in B64_FILES:
        begin = f"###__INDEXA_B64_BEGIN:{rel}\n"
        end = f"\n###__INDEXA_B64_END:{rel}\n"
        s = norm.find(begin)
        if s < 0:
            raise AssertionError(f"Missing B64 BEGIN for {rel}")
        e = norm.find(end, s + len(begin))
        if e < 0:
            raise AssertionError(f"Missing B64 END for {rel}")
        decoded = base64.b64decode("".join(norm[s + len(begin) : e].split()))
        disk_bytes = (RUST_DIR / rel).read_bytes()
        if decoded != disk_bytes:
            raise AssertionError(f"Round-trip binary mismatch for {rel}")


def main() -> int:
    parser = argparse.ArgumentParser(description="Sync native Rust Indexa.exe builder and icons.")
    parser.add_argument("--check", action="store_true", help="Verify generated launchers match rust/.")
    parser.add_argument("--force-icons", action="store_true", help="Regenerate all icon files.")
    args = parser.parse_args()

    ensure_icons(force=args.force_icons)
    payload = build_payload()
    verify_roundtrip(payload)

    if args.check:
        ok = True
        for target in TARGETS:
            if not target.is_file() or target.read_bytes() != payload:
                print(f"OUT OF SYNC: {target.relative_to(ROOT)}", file=sys.stderr)
                ok = False
        if ok:
            print(f"OK: build_indexa.bat synced and verified ({len(payload)} bytes, 9/9 files).")
        return 0 if ok else 1

    for target in TARGETS:
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(payload)
    print(f"Synced build_indexa.bat (root, public, rust) ({len(payload)} bytes, 9/9 files verified).")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
