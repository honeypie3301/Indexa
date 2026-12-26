#!/usr/bin/env python3
"""Generate self-contained Windows batch builder (build_indexa_tauri.bat) for the Tauri v2 Indexa.exe."""

from __future__ import annotations

import argparse
import base64
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT_ROOT = ROOT / "build_indexa_tauri.bat"
OUT_PUBLIC = ROOT / "public" / "build_indexa_tauri.bat"
TARGETS = (OUT_ROOT, OUT_PUBLIC)

MARKER = "REM ================== EMBEDDED REGENERATIVE PAYLOAD =================="

TEXT_EXTENSIONS = {".ts", ".tsx", ".css", ".html", ".json", ".toml", ".rs", ".svg"}
BINARY_FILES = [
    "src-tauri/icons/icon.ico",
    "public/favicon.ico",
    "public/icon-256.png",
]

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

BAT_HEADER = "\r\n".join(
    [
        "@echo off",
        "setlocal EnableExtensions EnableDelayedExpansion",
        "title Indexa - Build Native Tauri Desktop App (Indexa.exe)",
        'set "INDEXA_SELF=%~f0"',
        'set "BUILD_DIR=%TEMP%\\indexa_tauri_build"',
        'set "NO_PAUSE=0"',
        "for %%A in (%*) do (",
        '    if /i "%%~A"=="--no-pause" set "NO_PAUSE=1"',
        ")",
        "echo ============================================================",
        "echo   Indexa - Tauri v2 Desktop Builder (1:1 UI + Rust Scanner)",
        "echo ============================================================",
        "echo.",
        "echo [1/5] Extracting and verifying embedded sources...",
        f"powershell -NoProfile -ExecutionPolicy Bypass -EncodedCommand {EXTRACT_B64}",
        "if errorlevel 1 (",
        "    echo [ERROR] Failed to extract embedded sources.",
        "    goto :fail",
        ")",
        "echo [2/5] Checking Node.js toolchain...",
        "where node >nul 2>&1",
        "if errorlevel 1 (",
        "    echo       Node.js not found. Installing Node.js LTS via winget...",
        "    where winget >nul 2>&1",
        "    if not errorlevel 1 (",
        "        winget install -e --id OpenJS.NodeJS.LTS --accept-package-agreements --accept-source-agreements --silent",
        '        set "PATH=%ProgramFiles%\\nodejs;%PATH%"',
        "    )",
        ")",
        "where npm >nul 2>&1",
        "if errorlevel 1 (",
        "    echo [ERROR] Node.js / npm is required to build the Tauri frontend. Install from https://nodejs.org/",
        "    goto :fail",
        ")",
        "echo [3/5] Checking Rust toolchain...",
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
        "        powershell -NoProfile -ExecutionPolicy Bypass -Command \"$ErrorActionPreference='Stop'; [Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12; Invoke-WebRequest -UseBasicParsing -Uri 'https://win.rustup.rs/x86_64' -OutFile ($env:TEMP + '\\indexa_rustup_init.exe')\"",
        "        if errorlevel 1 goto :fail",
        '        "%TEMP%\\indexa_rustup_init.exe" -y --default-toolchain stable --profile minimal',
        "        if errorlevel 1 goto :fail",
        '        del /q "%TEMP%\\indexa_rustup_init.exe" >nul 2>&1',
        '        set "PATH=%USERPROFILE%\\.cargo\\bin;%PATH%"',
        "    )",
        ")",
        "where cargo >nul 2>&1",
        "if errorlevel 1 (",
        "    echo [ERROR] cargo is unavailable.",
        "    goto :fail",
        ")",
        "echo [4/5] Checking MSVC C++ Build Tools (linker)...",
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
        '    if defined VS_DIR if exist "!VS_DIR!\\VC\\Auxiliary\\Build\\vcvars64.bat" (',
        '        call "!VS_DIR!\\VC\\Auxiliary\\Build\\vcvars64.bat" >nul 2>&1',
        "        where link >nul 2>&1",
        '        if not errorlevel 1 set "HAS_VC=1"',
        "    )",
        ")",
        "echo [5/5] Building frontend and Tauri release binary (Indexa.exe)...",
        'pushd "%BUILD_DIR%" || goto :fail',
        'if not exist "%BUILD_DIR%\\node_modules" (',
        "    echo       Installing npm dependencies...",
        "    call npm install --legacy-peer-deps --no-audit --no-fund",
        "    if errorlevel 1 ( popd & goto :fail )",
        ")",
        "call npm run build",
        "if errorlevel 1 ( popd & goto :fail )",
        'pushd "%BUILD_DIR%\\src-tauri" || ( popd & goto :fail )',
        'set "TARGET_DIR=%BUILD_DIR%\\src-tauri\\target"',
        'cargo build --release --target-dir "!TARGET_DIR!"',
        "if errorlevel 1 (",
        "    echo       Online build failed, retrying offline...",
        '    cargo build --release --offline --target-dir "!TARGET_DIR!"',
        "    if errorlevel 1 ( popd & popd & goto :fail )",
        ")",
        "popd",
        "popd",
        'set "RELEASE_EXE=%TARGET_DIR%\\release\\Indexa.exe"',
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
        '        echo [ERROR] Could not copy executable. Output remains at "%RELEASE_EXE%".',
        "        goto :fail",
        "    )",
        ")",
        "ie4uinit.exe -show >nul 2>&1",
        "echo.",
        "echo ============================================================",
        'echo   SUCCESS: "%OUT_EXE%"',
        "echo ============================================================",
        'if not "%NO_PAUSE%"=="1" pause',
        "exit /b 0",
        ":fail",
        "echo.",
        "echo ============================================================",
        "echo   BUILD FAILED - Review the error message above.",
        "echo ============================================================",
        'if not "%NO_PAUSE%"=="1" pause',
        "exit /b 1",
        MARKER,
        "",
    ]
)


def collect_text_files() -> list[str]:
    rels: list[str] = [
        "package.json",
        "index.html",
        "vite.config.ts",
        "tsconfig.json",
        "public/favicon.svg",
        "rust/src/nbt.rs",
        "rust/src/scanner.rs",
        "rust/src/sims3_scanner.rs",
        "src-tauri/Cargo.toml",
        "src-tauri/build.rs",
        "src-tauri/tauri.conf.json",
        "src-tauri/capabilities/default.json",
        "src-tauri/src/main.rs",
    ]
    src_dir = ROOT / "src"
    for p in sorted(src_dir.rglob("*")):
        if not p.is_file():
            continue
        rel = p.relative_to(ROOT).as_posix()
        if rel.startswith("src/scripts/"):
            continue
        if rel.endswith(".test.ts") or rel.endswith(".test.tsx"):
            continue
        if p.suffix.lower() in TEXT_EXTENSIONS:
            rels.append(rel)
    return rels


def build_payload() -> bytes:
    chunks: list[bytes] = [BAT_HEADER.encode("utf-8")]
    text_files = collect_text_files()
    for rel in text_files:
        p = ROOT / rel
        if not p.is_file():
            raise FileNotFoundError(f"Missing file: {p}")
        text = p.read_text(encoding="utf-8").replace("\r\n", "\n").rstrip("\n")
        chunks.append(f"###__INDEXA_FILE_BEGIN:{rel}\r\n".encode("utf-8"))
        chunks.append(text.replace("\n", "\r\n").encode("utf-8"))
        chunks.append(b"\r\n")
        chunks.append(f"###__INDEXA_FILE_END:{rel}\r\n".encode("utf-8"))
    for rel in BINARY_FILES:
        p = ROOT / rel
        if not p.is_file():
            raise FileNotFoundError(f"Missing binary file: {p}")
        b64 = base64.b64encode(p.read_bytes()).decode("ascii")
        lines = [b64[i : i + 120] for i in range(0, len(b64), 120)]
        chunks.append(f"###__INDEXA_B64_BEGIN:{rel}\r\n".encode("utf-8"))
        chunks.append(("\r\n".join(lines) + "\r\n").encode("utf-8"))
        chunks.append(f"###__INDEXA_B64_END:{rel}\r\n".encode("utf-8"))
    return b"".join(chunks)


def main() -> int:
    parser = argparse.ArgumentParser(description="Sync self-contained Tauri build_indexa_tauri.bat.")
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()

    payload = build_payload()
    if args.check:
        ok = True
        for t in TARGETS:
            if not t.is_file() or t.read_bytes() != payload:
                print(f"OUT OF SYNC: {t.relative_to(ROOT)}", file=sys.stderr)
                ok = False
        if ok:
            print(f"OK: build_indexa_tauri.bat synced ({len(payload)} bytes).")
        return 0 if ok else 1

    for t in TARGETS:
        t.parent.mkdir(parents=True, exist_ok=True)
        t.write_bytes(payload)
    print(f"Synced build_indexa_tauri.bat (root, public) ({len(payload)} bytes).")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
