@echo off
setlocal EnableExtensions EnableDelayedExpansion
title Indexa - Build Native Tauri Desktop App (Indexa.exe)
set "INDEXA_SELF=%~f0"
set "BUILD_DIR=%TEMP%\indexa_tauri_build"
set "NO_PAUSE=0"
for %%A in (%*) do (
    if /i "%%~A"=="--no-pause" set "NO_PAUSE=1"
)
echo ============================================================
echo   Indexa - Tauri v2 Desktop Builder (1:1 UI + Rust Scanner)
echo ============================================================
echo.
echo [1/5] Extracting and verifying embedded sources...
powershell -NoProfile -ExecutionPolicy Bypass -EncodedCommand JABFAHIAcgBvAHIAQQBjAHQAaQBvAG4AUAByAGUAZgBlAHIAZQBuAGMAZQAgAD0AIAAnAFMAdABvAHAAJwAKACQAYgBhAHQAUABhAHQAaAAgAD0AIAAkAGUAbgB2ADoASQBOAEQARQBYAEEAXwBTAEUATABGAAoAJABkAGUAcwB0ACAAPQAgACQAZQBuAHYAOgBCAFUASQBMAEQAXwBEAEkAUgAKAGkAZgAgACgALQBuAG8AdAAgACgAVABlAHMAdAAtAFAAYQB0AGgAIAAtAEwAaQB0AGUAcgBhAGwAUABhAHQAaAAgACQAZABlAHMAdAApACkAIAB7ACAATgBlAHcALQBJAHQAZQBtACAALQBJAHQAZQBtAFQAeQBwAGUAIABEAGkAcgBlAGMAdABvAHIAeQAgAC0AUABhAHQAaAAgACQAZABlAHMAdAAgAC0ARgBvAHIAYwBlACAAfAAgAE8AdQB0AC0ATgB1AGwAbAAgAH0ACgAkAGIAYQB0ACAAPQAgAFsAUwB5AHMAdABlAG0ALgBJAE8ALgBGAGkAbABlAF0AOgA6AFIAZQBhAGQAQQBsAGwAVABlAHgAdAAoACQAYgBhAHQAUABhAHQAaAAsACAAWwBTAHkAcwB0AGUAbQAuAFQAZQB4AHQALgBFAG4AYwBvAGQAaQBuAGcAXQA6ADoAVQBUAEYAOAApAC4AUgBlAHAAbABhAGMAZQAoACIAYAByAGAAbgAiACwAIAAiAGAAbgAiACkACgAkAHUAdABmADgAIAA9ACAAWwBTAHkAcwB0AGUAbQAuAFQAZQB4AHQALgBVAFQARgA4AEUAbgBjAG8AZABpAG4AZwBdADoAOgBuAGUAdwAoACQAZgBhAGwAcwBlACkACgAkAHMAaABhACAAPQAgAFsAUwB5AHMAdABlAG0ALgBTAGUAYwB1AHIAaQB0AHkALgBDAHIAeQBwAHQAbwBnAHIAYQBwAGgAeQAuAFMASABBADIANQA2AF0AOgA6AEMAcgBlAGEAdABlACgAKQAKACQAYwBoAGEAbgBnAGUAZAAgAD0AIAAwAAoAZgB1AG4AYwB0AGkAbwBuACAAUwB5AG4AYwAtAEIAeQB0AGUAcwAoAFsAcwB0AHIAaQBuAGcAXQAkAHIAZQBsACwAIABbAGIAeQB0AGUAWwBdAF0AJAB3AGEAbgB0AEIAeQB0AGUAcwApACAAewAKACAAIAAkAHQAYQByAGcAZQB0ACAAPQAgAFsAUwB5AHMAdABlAG0ALgBJAE8ALgBQAGEAdABoAF0AOgA6AEMAbwBtAGIAaQBuAGUAKAAkAGQAZQBzAHQALAAgACQAcgBlAGwALgBSAGUAcABsAGEAYwBlACgAJwAvACcALAAgACcAXAAnACkAKQAKACAAIAAkAGQAaQByACAAPQAgAFsAUwB5AHMAdABlAG0ALgBJAE8ALgBQAGEAdABoAF0AOgA6AEcAZQB0AEQAaQByAGUAYwB0AG8AcgB5AE4AYQBtAGUAKAAkAHQAYQByAGcAZQB0ACkACgAgACAAaQBmACAAKAAtAG4AbwB0ACAAWwBTAHkAcwB0AGUAbQAuAEkATwAuAEQAaQByAGUAYwB0AG8AcgB5AF0AOgA6AEUAeABpAHMAdABzACgAJABkAGkAcgApACkAIAB7ACAAWwBTAHkAcwB0AGUAbQAuAEkATwAuAEQAaQByAGUAYwB0AG8AcgB5AF0AOgA6AEMAcgBlAGEAdABlAEQAaQByAGUAYwB0AG8AcgB5ACgAJABkAGkAcgApACAAfAAgAE8AdQB0AC0ATgB1AGwAbAAgAH0ACgAgACAAJABuAGUAZQBkACAAPQAgACQAdAByAHUAZQAKACAAIABpAGYAIAAoAFsAUwB5AHMAdABlAG0ALgBJAE8ALgBGAGkAbABlAF0AOgA6AEUAeABpAHMAdABzACgAJAB0AGEAcgBnAGUAdAApACkAIAB7AAoAIAAgACAAIAAkAGMAdQByAEIAeQB0AGUAcwAgAD0AIABbAFMAeQBzAHQAZQBtAC4ASQBPAC4ARgBpAGwAZQBdADoAOgBSAGUAYQBkAEEAbABsAEIAeQB0AGUAcwAoACQAdABhAHIAZwBlAHQAKQAKACAAIAAgACAAaQBmACAAKAAkAGMAdQByAEIAeQB0AGUAcwAuAEwAZQBuAGcAdABoACAALQBlAHEAIAAkAHcAYQBuAHQAQgB5AHQAZQBzAC4ATABlAG4AZwB0AGgAKQAgAHsACgAgACAAIAAgACAAIAAkAGgAMQAgAD0AIABbAFMAeQBzAHQAZQBtAC4AQgBpAHQAQwBvAG4AdgBlAHIAdABlAHIAXQA6ADoAVABvAFMAdAByAGkAbgBnACgAJABzAGgAYQAuAEMAbwBtAHAAdQB0AGUASABhAHMAaAAoACQAYwB1AHIAQgB5AHQAZQBzACkAKQAKACAAIAAgACAAIAAgACQAaAAyACAAPQAgAFsAUwB5AHMAdABlAG0ALgBCAGkAdABDAG8AbgB2AGUAcgB0AGUAcgBdADoAOgBUAG8AUwB0AHIAaQBuAGcAKAAkAHMAaABhAC4AQwBvAG0AcAB1AHQAZQBIAGEAcwBoACgAJAB3AGEAbgB0AEIAeQB0AGUAcwApACkACgAgACAAIAAgACAAIABpAGYAIAAoACQAaAAxACAALQBlAHEAIAAkAGgAMgApACAAewAgACQAbgBlAGUAZAAgAD0AIAAkAGYAYQBsAHMAZQAgAH0ACgAgACAAIAAgAH0ACgAgACAAfQAKACAAIABpAGYAIAAoACQAbgBlAGUAZAApACAAewAKACAAIAAgACAAWwBTAHkAcwB0AGUAbQAuAEkATwAuAEYAaQBsAGUAXQA6ADoAVwByAGkAdABlAEEAbABsAEIAeQB0AGUAcwAoACQAdABhAHIAZwBlAHQALAAgACQAdwBhAG4AdABCAHkAdABlAHMAKQAKACAAIAAgACAAVwByAGkAdABlAC0ASABvAHMAdAAgACgAJwAgACAAIAAgACAAIABTAHkAbgBjAGUAZAAgACcAIAArACAAJAByAGUAbAApAAoAIAAgACAAIAAkAHMAYwByAGkAcAB0ADoAYwBoAGEAbgBnAGUAZAArACsACgAgACAAfQAKAH0ACgAkAHAAMQAgAD0AIAAnACMAIwAjAF8AXwBJAE4ARABFAFgAQQBfACcAIAArACAAJwBGAEkATABFAF8AQgBFAEcASQBOADoAJwAKACQAcAAyACAAPQAgACcAIwAjACMAXwBfAEkATgBEAEUAWABBAF8AJwAgACsAIAAnAEYASQBMAEUAXwBFAE4ARAA6ACcACgAkAGkAIAA9ACAAMAAKAHcAaABpAGwAZQAgACgAKAAkAHMAIAA9ACAAJABiAGEAdAAuAEkAbgBkAGUAeABPAGYAKAAkAHAAMQAsACAAJABpACkAKQAgAC0AZwBlACAAMAApACAAewAKACAAIAAkAG4AbAAgAD0AIAAkAGIAYQB0AC4ASQBuAGQAZQB4AE8AZgAoACIAYABuACIALAAgACQAcwApAAoAIAAgAGkAZgAgACgAJABuAGwAIAAtAGwAdAAgADAAKQAgAHsAIABiAHIAZQBhAGsAIAB9AAoAIAAgACQAcgBlAGwAIAA9ACAAJABiAGEAdAAuAFMAdQBiAHMAdAByAGkAbgBnACgAJABzACAAKwAgACQAcAAxAC4ATABlAG4AZwB0AGgALAAgACQAbgBsACAALQAgACQAcwAgAC0AIAAkAHAAMQAuAEwAZQBuAGcAdABoACkALgBUAHIAaQBtACgAKQAKACAAIAAkAGUAIAA9ACAAJABiAGEAdAAuAEkAbgBkAGUAeABPAGYAKAAkAHAAMgAgACsAIAAkAHIAZQBsACwAIAAkAG4AbAApAAoAIAAgAGkAZgAgACgAJABlACAALQBsAHQAIAAwACkAIAB7ACAAdABoAHIAbwB3ACAAKAAnAE0AaQBzAHMAaQBuAGcAIABlAG4AZAAgAG0AYQByAGsAZQByACAAZgBvAHIAIAAnACAAKwAgACQAcgBlAGwAKQAgAH0ACgAgACAAJABiAG8AZAB5ACAAPQAgACQAYgBhAHQALgBTAHUAYgBzAHQAcgBpAG4AZwAoACQAbgBsACAAKwAgADEALAAgACQAZQAgAC0AIAAkAG4AbAAgAC0AIAAxACkALgBUAHIAaQBtAEUAbgBkACgAIgBgAHIAIgAsACAAIgBgAG4AIgApACAAKwAgACIAYABuACIACgAgACAAUwB5AG4AYwAtAEIAeQB0AGUAcwAgACQAcgBlAGwAIAAkAHUAdABmADgALgBHAGUAdABCAHkAdABlAHMAKAAkAGIAbwBkAHkAKQAKACAAIAAkAGkAIAA9ACAAJABlACAAKwAgACgAJABwADIAIAArACAAJAByAGUAbAApAC4ATABlAG4AZwB0AGgACgB9AAoAJABiADEAIAA9ACAAJwAjACMAIwBfAF8ASQBOAEQARQBYAEEAXwAnACAAKwAgACcAQgA2ADQAXwBCAEUARwBJAE4AOgAnAAoAJABiADIAIAA9ACAAJwAjACMAIwBfAF8ASQBOAEQARQBYAEEAXwAnACAAKwAgACcAQgA2ADQAXwBFAE4ARAA6ACcACgAkAGkAIAA9ACAAMAAKAHcAaABpAGwAZQAgACgAKAAkAHMAIAA9ACAAJABiAGEAdAAuAEkAbgBkAGUAeABPAGYAKAAkAGIAMQAsACAAJABpACkAKQAgAC0AZwBlACAAMAApACAAewAKACAAIAAkAG4AbAAgAD0AIAAkAGIAYQB0AC4ASQBuAGQAZQB4AE8AZgAoACIAYABuACIALAAgACQAcwApAAoAIAAgAGkAZgAgACgAJABuAGwAIAAtAGwAdAAgADAAKQAgAHsAIABiAHIAZQBhAGsAIAB9AAoAIAAgACQAcgBlAGwAIAA9ACAAJABiAGEAdAAuAFMAdQBiAHMAdAByAGkAbgBnACgAJABzACAAKwAgACQAYgAxAC4ATABlAG4AZwB0AGgALAAgACQAbgBsACAALQAgACQAcwAgAC0AIAAkAGIAMQAuAEwAZQBuAGcAdABoACkALgBUAHIAaQBtACgAKQAKACAAIAAkAGUAIAA9ACAAJABiAGEAdAAuAEkAbgBkAGUAeABPAGYAKAAkAGIAMgAgACsAIAAkAHIAZQBsACwAIAAkAG4AbAApAAoAIAAgAGkAZgAgACgAJABlACAALQBsAHQAIAAwACkAIAB7ACAAdABoAHIAbwB3ACAAKAAnAE0AaQBzAHMAaQBuAGcAIABlAG4AZAAgAG0AYQByAGsAZQByACAAZgBvAHIAIAAnACAAKwAgACQAcgBlAGwAKQAgAH0ACgAgACAAJABiADYANAAgAD0AIAAoACQAYgBhAHQALgBTAHUAYgBzAHQAcgBpAG4AZwAoACQAbgBsACAAKwAgADEALAAgACQAZQAgAC0AIAAkAG4AbAAgAC0AIAAxACkAIAAtAHIAZQBwAGwAYQBjAGUAIAAnAFwAcwAnACwAIAAnACcAKQAKACAAIABTAHkAbgBjAC0AQgB5AHQAZQBzACAAJAByAGUAbAAgACgAWwBTAHkAcwB0AGUAbQAuAEMAbwBuAHYAZQByAHQAXQA6ADoARgByAG8AbQBCAGEAcwBlADYANABTAHQAcgBpAG4AZwAoACQAYgA2ADQAKQApAAoAIAAgACQAaQAgAD0AIAAkAGUAIAArACAAKAAkAGIAMgAgACsAIAAkAHIAZQBsACkALgBMAGUAbgBnAHQAaAAKAH0ACgBXAHIAaQB0AGUALQBIAG8AcwB0ACAAKAAnACAAIAAgACAAIAAgAFYAZQByAGkAZgBpAGUAZAAgAHMAbwB1AHIAYwBlACAAdAByAGUAZQAgACgAJwAgACsAIAAkAGMAaABhAG4AZwBlAGQAIAArACAAJwAgAHUAcABkAGEAdABlAGQAKQAuACcAKQA=
if errorlevel 1 (
    echo [ERROR] Failed to extract embedded sources.
    goto :fail
)
echo [2/5] Checking Node.js toolchain...
where node >nul 2>&1
if errorlevel 1 (
    echo       Node.js not found. Installing Node.js LTS via winget...
    where winget >nul 2>&1
    if not errorlevel 1 (
        winget install -e --id OpenJS.NodeJS.LTS --accept-package-agreements --accept-source-agreements --silent
        set "PATH=%ProgramFiles%\nodejs;%PATH%"
    )
)
where npm >nul 2>&1
if errorlevel 1 (
    echo [ERROR] Node.js / npm is required to build the Tauri frontend. Install from https://nodejs.org/
    goto :fail
)
echo [3/5] Checking Rust toolchain...
set "PATH=%USERPROFILE%\.cargo\bin;%PATH%"
where cargo >nul 2>&1
if errorlevel 1 (
    echo       Rust not found. Installing rustup automatically...
    where winget >nul 2>&1
    if not errorlevel 1 (
        winget install -e --id Rustlang.Rustup --accept-package-agreements --accept-source-agreements --silent
        set "PATH=%USERPROFILE%\.cargo\bin;%PATH%"
    )
    where cargo >nul 2>&1
    if errorlevel 1 (
        powershell -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference='Stop'; [Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12; Invoke-WebRequest -UseBasicParsing -Uri 'https://win.rustup.rs/x86_64' -OutFile ($env:TEMP + '\indexa_rustup_init.exe')"
        if errorlevel 1 goto :fail
        "%TEMP%\indexa_rustup_init.exe" -y --default-toolchain stable --profile minimal
        if errorlevel 1 goto :fail
        del /q "%TEMP%\indexa_rustup_init.exe" >nul 2>&1
        set "PATH=%USERPROFILE%\.cargo\bin;%PATH%"
    )
)
where cargo >nul 2>&1
if errorlevel 1 (
    echo [ERROR] cargo is unavailable.
    goto :fail
)
echo [4/5] Checking MSVC C++ Build Tools (linker)...
set "HAS_VC="
where link >nul 2>&1
if not errorlevel 1 set "HAS_VC=1"
if not defined HAS_VC (
    set "VS_DIR="
    if exist "%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe" (
        for /f "usebackq delims=" %%V in (`"%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe" -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath`) do set "VS_DIR=%%V"
    )
    if not defined VS_DIR if exist "%ProgramFiles(x86)%\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars64.bat" set "VS_DIR=%ProgramFiles(x86)%\Microsoft Visual Studio\2022\BuildTools"
    if not defined VS_DIR if exist "%ProgramFiles%\Microsoft Visual Studio\2022\Community\VC\Auxiliary\Build\vcvars64.bat" set "VS_DIR=%ProgramFiles%\Microsoft Visual Studio\2022\Community"
    if defined VS_DIR if exist "!VS_DIR!\VC\Auxiliary\Build\vcvars64.bat" (
        call "!VS_DIR!\VC\Auxiliary\Build\vcvars64.bat" >nul 2>&1
        where link >nul 2>&1
        if not errorlevel 1 set "HAS_VC=1"
    )
)
echo [5/5] Building frontend and Tauri release binary (Indexa.exe)...
pushd "%BUILD_DIR%" || goto :fail
if not exist "%BUILD_DIR%\node_modules" (
    echo       Installing npm dependencies...
    call npm install --legacy-peer-deps --no-audit --no-fund
    if errorlevel 1 ( popd & goto :fail )
)
call npm run build
if errorlevel 1 ( popd & goto :fail )
pushd "%BUILD_DIR%\src-tauri" || ( popd & goto :fail )
set "TARGET_DIR=%BUILD_DIR%\src-tauri\target"
cargo build --release --target-dir "!TARGET_DIR!"
if errorlevel 1 (
    echo       Online build failed, retrying offline...
    cargo build --release --offline --target-dir "!TARGET_DIR!"
    if errorlevel 1 ( popd & popd & goto :fail )
)
popd
popd
set "RELEASE_EXE=%TARGET_DIR%\release\Indexa.exe"
if not exist "%RELEASE_EXE%" (
    echo [ERROR] Build finished but "%RELEASE_EXE%" was not found.
    goto :fail
)
set "OUT_DIR=%USERPROFILE%\Downloads"
for /f "tokens=2,*" %%A in ('reg query "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders" /v "{374DE290-123F-4565-9164-39C4925E467B}" 2^>nul') do (
    call set "OUT_DIR=%%B"
)
if not exist "%OUT_DIR%" mkdir "%OUT_DIR%" >nul 2>&1
set "OUT_EXE=%OUT_DIR%\Indexa.exe"
copy /Y "%RELEASE_EXE%" "%OUT_EXE%" >nul 2>&1
if errorlevel 1 (
    echo       Existing Indexa.exe is running. Saving updated build as Indexa-new.exe...
    set "OUT_EXE=%OUT_DIR%\Indexa-new.exe"
    copy /Y "%RELEASE_EXE%" "!OUT_EXE!" >nul 2>&1
    if errorlevel 1 (
        echo [ERROR] Could not copy executable. Output remains at "%RELEASE_EXE%".
        goto :fail
    )
)
ie4uinit.exe -show >nul 2>&1
echo.
echo ============================================================
echo   SUCCESS: "%OUT_EXE%"
echo ============================================================
if not "%NO_PAUSE%"=="1" pause
exit /b 0
:fail
echo.
echo ============================================================
echo   BUILD FAILED - Review the error message above.
echo ============================================================
if not "%NO_PAUSE%"=="1" pause
exit /b 1
REM ================== EMBEDDED REGENERATIVE PAYLOAD ==================
###__INDEXA_FILE_BEGIN:package.json
{
  "name": "react-example",
  "private": true,
  "version": "0.0.0",
  "type": "module",
  "scripts": {
    "dev": "vite --port=3000 --host=0.0.0.0",
    "build": "vite build",
    "preview": "vite preview",
    "clean": "rm -rf dist server.js",
    "lint": "tsc --noEmit"
  },
  "dependencies": {
    "@google/genai": "^2.4.0",
    "@tailwindcss/vite": "^4.3.3",
    "@vitejs/plugin-react": "^6.1.1",
    "dotenv": "^17.2.3",
    "express": "^4.21.2",
    "fflate": "^0.8.4",
    "lucide-react": "^0.546.0",
    "react": "^19.0.1",
    "react-dom": "^19.0.1",
    "vite": "^8.3.0"
  },
  "devDependencies": {
    "@types/node": "^22.14.0",
    "@types/react": "^19.3.0",
    "@types/react-dom": "^19.3.0",
    "autoprefixer": "^10.4.21",
    "esbuild": "^0.25.0",
    "tailwindcss": "^4.3.3",
    "tsx": "^4.21.0",
    "typescript": "^7.0.2",
    "@types/express": "^4.17.21"
  }
}
###__INDEXA_FILE_END:package.json
###__INDEXA_FILE_BEGIN:index.html
<!doctype html>
<html lang="en">
  <head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Indexa</title>
    <meta
      name="description"
      content="Scan Minecraft Java 1.13+ save folders and ZIP archives to recover active, removed, and required mods with direct Modrinth and CurseForge links."
    />
    <meta property="og:title" content="Indexa" />
    <meta
      property="og:description"
      content="Scan Minecraft Java 1.13+ save folders and ZIP archives to recover active, removed, and required mods with direct Modrinth and CurseForge links."
    />
    <meta property="og:type" content="website" />
    <meta name="twitter:card" content="summary_large_image" />
    <link rel="icon" type="image/png" sizes="256x256" href="./icon-256.png" />
    <link rel="icon" type="image/svg+xml" href="./favicon.svg" />
    <link rel="icon" type="image/x-icon" href="./favicon.ico" />
    <link rel="preconnect" href="https://fonts.googleapis.com" />
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin />
    <link
      href="https://fonts.googleapis.com/css2?family=Geist+Mono:wght@400;500&family=Geist:wght@400;500;600&display=swap"
      rel="stylesheet"
    />
  </head>
  <body class="bg-black text-white antialiased">
    <div id="root"></div>
    <script type="module" src="/src/main.tsx"></script>
  </body>
</html>
###__INDEXA_FILE_END:index.html
###__INDEXA_FILE_BEGIN:vite.config.ts
import tailwindcss from '@tailwindcss/vite';
import react from '@vitejs/plugin-react';
import fs from 'fs';
import path from 'path';
import {defineConfig} from 'vite';

export default defineConfig(() => {
  return {
    base: process.env.VITE_BASE_PATH || './',
    plugins: [
      react(),
      tailwindcss(),
      {
        name: 'copy-unbundled-src-assets',
        apply: 'build',
        closeBundle(error?: Error): void {
          if (error) {
            return;
          }
          const distDir = path.resolve(__dirname, 'dist');
          const srcAssets = path.resolve(__dirname, 'src/assets');
          const distAssets = path.resolve(distDir, 'src/assets');
          if (fs.existsSync(distDir) && fs.existsSync(srcAssets)) {
            fs.cpSync(srcAssets, distAssets, {recursive: true, force: true});
          }
        },
      },
    ],
    optimizeDeps: {
      include: ['react', 'react-dom', 'react-dom/client', 'lucide-react'],
    },
    resolve: {
      dedupe: ['react', 'react-dom'],
      alias: {
        '@': path.resolve(__dirname, '.'),
      },
    },
    server: {
      hmr: process.env.DISABLE_HMR !== 'true',
      watch: process.env.DISABLE_HMR === 'true' ? null : {},
    },
  };
});
###__INDEXA_FILE_END:vite.config.ts
###__INDEXA_FILE_BEGIN:tsconfig.json
{
  "compilerOptions": {
    "target": "ES2022",
    "experimentalDecorators": true,
    "useDefineForClassFields": false,
    "module": "ESNext",
    "types": ["vite/client"],
    "lib": [
      "ES2022",
      "DOM",
      "DOM.Iterable"
    ],
    "skipLibCheck": true,
    "moduleResolution": "bundler",
    "isolatedModules": true,
    "moduleDetection": "force",
    "allowJs": true,
    "jsx": "react-jsx",
    "paths": {
      "@/*": [
        "./*"
      ]
    },
    "allowImportingTsExtensions": true,
    "noEmit": true
  },
  "exclude": ["dist"]
}
###__INDEXA_FILE_END:tsconfig.json
###__INDEXA_FILE_BEGIN:public/favicon.svg
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 256 256" width="256" height="256">
  <rect width="256" height="256" fill="#000000" />
  <rect x="6" y="6" width="244" height="244" fill="none" stroke="#2E2E2E" stroke-width="4" />
  <path
    fill="#FFFFFF"
    d="M97 51H159V55H155C143.5 55 139 58.2 139 68V177C139 186.8 143.5 190 155 190H159V194H97V190H101C112.5 190 117 186.8 117 177V68C117 58.2 112.5 55 101 55H97Z"
  />
  <rect x="66" y="210" width="124" height="10" fill="#FFFFFF" />
</svg>
###__INDEXA_FILE_END:public/favicon.svg
###__INDEXA_FILE_BEGIN:rust/src/nbt.rs
use std::collections::HashMap;

#[derive(Debug, Clone)]
pub enum Tag {
    End,
    Byte(i8),
    Short(i16),
    Int(i32),
    Long(i64),
    Float,
    Double,
    ByteArrayLen,
    String(String),
    List(Vec<Tag>),
    Compound(HashMap<String, Tag>),
    IntArrayLen,
    LongArrayLen,
}

struct Cursor<'a> {
    data: &'a [u8],
    pos: usize,
}

impl<'a> Cursor<'a> {
    fn new(data: &'a [u8]) -> Self {
        Self { data, pos: 0 }
    }

    fn read_u8(&mut self) -> Option<u8> {
        let b = *self.data.get(self.pos)?;
        self.pos += 1;
        Some(b)
    }

    fn read_i16(&mut self) -> Option<i16> {
        let s = self.data.get(self.pos..self.pos + 2)?;
        self.pos += 2;
        Some(i16::from_be_bytes([s[0], s[1]]))
    }

    fn read_i32(&mut self) -> Option<i32> {
        let s = self.data.get(self.pos..self.pos + 4)?;
        self.pos += 4;
        Some(i32::from_be_bytes([s[0], s[1], s[2], s[3]]))
    }

    fn read_i64(&mut self) -> Option<i64> {
        let s = self.data.get(self.pos..self.pos + 8)?;
        self.pos += 8;
        Some(i64::from_be_bytes([
            s[0], s[1], s[2], s[3], s[4], s[5], s[6], s[7],
        ]))
    }

    fn skip(&mut self, len: usize) -> Option<()> {
        let next = self.pos.checked_add(len)?;
        if next > self.data.len() {
            return None;
        }
        self.pos = next;
        Some(())
    }

    fn skip_string(&mut self) -> Option<()> {
        let len = self.read_i16()? as u16 as usize;
        self.skip(len)
    }

    fn read_string_range(&mut self) -> Option<(usize, usize)> {
        let len = self.read_i16()? as u16 as usize;
        let start = self.pos;
        let end = start.checked_add(len)?;
        if end > self.data.len() {
            return None;
        }
        self.pos = end;
        Some((start, end))
    }

    fn read_string(&mut self) -> Option<String> {
        let (start, end) = self.read_string_range()?;
        Some(String::from_utf8_lossy(&self.data[start..end]).into_owned())
    }

    fn skip_payload(&mut self, tag_id: u8, depth: usize) -> Option<()> {
        if depth > 64 {
            return None;
        }
        match tag_id {
            0 => Some(()),
            1 => self.skip(1),
            2 => self.skip(2),
            3 | 5 => self.skip(4),
            4 | 6 => self.skip(8),
            7 => {
                let len = self.read_i32()?;
                if len < 0 {
                    return None;
                }
                self.skip(len as usize)
            }
            8 => self.skip_string(),
            9 => {
                let elem_type = self.read_u8()?;
                let len = self.read_i32()?;
                if len < 0 || len > 500_000 {
                    return None;
                }
                let count = len as usize;
                match elem_type {
                    0 => Some(()),
                    1 => self.skip(count),
                    2 => self.skip(count.checked_mul(2)?),
                    3 | 5 => self.skip(count.checked_mul(4)?),
                    4 | 6 => self.skip(count.checked_mul(8)?),
                    _ => {
                        for _ in 0..count {
                            self.skip_payload(elem_type, depth + 1)?;
                        }
                        Some(())
                    }
                }
            }
            10 => loop {
                let id = self.read_u8()?;
                if id == 0 {
                    return Some(());
                }
                self.skip_string()?;
                self.skip_payload(id, depth + 1)?;
            },
            11 => {
                let len = self.read_i32()?;
                if len < 0 {
                    return None;
                }
                self.skip((len as usize).checked_mul(4)?)
            }
            12 => {
                let len = self.read_i32()?;
                if len < 0 {
                    return None;
                }
                self.skip((len as usize).checked_mul(8)?)
            }
            _ => None,
        }
    }

    fn read_payload(&mut self, tag_id: u8, depth: usize, skip_scalars: bool) -> Option<Tag> {
        if depth > 64 {
            return None;
        }
        match tag_id {
            0 => Some(Tag::End),
            1 => {
                let b = self.read_u8()? as i8;
                Some(if skip_scalars { Tag::End } else { Tag::Byte(b) })
            }
            2 => {
                let s = self.read_i16()?;
                Some(if skip_scalars { Tag::End } else { Tag::Short(s) })
            }
            3 => {
                let v = self.read_i32()?;
                Some(if skip_scalars { Tag::End } else { Tag::Int(v) })
            }
            4 => {
                let v = self.read_i64()?;
                Some(if skip_scalars { Tag::End } else { Tag::Long(v) })
            }
            5 => {
                let _ = self.read_i32()?;
                Some(Tag::Float)
            }
            6 => {
                let _ = self.read_i64()?;
                Some(Tag::Double)
            }
            7 => {
                let len = self.read_i32()?;
                if len < 0 {
                    return None;
                }
                self.skip(len as usize)?;
                Some(Tag::ByteArrayLen)
            }
            8 => Some(Tag::String(self.read_string()?)),
            9 => {
                let elem_type = self.read_u8()?;
                let len = self.read_i32()?;
                if len < 0 || len > 500_000 {
                    return None;
                }
                let count = len as usize;
                match elem_type {
                    0 => Some(Tag::List(Vec::new())),
                    1 => {
                        self.skip(count)?;
                        Some(Tag::List(Vec::new()))
                    }
                    2 => {
                        self.skip(count.checked_mul(2)?)?;
                        Some(Tag::List(Vec::new()))
                    }
                    3 | 5 => {
                        self.skip(count.checked_mul(4)?)?;
                        Some(Tag::List(Vec::new()))
                    }
                    4 | 6 => {
                        self.skip(count.checked_mul(8)?)?;
                        Some(Tag::List(Vec::new()))
                    }
                    7 | 11 | 12 => {
                        for _ in 0..count {
                            self.skip_payload(elem_type, depth + 1)?;
                        }
                        Some(Tag::List(Vec::new()))
                    }
                    _ => {
                        let mut items = Vec::with_capacity(count.min(32));
                        for _ in 0..count {
                            let item = self.read_payload(elem_type, depth + 1, skip_scalars)?;
                            if !matches!(item, Tag::End) && !matches!(item, Tag::List(ref l) if l.is_empty()) {
                                items.push(item);
                            }
                        }
                        Some(Tag::List(items))
                    }
                }
            }
            10 => {
                let mut map = HashMap::new();
                loop {
                    let id = self.read_u8()?;
                    if id == 0 {
                        break;
                    }
                    if skip_scalars && matches!(id, 1..=7 | 11 | 12) {
                        self.skip_string()?;
                        self.skip_payload(id, depth + 1)?;
                        continue;
                    }
                    let (ks, ke) = self.read_string_range()?;
                    let val = self.read_payload(id, depth + 1, skip_scalars)?;
                    let skip = matches!(
                        val,
                        Tag::End
                            | Tag::Float
                            | Tag::Double
                            | Tag::ByteArrayLen
                            | Tag::IntArrayLen
                            | Tag::LongArrayLen
                    ) || matches!(val, Tag::List(ref l) if l.is_empty());
                    if !skip {
                        let name = String::from_utf8_lossy(&self.data[ks..ke]).into_owned();
                        map.insert(name, val);
                    }
                }
                Some(Tag::Compound(map))
            }
            11 => {
                let len = self.read_i32()?;
                if len < 0 {
                    return None;
                }
                self.skip((len as usize).checked_mul(4)?)?;
                Some(Tag::IntArrayLen)
            }
            12 => {
                let len = self.read_i32()?;
                if len < 0 {
                    return None;
                }
                self.skip((len as usize).checked_mul(8)?)?;
                Some(Tag::LongArrayLen)
            }
            _ => None,
        }
    }
}

pub fn parse_nbt(data: &[u8]) -> Option<Tag> {
    let mut c = Cursor::new(data);
    let root_id = c.read_u8()?;
    if root_id == 0 {
        return Some(Tag::End);
    }
    let _name = c.skip_string()?;
    c.read_payload(root_id, 0, false)
}

pub fn parse_nbt_strings(data: &[u8]) -> Option<Tag> {
    let mut c = Cursor::new(data);
    let root_id = c.read_u8()?;
    if root_id == 0 {
        return Some(Tag::End);
    }
    let _name = c.skip_string()?;
    c.read_payload(root_id, 0, true)
}

impl Tag {
    pub fn as_compound(&self) -> Option<&HashMap<String, Tag>> {
        match self {
            Tag::Compound(m) => Some(m),
            _ => None,
        }
    }

    pub fn as_list(&self) -> Option<&[Tag]> {
        match self {
            Tag::List(l) => Some(l.as_slice()),
            _ => None,
        }
    }

    pub fn as_str(&self) -> Option<&str> {
        match self {
            Tag::String(s) => Some(s.as_str()),
            _ => None,
        }
    }

    pub fn as_i64(&self) -> Option<i64> {
        match self {
            Tag::Byte(v) => Some(*v as i64),
            Tag::Short(v) => Some(*v as i64),
            Tag::Int(v) => Some(*v as i64),
            Tag::Long(v) => Some(*v),
            _ => None,
        }
    }

    pub fn get(&self, key: &str) -> Option<&Tag> {
        self.as_compound()?.get(key)
    }
}
###__INDEXA_FILE_END:rust/src/nbt.rs
###__INDEXA_FILE_BEGIN:rust/src/scanner.rs
use crate::nbt::{parse_nbt, parse_nbt_strings, Tag};
use flate2::read::{GzDecoder, ZlibDecoder};
use rayon::prelude::*;
use serde::Serialize;
use std::collections::{HashMap, HashSet};
use std::fs::{self, File};
use std::io::{BufReader, Cursor as IoCursor, Read, Seek, SeekFrom};
use std::path::{Path, PathBuf};
use std::sync::atomic::{AtomicUsize, Ordering};
use std::time::{Instant, UNIX_EPOCH};

const MAX_EVIDENCE_PER_MOD: usize = 12;
const MAX_SAMPLES_PER_RECORD: usize = 6;

#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Hash, Serialize)]
#[serde(rename_all = "snake_case")]
pub enum ModBucket {
    Active,
    RequiredDependency,
    HistoricalRemoved,
    Unresolved,
}

impl ModBucket {
    pub fn label(self) -> &'static str {
        match self {
            ModBucket::Active => "Active",
            ModBucket::RequiredDependency => "Required Dependency",
            ModBucket::HistoricalRemoved => "Removed Trace",
            ModBucket::Unresolved => "Unresolved",
        }
    }

    pub fn part_label(self) -> &'static str {
        match self {
            ModBucket::Active => "ACTIVE MODS",
            ModBucket::RequiredDependency => "REQUIRED DEPENDENCIES",
            ModBucket::HistoricalRemoved => "HISTORICAL / REMOVED TRACES",
            ModBucket::Unresolved => "UNRESOLVED NAMESPACES",
        }
    }

    pub fn short_label(self) -> &'static str {
        match self {
            ModBucket::Active => "ACTIVE",
            ModBucket::RequiredDependency => "DEP",
            ModBucket::HistoricalRemoved => "REMOVED",
            ModBucket::Unresolved => "UNRESOLVED",
        }
    }
}

#[derive(Debug, Clone, Serialize)]
pub struct EvidenceRecord {
    pub source: String,
    pub location: String,
    pub hit_count: usize,
    pub samples: Vec<String>,
}

#[derive(Debug, Clone, Serialize)]
pub struct DetectedMod {
    pub id: String,
    pub detected_version: Option<String>,
    pub bucket: ModBucket,
    pub is_client_only: bool,
    pub total_hits: usize,
    pub evidence: Vec<EvidenceRecord>,
}

#[derive(Debug, Clone, Serialize)]
pub struct ScanMetadata {
    pub level_name: String,
    pub folder_name: String,
    pub mc_version: String,
    pub data_version: i64,
    pub loader: String,
    pub dimensions: Vec<String>,
    pub total_mca_files: usize,
    pub total_chunks_scanned: usize,
    pub total_block_entities_scanned: usize,
    pub sibling_folders: Vec<String>,
    pub skipped_binary_caches: Vec<String>,
    pub elapsed_ms: u128,
}

#[derive(Debug, Clone)]
pub struct ScanResult {
    pub metadata: ScanMetadata,
    pub mods: Vec<DetectedMod>,
}

#[derive(Debug, Clone)]
pub struct ScanProgress {
    pub stage: String,
    pub message: String,
    pub files_done: usize,
    pub files_total: usize,
    pub chunks_scanned: usize,
    pub elapsed_ms: u128,
}

#[inline]
fn is_ignored_ns(ns: &str) -> bool {
    matches!(
        ns,
        "minecraft"
            | "vanilla"
            | "realms"
            | "neoforge"
            | "forge"
            | "fabric"
            | "quilt"
            | "fml"
            | "c"
            | "builtin"
            | "mod"
            | "file"
            | "http"
            | "https"
            | "java"
            | "sun"
            | "org"
            | "com"
            | "net"
            | "default"
            | "empty"
            | "none"
            | "unknown"
            | "server"
            | "client"
            | "global"
            | "common"
            | "true"
            | "false"
    )
}

#[inline]
fn is_valid_ns(ns: &str) -> bool {
    if ns.len() < 2 || ns.len() > 64 || is_ignored_ns(ns) {
        return false;
    }
    if ns.starts_with("has_") {
        return false;
    }
    if ns.contains('.')
        && (ns.starts_with("minecraft.")
            || ns.starts_with("java.")
            || ns.starts_with("org.")
            || ns.starts_with("com.")
            || ns.starts_with("net."))
    {
        return false;
    }
    let bytes = ns.as_bytes();
    if !bytes[0].is_ascii_lowercase() {
        return false;
    }
    bytes
        .iter()
        .all(|b| b.is_ascii_lowercase() || b.is_ascii_digit() || matches!(*b, b'_' | b'-' | b'.'))
}

fn is_client_only_mod(id: &str) -> bool {
    matches!(
        id,
        "iris"
            | "oculus"
            | "sodium"
            | "embeddium"
            | "rubidium"
            | "indium"
            | "lithium_client"
            | "entity_texture_features"
            | "entity_model_features"
            | "distanthorizons"
            | "replaymod"
            | "modmenu"
            | "controlling"
            | "appleskin"
            | "mouse_tweaks"
            | "mousetweaks"
            | "xaerominimap"
            | "xaeroworldmap"
            | "journeymap"
    )
}

fn normalize_mod_id(raw: &str) -> Option<String> {
    let low = raw.trim().to_ascii_lowercase();
    let stripped = low
        .strip_prefix("mod:")
        .or_else(|| low.strip_prefix("mod/"))
        .unwrap_or(&low);
    let ns = stripped.split(':').next()?;
    if is_valid_ns(ns) {
        Some(ns.to_string())
    } else {
        None
    }
}

fn normalize_alias_key(id: &str) -> String {
    let mut s = id.trim().to_ascii_lowercase();
    if let Some(stripped) = s.strip_prefix("mr_") {
        s = stripped.to_string();
    }
    // Strip trailing _v<digits>[._<digits>]*
    if let Some(pos) = s.rfind("_v") {
        let suffix = &s[pos + 2..];
        if !suffix.is_empty()
            && suffix.as_bytes()[0].is_ascii_digit()
            && suffix
                .bytes()
                .all(|b| b.is_ascii_digit() || b == b'.' || b == b'_')
        {
            s.truncate(pos);
        }
    }
    s.replace(['-', '_'], "")
}

fn known_namespace_alias(ns: &str) -> Option<&'static str> {
    match ns {
        "nova_structures" | "dungeons_and_taverns" => Some("mr_dungeons_andtaverns"),
        "incendium" => Some("mr_incendium"),
        "nullscape" => Some("mr_nullscape"),
        "terralith" => Some("mr_terralith"),
        "structory" => Some("mr_structory"),
        "tectonic" => Some("mr_tectonic"),
        "geophilic" => Some("mr_geophilic"),
        "ctov" => Some("mr_choice_theorems_overhauled_village"),
        "betterdeserttemples" => Some("yungsbetterdeserttemples"),
        "betterdungeons" => Some("yungsbetterdungeons"),
        "betterstrongholds" => Some("yungsbetterstrongholds"),
        "bettermineshafts" => Some("yungsbettermineshafts"),
        "betterfortresses" => Some("yungsbetterfortresses"),
        "betterjungletemples" => Some("yungsbetterjungletemples"),
        "betteroceanmonuments" => Some("yungsbetteroceanmonuments"),
        "betterwitchhuts" => Some("yungsbetterwitchhuts"),
        "betterendisland" => Some("yungsbetterendisland"),
        "rei" => Some("roughlyenoughitems"),
        "xaerominimap" => Some("xaeros-minimap"),
        "xaeroworldmap" => Some("xaeros-world-map"),
        "distant_horizons" => Some("distanthorizons"),
        "towns_and_towers" => Some("towns-and-towers"),
        _ => None,
    }
}

fn resolve_canonical_alias(id: &str, active_ids: &HashSet<String>) -> String {
    let low = id.to_ascii_lowercase();
    if active_ids.contains(&low) {
        return low;
    }
    if let Some(mapped) = known_namespace_alias(&low) {
        if active_ids.contains(mapped) {
            return mapped.to_string();
        }
        let norm_mapped = normalize_alias_key(mapped);
        for active in active_ids {
            if normalize_alias_key(active) == norm_mapped {
                return active.clone();
            }
        }
        return mapped.to_string();
    }
    let norm = normalize_alias_key(&low);
    for active in active_ids {
        if normalize_alias_key(active) == norm {
            return active.clone();
        }
    }
    low
}

fn should_collapse_bundled_submodule(mod_id: &str, active_ids: &HashSet<String>) -> bool {
    let low = mod_id.to_ascii_lowercase();
    if low.starts_with("fabric_")
        && low != "fabric_api"
        && (active_ids.contains("forgified_fabric_api")
            || active_ids.contains("fabric_api")
            || active_ids.contains("fabric-api"))
    {
        return true;
    }
    if low.starts_with("c2me_") && low != "c2me" && active_ids.contains("c2me") {
        return true;
    }
    false
}

fn known_sibling_mod_id(rel_low: &str) -> Option<(&'static str, &'static str)> {
    let top = rel_low.split('/').next()?;
    match top {
        "computercraft" => Some(("computercraft", "computercraft")),
        "betterdeserttemples" => Some(("betterdeserttemples", "betterdeserttemples")),
        "exposures" => Some(("exposure", "exposures")),
        "baritone" => Some(("baritone", "baritone")),
        "xaeromap.txt" => Some(("xaeroworldmap", "xaeromap.txt")),
        "journeymap" => Some(("journeymap", "journeymap")),
        "ftbquests" => Some(("ftbquests", "ftbquests")),
        "ftbchunks" => Some(("ftbchunks", "ftbchunks")),
        "ae2" => Some(("ae2", "ae2")),
        "compactmachines" => Some(("compactmachines", "compactmachines")),
        _ => None,
    }
}

fn is_map_dat_file(fname_low: &str) -> bool {
    if let Some(mid) = fname_low.strip_prefix("map_").and_then(|s| s.strip_suffix(".dat")) {
        return !mid.is_empty() && mid.bytes().all(|b| b.is_ascii_digit());
    }
    false
}

fn is_world_data_dat(rel_low: &str, fname_low: &str) -> bool {
    if !fname_low.ends_with(".dat") || fname_low.ends_with("_old.dat") || is_map_dat_file(fname_low) {
        return false;
    }
    if rel_low.starts_with("datapacks/") || rel_low.contains("/datapacks/") {
        return false;
    }
    rel_low.starts_with("data/") || rel_low.contains("/data/")
}

fn parse_region_coords(fname: &str) -> Option<(i32, i32)> {
    let inner = fname.strip_prefix("r.")?.strip_suffix(".mca")?;
    let (rx, rz) = inner.split_once('.')?;
    Some((rx.parse::<i32>().ok()?, rz.parse::<i32>().ok()?))
}

fn scan_datapack_zip_bytes(bytes: &[u8], location: &str, collector: &mut Collector) {
    let cur = IoCursor::new(bytes);
    let Ok(mut z) = zip::ZipArchive::new(cur) else {
        return;
    };
    let mut seen_ns = HashSet::new();
    for i in 0..z.len() {
        let Ok(zf) = z.by_index(i) else {
            continue;
        };
        let name = zf.name().replace('\\', "/");
        if let Some(pos) = name.find("data/") {
            let after = &name[pos + 5..];
            if let Some(ns) = after.split('/').next() {
                if let Some(mod_id) = normalize_mod_id(ns) {
                    if seen_ns.insert(mod_id.clone()) {
                        collector.add(mod_id.clone(), "datapacks/", location, format!("{mod_id}:*"));
                    }
                }
            }
        }
    }
}

fn extract_config_mod_id(rel_low: &str, fname_low: &str) -> Option<String> {
    let in_cfg = rel_low.starts_with("serverconfig/")
        || rel_low.starts_with("defaultconfigs/")
        || rel_low.contains("/serverconfig/")
        || rel_low.contains("/defaultconfigs/");
    if !in_cfg || !fname_low.ends_with(".toml") {
        return None;
    }
    let mut base = fname_low.trim_end_matches(".toml");
    // Strip trailing backup index like -1, -2
    if let Some((head, tail)) = base.rsplit_once('-') {
        if !tail.is_empty() && tail.bytes().all(|b| b.is_ascii_digit()) {
            base = head;
        }
    }
    let id_guess = base
        .trim_end_matches("-server")
        .trim_end_matches("-common")
        .trim_end_matches("-client");
    normalize_mod_id(id_guess)
}

/// Fast zero-allocation pre-filter that returns the lowercase namespace slice & rest when valid.
/// Returns `Some((ns_owned, rest_slice))` only for non-ignored mod namespaces.
#[inline]
fn parse_namespaced(text: &str) -> Option<(String, &str)> {
    let trimmed = text.trim();
    let bytes = trimmed.as_bytes();
    if bytes.len() < 5 || bytes.len() > 140 || !bytes.contains(&b':') {
        return None;
    }
    if bytes.iter().any(|&b| b == b' ' || b == b'\\') {
        return None;
    }
    let (ns, rest) = trimmed.split_once(':')?;
    if ns.len() < 2 || ns.len() > 64 || rest.is_empty() {
        return None;
    }
    // Fast-path: Minecraft IDs are almost always already ASCII lowercase.
    if ns.bytes().all(|b| !b.is_ascii_uppercase()) {
        if !is_valid_ns(ns) {
            return None;
        }
        if !rest
            .bytes()
            .all(|b| b.is_ascii_alphanumeric() || matches!(b, b'_' | b'-' | b'/' | b'.'))
        {
            return None;
        }
        return Some((ns.to_string(), rest));
    }
    let ns_low = ns.to_ascii_lowercase();
    if !is_valid_ns(&ns_low) {
        return None;
    }
    if !rest
        .bytes()
        .all(|b| b.is_ascii_alphanumeric() || matches!(b, b'_' | b'-' | b'/' | b'.'))
    {
        return None;
    }
    Some((ns_low, rest))
}

#[inline]
fn format_sample(ns: &str, rest: &str) -> String {
    if rest.bytes().all(|b| !b.is_ascii_uppercase()) {
        let mut s = String::with_capacity(ns.len() + 1 + rest.len());
        s.push_str(ns);
        s.push(':');
        s.push_str(rest);
        s
    } else {
        format!("{ns}:{}", rest.to_ascii_lowercase())
    }
}

/// Lightweight per-`.mca` collector: zero `location` String and zero inner `HashMap` allocations inside chunk loops.
#[derive(Default)]
struct FileCollector {
    hits: HashMap<String, Vec<(&'static str, usize, Vec<String>)>>,
}

impl FileCollector {
    #[inline]
    fn add_parsed(&mut self, ns: String, rest: &str, source: &'static str) {
        let sample = format_sample(&ns, rest);
        let list = self.hits.entry(ns).or_default();
        if let Some((_, count, samples)) = list.iter_mut().find(|(src, _, _)| *src == source) {
            *count += 1;
            if samples.len() < MAX_SAMPLES_PER_RECORD && !samples.contains(&sample) {
                samples.push(sample);
            }
        } else {
            list.push((source, 1, vec![sample]));
        }
    }

    #[inline]
    fn add_text(&mut self, text: &str, source: &'static str) {
        if let Some((ns, rest)) = parse_namespaced(text) {
            self.add_parsed(ns, rest, source);
        } else if text.contains(':') && text.len() <= 32_768 {
            self.add_embedded(text, source);
        }
    }

    /// Scans embedded JSON / SNBT / command strings (e.g. `give @p modid:sword` or `{"id":"modid:foo"}`).
    fn add_embedded(&mut self, text: &str, source: &'static str) {
        let bytes = text.as_bytes();
        let mut i = 0;
        while i < bytes.len() {
            if bytes[i] == b':' && i >= 2 && i + 1 < bytes.len() {
                // Skip URL schemes like http://, https://, file://
                if bytes[i + 1] == b'/' && i + 2 < bytes.len() && bytes[i + 2] == b'/' {
                    i += 3;
                    continue;
                }
                let mut start = i;
                while start > 0 {
                    let b = bytes[start - 1];
                    if b.is_ascii_lowercase()
                        || b.is_ascii_digit()
                        || matches!(b, b'_' | b'-' | b'.')
                    {
                        start -= 1;
                    } else {
                        break;
                    }
                }
                let mut end = i + 1;
                while end < bytes.len() {
                    let b = bytes[end];
                    if b.is_ascii_lowercase()
                        || b.is_ascii_digit()
                        || matches!(b, b'_' | b'-' | b'/' | b'.')
                    {
                        end += 1;
                    } else {
                        break;
                    }
                }
                if start < i && end > i + 1 {
                    let ns_len = i - start;
                    let rest_len = end - (i + 1);
                    if (2..=64).contains(&ns_len) && rest_len <= 128 {
                        if let (Ok(ns), Ok(rest)) = (
                            std::str::from_utf8(&bytes[start..i]),
                            std::str::from_utf8(&bytes[i + 1..end]),
                        ) {
                            if is_valid_ns(ns) {
                                self.add_parsed(ns.to_string(), rest, source);
                            }
                        }
                    }
                }
                i = end;
                continue;
            }
            i += 1;
        }
    }
}

/// Bounded-memory collector: tracks exact `total_hits` per mod while retaining only top `MAX_EVIDENCE_PER_MOD` records.
#[derive(Default)]
struct Collector {
    versions: HashMap<String, String>,
    active_ids: HashSet<String>,
    total_hits: HashMap<String, usize>,
    evidence: HashMap<String, Vec<EvidenceRecord>>,
}

impl Collector {
    fn add_record(&mut self, mod_id: String, rec: EvidenceRecord) {
        *self.total_hits.entry(mod_id.clone()).or_insert(0) += rec.hit_count;
        let list = self.evidence.entry(mod_id).or_default();
        if let Some(existing) = list
            .iter_mut()
            .find(|e| e.source == rec.source && e.location == rec.location)
        {
            existing.hit_count += rec.hit_count;
            for s in rec.samples {
                if existing.samples.len() < MAX_SAMPLES_PER_RECORD && !existing.samples.contains(&s)
                {
                    existing.samples.push(s);
                }
            }
        } else {
            list.push(rec);
        }
        Self::prune(list);
    }

    fn add(&mut self, mod_id: String, source: &'static str, location: &str, sample: String) {
        self.add_record(
            mod_id,
            EvidenceRecord {
                source: source.to_string(),
                location: location.to_string(),
                hit_count: 1,
                samples: vec![sample],
            },
        );
    }

    fn merge_file(&mut self, file: FileCollector, location: &str) {
        for (mod_id, sources) in file.hits {
            for (source, hits, samples) in sources {
                self.add_record(
                    mod_id.clone(),
                    EvidenceRecord {
                        source: source.to_string(),
                        location: location.to_string(),
                        hit_count: hits,
                        samples,
                    },
                );
            }
        }
    }

    fn merge(&mut self, other: Collector) {
        for (k, v) in other.versions {
            self.versions.entry(k).or_insert(v);
        }
        self.active_ids.extend(other.active_ids);
        for (k, h) in other.total_hits {
            *self.total_hits.entry(k).or_insert(0) += h;
        }
        for (mod_id, other_list) in other.evidence {
            let list = self.evidence.entry(mod_id).or_default();
            for rec in other_list {
                if let Some(existing) = list
                    .iter_mut()
                    .find(|e| e.source == rec.source && e.location == rec.location)
                {
                    existing.hit_count += rec.hit_count;
                    for s in rec.samples {
                        if existing.samples.len() < MAX_SAMPLES_PER_RECORD
                            && !existing.samples.contains(&s)
                        {
                            existing.samples.push(s);
                        }
                    }
                } else {
                    list.push(rec);
                }
            }
            Self::prune(list);
        }
    }

    #[inline]
    fn prune(list: &mut Vec<EvidenceRecord>) {
        if list.len() > MAX_EVIDENCE_PER_MOD * 2 {
            list.sort_by(|a, b| b.hit_count.cmp(&a.hit_count));
            list.truncate(MAX_EVIDENCE_PER_MOD);
        }
    }
}

fn collect_nbt_hits_file(tag: &Tag, source: &'static str, out: &mut FileCollector) {
    match tag {
        Tag::String(s) => out.add_text(s, source),
        Tag::List(items) => {
            for item in items {
                collect_nbt_hits_file(item, source, out);
            }
        }
        Tag::Compound(map) => {
            for (k, v) in map {
                out.add_text(k, source);
                collect_nbt_hits_file(v, source, out);
            }
        }
        _ => {}
    }
}

fn collect_nbt_hits(tag: &Tag, source: &'static str, location: &str, out: &mut Collector) {
    let mut fc = FileCollector::default();
    collect_nbt_hits_file(tag, source, &mut fc);
    out.merge_file(fc, location);
}

fn parse_level_dat(bytes: &[u8], collector: &mut Collector, meta: &mut ScanMetadata) {
    let mut raw = Vec::new();
    let decoded = if bytes.starts_with(&[0x1f, 0x8b]) {
        GzDecoder::new(bytes).read_to_end(&mut raw).ok().map(|_| raw.as_slice())
    } else {
        Some(bytes)
    };
    let Some(nbt_bytes) = decoded else {
        return;
    };
    let Some(root) = parse_nbt(nbt_bytes) else {
        return;
    };

    if let Some(data) = root.get("Data") {
        if let Some(name) = data.get("LevelName").and_then(Tag::as_str) {
            meta.level_name = name.to_string();
        }
        if let Some(dv) = data.get("DataVersion").and_then(Tag::as_i64) {
            meta.data_version = dv;
        }
        if let Some(ver) = data.get("Version").and_then(|v| v.get("Name")).and_then(Tag::as_str) {
            meta.mc_version = ver.to_string();
        }
        if let Some(brands) = data.get("ServerBrands").and_then(Tag::as_list) {
            for b in brands {
                if let Some(s) = b.as_str() {
                    let low = s.to_ascii_lowercase();
                    if low.contains("neoforge") {
                        meta.loader = "neoforge".into();
                    } else if low.contains("forge") {
                        meta.loader = "forge".into();
                    } else if low.contains("quilt") {
                        meta.loader = "quilt".into();
                    } else if low.contains("fabric") {
                        meta.loader = "fabric".into();
                    } else if low.contains("vanilla") && meta.loader == "unknown" {
                        meta.loader = "vanilla".into();
                    }
                }
            }
        }
        if let Some(dp) = data.get("DataPacks") {
            if let Some(packs) = dp.get("Enabled").and_then(Tag::as_list) {
                for p in packs {
                    if let Some(s) = p.as_str() {
                        if let Some(id) = normalize_mod_id(s) {
                            collector.active_ids.insert(id.clone());
                            collector.add(id, "level.dat datapacks", "level.dat (DataPacks)", s.to_string());
                        }
                    }
                }
            }
            if let Some(packs) = dp.get("Disabled").and_then(Tag::as_list) {
                for p in packs {
                    if let Some(s) = p.as_str() {
                        let low = s.to_ascii_lowercase();
                        if low.starts_with("mod:") || low.starts_with("mod/") {
                            if let Some(id) = normalize_mod_id(s) {
                                collector.add(
                                    id,
                                    "level.dat datapacks (disabled)",
                                    "level.dat (DataPacks.Disabled)",
                                    s.to_string(),
                                );
                            }
                        }
                    }
                }
            }
        }
        if let Some(wgs) = data.get("WorldGenSettings") {
            collect_nbt_hits(wgs, "level.dat worldgen", "level.dat (WorldGenSettings)", collector);
            if let Some(dims) = wgs.get("dimensions").and_then(Tag::as_compound) {
                for dim_key in dims.keys() {
                    if !meta.dimensions.contains(dim_key) {
                        meta.dimensions.push(dim_key.clone());
                    }
                }
            }
        }
        if let Some(rules) = data.get("GameRules").and_then(Tag::as_compound) {
            for k in rules.keys() {
                if let Some((ns, rest)) = parse_namespaced(k) {
                    let sample = format_sample(&ns, rest);
                    collector.add(ns, "level.dat gamerules", "level.dat (GameRules)", sample);
                }
            }
        }
    }

    let fml_tag = root
        .get("fml")
        .or_else(|| root.get("FML"))
        .or_else(|| {
            root.get("Data")
                .and_then(|d| d.get("fml").or_else(|| d.get("FML")))
        });
    if let Some(fml) = fml_tag {
        if let Some(list) = fml
            .get("LoadingModList")
            .or_else(|| fml.get("ModList"))
            .and_then(Tag::as_list)
        {
            if !list.is_empty() && (meta.loader == "unknown" || meta.loader == "vanilla") {
                meta.loader = "forge".into();
            }
            for item in list {
                let id = item
                    .get("ModId")
                    .or_else(|| item.get("modId"))
                    .and_then(Tag::as_str);
                let ver = item
                    .get("ModVersion")
                    .or_else(|| item.get("modVersion"))
                    .and_then(Tag::as_str);
                if let Some(raw_id) = id {
                    if let Some(mod_id) = normalize_mod_id(raw_id) {
                        let sample = match ver {
                            Some(v) if !v.is_empty() => {
                                collector.versions.insert(mod_id.clone(), v.to_string());
                                format!("{mod_id}@{v}")
                            }
                            _ => mod_id.clone(),
                        };
                        collector.active_ids.insert(mod_id.clone());
                        collector.add(mod_id, "level.dat mod list", "level.dat (fml.LoadingModList)", sample);
                    }
                }
            }
        }
        // Older Forge 1.13-1.19 saves record every registered block/item/entity/biome/fluid in fml.Registries.
        if let Some(registries) = fml.get("Registries").and_then(Tag::as_compound) {
            for reg_val in registries.values() {
                for list_key in ["ids", "aliases"] {
                    if let Some(entries) = reg_val.get(list_key).and_then(Tag::as_list) {
                        for entry in entries {
                            if let Some(k) = entry.get("K").and_then(Tag::as_str) {
                                if let Some((ns, rest)) = parse_namespaced(k) {
                                    let sample = format_sample(&ns, rest);
                                    collector.add(
                                        ns,
                                        "level.dat registries",
                                        "level.dat (fml.Registries)",
                                        sample,
                                    );
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

fn scan_json_keys(text: &str, source: &'static str, location: &str, out: &mut Collector) {
    let mut fc = FileCollector::default();
    let bytes = text.as_bytes();
    let mut i = 0;
    while i < bytes.len() {
        if bytes[i] == b'"' {
            let start = i + 1;
            i += 1;
            while i < bytes.len() && bytes[i] != b'"' {
                if bytes[i] == b'\\' {
                    i += 1;
                }
                i += 1;
            }
            if i <= bytes.len() && start < i {
                if let Ok(s) = std::str::from_utf8(&bytes[start..i]) {
                    fc.add_text(s, source);
                }
            }
        }
        i += 1;
    }
    out.merge_file(fc, location);
}

/// Minimal zero-dependency decoder for Minecraft 1.20.5+ LZ4BlockInputStream (compression type 4).
fn decode_lz4_block_stream(data: &[u8], out: &mut Vec<u8>) -> bool {
    const MAGIC: &[u8; 8] = b"LZ4Block";
    let mut pos = 0;
    while pos < data.len() {
        if pos + 21 > data.len() || &data[pos..pos + 8] != MAGIC {
            return false;
        }
        let token = data[pos + 8];
        let method = token & 0xf0;
        let comp_len = u32::from_le_bytes([
            data[pos + 9],
            data[pos + 10],
            data[pos + 11],
            data[pos + 12],
        ]) as usize;
        let decomp_len = u32::from_le_bytes([
            data[pos + 13],
            data[pos + 14],
            data[pos + 15],
            data[pos + 16],
        ]) as usize;
        pos += 21; // skip magic(8) + token(1) + comp_len(4) + decomp_len(4) + checksum(4)
        if comp_len == 0 && decomp_len == 0 {
            return true; // end-of-stream block
        }
        if pos + comp_len > data.len() || decomp_len > 32 * 1024 * 1024 {
            return false;
        }
        let src = &data[pos..pos + comp_len];
        pos += comp_len;
        if method == 0x10 {
            if src.len() != decomp_len {
                return false;
            }
            out.extend_from_slice(src);
        } else if method == 0x20 {
            let block_start = out.len();
            let mut sp = 0;
            while sp < src.len() {
                let b = src[sp];
                sp += 1;
                let mut lit_len = (b >> 4) as usize;
                if lit_len == 15 {
                    loop {
                        if sp >= src.len() {
                            return false;
                        }
                        let add = src[sp] as usize;
                        sp += 1;
                        lit_len += add;
                        if add != 255 {
                            break;
                        }
                    }
                }
                if sp + lit_len > src.len() {
                    return false;
                }
                out.extend_from_slice(&src[sp..sp + lit_len]);
                sp += lit_len;
                if sp >= src.len() {
                    break;
                }
                if sp + 2 > src.len() {
                    return false;
                }
                let offset = u16::from_le_bytes([src[sp], src[sp + 1]]) as usize;
                sp += 2;
                if offset == 0 || offset > out.len() - block_start {
                    return false;
                }
                let mut match_len = (b & 0x0f) as usize;
                if match_len == 15 {
                    loop {
                        if sp >= src.len() {
                            return false;
                        }
                        let add = src[sp] as usize;
                        sp += 1;
                        match_len += add;
                        if add != 255 {
                            break;
                        }
                    }
                }
                match_len += 4;
                for _ in 0..match_len {
                    let idx = out.len() - offset;
                    let byte = out[idx];
                    out.push(byte);
                }
            }
            if out.len() - block_start != decomp_len {
                return false;
            }
        } else {
            return false;
        }
    }
    !out.is_empty()
}

fn decode_chunk_payload(comp_type: u8, data: &[u8], out: &mut Vec<u8>) -> bool {
    out.clear();
    match comp_type {
        1 => GzDecoder::new(data).read_to_end(out).is_ok(),
        2 => ZlibDecoder::new(data).read_to_end(out).is_ok(),
        3 => {
            out.extend_from_slice(data);
            true
        }
        4 => decode_lz4_block_stream(data, out),
        _ => false,
    }
}

fn scan_mca_reader<R: Read + Seek>(
    reader: &mut R,
    region_coords: Option<(i32, i32)>,
    read_external: Option<&dyn Fn(i32, i32) -> Option<Vec<u8>>>,
    chunks_counter: &AtomicUsize,
    be_counter: &AtomicUsize,
) -> FileCollector {
    let mut out = FileCollector::default();
    let mut header = [0u8; 4096];
    if reader.read_exact(&mut header).is_err() {
        return out;
    }

    // Sort active chunk entries by sector_offset ascending for sequential disk reads.
    let mut offsets: Vec<(u64, usize)> = Vec::with_capacity(256);
    for i in 0..1024 {
        let entry = u32::from_be_bytes([
            header[i * 4],
            header[i * 4 + 1],
            header[i * 4 + 2],
            header[i * 4 + 3],
        ]);
        let sector_offset = (entry >> 8) as u64;
        let sector_count = entry & 0xff;
        if sector_offset != 0 && sector_count != 0 {
            offsets.push((sector_offset * 4096, i));
        }
    }
    offsets.sort_unstable_by_key(|&(off, _)| off);

    let mut comp_buf = Vec::with_capacity(16 * 1024);
    let mut raw_buf = Vec::with_capacity(64 * 1024);
    let mut len_hdr = [0u8; 5];
    let mut local_chunks = 0usize;
    let mut local_bes = 0usize;

    for (byte_offset, chunk_idx) in offsets {
        if reader.seek(SeekFrom::Start(byte_offset)).is_err() {
            continue;
        }
        if reader.read_exact(&mut len_hdr).is_err() {
            continue;
        }
        let len = u32::from_be_bytes([len_hdr[0], len_hdr[1], len_hdr[2], len_hdr[3]]) as usize;
        let comp_flag = len_hdr[4];
        let is_external = (comp_flag & 0x80) != 0;
        let comp_type = comp_flag & 0x7f;

        let ok = if is_external {
            if let (Some((rx, rz)), Some(fetcher)) = (region_coords, read_external) {
                let cx = rx * 32 + (chunk_idx as i32 & 31);
                let cz = rz * 32 + (chunk_idx as i32 >> 5);
                if let Some(ext_bytes) = fetcher(cx, cz) {
                    decode_chunk_payload(comp_type, &ext_bytes, &mut raw_buf)
                } else {
                    false
                }
            } else {
                false
            }
        } else {
            if len <= 1 || len > 16 * 1024 * 1024 {
                continue;
            }
            comp_buf.resize(len - 1, 0);
            if reader.read_exact(&mut comp_buf).is_err() {
                continue;
            }
            decode_chunk_payload(comp_type, &comp_buf, &mut raw_buf)
        };
        if !ok {
            continue;
        }
        local_chunks += 1;
        if let Some(root) = parse_nbt_strings(&raw_buf) {
            // 1.13-1.17 Anvil chunks wrap chunk data inside `Level`; 1.18+ places fields at root.
            let level = root.get("Level").unwrap_or(&root);
            // Chunk-level mod attachments / capabilities (NeoForge, Forge, Cardinal Components, Fabric)
            for att_key in [
                "neoforge:attachments",
                "ForgeCaps",
                "cardinal_components",
                "fabric:attachments",
            ] {
                if let Some(att) = level.get(att_key) {
                    collect_nbt_hits_file(att, "chunk attachments", &mut out);
                }
                if root.get("Level").is_some() {
                    if let Some(att) = root.get(att_key) {
                        collect_nbt_hits_file(att, "chunk attachments", &mut out);
                    }
                }
            }
            if let Some(bes) = level
                .get("block_entities")
                .or_else(|| level.get("TileEntities"))
                .and_then(Tag::as_list)
            {
                local_bes += bes.len();
                for be in bes {
                    collect_nbt_hits_file(be, "container NBT", &mut out);
                }
            }
            if let Some(sections) = level
                .get("sections")
                .or_else(|| level.get("Sections"))
                .and_then(Tag::as_list)
            {
                for sec in sections {
                    if let Some(pal) = sec
                        .get("block_states")
                        .and_then(|b| b.get("palette"))
                        .or_else(|| sec.get("Palette"))
                        .and_then(Tag::as_list)
                    {
                        for p in pal {
                            if let Some(name) = p.get("Name").and_then(Tag::as_str) {
                                out.add_text(name, "block palette");
                            }
                        }
                    }
                    if let Some(bpal) = sec
                        .get("biomes")
                        .and_then(|b| b.get("palette"))
                        .and_then(Tag::as_list)
                    {
                        for p in bpal {
                            if let Some(name) = p.as_str() {
                                out.add_text(name, "biome palette");
                            }
                        }
                    }
                }
            } else if let Some(poi_secs) = level
                .get("Sections")
                .or_else(|| level.get("sections"))
                .and_then(Tag::as_compound)
            {
                for sec in poi_secs.values() {
                    if let Some(records) = sec.get("Records").and_then(Tag::as_list) {
                        for rec in records {
                            if let Some(t) = rec.get("type").and_then(Tag::as_str) {
                                out.add_text(t, "poi/");
                            }
                        }
                    }
                }
            }
            if let Some(ents) = level.get("Entities").and_then(Tag::as_list) {
                for e in ents {
                    collect_nbt_hits_file(e, "entities/", &mut out);
                }
            }
            if let Some(structures) = level
                .get("structures")
                .or_else(|| level.get("Structures"))
            {
                if let Some(starts) = structures
                    .get("starts")
                    .or_else(|| structures.get("Starts"))
                {
                    collect_nbt_hits_file(starts, "structures", &mut out);
                }
                if let Some(refs) = structures
                    .get("references")
                    .or_else(|| structures.get("References"))
                {
                    collect_nbt_hits_file(refs, "structures", &mut out);
                }
            }
            for tick_key in ["block_ticks", "TileTicks", "fluid_ticks", "LiquidTicks"] {
                if let Some(ticks) = level.get(tick_key).and_then(Tag::as_list) {
                    for t in ticks {
                        if let Some(id) = t.get("i").and_then(Tag::as_str) {
                            out.add_text(id, "scheduled ticks");
                        }
                    }
                }
            }
        }
    }
    if local_chunks > 0 {
        chunks_counter.fetch_add(local_chunks, Ordering::Relaxed);
    }
    if local_bes > 0 {
        be_counter.fetch_add(local_bes, Ordering::Relaxed);
    }
    out
}

fn collect_files(dir: &Path, out: &mut Vec<PathBuf>) {
    let Ok(entries) = fs::read_dir(dir) else {
        return;
    };
    for entry in entries.flatten() {
        let path = entry.path();
        let name = entry.file_name().to_string_lossy().to_string();
        if path.is_dir() {
            if matches!(name.as_str(), "logs" | "crash-reports" | "backups" | "screenshots") {
                continue;
            }
            collect_files(&path, out);
        } else if path.is_file() {
            out.push(path);
        }
    }
}

fn finalize_result(collector: Collector, mut meta: ScanMetadata, started: Instant) -> ScanResult {
    meta.elapsed_ms = started.elapsed().as_millis();
    meta.dimensions.sort();
    meta.dimensions.dedup();
    if meta.dimensions.is_empty() {
        meta.dimensions.push("minecraft:overworld".into());
    }
    meta.sibling_folders.sort();
    meta.sibling_folders.dedup();
    meta.skipped_binary_caches.sort();
    meta.skipped_binary_caches.dedup();

    let has_active_list = !collector.active_ids.is_empty();
    let active_ids = collector.active_ids;

    // Merge namespace aliases (e.g. nova_structures -> mr_dungeons_andtaverns) after active_ids is complete
    // and collapse bundled sub-modules (fabric_* / c2me_*).
    let mut merged_hits: HashMap<String, usize> = HashMap::new();
    let mut merged_versions: HashMap<String, String> = collector.versions;
    let mut merged_evidence: HashMap<String, Vec<EvidenceRecord>> = HashMap::new();

    for (raw_id, ev_list) in collector.evidence {
        let canonical = resolve_canonical_alias(&raw_id, &active_ids);
        if should_collapse_bundled_submodule(&canonical, &active_ids) {
            continue;
        }
        let raw_total = collector
            .total_hits
            .get(&raw_id)
            .copied()
            .unwrap_or_else(|| ev_list.iter().map(|e| e.hit_count).sum());
        *merged_hits.entry(canonical.clone()).or_insert(0) += raw_total;
        if !merged_versions.contains_key(&canonical) {
            if let Some(v) = merged_versions.get(&raw_id).cloned() {
                merged_versions.insert(canonical.clone(), v);
            }
        }
        let target = merged_evidence.entry(canonical).or_default();
        for rec in ev_list {
            if let Some(existing) = target
                .iter_mut()
                .find(|e| e.source == rec.source && e.location == rec.location)
            {
                existing.hit_count += rec.hit_count;
                for s in rec.samples {
                    if existing.samples.len() < MAX_SAMPLES_PER_RECORD
                        && !existing.samples.contains(&s)
                    {
                        existing.samples.push(s);
                    }
                }
            } else {
                target.push(rec);
            }
        }
    }

    let mut mods: Vec<DetectedMod> = merged_evidence
        .into_iter()
        .map(|(id, mut evidence)| {
            evidence.sort_by(|a, b| b.hit_count.cmp(&a.hit_count));
            evidence.truncate(MAX_EVIDENCE_PER_MOD);
            evidence.shrink_to_fit();
            let total_hits = merged_hits
                .get(&id)
                .copied()
                .unwrap_or_else(|| evidence.iter().map(|e| e.hit_count).sum());
            let bucket = if has_active_list {
                if active_ids.contains(&id) {
                    ModBucket::Active
                } else {
                    ModBucket::HistoricalRemoved
                }
            } else {
                ModBucket::Active
            };
            DetectedMod {
                detected_version: merged_versions.get(&id).cloned(),
                is_client_only: is_client_only_mod(&id),
                id,
                bucket,
                total_hits,
                evidence,
            }
        })
        .collect();
    mods.sort_by(|a, b| {
        a.bucket
            .cmp(&b.bucket)
            .then_with(|| b.total_hits.cmp(&a.total_hits))
            .then_with(|| a.id.cmp(&b.id))
    });
    mods.shrink_to_fit();
    meta.dimensions.shrink_to_fit();
    meta.sibling_folders.shrink_to_fit();
    meta.skipped_binary_caches.shrink_to_fit();
    ScanResult { metadata: meta, mods }
}

pub fn scan_path(
    path: &Path,
    on_progress: &(dyn Fn(ScanProgress) + Sync),
) -> Result<ScanResult, String> {
    if path.is_file() {
        let is_zip = path
            .extension()
            .and_then(|e| e.to_str())
            .map(|e| e.eq_ignore_ascii_case("zip"))
            .unwrap_or(false);
        if is_zip {
            return scan_zip(path, on_progress);
        }
        return Err("Selected file is not a .zip archive.".into());
    }
    if !path.is_dir() {
        return Err("Selected path does not exist.".into());
    }

    let started = Instant::now();
    let mut files = Vec::new();
    collect_files(path, &mut files);

    let folder_name = path
        .file_name()
        .and_then(|s| s.to_str())
        .unwrap_or("")
        .to_string();

    let mut meta = ScanMetadata {
        level_name: if folder_name.is_empty() {
            "Minecraft World".into()
        } else {
            folder_name.clone()
        },
        folder_name,
        mc_version: "Unknown".into(),
        data_version: 0,
        loader: "unknown".into(),
        dimensions: Vec::new(),
        total_mca_files: 0,
        total_chunks_scanned: 0,
        total_block_entities_scanned: 0,
        sibling_folders: Vec::new(),
        skipped_binary_caches: Vec::new(),
        elapsed_ms: 0,
    };

    if let Ok(entries) = fs::read_dir(path) {
        for entry in entries.flatten() {
            let name = entry.file_name().to_string_lossy().to_string();
            let low = name.to_ascii_lowercase();
            if entry.path().is_dir()
                && !matches!(
                    low.as_str(),
                    "advancements"
                        | "data"
                        | "datapacks"
                        | "dimensions"
                        | "dim-1"
                        | "dim1"
                        | "entities"
                        | "playerdata"
                        | "poi"
                        | "region"
                        | "serverconfig"
                        | "stats"
                )
            {
                meta.sibling_folders.push(name);
            }
        }
    }

    let mut collector = Collector::default();
    let mut mca_files = Vec::new();
    let total_files = files.len();

    on_progress(ScanProgress {
        stage: "metadata".into(),
        message: "Reading level.dat, data/*.dat, and JSON metadata...".into(),
        files_done: 0,
        files_total: total_files,
        chunks_scanned: 0,
        elapsed_ms: started.elapsed().as_millis(),
    });

    for fp in &files {
        let rel = fp
            .strip_prefix(path)
            .unwrap_or(fp)
            .to_string_lossy()
            .replace('\\', "/");
        let low = rel.to_ascii_lowercase();
        let fname = fp.file_name().and_then(|s| s.to_str()).unwrap_or("");
        if low.ends_with(".sqlite") || low.ends_with(".sqlite-wal") || low.ends_with(".sqlite-shm") {
            meta.skipped_binary_caches.push(fname.to_string());
            continue;
        }
        if let Some((mod_id, label)) = known_sibling_mod_id(&low) {
            collector.add(mod_id.to_string(), "sibling folder", label, rel.clone());
        }
        if let Some(after) = low.strip_prefix("dimensions/") {
            let mut parts = after.split('/');
            if let (Some(ns), Some(dim)) = (parts.next(), parts.next()) {
                if !ns.is_empty() && !dim.is_empty() {
                    let dim_id = format!("{ns}:{dim}");
                    if !meta.dimensions.contains(&dim_id) {
                        meta.dimensions.push(dim_id.clone());
                    }
                    if let Some(mod_id) = normalize_mod_id(ns) {
                        collector.add(mod_id, "dimensions/", &format!("dimensions/{ns}/{dim}/"), dim_id);
                    }
                }
            }
        }
        if low == "level.dat" {
            if let Ok(bytes) = fs::read(fp) {
                parse_level_dat(&bytes, &mut collector, &mut meta);
            }
        } else if low.ends_with(".mca") {
            mca_files.push((fp.clone(), rel));
        } else if is_world_data_dat(&low, &fname.to_ascii_lowercase())
            || (low.ends_with(".dat") && !low.ends_with("_old.dat") && low.starts_with("playerdata/"))
        {
            if let Ok(bytes) = fs::read(fp) {
                let mut raw = Vec::new();
                let nbt_bytes = if bytes.starts_with(&[0x1f, 0x8b]) {
                    GzDecoder::new(&bytes[..]).read_to_end(&mut raw).ok().map(|_| raw.as_slice())
                } else {
                    Some(bytes.as_slice())
                };
                if let Some(nb) = nbt_bytes {
                    if let Some(tag) = parse_nbt_strings(nb) {
                        let src = if low.starts_with("playerdata/") {
                            "playerdata/"
                        } else {
                            "data/*.dat"
                        };
                        collect_nbt_hits(&tag, src, &rel, &mut collector);
                    }
                }
            }
        } else if low.ends_with(".json") && (low.starts_with("advancements/") || low.starts_with("stats/")) {
            if let Ok(text) = fs::read_to_string(fp) {
                let src = if low.starts_with("advancements/") {
                    "advancements/"
                } else {
                    "stats/"
                };
                scan_json_keys(&text, src, &rel, &mut collector);
            }
        } else if low.starts_with("datapacks/") {
            if low.ends_with(".zip") {
                if let Ok(bytes) = fs::read(fp) {
                    scan_datapack_zip_bytes(&bytes, &rel, &mut collector);
                }
            } else if let Some(pos) = low.find("/data/") {
                if let Some(ns) = low[pos + 6..].split('/').next() {
                    if let Some(mod_id) = normalize_mod_id(ns) {
                        collector.add(mod_id, "datapacks/", &rel, rel.clone());
                    }
                }
            }
        } else if let Some(mod_id) = extract_config_mod_id(&low, &fname.to_ascii_lowercase()) {
            collector.add(mod_id.clone(), "serverconfig/", &rel, mod_id);
        } else if known_sibling_mod_id(&low).is_some() {
            let fname_low = fname.to_ascii_lowercase();
            if fname_low.ends_with(".nbt") {
                if let Ok(bytes) = fs::read(fp) {
                    let mut raw = Vec::new();
                    let nbt_bytes = if bytes.starts_with(&[0x1f, 0x8b]) {
                        GzDecoder::new(&bytes[..])
                            .read_to_end(&mut raw)
                            .ok()
                            .map(|_| raw.as_slice())
                    } else {
                        Some(bytes.as_slice())
                    };
                    if let Some(nb) = nbt_bytes {
                        if let Some(tag) = parse_nbt_strings(nb) {
                            collect_nbt_hits(&tag, "mod folder NBT", &rel, &mut collector);
                        }
                    }
                }
            } else if matches!(
                Path::new(&fname_low).extension().and_then(|e| e.to_str()),
                Some("snbt" | "json" | "toml" | "lua")
            ) {
                if let Ok(meta_f) = fs::metadata(fp) {
                    if meta_f.len() <= 4 * 1024 * 1024 {
                        if let Ok(text) = fs::read_to_string(fp) {
                            let mut fc = FileCollector::default();
                            fc.add_embedded(&text, "mod folder data");
                            collector.merge_file(fc, &rel);
                        }
                    }
                }
            }
        }
    }
    drop(files);

    meta.total_mca_files = mca_files.len();
    let chunks_counter = AtomicUsize::new(0);
    let be_counter = AtomicUsize::new(0);
    let done_counter = AtomicUsize::new(0);
    let mca_total = mca_files.len();

    // Scoped thread pool is dropped right after scan so worker stacks & per-thread heap pages are reclaimed immediately.
    let threads = std::thread::available_parallelism()
        .map(|n| n.get())
        .unwrap_or(4)
        .clamp(2, 6);
    let merged_mca = if let Ok(pool) = rayon::ThreadPoolBuilder::new().num_threads(threads).build() {
        pool.install(|| {
            mca_files
                .par_iter()
                .fold(Collector::default, |mut acc, (fp, rel)| {
                    if let Ok(file) = File::open(fp) {
                        let mut reader = BufReader::with_capacity(64 * 1024, file);
                        let coords = fp
                            .file_name()
                            .and_then(|s| s.to_str())
                            .and_then(parse_region_coords);
                        let parent = fp.parent();
                        let ext_fetcher = |cx: i32, cz: i32| -> Option<Vec<u8>> {
                            let dir = parent?;
                            fs::read(dir.join(format!("c.{cx}.{cz}.mcc"))).ok()
                        };
                        let fc = scan_mca_reader(
                            &mut reader,
                            coords,
                            Some(&ext_fetcher),
                            &chunks_counter,
                            &be_counter,
                        );
                        acc.merge_file(fc, rel);
                    }
                    let done = done_counter.fetch_add(1, Ordering::Relaxed) + 1;
                    if done % 6 == 0 || done == mca_total {
                        on_progress(ScanProgress {
                            stage: "deep_mca".into(),
                            message: format!("Scanning Anvil chunks ({done}/{mca_total})..."),
                            files_done: done,
                            files_total: mca_total,
                            chunks_scanned: chunks_counter.load(Ordering::Relaxed),
                            elapsed_ms: started.elapsed().as_millis(),
                        });
                    }
                    acc
                })
                .reduce(Collector::default, |mut a, b| {
                    a.merge(b);
                    a
                })
        })
    } else {
        let mut acc = Collector::default();
        for (fp, rel) in &mca_files {
            if let Ok(file) = File::open(fp) {
                let mut reader = BufReader::with_capacity(64 * 1024, file);
                let coords = fp
                    .file_name()
                    .and_then(|s| s.to_str())
                    .and_then(parse_region_coords);
                let parent = fp.parent();
                let ext_fetcher = |cx: i32, cz: i32| -> Option<Vec<u8>> {
                    let dir = parent?;
                    fs::read(dir.join(format!("c.{cx}.{cz}.mcc"))).ok()
                };
                let fc = scan_mca_reader(
                    &mut reader,
                    coords,
                    Some(&ext_fetcher),
                    &chunks_counter,
                    &be_counter,
                );
                acc.merge_file(fc, rel);
            }
            let done = done_counter.fetch_add(1, Ordering::Relaxed) + 1;
            if done % 6 == 0 || done == mca_total {
                on_progress(ScanProgress {
                    stage: "deep_mca".into(),
                    message: format!("Scanning Anvil chunks ({done}/{mca_total})..."),
                    files_done: done,
                    files_total: mca_total,
                    chunks_scanned: chunks_counter.load(Ordering::Relaxed),
                    elapsed_ms: started.elapsed().as_millis(),
                });
            }
        }
        acc
    };
    drop(mca_files);

    collector.merge(merged_mca);
    meta.total_chunks_scanned = chunks_counter.load(Ordering::Relaxed);
    meta.total_block_entities_scanned = be_counter.load(Ordering::Relaxed);
    Ok(finalize_result(collector, meta, started))
}

fn scan_zip(
    zip_path: &Path,
    on_progress: &(dyn Fn(ScanProgress) + Sync),
) -> Result<ScanResult, String> {
    let started = Instant::now();
    let file = File::open(zip_path).map_err(|e| format!("Could not open ZIP: {e}"))?;
    let mut archive = zip::ZipArchive::new(file).map_err(|e| format!("Invalid ZIP archive: {e}"))?;
    let total = archive.len();

    let zip_stem = zip_path
        .file_stem()
        .and_then(|s| s.to_str())
        .unwrap_or("")
        .to_string();

    let mut meta = ScanMetadata {
        level_name: if zip_stem.is_empty() {
            "World Archive".into()
        } else {
            zip_stem.clone()
        },
        folder_name: zip_stem,
        mc_version: "Unknown".into(),
        data_version: 0,
        loader: "unknown".into(),
        dimensions: Vec::new(),
        total_mca_files: 0,
        total_chunks_scanned: 0,
        total_block_entities_scanned: 0,
        sibling_folders: Vec::new(),
        skipped_binary_caches: Vec::new(),
        elapsed_ms: 0,
    };

    let mut collector = Collector::default();
    let chunks_counter = AtomicUsize::new(0);
    let be_counter = AtomicUsize::new(0);
    let mut buf = Vec::with_capacity(64 * 1024);

    // Pre-index root prefix (directory containing level.dat) and any external .mcc chunks
    let mut root_prefix = String::new();
    let mut mcc_entries: HashMap<String, usize> = HashMap::new();
    for i in 0..total {
        if let Ok(zf) = archive.by_index(i) {
            if zf.is_dir() {
                continue;
            }
            let name = zf.name().replace('\\', "/");
            let low = name.to_ascii_lowercase();
            if root_prefix.is_empty() {
                if low == "level.dat" {
                    root_prefix.clear();
                } else if let Some(pos) = low.rfind("/level.dat") {
                    if pos + 10 == low.len() {
                        root_prefix = format!("{}/", &name[..pos]);
                    }
                }
            }
            if low.ends_with(".mcc") {
                mcc_entries.insert(low, i);
            }
        }
    }

    for i in 0..total {
        let Ok(mut zf) = archive.by_index(i) else {
            continue;
        };
        if zf.is_dir() {
            continue;
        }
        let name = zf.name().replace('\\', "/");
        let rel = if !root_prefix.is_empty() && name.starts_with(&root_prefix) {
            &name[root_prefix.len()..]
        } else {
            name.as_str()
        };
        let low = rel.to_ascii_lowercase();
        let full_low = name.to_ascii_lowercase();
        let fname = Path::new(rel)
            .file_name()
            .and_then(|s| s.to_str())
            .unwrap_or(rel);
        let fname_low = fname.to_ascii_lowercase();
        if i % 8 == 0 || i + 1 == total {
            on_progress(ScanProgress {
                stage: "deep_mca".into(),
                message: format!("Scanning archive ({}/{total})...", i + 1),
                files_done: i + 1,
                files_total: total,
                chunks_scanned: chunks_counter.load(Ordering::Relaxed),
                elapsed_ms: started.elapsed().as_millis(),
            });
        }
        if low.ends_with(".sqlite") || low.ends_with(".sqlite-wal") || low.ends_with(".sqlite-shm") {
            meta.skipped_binary_caches.push(fname.to_string());
            continue;
        }
        if let Some((mod_id, label)) = known_sibling_mod_id(&low) {
            if !meta.sibling_folders.iter().any(|s| s.eq_ignore_ascii_case(label)) {
                meta.sibling_folders.push(label.to_string());
            }
            collector.add(mod_id.to_string(), "sibling folder", label, rel.to_string());
        }
        if let Some(after) = low.strip_prefix("dimensions/") {
            let mut parts = after.split('/');
            if let (Some(ns), Some(dim)) = (parts.next(), parts.next()) {
                if !ns.is_empty() && !dim.is_empty() {
                    let dim_id = format!("{ns}:{dim}");
                    if !meta.dimensions.contains(&dim_id) {
                        meta.dimensions.push(dim_id.clone());
                    }
                    if let Some(mod_id) = normalize_mod_id(ns) {
                        collector.add(mod_id, "dimensions/", &format!("dimensions/{ns}/{dim}/"), dim_id);
                    }
                }
            }
        }
        if low.ends_with(".mcc") {
            continue;
        }
        buf.clear();
        if zf.read_to_end(&mut buf).is_err() {
            continue;
        }
        drop(zf);
        if low == "level.dat" || full_low.ends_with("/level.dat") {
            if let Some((dir, _)) = name.rsplit_once('/') {
                if let Some(inner) = dir.rsplit('/').next() {
                    if !inner.is_empty() {
                        meta.folder_name = inner.to_string();
                    }
                }
            }
            parse_level_dat(&buf, &mut collector, &mut meta);
        } else if low.ends_with(".mca") {
            meta.total_mca_files += 1;
            let coords = parse_region_coords(fname);
            let dir_low = full_low
                .rsplit_once('/')
                .map(|(d, _)| d.to_string())
                .unwrap_or_default();
            let mut cur = IoCursor::new(buf.as_slice());
            let archive_ref = std::cell::RefCell::new(&mut archive);
            let ext_fetcher = |cx: i32, cz: i32| -> Option<Vec<u8>> {
                let key = if dir_low.is_empty() {
                    format!("c.{cx}.{cz}.mcc")
                } else {
                    format!("{dir_low}/c.{cx}.{cz}.mcc")
                };
                let idx = *mcc_entries.get(&key)?;
                let mut arch = archive_ref.borrow_mut();
                let mut ext_zf = arch.by_index(idx).ok()?;
                let mut ext_buf = Vec::new();
                ext_zf.read_to_end(&mut ext_buf).ok()?;
                Some(ext_buf)
            };
            let fc = scan_mca_reader(
                &mut cur,
                coords,
                if mcc_entries.is_empty() {
                    None
                } else {
                    Some(&ext_fetcher)
                },
                &chunks_counter,
                &be_counter,
            );
            collector.merge_file(fc, &name);
        } else if is_world_data_dat(&low, &fname_low)
            || (low.ends_with(".dat") && !low.ends_with("_old.dat") && low.starts_with("playerdata/"))
        {
            let mut raw = Vec::new();
            let nbt_bytes = if buf.starts_with(&[0x1f, 0x8b]) {
                GzDecoder::new(buf.as_slice()).read_to_end(&mut raw).ok().map(|_| raw.as_slice())
            } else {
                Some(buf.as_slice())
            };
            if let Some(nb) = nbt_bytes {
                if let Some(tag) = parse_nbt_strings(nb) {
                    let src = if low.starts_with("playerdata/") {
                        "playerdata/"
                    } else {
                        "data/*.dat"
                    };
                    collect_nbt_hits(&tag, src, rel, &mut collector);
                }
            }
        } else if low.ends_with(".json") && (low.starts_with("advancements/") || low.starts_with("stats/")) {
            let text = String::from_utf8_lossy(&buf);
            let src = if low.starts_with("advancements/") {
                "advancements/"
            } else {
                "stats/"
            };
            scan_json_keys(&text, src, &name, &mut collector);
        } else if low.starts_with("datapacks/") {
            if low.ends_with(".zip") {
                scan_datapack_zip_bytes(&buf, rel, &mut collector);
            } else if let Some(pos) = low.find("/data/") {
                if let Some(ns) = low[pos + 6..].split('/').next() {
                    if let Some(mod_id) = normalize_mod_id(ns) {
                        collector.add(mod_id, "datapacks/", rel, rel.to_string());
                    }
                }
            }
        } else if let Some(mod_id) = extract_config_mod_id(&low, &fname_low) {
            collector.add(mod_id.clone(), "serverconfig/", rel, mod_id);
        } else if known_sibling_mod_id(&low).is_some() {
            if fname_low.ends_with(".nbt") {
                let mut raw = Vec::new();
                let nbt_bytes = if buf.starts_with(&[0x1f, 0x8b]) {
                    GzDecoder::new(buf.as_slice())
                        .read_to_end(&mut raw)
                        .ok()
                        .map(|_| raw.as_slice())
                } else {
                    Some(buf.as_slice())
                };
                if let Some(nb) = nbt_bytes {
                    if let Some(tag) = parse_nbt_strings(nb) {
                        collect_nbt_hits(&tag, "mod folder NBT", rel, &mut collector);
                    }
                }
            } else if buf.len() <= 4 * 1024 * 1024
                && matches!(
                    Path::new(&fname_low).extension().and_then(|e| e.to_str()),
                    Some("snbt" | "json" | "toml" | "lua")
                )
            {
                let text = String::from_utf8_lossy(&buf);
                let mut fc = FileCollector::default();
                fc.add_embedded(&text, "mod folder data");
                collector.merge_file(fc, rel);
            }
        }
    }

    meta.total_chunks_scanned = chunks_counter.load(Ordering::Relaxed);
    meta.total_block_entities_scanned = be_counter.load(Ordering::Relaxed);
    Ok(finalize_result(collector, meta, started))
}

#[derive(Debug, Clone)]
pub struct DetectedSave {
    pub path: PathBuf,
    pub level_name: String,
    pub folder_name: String,
    pub mc_version: String,
    pub launcher: String,
    pub modified_secs: u64,
}

fn should_skip_discovery_dir(name_low: &str) -> bool {
    matches!(
        name_low,
        "region"
            | "entities"
            | "poi"
            | "dim-1"
            | "dim1"
            | "dimensions"
            | "data"
            | "playerdata"
            | "stats"
            | "advancements"
            | "datapacks"
            | "serverconfig"
            | "mods"
            | "libraries"
            | "assets"
            | "logs"
            | "resourcepacks"
            | "shaderpacks"
            | "screenshots"
            | "crash-reports"
            | "config"
            | "backups"
            | ".git"
            | "node_modules"
    )
}

fn peek_level_summary(level_dat: &Path, fallback_folder: &str) -> (String, String) {
    let Ok(bytes) = fs::read(level_dat) else {
        return (fallback_folder.to_string(), "Unknown".into());
    };
    let mut raw = Vec::new();
    let nbt_bytes = if bytes.starts_with(&[0x1f, 0x8b]) {
        GzDecoder::new(&bytes[..])
            .read_to_end(&mut raw)
            .ok()
            .map(|_| raw.as_slice())
    } else {
        Some(bytes.as_slice())
    };
    let Some(nb) = nbt_bytes else {
        return (fallback_folder.to_string(), "Unknown".into());
    };
    let Some(root) = parse_nbt(nb) else {
        return (fallback_folder.to_string(), "Unknown".into());
    };
    let data = root.get("Data");
    let level_name = data
        .and_then(|d| d.get("LevelName"))
        .and_then(Tag::as_str)
        .map(|s| s.trim())
        .filter(|s| !s.is_empty())
        .unwrap_or(fallback_folder)
        .to_string();
    let mc_version = data
        .and_then(|d| d.get("Version"))
        .and_then(|v| v.get("Name"))
        .and_then(Tag::as_str)
        .map(|s| s.trim())
        .filter(|s| !s.is_empty())
        .unwrap_or("Unknown")
        .to_string();
    (level_name, mc_version)
}

fn infer_launcher_from_save_path(world_dir: &Path, fallback_label: &str) -> String {
    let comps: Vec<String> = world_dir
        .components()
        .filter_map(|c| c.as_os_str().to_str().map(|s| s.to_string()))
        .collect();
    let low: Vec<String> = comps.iter().map(|s| s.to_ascii_lowercase()).collect();
    for i in 0..low.len() {
        let seg = low[i].as_str();
        if (seg == "modrinthapp" || seg == "com.modrinth.theseus")
            && low.get(i + 1).map(String::as_str) == Some("profiles")
        {
            if let Some(name) = comps.get(i + 2) {
                return format!("Modrinth ({name})");
            }
        }
        if seg == "curseforge"
            && low.get(i + 1).map(String::as_str) == Some("minecraft")
            && low.get(i + 2).map(String::as_str) == Some("instances")
        {
            if let Some(name) = comps.get(i + 3) {
                return format!("CurseForge ({name})");
            }
        }
        if matches!(
            seg,
            "prismlauncher" | "pollymc" | "multimc" | "ultimmc" | "fjordlauncher"
        ) && low.get(i + 1).map(String::as_str) == Some("instances")
        {
            if let Some(name) = comps.get(i + 2) {
                let brand = match seg {
                    "prismlauncher" => "Prism",
                    "pollymc" => "PollyMC",
                    "ultimmc" => "UltimMC",
                    "fjordlauncher" => "Fjord",
                    _ => "MultiMC",
                };
                return format!("{brand} ({name})");
            }
        }
        if seg == ".tlauncher" {
            return "Legacy Launcher".into();
        }
        if seg == "versions" && low.get(i + 2).map(String::as_str) == Some("saves") {
            if let Some(ver) = comps.get(i + 1) {
                return format!("Versioned ({ver})");
            }
        }
        if seg == "instances" && low.get(i + 2).map(String::as_str) == Some("saves") {
            if let Some(inst) = comps.get(i + 1) {
                return format!("Instance ({inst})");
            }
        }
    }
    fallback_label.to_string()
}

fn push_world_if_valid(
    world_dir: &Path,
    launcher: &str,
    seen: &mut HashSet<PathBuf>,
    out: &mut Vec<DetectedSave>,
) {
    let level_dat = world_dir.join("level.dat");
    if !level_dat.is_file() {
        return;
    }
    let canon = fs::canonicalize(world_dir).unwrap_or_else(|_| world_dir.to_path_buf());
    if !seen.insert(canon) {
        return;
    }
    let folder_name = world_dir
        .file_name()
        .and_then(|s| s.to_str())
        .unwrap_or("world")
        .to_string();
    let (level_name, mc_version) = peek_level_summary(&level_dat, &folder_name);
    let modified_secs = fs::metadata(&level_dat)
        .or_else(|_| fs::metadata(world_dir))
        .and_then(|m| m.modified())
        .ok()
        .and_then(|t| t.duration_since(UNIX_EPOCH).ok())
        .map(|d| d.as_secs())
        .unwrap_or(0);
    out.push(DetectedSave {
        path: world_dir.to_path_buf(),
        level_name,
        folder_name,
        mc_version,
        launcher: launcher.to_string(),
        modified_secs,
    });
}

fn add_saves_from_dir(
    saves_dir: &Path,
    launcher: &str,
    seen: &mut HashSet<PathBuf>,
    out: &mut Vec<DetectedSave>,
) {
    let Ok(entries) = fs::read_dir(saves_dir) else {
        return;
    };
    for entry in entries.flatten() {
        let p = entry.path();
        if p.is_dir() {
            push_world_if_valid(&p, launcher, seen, out);
        }
    }
}

fn walk_for_saves(
    dir: &Path,
    depth: usize,
    max_depth: usize,
    fallback_label: &str,
    seen: &mut HashSet<PathBuf>,
    out: &mut Vec<DetectedSave>,
) {
    if out.len() >= 60 {
        return;
    }
    if dir.join("level.dat").is_file() {
        let label = infer_launcher_from_save_path(dir, fallback_label);
        push_world_if_valid(dir, &label, seen, out);
        return;
    }
    if depth >= max_depth {
        return;
    }
    let Ok(entries) = fs::read_dir(dir) else {
        return;
    };
    for entry in entries.flatten() {
        if out.len() >= 60 {
            break;
        }
        let p = entry.path();
        if !p.is_dir() {
            continue;
        }
        let name_low = entry.file_name().to_string_lossy().to_ascii_lowercase();
        if should_skip_discovery_dir(&name_low) {
            continue;
        }
        walk_for_saves(&p, depth + 1, max_depth, fallback_label, seen, out);
    }
}

fn read_instances_dir_from_cfg(launcher_dir: &Path) -> Option<PathBuf> {
    let Ok(entries) = fs::read_dir(launcher_dir) else {
        return None;
    };
    for entry in entries.flatten() {
        let p = entry.path();
        if !p.is_file() {
            continue;
        }
        if p.extension().and_then(|e| e.to_str()) != Some("cfg") {
            continue;
        }
        if let Ok(text) = fs::read_to_string(&p) {
            for line in text.lines() {
                if let Some(val) = line.trim().strip_prefix("InstancesDir=") {
                    let clean = val.trim().trim_matches('"').replace("\\\\", "\\");
                    if !clean.is_empty() {
                        let cand = PathBuf::from(clean);
                        if cand.is_dir() {
                            return Some(cand);
                        }
                    }
                }
            }
        }
    }
    None
}

pub fn discover_saves_in_dir(root: &Path) -> Vec<DetectedSave> {
    let mut seen = HashSet::new();
    let mut out = Vec::new();
    let fallback = root
        .file_name()
        .and_then(|s| s.to_str())
        .unwrap_or("Custom Folder");
    walk_for_saves(root, 0, 5, fallback, &mut seen, &mut out);
    out.sort_by(|a, b| {
        b.modified_secs
            .cmp(&a.modified_secs)
            .then_with(|| a.level_name.cmp(&b.level_name))
    });
    out.truncate(50);
    out
}

pub fn discover_launcher_saves(custom_roots: &[PathBuf]) -> Vec<DetectedSave> {
    let mut seen = HashSet::new();
    let mut out = Vec::new();

    let appdata = std::env::var_os("APPDATA").map(PathBuf::from);
    let local_appdata = std::env::var_os("LOCALAPPDATA").map(PathBuf::from);
    let user_home = std::env::var_os("USERPROFILE")
        .or_else(|| std::env::var_os("HOME"))
        .map(PathBuf::from);

    let mut mc_roots: Vec<PathBuf> = Vec::new();
    if let Some(ref ad) = appdata {
        mc_roots.push(ad.join(".minecraft"));
    }
    if let Some(ref home) = user_home {
        mc_roots.push(home.join(".minecraft"));
        mc_roots.push(home.join("Library").join("Application Support").join("minecraft"));
    }

    // Standard .minecraft + version-isolated folders (TLauncher, HMCL, PCL2, BakaXL)
    for mc in mc_roots {
        if !mc.is_dir() {
            continue;
        }
        add_saves_from_dir(&mc.join("saves"), ".minecraft", &mut seen, &mut out);
        if let Ok(vers) = fs::read_dir(mc.join("versions")) {
            for ent in vers.flatten() {
                let vp = ent.path();
                if vp.is_dir() {
                    let vname = ent.file_name().to_string_lossy().to_string();
                    add_saves_from_dir(
                        &vp.join("saves"),
                        &format!("Versioned ({vname})"),
                        &mut seen,
                        &mut out,
                    );
                }
            }
        }
        if let Ok(insts) = fs::read_dir(mc.join("instances")) {
            for ent in insts.flatten() {
                let ip = ent.path();
                if ip.is_dir() {
                    let iname = ent.file_name().to_string_lossy().to_string();
                    add_saves_from_dir(
                        &ip.join("saves"),
                        &format!("Instance ({iname})"),
                        &mut seen,
                        &mut out,
                    );
                }
            }
        }
    }

    // Legacy Launcher / TLauncher & SKlauncher
    if let Some(ref ad) = appdata {
        let tl = ad.join(".tlauncher");
        if tl.is_dir() {
            let legacy_game = tl.join("legacy").join("Minecraft").join("game");
            add_saves_from_dir(&legacy_game.join("saves"), "Legacy Launcher", &mut seen, &mut out);
            if let Ok(vers) = fs::read_dir(legacy_game.join("versions")) {
                for ent in vers.flatten() {
                    if ent.path().is_dir() {
                        let vname = ent.file_name().to_string_lossy().to_string();
                        add_saves_from_dir(
                            &ent.path().join("saves"),
                            &format!("Legacy ({vname})"),
                            &mut seen,
                            &mut out,
                        );
                    }
                }
            }
            add_saves_from_dir(&tl.join("mcl").join("saves"), "TLauncher", &mut seen, &mut out);
        }

        let sk = ad.join(".sklauncher");
        if sk.is_dir() {
            add_saves_from_dir(&sk.join("saves"), "SKlauncher", &mut seen, &mut out);
            if let Ok(insts) = fs::read_dir(sk.join("instances")) {
                for ent in insts.flatten() {
                    if ent.path().is_dir() {
                        let iname = ent.file_name().to_string_lossy().to_string();
                        add_saves_from_dir(
                            &ent.path().join("saves"),
                            &format!("SKlauncher ({iname})"),
                            &mut seen,
                            &mut out,
                        );
                    }
                }
            }
        }

        // Modrinth App
        for m_dir in [ad.join("ModrinthApp"), ad.join("com.modrinth.theseus")] {
            if let Ok(profs) = fs::read_dir(m_dir.join("profiles")) {
                for ent in profs.flatten() {
                    if ent.path().is_dir() {
                        let pname = ent.file_name().to_string_lossy().to_string();
                        add_saves_from_dir(
                            &ent.path().join("saves"),
                            &format!("Modrinth ({pname})"),
                            &mut seen,
                            &mut out,
                        );
                    }
                }
            }
        }

        // ATLauncher / GDLauncher / Technic / Feather
        if let Ok(insts) = fs::read_dir(ad.join("ATLauncher").join("instances")) {
            for ent in insts.flatten() {
                if ent.path().is_dir() {
                    let iname = ent.file_name().to_string_lossy().to_string();
                    add_saves_from_dir(
                        &ent.path().join("saves"),
                        &format!("ATLauncher ({iname})"),
                        &mut seen,
                        &mut out,
                    );
                }
            }
        }
        for gd in ["gdlauncher_next", "gdlauncher_carbon"] {
            if let Ok(insts) = fs::read_dir(ad.join(gd).join("instances")) {
                for ent in insts.flatten() {
                    if ent.path().is_dir() {
                        let iname = ent.file_name().to_string_lossy().to_string();
                        add_saves_from_dir(
                            &ent.path().join("saves"),
                            &format!("GDLauncher ({iname})"),
                            &mut seen,
                            &mut out,
                        );
                    }
                }
            }
        }
        if let Ok(packs) = fs::read_dir(ad.join(".technic").join("modpacks")) {
            for ent in packs.flatten() {
                if ent.path().is_dir() {
                    let pname = ent.file_name().to_string_lossy().to_string();
                    add_saves_from_dir(
                        &ent.path().join("saves"),
                        &format!("Technic ({pname})"),
                        &mut seen,
                        &mut out,
                    );
                }
            }
        }
        add_saves_from_dir(&ad.join(".feather").join("saves"), "Feather", &mut seen, &mut out);

        // Prism / MultiMC & cracked forks (PollyMC, UltimMC, FjordLauncher)
        for (folder, brand) in [
            ("PrismLauncher", "Prism"),
            ("PollyMC", "PollyMC"),
            ("MultiMC", "MultiMC"),
            ("UltimMC", "UltimMC"),
            ("FjordLauncher", "Fjord"),
        ] {
            let base = ad.join(folder);
            if !base.is_dir() {
                continue;
            }
            let inst_root = read_instances_dir_from_cfg(&base).unwrap_or_else(|| base.join("instances"));
            if let Ok(insts) = fs::read_dir(&inst_root) {
                for ent in insts.flatten() {
                    let ip = ent.path();
                    if !ip.is_dir() {
                        continue;
                    }
                    let iname = ent.file_name().to_string_lossy().to_string();
                    let label = format!("{brand} ({iname})");
                    add_saves_from_dir(&ip.join(".minecraft").join("saves"), &label, &mut seen, &mut out);
                    add_saves_from_dir(&ip.join("minecraft").join("saves"), &label, &mut seen, &mut out);
                }
            }
        }
    }

    // CurseForge + FTB App
    if let Some(ref home) = user_home {
        for cf_root in [
            home.join("curseforge").join("minecraft").join("Instances"),
            home.join("Documents").join("Curse").join("Minecraft").join("Instances"),
        ] {
            if let Ok(insts) = fs::read_dir(cf_root) {
                for ent in insts.flatten() {
                    if ent.path().is_dir() {
                        let iname = ent.file_name().to_string_lossy().to_string();
                        add_saves_from_dir(
                            &ent.path().join("saves"),
                            &format!("CurseForge ({iname})"),
                            &mut seen,
                            &mut out,
                        );
                    }
                }
            }
        }
    }
    if let Some(ref lad) = local_appdata {
        if let Ok(insts) = fs::read_dir(lad.join(".ftba").join("instances")) {
            for ent in insts.flatten() {
                if ent.path().is_dir() {
                    let iname = ent.file_name().to_string_lossy().to_string();
                    add_saves_from_dir(
                        &ent.path().join("saves"),
                        &format!("FTB ({iname})"),
                        &mut seen,
                        &mut out,
                    );
                }
            }
        }
    }

    // User-added portable / custom launcher folders
    for root in custom_roots {
        if root.is_dir() {
            let fallback = root
                .file_name()
                .and_then(|s| s.to_str())
                .unwrap_or("Custom Folder");
            walk_for_saves(root, 0, 4, fallback, &mut seen, &mut out);
        }
    }

    out.sort_by(|a, b| {
        b.modified_secs
            .cmp(&a.modified_secs)
            .then_with(|| a.level_name.cmp(&b.level_name))
    });
    out.truncate(50);
    out
}
###__INDEXA_FILE_END:rust/src/scanner.rs
###__INDEXA_FILE_BEGIN:rust/src/sims3_scanner.rs
use crate::scanner::{DetectedMod, DetectedSave, EvidenceRecord, ModBucket, ScanMetadata, ScanProgress, ScanResult};
use std::collections::{HashMap, HashSet};
use std::fs::{self, File};
use std::io::{Read, Seek, SeekFrom};
use std::path::{Path, PathBuf};
use std::time::{Instant, UNIX_EPOCH};

const MAX_SAMPLES: usize = 6;
const MAX_EVIDENCE_PER_MOD: usize = 12;

/// Decompress EA RefPack (QFS, header 0x10FB) bytes used inside Sims 3 DBPF v2.0 entries.
fn decompress_refpack(data: &[u8]) -> Option<Vec<u8>> {
    if data.len() < 5 {
        return None;
    }
    let flags = data[0];
    if data[1] != 0xFB {
        return None;
    }
    let mut pos = 2;
    let size_bytes = if (flags & 0x80) != 0 { 4 } else { 3 };
    if (flags & 0x01) != 0 {
        // Optional compressed size header precedes uncompressed size
        pos += size_bytes;
    }
    if pos + size_bytes > data.len() {
        return None;
    }
    let mut out_len = 0usize;
    for _ in 0..size_bytes {
        out_len = (out_len << 8) | data[pos] as usize;
        pos += 1;
    }
    if out_len > 64 * 1024 * 1024 {
        return None;
    }

    let mut out = Vec::with_capacity(out_len.min(4 * 1024 * 1024));
    while pos < data.len() {
        let b0 = data[pos];
        pos += 1;
        let (num_plain, num_copy, copy_offset) = if (b0 & 0x80) == 0 {
            if pos >= data.len() {
                break;
            }
            let b1 = data[pos];
            pos += 1;
            let plain = (b0 & 0x03) as usize;
            let copy = (((b0 & 0x1C) >> 2) + 3) as usize;
            let off = (((b0 & 0x60) as usize) << 3) + b1 as usize + 1;
            (plain, copy, off)
        } else if (b0 & 0x40) == 0 {
            if pos + 1 >= data.len() {
                break;
            }
            let b1 = data[pos];
            let b2 = data[pos + 1];
            pos += 2;
            let plain = ((b1 >> 6) & 0x03) as usize;
            let copy = ((b0 & 0x3F) + 4) as usize;
            let off = (((b1 & 0x3F) as usize) << 8) + b2 as usize + 1;
            (plain, copy, off)
        } else if (b0 & 0x20) == 0 {
            if pos + 2 >= data.len() {
                break;
            }
            let b1 = data[pos];
            let b2 = data[pos + 1];
            let b3 = data[pos + 2];
            pos += 3;
            let plain = (b0 & 0x03) as usize;
            let copy = (((b0 & 0x0C) as usize) << 6) + b3 as usize + 5;
            let off = (((b0 & 0x10) as usize) << 12) + ((b1 as usize) << 8) + b2 as usize + 1;
            (plain, copy, off)
        } else if b0 <= 0xFB {
            let plain = (((b0 & 0x1F) + 1) << 2) as usize;
            (plain, 0, 0)
        } else {
            let plain = (b0 & 0x03) as usize;
            if pos + plain <= data.len() {
                out.extend_from_slice(&data[pos..pos + plain]);
            }
            break;
        };

        if num_plain > 0 {
            if pos + num_plain > data.len() {
                break;
            }
            out.extend_from_slice(&data[pos..pos + num_plain]);
            pos += num_plain;
        }
        if num_copy > 0 {
            if copy_offset == 0 || copy_offset > out.len() {
                break;
            }
            for _ in 0..num_copy {
                let idx = out.len() - copy_offset;
                let byte = out[idx];
                out.push(byte);
            }
        }
        if out.len() >= out_len {
            break;
        }
    }
    Some(out)
}

#[derive(Default)]
struct Sims3Collector {
    total_hits: HashMap<String, usize>,
    evidence: HashMap<String, Vec<EvidenceRecord>>,
}

impl Sims3Collector {
    fn add(&mut self, mod_id: String, source: &'static str, location: &str, sample: String) {
        *self.total_hits.entry(mod_id.clone()).or_insert(0) += 1;
        let list = self.evidence.entry(mod_id).or_default();
        if let Some(existing) = list
            .iter_mut()
            .find(|e| e.source == source && e.location == location)
        {
            existing.hit_count += 1;
            if existing.samples.len() < MAX_SAMPLES && !existing.samples.contains(&sample) {
                existing.samples.push(sample);
            }
        } else {
            list.push(EvidenceRecord {
                source: source.to_string(),
                location: location.to_string(),
                hit_count: 1,
                samples: vec![sample],
            });
            if list.len() > MAX_EVIDENCE_PER_MOD * 2 {
                list.sort_by(|a, b| b.hit_count.cmp(&a.hit_count));
                list.truncate(MAX_EVIDENCE_PER_MOD);
            }
        }
    }
}

fn is_ascii_ident_byte(b: u8) -> bool {
    b.is_ascii_alphanumeric() || b == b'_' || b == b'.'
}

/// Extract NRaas script mods (e.g., `NRaas.StoryProgressionSpace.Managers.Main` -> `NRaas.StoryProgression`).
fn extract_script_mod_hits(data: &[u8], location: &str, collector: &mut Sims3Collector) {
    // 1. NRaas.* (very reliable signature for NRaas script mods)
    let mut i = 0;
    let len = data.len();
    while i + 7 < len {
        if &data[i..i + 6] == b"NRaas." {
            let mut end = i + 6;
            while end < len && is_ascii_ident_byte(data[end]) && end - i < 96 {
                end += 1;
            }
            if end > i + 7 {
                if let Ok(full) = std::str::from_utf8(&data[i..end]) {
                    let after = &full[6..];
                    let seg = after.split('.').next().unwrap_or(after);
                    let clean_mod = seg.strip_suffix("Space").unwrap_or(seg);
                    if clean_mod.len() >= 3
                        && clean_mod.bytes().all(|b| b.is_ascii_alphanumeric() || b == b'_')
                        && !matches!(clean_mod, "Common" | "Core")
                    {
                        collector.add(
                            format!("NRaas.{clean_mod}"),
                            "script mod",
                            location,
                            full.to_string(),
                        );
                    }
                }
            }
            i = end;
            continue;
        }
        i += 1;
    }

    // 2. Other recognizable third-party Sims 3 script mod namespaces
    const KNOWN_PREFIXES: &[(&[u8], &str)] = &[
        (b"LazyDuchess.", "LazyDuchess"),
        (b"Simler90.", "Simler90"),
        (b"CmarNYC.", "CmarNYC"),
        (b"Battery.", "Battery"),
        (b"Ani.", "Ani"),
        (b"Arsil.", "Arsil"),
        (b"IcarusAllsorts.", "IcarusAllsorts"),
        (b"Consort.", "Consort"),
        (b"SimsMX.", "SimsMX"),
        (b"DouglasVeiga.", "DouglasVeiga"),
        (b"Velocitygrass.", "Velocitygrass"),
        (b"NonaMena.", "NonaMena"),
        (b"Treeag.", "Treeag"),
        (b"Shimrod.", "Shimrod"),
        (b"Gamefreak130.", "Gamefreak130"),
        (b"JunJayMdM.", "JunJayMdM"),
        (b"Lyralei.", "Lyralei"),
        (b"LizCandor.", "LizCandor"),
        (b"OhRudi.", "OhRudi"),
        (b"Olomaya.", "Olomaya"),
        (b"TwoBftW.", "TwoBftW"),
        (b"PuddingFace.", "PuddingFace"),
        (b"Awesome.", "AwesomeMod"),
        (b"Kuree.", "Kuree"),
    ];
    for &(prefix, label) in KNOWN_PREFIXES {
        let mut p = 0;
        let plen = prefix.len();
        while p + plen + 2 < len {
            if let Some(rel) = data[p..].windows(plen).position(|w| w == prefix) {
                let start = p + rel;
                let mut end = start + plen;
                while end < len && is_ascii_ident_byte(data[end]) && end - start < 96 {
                    end += 1;
                }
                if end > start + plen + 1 {
                    if let Ok(full) = std::str::from_utf8(&data[start..end]) {
                        let after = &full[plen..];
                        let sub = after.split('.').next().unwrap_or("");
                        let mod_id = if sub.len() >= 3 && label != "AwesomeMod" {
                            let clean = sub.strip_suffix("Space").unwrap_or(sub);
                            format!("{label}.{clean}")
                        } else {
                            label.to_string()
                        };
                        collector.add(mod_id, "script mod", location, full.to_string());
                    }
                }
                p = end;
            } else {
                break;
            }
        }
    }

    // 3. Explicit .package filename mentions (if present)
    let mut k = 0;
    while k + 10 < len {
        if data[k] == b'.'
            && data.len() >= k + 8
            && data[k + 1..k + 8].eq_ignore_ascii_case(b"package")
        {
            let mut start = k;
            while start > 0 && k - start < 48 {
                let b = data[start - 1];
                if b.is_ascii_alphanumeric() || matches!(b, b'_' | b'-' | b' ' | b'.') {
                    start -= 1;
                } else {
                    break;
                }
            }
            if k - start >= 3 {
                if let Ok(name) = std::str::from_utf8(&data[start..k + 8]) {
                    let trimmed = name.trim();
                    if trimmed.len() >= 11 && !trimmed.eq_ignore_ascii_case("TravelDB.package") {
                        let stem = trimmed
                            .strip_suffix(".package")
                            .or_else(|| trimmed.strip_suffix(".PACKAGE"))
                            .unwrap_or(trimmed);
                        collector.add(
                            stem.to_string(),
                            "package ref",
                            location,
                            trimmed.to_string(),
                        );
                    }
                }
            }
            k += 8;
            continue;
        }
        k += 1;
    }
}

fn dbpf_resource_label(type_id: u32) -> Option<(&'static str, &'static str)> {
    match type_id {
        0x073FAA07 => Some(("S3SA Script Assemblies", "script assembly")),
        0x319E4F1D => Some(("CC: OBJD Objects", "CC object")),
        0x02DC343F => Some(("CC: OBJK Object Keys", "CC object")),
        0x01661233 => Some(("CC: MODL 3D Models", "CC object")),
        0x034AEECB => Some(("CC: CASP Parts", "CC CAS part")),
        0x025ED6F4 => Some(("CC: SIMO Outfits", "CC outfit")),
        0x0333406C => Some(("XML Tuning Resources", "DBPF resource")),
        0x220557DA => Some(("STBL String Tables", "DBPF resource")),
        0x0604ABDA => Some(("WORLD Data", "DBPF resource")),
        0x00B2D882 => Some(("CC: DDS Textures", "CC texture")),
        _ => None,
    }
}

/// Extract readable custom object/CC asset names (e.g. `Sims3.Gameplay.Objects.<Custom>`, `afTop...`, `Creator_Obj`).
fn extract_cc_object_names(data: &[u8], location: &str, collector: &mut Sims3Collector) {
    let len = data.len();
    // 1. Third-party object class names (Sims3.Gameplay.Objects.* excluding huge generic prefixes)
    const OBJ_PREFIX: &[u8] = b"Sims3.Gameplay.Objects.";
    let mut p = 0;
    while p + OBJ_PREFIX.len() + 3 < len {
        if let Some(rel) = data[p..].windows(OBJ_PREFIX.len()).position(|w| w == OBJ_PREFIX) {
            let start = p + rel;
            let mut end = start + OBJ_PREFIX.len();
            while end < len && is_ascii_ident_byte(data[end]) && end - start < 96 {
                end += 1;
            }
            if end > start + OBJ_PREFIX.len() + 2 {
                if let Ok(full) = std::str::from_utf8(&data[start..end]) {
                    let rest = &full[OBJ_PREFIX.len()..];
                    let first_seg = rest.split('.').next().unwrap_or(rest);
                    if first_seg.len() >= 3
                        && !matches!(
                            first_seg,
                            "Beds"
                                | "CookingObjects"
                                | "Counters"
                                | "Decorations"
                                | "Door"
                                | "Electronics"
                                | "Environment"
                                | "Fishing"
                                | "FoodObjects"
                                | "Gardening"
                                | "HobbiesSkills"
                                | "Lighting"
                                | "Miscellaneous"
                                | "Plumbing"
                                | "Seating"
                                | "ShelvesStorage"
                                | "Spawners"
                                | "Tables"
                                | "Toys"
                                | "Vehicles"
                        )
                    {
                        collector.add(
                            format!("Object: {first_seg}"),
                            "CC object",
                            location,
                            full.to_string(),
                        );
                    }
                }
            }
            p = end;
        } else {
            break;
        }
    }
}

fn infer_sims3_user_folder(save_or_root: &Path) -> Option<PathBuf> {
    // Case 1: User selected `The Sims 3` folder directly (has `Saves/` or `Mods/` or `DCCache/`)
    if save_or_root.join("Saves").is_dir()
        || save_or_root.join("Mods").is_dir()
        || save_or_root.join("DCCache").is_dir()
    {
        return Some(save_or_root.to_path_buf());
    }
    // Case 2: User selected `.../The Sims 3/Saves/<name>.sims3`
    if let Some(parent) = save_or_root.parent() {
        let pname = parent.file_name().and_then(|s| s.to_str()).unwrap_or("");
        if pname.eq_ignore_ascii_case("saves") {
            if let Some(grand) = parent.parent() {
                if grand.join("Mods").is_dir() || grand.join("DCCache").is_dir() {
                    return Some(grand.to_path_buf());
                }
            }
        }
    }
    // Case 3: Fallback to standard Documents\Electronic Arts\The Sims 3
    if let Some(home) = std::env::var_os("USERPROFILE")
        .or_else(|| std::env::var_os("HOME"))
        .map(PathBuf::from)
    {
        for cand in [
            home.join("Documents").join("Electronic Arts").join("The Sims 3"),
            home.join("OneDrive")
                .join("Documents")
                .join("Electronic Arts")
                .join("The Sims 3"),
        ] {
            if cand.join("Mods").is_dir() || cand.join("DCCache").is_dir() {
                return Some(cand);
            }
        }
    }
    None
}

fn find_sims3_install_dir() -> Option<PathBuf> {
    let candidates = [
        r"C:\Program Files (x86)\Steam\steamapps\common\The Sims 3",
        r"C:\Program Files (x86)\Electronic Arts\The Sims 3",
        r"C:\Program Files\Electronic Arts\The Sims 3",
        r"C:\Program Files (x86)\Origin Games\The Sims 3",
        r"C:\Program Files\EA Games\The Sims 3",
        r"C:\Games\The Sims 3",
    ];
    for c in candidates {
        let p = PathBuf::from(c);
        if p.join("GameData").is_dir() || p.join("EP01").is_dir() {
            return Some(p);
        }
    }
    None
}

/// Fast index-only DBPF TGI reader (does not decompress or read entry payloads).
fn read_dbpf_index_tgis(path: &Path) -> Vec<(u32, u32, u32, u32)> {
    let Ok(mut file) = File::open(path) else {
        return Vec::new();
    };
    let mut hdr = [0u8; 96];
    if file.read_exact(&mut hdr).is_err() || &hdr[0..4] != b"DBPF" {
        return Vec::new();
    }
    let idx_count = u32::from_le_bytes([hdr[36], hdr[37], hdr[38], hdr[39]]) as usize;
    let idx_pos = u32::from_le_bytes([hdr[64], hdr[65], hdr[66], hdr[67]]) as u64;
    if idx_count == 0 || idx_count > 500_000 || idx_pos < 96 {
        return Vec::new();
    }
    if file.seek(SeekFrom::Start(idx_pos)).is_err() {
        return Vec::new();
    }
    let mut flags_buf = [0u8; 4];
    if file.read_exact(&mut flags_buf).is_err() {
        return Vec::new();
    }
    let flags = u32::from_le_bytes(flags_buf);
    let read_u32 = |f: &mut File| -> Option<u32> {
        let mut b = [0u8; 4];
        f.read_exact(&mut b).ok()?;
        Some(u32::from_le_bytes(b))
    };
    let const_type = if (flags & 1) != 0 { read_u32(&mut file) } else { None };
    let const_group = if (flags & 2) != 0 { read_u32(&mut file) } else { None };
    let const_inst_hi = if (flags & 4) != 0 { read_u32(&mut file) } else { None };

    let mut out = Vec::with_capacity(idx_count.min(32_768));
    for _ in 0..idx_count {
        let Some(t) = const_type.or_else(|| read_u32(&mut file)) else { break };
        let Some(g) = const_group.or_else(|| read_u32(&mut file)) else { break };
        let Some(h) = const_inst_hi.or_else(|| read_u32(&mut file)) else { break };
        let Some(l) = read_u32(&mut file) else { break };
        // Skip offset, size, mem_size, comp_flag (16 bytes)
        let mut skip = [0u8; 16];
        if file.read_exact(&mut skip).is_err() {
            break;
        }
        out.push((t, g, h, l));
    }
    out
}

fn collect_files_with_ext(dir: &Path, exts: &[&str], out: &mut Vec<PathBuf>) {
    let Ok(entries) = fs::read_dir(dir) else {
        return;
    };
    for ent in entries.flatten() {
        let p = ent.path();
        if p.is_dir() {
            collect_files_with_ext(&p, exts, out);
        } else if p.is_file() {
            let ext = p
                .extension()
                .and_then(|e| e.to_str())
                .map(|e| e.to_ascii_lowercase())
                .unwrap_or_default();
            if exts.contains(&ext.as_str()) {
                out.push(p);
            }
        }
    }
}

fn build_official_tgi_set(install_dir: &Path) -> HashSet<(u32, u32, u32, u32)> {
    let mut official = HashSet::new();
    let mut pkg_files = Vec::new();
    let gd = install_dir.join("GameData").join("Shared").join("Packages");
    if gd.is_dir() {
        collect_files_with_ext(&gd, &["package"], &mut pkg_files);
    }
    if let Ok(entries) = fs::read_dir(install_dir) {
        for ent in entries.flatten() {
            let name = ent.file_name().to_string_lossy().to_ascii_uppercase();
            if (name.starts_with("EP") || name.starts_with("SP")) && ent.path().is_dir() {
                let ep_gd = ent.path().join("GameData").join("Shared").join("Packages");
                if ep_gd.is_dir() {
                    collect_files_with_ext(&ep_gd, &["package"], &mut pkg_files);
                }
            }
        }
    }
    for fp in pkg_files {
        let fname = fp
            .file_name()
            .and_then(|s| s.to_str())
            .unwrap_or("")
            .to_ascii_lowercase();
        if fname.starts_with("fullbuild") || fname.starts_with("deltabuild") {
            for tgi in read_dbpf_index_tgis(&fp) {
                official.insert(tgi);
            }
        }
    }
    official
}

struct UserModIndex {
    tgi_to_pkg: HashMap<(u32, u32, u32, u32), String>,
    inst_to_pkg: HashMap<u64, String>,
    inst_bloom: Vec<u64>, // 1M-bit fast filter (128 KB) to reject non-matching bytes in O(1)
    package_count: usize,
    dbc_count: usize,
    ebc_count: usize,
    world_count: usize,
}

impl UserModIndex {
    #[inline]
    fn bloom_set(bloom: &mut [u64], v: u64) {
        let idx = (v as usize) & 0xF_FFFF;
        bloom[idx >> 6] |= 1u64 << (idx & 63);
    }

    #[inline]
    fn bloom_maybe(&self, v: u64) -> bool {
        let idx = (v as usize) & 0xF_FFFF;
        (self.inst_bloom[idx >> 6] & (1u64 << (idx & 63))) != 0
    }
}

fn is_placed_cc_type(type_id: u32) -> bool {
    matches!(
        type_id,
        0x319E4F1D | 0x02DC343F | 0x034AEECB | 0x025ED6F4
    )
}

fn build_user_mod_index(
    user_dir: &Path,
    official_tgis: &HashSet<(u32, u32, u32, u32)>,
) -> UserModIndex {
    let mut official_insts: HashSet<u64> = HashSet::with_capacity(official_tgis.len());
    for &(_, _, h, l) in official_tgis {
        official_insts.insert(((h as u64) << 32) | (l as u64));
    }

    let mut tgi_to_pkg: HashMap<(u32, u32, u32, u32), String> = HashMap::new();
    let mut inst_to_pkg: HashMap<u64, String> = HashMap::new();
    let mut inst_bloom: Vec<u64> = vec![0u64; 16_384];

    let mut record_entry = |tgi: (u32, u32, u32, u32), label: &str| {
        tgi_to_pkg.entry(tgi).or_insert_with(|| label.to_string());
        if is_placed_cc_type(tgi.0) && !official_tgis.contains(&tgi) {
            let inst = ((tgi.2 as u64) << 32) | (tgi.3 as u64);
            // Ignore trivial zero/small IDs that occur everywhere in binary files
            if inst > 0xFFFF_FFFF && !official_insts.contains(&inst) {
                UserModIndex::bloom_set(&mut inst_bloom, inst);
                inst_to_pkg.entry(inst).or_insert_with(|| label.to_string());
            }
        }
    };

    let mut pkg_files = Vec::new();
    let mods_dir = user_dir.join("Mods").join("Packages");
    if mods_dir.is_dir() {
        collect_files_with_ext(&mods_dir, &["package"], &mut pkg_files);
    }
    let package_count = pkg_files.len();
    for fp in pkg_files {
        let label = fp
            .strip_prefix(&mods_dir)
            .unwrap_or(&fp)
            .to_string_lossy()
            .replace('\\', "/");
        for tgi in read_dbpf_index_tgis(&fp) {
            record_entry(tgi, &label);
        }
    }

    let mut dcc_files = Vec::new();
    let dcc_dir = user_dir.join("DCCache");
    if dcc_dir.is_dir() {
        collect_files_with_ext(&dcc_dir, &["dbc", "ebc"], &mut dcc_files);
    }
    let mut dbc_count = 0usize;
    let mut ebc_count = 0usize;
    for fp in dcc_files {
        let ext = fp
            .extension()
            .and_then(|e| e.to_str())
            .map(|e| e.to_ascii_lowercase())
            .unwrap_or_default();
        if ext == "dbc" {
            dbc_count += 1;
        } else if ext == "ebc" {
            ebc_count += 1;
        }
        let fname = fp
            .file_name()
            .and_then(|s| s.to_str())
            .unwrap_or("DCCache")
            .to_string();
        let label = if ext == "ebc" {
            format!("Store ({fname})")
        } else {
            format!("Sims3Pack CC ({fname})")
        };
        for tgi in read_dbpf_index_tgis(&fp) {
            record_entry(tgi, &label);
        }
    }

    let mut world_files = Vec::new();
    let worlds_dir = user_dir.join("InstalledWorlds");
    if worlds_dir.is_dir() {
        collect_files_with_ext(&worlds_dir, &["world"], &mut world_files);
    }
    let world_count = world_files.len();

    UserModIndex {
        tgi_to_pkg,
        inst_to_pkg,
        inst_bloom,
        package_count,
        dbc_count,
        ebc_count,
        world_count,
    }
}

/// Fast bloom-filtered scan for placed CC object/CAS 64-bit Instance IDs inside lot/Sim payloads.
fn scan_placed_cc_instances(
    data: &[u8],
    location: &str,
    user_index: &UserModIndex,
    collector: &mut Sims3Collector,
) {
    if user_index.inst_to_pkg.is_empty() || data.len() < 8 {
        return;
    }
    let mut seen_insts: HashSet<u64> = HashSet::new();
    let len = data.len();
    let mut i = 0;
    while i + 8 <= len {
        let v = u64::from_le_bytes([
            data[i],
            data[i + 1],
            data[i + 2],
            data[i + 3],
            data[i + 4],
            data[i + 5],
            data[i + 6],
            data[i + 7],
        ]);
        if user_index.bloom_maybe(v) {
            if let Some(pkg) = user_index.inst_to_pkg.get(&v) {
                if seen_insts.insert(v) {
                    collector.add(
                        pkg.clone(),
                        "placed CC object",
                        location,
                        format!("0x{v:016X}"),
                    );
                }
            }
        }
        i += 4;
    }
}

fn resolve_save_dir(path: &Path) -> Option<PathBuf> {
    if path
        .file_name()
        .and_then(|s| s.to_str())
        .map(|s| s.to_ascii_lowercase().ends_with(".sims3"))
        .unwrap_or(false)
    {
        return Some(path.to_path_buf());
    }
    // If user selected `The Sims 3` folder, pick the most recently modified `.sims3` save in `Saves/`.
    let saves_dir = path.join("Saves");
    if saves_dir.is_dir() {
        let mut best: Option<(u64, PathBuf)> = None;
        if let Ok(entries) = fs::read_dir(&saves_dir) {
            for ent in entries.flatten() {
                let p = ent.path();
                let name = ent.file_name().to_string_lossy().to_ascii_lowercase();
                if p.is_dir() && name.ends_with(".sims3") && !name.ends_with(".backup") {
                    let mod_secs = fs::metadata(&p)
                        .and_then(|m| m.modified())
                        .ok()
                        .and_then(|t| t.duration_since(UNIX_EPOCH).ok())
                        .map(|d| d.as_secs())
                        .unwrap_or(0);
                    if best.as_ref().map(|(s, _)| mod_secs > *s).unwrap_or(true) {
                        best = Some((mod_secs, p));
                    }
                }
            }
        }
        return best.map(|(_, p)| p);
    }
    // Accept any folder containing an `.nhd` file
    if let Ok(entries) = fs::read_dir(path) {
        for ent in entries.flatten() {
            if ent.file_name().to_string_lossy().to_ascii_lowercase().ends_with(".nhd") {
                return Some(path.to_path_buf());
            }
        }
    }
    None
}

fn scan_dbpf_file(
    path: &Path,
    location: &str,
    official_tgis: &HashSet<(u32, u32, u32, u32)>,
    user_index: &UserModIndex,
    collector: &mut Sims3Collector,
) -> usize {
    let Ok(mut file) = File::open(path) else {
        return 0;
    };
    let mut hdr = [0u8; 96];
    if file.read_exact(&mut hdr).is_err() || &hdr[0..4] != b"DBPF" {
        return 0;
    }
    let idx_count = u32::from_le_bytes([hdr[36], hdr[37], hdr[38], hdr[39]]) as usize;
    let idx_pos = u32::from_le_bytes([hdr[64], hdr[65], hdr[66], hdr[67]]) as u64;
    if idx_count == 0 || idx_count > 200_000 || idx_pos < 96 {
        return 0;
    }
    if file.seek(SeekFrom::Start(idx_pos)).is_err() {
        return 0;
    }
    let mut flags_buf = [0u8; 4];
    if file.read_exact(&mut flags_buf).is_err() {
        return 0;
    }
    let flags = u32::from_le_bytes(flags_buf);
    let const_type = if (flags & 1) != 0 {
        let mut b = [0u8; 4];
        if file.read_exact(&mut b).is_err() {
            return 0;
        }
        Some(u32::from_le_bytes(b))
    } else {
        None
    };
    let const_group = if (flags & 2) != 0 {
        let mut b = [0u8; 4];
        if file.read_exact(&mut b).is_err() {
            return 0;
        }
        Some(u32::from_le_bytes(b))
    } else {
        None
    };
    let const_inst_hi = if (flags & 4) != 0 {
        let mut b = [0u8; 4];
        if file.read_exact(&mut b).is_err() {
            return 0;
        }
        Some(u32::from_le_bytes(b))
    } else {
        None
    };

    struct Entry {
        type_id: u32,
        group: u32,
        inst_hi: u32,
        inst_lo: u32,
        offset: u64,
        comp_size: usize,
        compressed: bool,
    }

    let mut entries = Vec::with_capacity(idx_count.min(16_384));
    let mut non_dlc_counts: HashMap<u32, usize> = HashMap::new();
    let mut non_dlc_samples: HashMap<u32, Vec<String>> = HashMap::new();
    let mut dword = [0u8; 4];
    let has_official_db = !official_tgis.is_empty();

    for _ in 0..idx_count {
        let read_u32 = |f: &mut File, buf: &mut [u8; 4]| -> Option<u32> {
            f.read_exact(buf).ok()?;
            Some(u32::from_le_bytes(*buf))
        };
        let type_id = match const_type {
            Some(t) => t,
            None => match read_u32(&mut file, &mut dword) {
                Some(v) => v,
                None => break,
            },
        };
        let group = match const_group {
            Some(g) => g,
            None => match read_u32(&mut file, &mut dword) {
                Some(v) => v,
                None => break,
            },
        };
        let inst_hi = match const_inst_hi {
            Some(h) => h,
            None => match read_u32(&mut file, &mut dword) {
                Some(v) => v,
                None => break,
            },
        };
        let inst_lo = match read_u32(&mut file, &mut dword) {
            Some(v) => v,
            None => break,
        };
        let offset = match read_u32(&mut file, &mut dword) {
            Some(v) => v as u64,
            None => break,
        };
        let size_raw = match read_u32(&mut file, &mut dword) {
            Some(v) => v,
            None => break,
        };
        let _mem_size = match read_u32(&mut file, &mut dword) {
            Some(v) => v,
            None => break,
        };
        let comp_flag = match read_u32(&mut file, &mut dword) {
            Some(v) => v,
            None => break,
        };
        let comp_size = (size_raw & 0x7FFF_FFFF) as usize;
        let compressed = (comp_flag & 0xFFFF) == 0xFFFF;
        let tgi = (type_id, group, inst_hi, inst_lo);

        // If matched to an installed user .package / .dbc / .ebc, attribute directly to that exact file!
        if let Some(pkg_label) = user_index.tgi_to_pkg.get(&tgi) {
            collector.add(
                pkg_label.clone(),
                "installed CC/mod",
                location,
                format!("0x{type_id:08X}:0x{group:08X}:0x{inst_hi:08X}{inst_lo:08X}"),
            );
        } else if !has_official_db || !official_tgis.contains(&tgi) {
            // Only count as non-DLC CC if it is not in Base Game / EP / SP FullBuild packages.
            if dbpf_resource_label(type_id).is_some() {
                *non_dlc_counts.entry(type_id).or_insert(0) += 1;
                let s = non_dlc_samples.entry(type_id).or_default();
                if s.len() < MAX_SAMPLES {
                    s.push(format!("0x{type_id:08X}:0x{group:08X}:0x{inst_hi:08X}{inst_lo:08X}"));
                }
            }
        }

        if comp_size > 0 && comp_size <= 16 * 1024 * 1024 {
            // Focus payload scanning on resource types that commonly contain mod/CC/script references
            if matches!(
                type_id,
                0x073FAA07 | 0x0333406C | 0x319E4F1D | 0x02DC343F | 0x01661233 | 0x034AEECB | 0x025ED6F4 | 0x220557DA | 0x0604ABDA | 0x00000000 | 0x00000001
            ) || compressed
            {
                entries.push(Entry {
                    type_id,
                    group,
                    inst_hi,
                    inst_lo,
                    offset,
                    comp_size,
                    compressed,
                });
            }
        }
    }

    // Record DBPF summary counts & sample TGI keys for non-DLC CC resource types
    for (tid, count) in non_dlc_counts {
        if let Some((bucket_name, source_lbl)) = dbpf_resource_label(tid) {
            let label = if has_official_db {
                bucket_name.to_string()
            } else {
                format!("{bucket_name} (unverified DLC)")
            };
            let samples = non_dlc_samples.remove(&tid).unwrap_or_default();
            let sample = samples
                .first()
                .cloned()
                .unwrap_or_else(|| format!("{count} entries (0x{tid:08X})"));
            collector.add(label.clone(), source_lbl, location, sample);
            for extra in samples.into_iter().skip(1) {
                collector.add(label.clone(), source_lbl, location, extra);
            }
            if count > MAX_SAMPLES {
                let entry_hits = collector.total_hits.entry(label.clone()).or_insert(0);
                *entry_hits += count.saturating_sub(MAX_SAMPLES);
                if let Some(ev_list) = collector.evidence.get_mut(&label) {
                    if let Some(ev) = ev_list
                        .iter_mut()
                        .find(|e| e.source == source_lbl && e.location == location)
                    {
                        ev.hit_count = count;
                    }
                }
            }
        }
    }

    // Read & scan individual DBPF entries (sorted by offset for fast sequential I/O)
    entries.sort_unstable_by_key(|e| e.offset);
    let mut raw_buf = Vec::with_capacity(64 * 1024);
    let mut seen_bytes = 0usize;
    let max_total_bytes = 96 * 1024 * 1024usize;

    for e in &entries {
        if seen_bytes > max_total_bytes {
            break;
        }
        if file.seek(SeekFrom::Start(e.offset)).is_err() {
            continue;
        }
        raw_buf.resize(e.comp_size, 0);
        if file.read_exact(&mut raw_buf).is_err() {
            continue;
        }
        seen_bytes += e.comp_size;
        if e.compressed {
            if let Some(decoded) = decompress_refpack(&raw_buf) {
                extract_script_mod_hits(&decoded, location, collector);
                extract_cc_object_names(&decoded, location, collector);
                scan_placed_cc_instances(&decoded, location, user_index, collector);
            } else {
                extract_script_mod_hits(&raw_buf, location, collector);
                extract_cc_object_names(&raw_buf, location, collector);
                scan_placed_cc_instances(&raw_buf, location, user_index, collector);
            }
        } else {
            extract_script_mod_hits(&raw_buf, location, collector);
            extract_cc_object_names(&raw_buf, location, collector);
            scan_placed_cc_instances(&raw_buf, location, user_index, collector);
        }
        let _ = (e.type_id, e.group, e.inst_hi, e.inst_lo);
    }

    // Also do a fast raw streaming pass on large containers (.nhd / TravelDB) so no NRaas / script mod / placed CC trace is ever missed
    if let Ok(len) = file.metadata().map(|m| m.len()) {
        if len <= 220 * 1024 * 1024 && file.seek(SeekFrom::Start(0)).is_ok() {
            let mut full = Vec::new();
            if file.read_to_end(&mut full).is_ok() {
                extract_script_mod_hits(&full, location, collector);
                extract_cc_object_names(&full, location, collector);
                scan_placed_cc_instances(&full, location, user_index, collector);
            }
        }
    }

    idx_count
}

fn infer_world_name(save_dir: &Path) -> String {
    if let Ok(entries) = fs::read_dir(save_dir) {
        for ent in entries.flatten() {
            let name = ent.file_name().to_string_lossy().to_string();
            if name.to_ascii_lowercase().ends_with(".nhd") {
                if let Some((world, _)) = name.rsplit_once("_0x") {
                    if !world.trim().is_empty() {
                        return world.trim().to_string();
                    }
                }
                return name.trim_end_matches(".nhd").to_string();
            }
        }
    }
    save_dir
        .file_name()
        .and_then(|s| s.to_str())
        .unwrap_or("Sims 3 Save")
        .trim_end_matches(".sims3")
        .to_string()
}

pub fn scan_sims3_path(
    path: &Path,
    on_progress: &(dyn Fn(ScanProgress) + Sync),
) -> Result<ScanResult, String> {
    if !path.is_dir() {
        return Err("Select a .sims3 save folder or your Documents\\Electronic Arts\\The Sims 3 folder.".into());
    }
    let started = Instant::now();
    let save_dir = resolve_save_dir(path)
        .ok_or_else(|| "No .sims3 save folder or .nhd file found in the selected folder.".to_string())?;
    let user_dir = infer_sims3_user_folder(path);
    let install_dir = find_sims3_install_dir();

    let folder_name = save_dir
        .file_name()
        .and_then(|s| s.to_str())
        .unwrap_or("save.sims3")
        .to_string();
    let world_name = infer_world_name(&save_dir);

    on_progress(ScanProgress {
        stage: "metadata".into(),
        message: "Indexing official Base Game/DLC packages to exclude vanilla assets...".into(),
        files_done: 0,
        files_total: 1,
        chunks_scanned: 0,
        elapsed_ms: started.elapsed().as_millis(),
    });
    let official_tgis = install_dir
        .as_deref()
        .map(build_official_tgi_set)
        .unwrap_or_default();

    let user_index = if let Some(ref udir) = user_dir {
        on_progress(ScanProgress {
            stage: "metadata".into(),
            message: "Indexing Mods/Packages and DCCache from The Sims 3 folder...".into(),
            files_done: 0,
            files_total: 1,
            chunks_scanned: 0,
            elapsed_ms: started.elapsed().as_millis(),
        });
        build_user_mod_index(udir, &official_tgis)
    } else {
        UserModIndex {
            tgi_to_pkg: HashMap::new(),
            inst_to_pkg: HashMap::new(),
            inst_bloom: vec![0u64; 16_384],
            package_count: 0,
            dbc_count: 0,
            ebc_count: 0,
            world_count: 0,
        }
    };

    let mut dbpf_files: Vec<(PathBuf, String)> = Vec::new();
    if let Ok(entries) = fs::read_dir(&save_dir) {
        for ent in entries.flatten() {
            let p = ent.path();
            if !p.is_file() {
                continue;
            }
            let name = ent.file_name().to_string_lossy().to_string();
            let low = name.to_ascii_lowercase();
            if low.ends_with(".nhd") || low.ends_with(".package") || low == "meta.data" {
                dbpf_files.push((p, name));
            }
        }
    }
    dbpf_files.sort_by(|a, b| a.1.cmp(&b.1));

    let total_files = dbpf_files.len();
    on_progress(ScanProgress {
        stage: "metadata".into(),
        message: format!("Scanning {world_name} ({total_files} DBPF files)..."),
        files_done: 0,
        files_total: total_files,
        chunks_scanned: 0,
        elapsed_ms: started.elapsed().as_millis(),
    });

    let mut collector = Sims3Collector::default();
    let mut total_entries = 0usize;

    for (idx, (fp, name)) in dbpf_files.iter().enumerate() {
        on_progress(ScanProgress {
            stage: "deep_mca".into(),
            message: format!("Parsing {name} ({}/{total_files})...", idx + 1),
            files_done: idx,
            files_total: total_files,
            chunks_scanned: total_entries,
            elapsed_ms: started.elapsed().as_millis(),
        });
        total_entries += scan_dbpf_file(fp, name, &official_tgis, &user_index, &mut collector);
    }

    // Record custom world as a detected entry so users immediately see it
    collector.add(
        format!("World: {world_name}"),
        "world file",
        &folder_name,
        format!("{world_name} (.nhd)"),
    );

    let mut sibling_folders = Vec::new();
    if user_dir.is_some() {
        sibling_folders.push(format!(
            "Sims 3 folder ({} .package, {} .dbc, {} .ebc, {} .world)",
            user_index.package_count, user_index.dbc_count, user_index.ebc_count, user_index.world_count
        ));
    }
    let mut warnings = Vec::new();
    if user_dir.is_none() {
        warnings.push("Missing Documents\\Electronic Arts\\The Sims 3 folder (CC filenames unavailable)".into());
    }
    if install_dir.is_none() {
        warnings.push("Sims 3 game install not found (Base Game/DLC TGIs not excluded)".into());
    }

    let mut mods: Vec<DetectedMod> = collector
        .evidence
        .into_iter()
        .map(|(id, mut evidence)| {
            evidence.sort_by(|a, b| b.hit_count.cmp(&a.hit_count));
            evidence.truncate(MAX_EVIDENCE_PER_MOD);
            let total_hits = collector
                .total_hits
                .get(&id)
                .copied()
                .unwrap_or_else(|| evidence.iter().map(|e| e.hit_count).sum());
            let is_unmatched_cc = id.starts_with("CC: ") || id.contains("(unverified DLC)");
            DetectedMod {
                id,
                detected_version: None,
                bucket: if is_unmatched_cc && user_dir.is_some() && !official_tgis.is_empty() {
                    ModBucket::HistoricalRemoved
                } else {
                    ModBucket::Active
                },
                is_client_only: false,
                total_hits,
                evidence,
            }
        })
        .collect();

    mods.sort_by(|a, b| {
        a.bucket
            .cmp(&b.bucket)
            .then_with(|| b.total_hits.cmp(&a.total_hits))
            .then_with(|| a.id.cmp(&b.id))
    });

    let metadata = ScanMetadata {
        level_name: world_name.clone(),
        folder_name,
        mc_version: "The Sims 3".into(),
        data_version: 3,
        loader: "sims3".into(),
        dimensions: vec![world_name],
        total_mca_files: total_files,
        total_chunks_scanned: total_entries,
        total_block_entities_scanned: official_tgis.len(),
        sibling_folders,
        skipped_binary_caches: warnings,
        elapsed_ms: started.elapsed().as_millis(),
    };

    on_progress(ScanProgress {
        stage: "complete".into(),
        message: format!(
            "Scanned {total_entries} DBPF entries · {} mods/CC found (excluded {} official DLC TGIs)",
            mods.len(),
            official_tgis.len()
        ),
        files_done: total_files,
        files_total: total_files,
        chunks_scanned: total_entries,
        elapsed_ms: metadata.elapsed_ms,
    });

    Ok(ScanResult { metadata, mods })
}

pub fn discover_sims3_saves() -> Vec<DetectedSave> {
    let mut out = Vec::new();
    let mut seen = HashSet::new();
    let mut roots = Vec::new();

    if let Some(home) = std::env::var_os("USERPROFILE")
        .or_else(|| std::env::var_os("HOME"))
        .map(PathBuf::from)
    {
        roots.push(home.join("Documents").join("Electronic Arts").join("The Sims 3").join("Saves"));
        roots.push(home.join("OneDrive").join("Documents").join("Electronic Arts").join("The Sims 3").join("Saves"));
    }

    for root in roots {
        let Ok(entries) = fs::read_dir(&root) else {
            continue;
        };
        for ent in entries.flatten() {
            let p = ent.path();
            if !p.is_dir() {
                continue;
            }
            let folder_name = ent.file_name().to_string_lossy().to_string();
            if !folder_name.to_ascii_lowercase().ends_with(".sims3") {
                continue;
            }
            let canon = fs::canonicalize(&p).unwrap_or_else(|_| p.clone());
            if !seen.insert(canon) {
                continue;
            }
            let level_name = infer_world_name(&p);
            let modified_secs = fs::metadata(&p)
                .and_then(|m| m.modified())
                .ok()
                .and_then(|t| t.duration_since(UNIX_EPOCH).ok())
                .map(|d| d.as_secs())
                .unwrap_or(0);
            out.push(DetectedSave {
                path: p,
                level_name,
                folder_name,
                mc_version: "Sims 3".into(),
                launcher: "The Sims 3".into(),
                modified_secs,
            });
        }
    }

    out.sort_by(|a, b| b.modified_secs.cmp(&a.modified_secs));
    out
}
###__INDEXA_FILE_END:rust/src/sims3_scanner.rs
###__INDEXA_FILE_BEGIN:src-tauri/Cargo.toml
[package]
name = "indexa-tauri"
version = "1.0.0"
edition = "2021"
description = "Indexa desktop app (Tauri v2 + native Rust Minecraft save scanner)."

[[bin]]
name = "Indexa"
path = "src/main.rs"

[build-dependencies]
tauri-build = { version = "2", features = [] }

[dependencies]
flate2 = "1.0"
open = "5.3"
rayon = "1.10"
rfd = "0.15"
serde = { version = "1.0", features = ["derive"] }
serde_json = "1.0"
tauri = { version = "2", features = ["custom-protocol"] }
ureq = { version = "2.10", features = ["json"] }
zip = { version = "2.2", default-features = false, features = ["deflate"] }

[profile.release]
opt-level = 3
lto = "thin"
strip = true
panic = "abort"
###__INDEXA_FILE_END:src-tauri/Cargo.toml
###__INDEXA_FILE_BEGIN:src-tauri/build.rs
fn main() {
    tauri_build::build()
}
###__INDEXA_FILE_END:src-tauri/build.rs
###__INDEXA_FILE_BEGIN:src-tauri/tauri.conf.json
{
  "$schema": "https://schema.tauri.app/config/2",
  "productName": "Indexa",
  "version": "1.0.0",
  "identifier": "com.indexa.app",
  "build": {
    "beforeBuildCommand": "npm run build",
    "frontendDist": "../dist"
  },
  "app": {
    "windows": [
      {
        "title": "Indexa",
        "width": 1280,
        "height": 800,
        "minWidth": 860,
        "minHeight": 600,
        "backgroundColor": "#000000"
      }
    ],
    "security": {
      "csp": null
    }
  },
  "bundle": {
    "active": true,
    "targets": "all",
    "icon": [
      "icons/icon.ico"
    ]
  }
}
###__INDEXA_FILE_END:src-tauri/tauri.conf.json
###__INDEXA_FILE_BEGIN:src-tauri/capabilities/default.json
{
  "$schema": "../gen/schemas/desktop-schema.json",
  "identifier": "default",
  "description": "Default capabilities for Indexa",
  "windows": ["main"],
  "permissions": [
    "core:default"
  ]
}
###__INDEXA_FILE_END:src-tauri/capabilities/default.json
###__INDEXA_FILE_BEGIN:src-tauri/src/main.rs
#![cfg_attr(not(debug_assertions), windows_subsystem = "windows")]

#[path = "../../rust/src/nbt.rs"]
mod nbt;
#[path = "../../rust/src/scanner.rs"]
mod scanner;
#[path = "../../rust/src/sims3_scanner.rs"]
mod sims3_scanner;

use serde::Serialize;
use std::path::PathBuf;
use tauri::{Emitter, Manager, PhysicalPosition, PhysicalSize, WindowEvent};

#[cfg(windows)]
fn trim_process_memory() {
    extern "system" {
        fn GetCurrentProcess() -> isize;
        fn GetProcessHeap() -> isize;
        fn HeapCompact(h_heap: isize, dw_flags: u32) -> usize;
        fn SetProcessWorkingSetSize(
            h_process: isize,
            dw_minimum_working_set_size: usize,
            dw_maximum_working_set_size: usize,
        ) -> i32;
    }
    unsafe {
        let heap = GetProcessHeap();
        if heap != 0 {
            let _ = HeapCompact(heap, 0);
        }
        let proc = GetCurrentProcess();
        let _ = SetProcessWorkingSetSize(proc, usize::MAX, usize::MAX);
    }
}

#[cfg(not(windows))]
fn trim_process_memory() {}

#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
struct JsEvidenceRecord {
    source: &'static str,
    location: String,
    hit_count: usize,
    samples: Vec<String>,
}

#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
struct JsDetectedMod {
    id: String,
    #[serde(skip_serializing_if = "Option::is_none")]
    detected_version: Option<String>,
    bucket: &'static str,
    total_hits: usize,
    evidence: Vec<JsEvidenceRecord>,
}

#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
struct JsScanMetadata {
    level_name: String,
    #[serde(skip_serializing_if = "Option::is_none")]
    folder_name: Option<String>,
    mc_version: String,
    data_version: i64,
    loader: String,
    dimensions: Vec<String>,
    total_mca_files: usize,
    total_chunks_scanned: usize,
    total_block_entities_scanned: usize,
    elapsed_ms: u64,
    skipped_binary_caches: Vec<String>,
    sibling_folders: Vec<String>,
}

#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
struct JsScanResult {
    metadata: JsScanMetadata,
    mods: Vec<JsDetectedMod>,
}

#[derive(Clone, Serialize)]
#[serde(rename_all = "camelCase")]
struct JsScanProgress {
    stage: String,
    message: String,
    files_done: usize,
    files_total: usize,
    chunks_scanned: usize,
    block_entities_scanned: usize,
    elapsed_ms: u64,
}

#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
struct JsDetectedSave {
    path: String,
    level_name: String,
    folder_name: String,
    mc_version: String,
    launcher: String,
    modified_secs: u64,
}

fn map_source(raw: &str) -> &'static str {
    match raw {
        "level.dat mod list" => "level_dat_modlist",
        "level.dat registries" => "level_dat_modlist",
        "level.dat datapacks" | "level.dat datapacks (disabled)" => "level_dat_datapacks",
        "level.dat worldgen" => "level_dat_worldgen",
        "level.dat gamerules" => "level_dat_gamerules",
        "datapacks/" => "datapacks_folder",
        "advancements/" => "advancements",
        "stats/" => "stats",
        "playerdata/" => "playerdata",
        "data/*.dat" | "mod folder NBT" | "mod folder data" => "global_data_dat",
        "serverconfig/" => "serverconfig",
        "dimensions/" => "dimension_folder",
        "sibling folder" => "sibling_mod_folder",
        "block palette" => "region_block_palette",
        "biome palette" => "region_biome_palette",
        "structures" => "region_structure",
        "scheduled ticks" => "region_tick",
        "container NBT" => "block_entity_container",
        "chunk attachments" => "block_entity_component",
        "entities/" => "entity_data",
        "poi/" => "poi_data",
        "script mod" | "script assembly" | "DBPF resource" | "package ref" | "world file" | "CC object" | "CC CAS part" | "CC outfit" | "CC texture" | "installed CC/mod" | "placed CC object" => "global_data_dat",
        _ => "global_data_dat",
    }
}

fn map_bucket(b: scanner::ModBucket) -> &'static str {
    match b {
        scanner::ModBucket::Active => "active",
        scanner::ModBucket::HistoricalRemoved => "historical_removed",
        scanner::ModBucket::RequiredDependency => "required_dependency",
        scanner::ModBucket::Unresolved => "unresolved",
    }
}

fn to_js_result(res: scanner::ScanResult) -> JsScanResult {
    let m = res.metadata;
    let folder_name = if m.folder_name.is_empty() {
        None
    } else {
        Some(m.folder_name)
    };
    let loader = match m.loader.as_str() {
        "neoforge" | "forge" | "fabric" | "quilt" | "vanilla" | "sims3" => m.loader,
        _ => "unknown".to_string(),
    };
    JsScanResult {
        metadata: JsScanMetadata {
            level_name: m.level_name,
            folder_name,
            mc_version: m.mc_version,
            data_version: m.data_version,
            loader,
            dimensions: m.dimensions,
            total_mca_files: m.total_mca_files,
            total_chunks_scanned: m.total_chunks_scanned,
            total_block_entities_scanned: m.total_block_entities_scanned,
            elapsed_ms: m.elapsed_ms as u64,
            skipped_binary_caches: m.skipped_binary_caches,
            sibling_folders: m.sibling_folders,
        },
        mods: res
            .mods
            .into_iter()
            .map(|dm| JsDetectedMod {
                id: dm.id,
                detected_version: dm.detected_version,
                bucket: map_bucket(dm.bucket),
                total_hits: dm.total_hits,
                evidence: dm
                    .evidence
                    .into_iter()
                    .map(|ev| JsEvidenceRecord {
                        source: map_source(&ev.source),
                        location: ev.location,
                        hit_count: ev.hit_count,
                        samples: ev.samples,
                    })
                    .collect(),
            })
            .collect(),
    }
}

fn run_native_scan(window: tauri::Window, path: PathBuf) -> Result<JsScanResult, String> {
    let res = scanner::scan_path(&path, &|p| {
        let _ = window.emit(
            "scan-progress",
            JsScanProgress {
                stage: p.stage,
                message: p.message,
                files_done: p.files_done,
                files_total: p.files_total,
                chunks_scanned: p.chunks_scanned,
                block_entities_scanned: 0,
                elapsed_ms: p.elapsed_ms as u64,
            },
        );
    });
    trim_process_memory();
    res.map(to_js_result)
}

#[tauri::command]
async fn pick_and_scan_save(window: tauri::Window) -> Result<Option<JsScanResult>, String> {
    let picked = tauri::async_runtime::spawn_blocking(|| rfd::FileDialog::new().pick_folder())
        .await
        .map_err(|e| format!("Dialog error: {e}"))?;
    let Some(path) = picked else {
        return Ok(None);
    };
    let result = tauri::async_runtime::spawn_blocking(move || run_native_scan(window, path))
        .await
        .map_err(|e| format!("Scan task failed: {e}"))??;
    Ok(Some(result))
}

#[tauri::command]
async fn pick_and_scan_zip(window: tauri::Window) -> Result<Option<JsScanResult>, String> {
    let picked = tauri::async_runtime::spawn_blocking(|| {
        rfd::FileDialog::new()
            .add_filter("Minecraft World Archive", &["zip"])
            .pick_file()
    })
    .await
    .map_err(|e| format!("Dialog error: {e}"))?;
    let Some(path) = picked else {
        return Ok(None);
    };
    let result = tauri::async_runtime::spawn_blocking(move || run_native_scan(window, path))
        .await
        .map_err(|e| format!("Scan task failed: {e}"))??;
    Ok(Some(result))
}

#[tauri::command]
async fn scan_native_path(window: tauri::Window, path: String) -> Result<JsScanResult, String> {
    let pb = PathBuf::from(path);
    tauri::async_runtime::spawn_blocking(move || run_native_scan(window, pb))
        .await
        .map_err(|e| format!("Scan task failed: {e}"))?
}

#[tauri::command]
async fn discover_native_saves() -> Result<Vec<JsDetectedSave>, String> {
    let saves = tauri::async_runtime::spawn_blocking(|| scanner::discover_launcher_saves(&[]))
        .await
        .map_err(|e| format!("Discovery failed: {e}"))?;
    Ok(saves
        .into_iter()
        .map(|s| JsDetectedSave {
            path: s.path.to_string_lossy().into_owned(),
            level_name: s.level_name,
            folder_name: s.folder_name,
            mc_version: s.mc_version,
            launcher: s.launcher,
            modified_secs: s.modified_secs,
        })
        .collect())
}

fn run_sims3_scan(window: tauri::Window, path: PathBuf) -> Result<JsScanResult, String> {
    let res = sims3_scanner::scan_sims3_path(&path, &|p| {
        let _ = window.emit(
            "scan-progress",
            JsScanProgress {
                stage: p.stage,
                message: p.message,
                files_done: p.files_done,
                files_total: p.files_total,
                chunks_scanned: p.chunks_scanned,
                block_entities_scanned: 0,
                elapsed_ms: p.elapsed_ms as u64,
            },
        );
    });
    trim_process_memory();
    res.map(to_js_result)
}

#[tauri::command]
async fn pick_and_scan_sims3_save(window: tauri::Window) -> Result<Option<JsScanResult>, String> {
    let picked = tauri::async_runtime::spawn_blocking(|| rfd::FileDialog::new().pick_folder())
        .await
        .map_err(|e| format!("Dialog error: {e}"))?;
    let Some(path) = picked else {
        return Ok(None);
    };
    let result = tauri::async_runtime::spawn_blocking(move || run_sims3_scan(window, path))
        .await
        .map_err(|e| format!("Sims 3 scan task failed: {e}"))??;
    Ok(Some(result))
}

#[tauri::command]
async fn scan_sims3_path_cmd(window: tauri::Window, path: String) -> Result<JsScanResult, String> {
    let pb = PathBuf::from(path);
    tauri::async_runtime::spawn_blocking(move || run_sims3_scan(window, pb))
        .await
        .map_err(|e| format!("Sims 3 scan task failed: {e}"))?
}

#[tauri::command]
async fn discover_sims3_saves_cmd() -> Result<Vec<JsDetectedSave>, String> {
    let saves = tauri::async_runtime::spawn_blocking(sims3_scanner::discover_sims3_saves)
        .await
        .map_err(|e| format!("Sims 3 discovery failed: {e}"))?;
    Ok(saves
        .into_iter()
        .map(|s| JsDetectedSave {
            path: s.path.to_string_lossy().into_owned(),
            level_name: s.level_name,
            folder_name: s.folder_name,
            mc_version: s.mc_version,
            launcher: s.launcher,
            modified_secs: s.modified_secs,
        })
        .collect())
}

#[tauri::command]
fn trim_memory() {
    trim_process_memory();
}

#[tauri::command]
fn open_external_url(url: String) -> Result<(), String> {
    let trimmed = url.trim();
    if !trimmed.starts_with("https://") && !trimmed.starts_with("http://") {
        return Err("Only http/https URLs are allowed.".into());
    }
    open::that(trimmed).map_err(|e| format!("Could not open URL: {e}"))
}

#[tauri::command]
async fn curseforge_search(
    api_key: String,
    query: String,
    mc_version: Option<String>,
    mod_loader_type: Option<u32>,
) -> Result<serde_json::Value, String> {
    let key = api_key.trim().trim_matches('"').trim_matches('\'').to_string();
    if key.is_empty() {
        return Err("CurseForge API key is empty.".into());
    }
    tauri::async_runtime::spawn_blocking(move || {
        let mut req = ureq::get("https://api.curseforge.com/v1/mods/search")
            .set("x-api-key", &key)
            .set("Accept", "application/json")
            .query("gameId", "432")
            .query("classId", "6")
            .query("searchFilter", &query)
            .query("pageSize", "8");
        if let Some(ref v) = mc_version {
            if !v.is_empty() && v != "Unknown" {
                req = req.query("gameVersion", v);
            }
        }
        if let Some(loader) = mod_loader_type {
            req = req.query("modLoaderType", &loader.to_string());
        }
        let resp = req
            .call()
            .map_err(|e| format!("CurseForge request failed: {e}"))?;
        let json: serde_json::Value = resp
            .into_json()
            .map_err(|e| format!("CurseForge JSON decode failed: {e}"))?;
        Ok(json)
    })
    .await
    .map_err(|e| format!("CurseForge task failed: {e}"))?
}

#[cfg(windows)]
fn fit_window_to_work_area(window: &tauri::WebviewWindow) {
    #[repr(C)]
    struct Rect {
        left: i32,
        top: i32,
        right: i32,
        bottom: i32,
    }
    extern "system" {
        fn SystemParametersInfoW(
            ui_action: u32,
            ui_param: u32,
            pv_param: *mut Rect,
            f_win_ini: u32,
        ) -> i32;
    }
    const SPI_GETWORKAREA: u32 = 0x0030;
    let mut wa = Rect {
        left: 0,
        top: 0,
        right: 0,
        bottom: 0,
    };
    let ok = unsafe { SystemParametersInfoW(SPI_GETWORKAREA, 0, &mut wa, 0) } != 0;
    if !ok {
        return;
    }
    let wa_w = (wa.right - wa.left).max(400);
    let wa_h = (wa.bottom - wa.top).max(300);
    let scale = window.scale_factor().unwrap_or(1.0);
    let pad = (16.0 * scale).round() as i32;
    let max_w = (wa_w - pad).max(400);
    let max_h = (wa_h - pad).max(300);

    let desired_w = (1280.0 * scale).round() as i32;
    let desired_h = (800.0 * scale).round() as i32;
    let cur = window.outer_size().ok();
    let cur_w = cur.map(|s| s.width as i32).unwrap_or(desired_w);
    let cur_h = cur.map(|s| s.height as i32).unwrap_or(desired_h);

    let target_w = cur_w.min(max_w).max(1);
    let target_h = cur_h.min(max_h).max(1);

    let _ = window.set_size(PhysicalSize::new(target_w as u32, target_h as u32));
    let x = wa.left + ((wa_w - target_w) / 2).max(0);
    let y = wa.top + ((wa_h - target_h) / 2).max(0);
    let _ = window.set_position(PhysicalPosition::new(x, y));
}

#[cfg(not(windows))]
fn fit_window_to_work_area(_window: &tauri::WebviewWindow) {}

fn main() {
    tauri::Builder::default()
        .setup(|app| {
            if let Some(window) = app.get_webview_window("main") {
                fit_window_to_work_area(&window);
            }
            Ok(())
        })
        .invoke_handler(tauri::generate_handler![
            pick_and_scan_save,
            pick_and_scan_zip,
            scan_native_path,
            discover_native_saves,
            pick_and_scan_sims3_save,
            scan_sims3_path_cmd,
            discover_sims3_saves_cmd,
            trim_memory,
            curseforge_search,
            open_external_url,
        ])
        .on_window_event(|_window, event| {
            if let WindowEvent::Focused(false) = event {
                trim_process_memory();
            }
        })
        .run(tauri::generate_context!())
        .expect("error while running Indexa desktop application");
}
###__INDEXA_FILE_END:src-tauri/src/main.rs
###__INDEXA_FILE_BEGIN:src/App.tsx
import { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import { ContextMenu, type ContextMenuEntry } from './components/ContextMenu';
import { DesktopInfoDialog } from './components/DesktopInfoDialog';
import { LandingView } from './components/LandingView';
import { ProxyDialog } from './components/ProxyDialog';
import { ReportDocument, type PreviewTone } from './components/ReportDocument';
import { WorkspaceView } from './components/WorkspaceView';
import { buildMarkdownReport, defaultReportBase, downloadTextFile } from './reportExport';
import type { RecentWorldRecord } from './recentWorlds';
import type { DiscoveredWorld } from './saveDiscovery';
import type { DroppedSavePayload } from './scanner/dropEntries';
import { isTauriApp, openExternalUrl } from './desktopBridge';
import type { GameId } from './games';
import { isDesktopBridge } from './scannerBridge';
import type { ResolvedMod } from './types';
import { useSaveScanner } from './useSaveScanner';

type Route = 'landing' | 'app';

const TONE_STORAGE_KEY = 'indexa_preview_tone';
const GAME_STORAGE_KEY = 'indexa_active_game';

function readInitialGame(): GameId {
  try {
    if (typeof localStorage !== 'undefined') {
      const saved = localStorage.getItem(GAME_STORAGE_KEY);
      if (saved === 'sims3') return 'sims3';
    }
  } catch {
    // Ignore storage access errors
  }
  return 'minecraft';
}

function readInitialTone(): PreviewTone {
  try {
    if (typeof localStorage !== 'undefined') {
      const saved = localStorage.getItem(TONE_STORAGE_KEY);
      if (saved === 'dark') return 'dark';
    }
  } catch {
    // Ignore storage access errors
  }
  return 'paper';
}

function readInitialRoute(): Route {
  if (typeof window === 'undefined') return 'landing';
  if (isTauriApp()) return 'app';
  const params = new URLSearchParams(window.location.search);
  if (params.get('autostart') === '1') return 'app';
  return window.location.hash.startsWith('#/app') ? 'app' : 'landing';
}

function setReactInputValue(el: HTMLInputElement, value: string): void {
  const setter = Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, 'value')?.set;
  setter?.call(el, value);
  el.dispatchEvent(new Event('input', { bubbles: true }));
}

export default function App() {
  const [route, setRoute] = useState<Route>(readInitialRoute);
  const [activeGame, setActiveGame] = useState<GameId>(readInitialGame);
  const [tone, setTone] = useState<PreviewTone>(readInitialTone);
  const [hideClientOnly, setHideClientOnly] = useState(false);
  const [selectedIds, setSelectedIds] = useState<Set<string>>(new Set());
  const [focusedModId, setFocusedModId] = useState<string | null>(null);
  const [proxyOpen, setProxyOpen] = useState(false);
  const [desktopInfoOpen, setDesktopInfoOpen] = useState(false);
  const [menuState, setMenuState] = useState<{
    x: number;
    y: number;
    entries: ContextMenuEntry[];
  } | null>(null);

  const folderInputRef = useRef<HTMLInputElement>(null);
  const zipInputRef = useRef<HTMLInputElement>(null);

  const {
    status,
    progress,
    scanResult,
    resolvedMods,
    errorMessage,
    recentWorlds,
    discoveredWorlds,
    proxyUrl,
    setProxyUrl,
    removeRecentWorld,
    clearRecentWorlds,
    clearDiscoveredWorlds,
    locateSavesFolder,
    startScan,
    reResolve,
    cancelScan,
    reset,
  } = useSaveScanner();

  useEffect(() => {
    const folderInput = folderInputRef.current;
    if (folderInput) {
      folderInput.setAttribute('webkitdirectory', '');
      folderInput.setAttribute('directory', '');
    }
  }, []);

  useEffect(() => {
    try {
      if (typeof localStorage !== 'undefined') {
        localStorage.setItem(GAME_STORAGE_KEY, activeGame);
      }
    } catch {
      // Ignore storage access errors
    }
  }, [activeGame]);

  useEffect(() => {
    try {
      if (typeof localStorage !== 'undefined') {
        localStorage.setItem(TONE_STORAGE_KEY, tone);
      }
    } catch {
      // Ignore storage access errors
    }
  }, [tone]);

  useEffect(() => {
    if (!isTauriApp()) return;
    const onLinkClick = (e: MouseEvent) => {
      const target = e.target as HTMLElement | null;
      const anchor = target?.closest('a[href]') as HTMLAnchorElement | null;
      if (!anchor) return;
      const href = anchor.getAttribute('href') ?? '';
      if (/^https?:\/\//i.test(href)) {
        e.preventDefault();
        openExternalUrl(href);
      }
    };
    document.addEventListener('click', onLinkClick);
    return () => document.removeEventListener('click', onLinkClick);
  }, []);

  useEffect(() => {
    if (isTauriApp()) return;
    const onHashChange = () => {
      if (window.location.hash.startsWith('#/app')) {
        setRoute('app');
      } else {
        setRoute('landing');
      }
    };
    window.addEventListener('hashchange', onHashChange);
    return () => window.removeEventListener('hashchange', onHashChange);
  }, []);

  const navigate = useCallback((next: Route) => {
    if (isTauriApp() && next === 'landing') return;
    setRoute(next);
    window.location.hash = next === 'app' ? '#/app' : '#/';
  }, []);

  const handleToggleSelectId = useCallback((id: string, checked: boolean) => {
    setSelectedIds((prev) => {
      const next = new Set(prev);
      if (checked) next.add(id);
      else next.delete(id);
      return next;
    });
  }, []);

  const handleRunDemo = useCallback(() => {
    setSelectedIds(new Set());
    setFocusedModId(null);
    void startScan({ kind: 'demo' });
  }, [startScan]);

  const handlePickFolder = useCallback(() => {
    if (isDesktopBridge()) {
      setSelectedIds(new Set());
      setFocusedModId(null);
      void startScan({ kind: activeGame === 'sims3' ? 'native-sims3' : 'native' });
      return;
    }
    folderInputRef.current?.click();
  }, [startScan, activeGame]);

  const handlePickZip = useCallback(() => {
    if (isTauriApp()) {
      setSelectedIds(new Set());
      setFocusedModId(null);
      void startScan({ kind: 'native-zip' });
      return;
    }
    zipInputRef.current?.click();
  }, [startScan]);

  const handleDropFiles = useCallback(
    (files: FileList) => {
      setSelectedIds(new Set());
      setFocusedModId(null);
      if (files.length === 1 && /\.zip$/i.test(files[0].name)) {
        void startScan({ kind: 'zip', file: files[0] });
      } else {
        void startScan({ kind: 'files', files });
      }
    },
    [startScan]
  );

  const handleDropPayload = useCallback(
    (payload: DroppedSavePayload) => {
      setSelectedIds(new Set());
      setFocusedModId(null);
      void startScan(payload);
    },
    [startScan]
  );

  const handleOpenRecentWorld = useCallback(
    (record: RecentWorldRecord) => {
      setSelectedIds(new Set());
      setFocusedModId(null);
      void startScan({ kind: 'recent', record });
    },
    [startScan]
  );

  const handleLocateSaves = useCallback(() => {
    void locateSavesFolder().then(({ useFallback }) => {
      if (useFallback) {
        folderInputRef.current?.click();
      }
    });
  }, [locateSavesFolder]);

  const handleOpenDiscoveredWorld = useCallback(
    (world: DiscoveredWorld) => {
      setSelectedIds(new Set());
      setFocusedModId(null);
      void startScan({ kind: 'discovered', world });
    },
    [startScan]
  );

  const visibleReportMods = useMemo(
    () => (hideClientOnly ? resolvedMods.filter((m) => m.environment !== 'client') : resolvedMods),
    [hideClientOnly, resolvedMods]
  );

  const openModRowContextMenu = useCallback(
    (e: React.MouseEvent, mod: ResolvedMod) => {
      e.preventDefault();
      e.stopPropagation();
      const isSelected = selectedIds.has(mod.id);
      const entries: ContextMenuEntry[] = [
        {
          type: 'item',
          label: 'Focus Mod Card',
          onSelect: () => {
            setFocusedModId(mod.id);
            document
              .getElementById(`mod-card-${mod.id}`)
              ?.scrollIntoView({ behavior: 'smooth', block: 'start' });
          },
        },
        {
          type: 'item',
          label: isSelected ? 'Deselect from Export' : 'Select for Export',
          onSelect: () => handleToggleSelectId(mod.id, !isSelected),
        },
        { type: 'separator' },
        {
          type: 'item',
          label: 'Copy Mod ID',
          onSelect: () => {
            void navigator.clipboard?.writeText(mod.id);
          },
        },
        {
          type: 'item',
          label: 'Copy Modrinth URL',
          disabled: !mod.modrinth,
          onSelect: () => {
            if (mod.modrinth) void navigator.clipboard?.writeText(mod.modrinth.url);
          },
        },
        {
          type: 'item',
          label: 'Copy CurseForge URL',
          disabled: !mod.curseforge,
          onSelect: () => {
            if (mod.curseforge) void navigator.clipboard?.writeText(mod.curseforge.url);
          },
        },
      ];
      setMenuState({ x: e.clientX, y: e.clientY, entries });
    },
    [selectedIds, handleToggleSelectId]
  );

  useEffect(() => {
    const onContextMenu = (e: MouseEvent) => {
      e.preventDefault();
      const target = e.target as HTMLElement | null;

      if (target instanceof HTMLInputElement && target.type !== 'file') {
        const start = target.selectionStart ?? 0;
        const end = target.selectionEnd ?? 0;
        const hasSelection = end > start;
        const entries: ContextMenuEntry[] = [
          {
            type: 'item',
            label: 'Cut',
            hint: 'Ctrl+X',
            disabled: !hasSelection,
            onSelect: () => {
              const selectedText = target.value.slice(start, end);
              void navigator.clipboard?.writeText(selectedText);
              setReactInputValue(target, target.value.slice(0, start) + target.value.slice(end));
              target.setSelectionRange(start, start);
            },
          },
          {
            type: 'item',
            label: 'Copy',
            hint: 'Ctrl+C',
            disabled: !hasSelection,
            onSelect: () => {
              void navigator.clipboard?.writeText(target.value.slice(start, end));
            },
          },
          {
            type: 'item',
            label: 'Paste',
            hint: 'Ctrl+V',
            onSelect: () => {
              void navigator.clipboard?.readText().then((clip) => {
                if (typeof clip !== 'string') return;
                const next = target.value.slice(0, start) + clip + target.value.slice(end);
                setReactInputValue(target, next);
                const caret = start + clip.length;
                target.setSelectionRange(caret, caret);
              });
            },
          },
          { type: 'separator' },
          {
            type: 'item',
            label: 'Select All',
            hint: 'Ctrl+A',
            onSelect: () => {
              target.focus();
              target.select();
            },
          },
          {
            type: 'item',
            label: 'Clear',
            disabled: target.value.length === 0,
            onSelect: () => setReactInputValue(target, ''),
          },
        ];
        setMenuState({ x: e.clientX, y: e.clientY, entries });
        return;
      }

      if (route === 'landing') {
        setMenuState({
          x: e.clientX,
          y: e.clientY,
          entries: [
            { type: 'item', label: 'Open Web App', onSelect: () => navigate('app') },
            {
              type: 'item',
              label: 'Desktop Engine',
              onSelect: () => setDesktopInfoOpen(true),
            },
          ],
        });
        return;
      }

      const selectedText = window.getSelection()?.toString() ?? '';
      const entries: ContextMenuEntry[] = [];
      if (selectedText) {
        entries.push({
          type: 'item',
          label: 'Copy',
          hint: 'Ctrl+C',
          onSelect: () => {
            void navigator.clipboard?.writeText(selectedText);
          },
        });
        entries.push({ type: 'separator' });
      }
      if (scanResult) {
        entries.push(
          {
            type: 'item',
            label: 'Export Markdown',
            onSelect: () =>
              downloadTextFile(
                buildMarkdownReport(scanResult.metadata, visibleReportMods),
                `${defaultReportBase(scanResult.metadata)}.md`,
                'text/markdown;charset=utf-8'
              ),
          },
          { type: 'separator' },
          {
            type: 'item',
            label: tone === 'paper' ? 'Switch to Dark View' : 'Switch to Light View',
            onSelect: () => setTone((t) => (t === 'paper' ? 'dark' : 'paper')),
          },
          { type: 'separator' }
        );
      }
      entries.push(
        {
          type: 'item',
          label: 'Hide Client-Only',
          checked: hideClientOnly,
          onSelect: () => setHideClientOnly((prev) => !prev),
        },
        { type: 'separator' },
        { type: 'item', label: 'Load Demo World', onSelect: handleRunDemo },
        { type: 'item', label: 'Browse Folder…', onSelect: handlePickFolder },
        { type: 'item', label: 'Import .zip…', onSelect: handlePickZip },
        { type: 'item', label: 'Proxy Settings…', onSelect: () => setProxyOpen(true) }
      );
      setMenuState({ x: e.clientX, y: e.clientY, entries });
    };

    document.addEventListener('contextmenu', onContextMenu);
    return () => document.removeEventListener('contextmenu', onContextMenu);
  }, [
    route,
    scanResult,
    visibleReportMods,
    tone,
    hideClientOnly,
    navigate,
    handleRunDemo,
    handlePickFolder,
    handlePickZip,
  ]);

  return (
    <>
      <input
        ref={folderInputRef}
        type="file"
        multiple
        className="hidden"
        aria-hidden="true"
        tabIndex={-1}
        onChange={(e) => {
          if (e.target.files && e.target.files.length > 0) {
            handleDropFiles(e.target.files);
            e.target.value = '';
          }
        }}
      />
      <input
        ref={zipInputRef}
        type="file"
        accept=".zip"
        className="hidden"
        aria-hidden="true"
        tabIndex={-1}
        onChange={(e) => {
          if (e.target.files && e.target.files.length > 0) {
            handleDropFiles(e.target.files);
            e.target.value = '';
          }
        }}
      />

      {!isTauriApp() && route === 'landing' ? (
        <LandingView
          onOpenApp={() => navigate('app')}
          onOpenDesktopInfo={() => setDesktopInfoOpen(true)}
        />
      ) : (
        <WorkspaceView
          activeGame={activeGame}
          onChangeGame={setActiveGame}
          status={status}
          progress={progress}
          metadata={scanResult?.metadata ?? null}
          mods={resolvedMods}
          errorMessage={errorMessage}
          proxyUrl={proxyUrl}
          hideClientOnly={hideClientOnly}
          onToggleHideClientOnly={setHideClientOnly}
          tone={tone}
          onChangeTone={setTone}
          selectedIds={selectedIds}
          onToggleSelectId={handleToggleSelectId}
          onSetSelectedIds={setSelectedIds}
          focusedModId={focusedModId}
          onFocusMod={setFocusedModId}
          onReturnLanding={() => {
            if (isTauriApp()) {
              setSelectedIds(new Set());
              setFocusedModId(null);
              reset();
            } else {
              navigate('landing');
            }
          }}
          onOpenDesktopInfo={() => setDesktopInfoOpen(true)}
          onOpenProxySettings={() => setProxyOpen(true)}
          onRunDemo={handleRunDemo}
          onPickFolder={handlePickFolder}
          onPickZip={handlePickZip}
          onLocateSaves={handleLocateSaves}
          onDropPayload={handleDropPayload}
          recentWorlds={recentWorlds}
          onOpenRecentWorld={handleOpenRecentWorld}
          onRemoveRecentWorld={removeRecentWorld}
          onClearRecentWorlds={clearRecentWorlds}
          discoveredWorlds={discoveredWorlds}
          onOpenDiscoveredWorld={handleOpenDiscoveredWorld}
          onClearDiscoveredWorlds={clearDiscoveredWorlds}
          onCancelScan={cancelScan}
          onReResolve={() => void reResolve()}
          onModRowContextMenu={openModRowContextMenu}
        />
      )}

      {proxyOpen ? (
        <ProxyDialog
          proxyUrl={proxyUrl}
          onSave={setProxyUrl}
          onReResolve={() => void reResolve()}
          hasScan={Boolean(scanResult)}
          onClose={() => setProxyOpen(false)}
        />
      ) : null}

      {!isTauriApp() && desktopInfoOpen ? (
        <DesktopInfoDialog
          onOpenWebApp={() => navigate('app')}
          onClose={() => setDesktopInfoOpen(false)}
        />
      ) : null}

      {menuState ? (
        <ContextMenu
          x={menuState.x}
          y={menuState.y}
          entries={menuState.entries}
          onClose={() => setMenuState(null)}
        />
      ) : null}
    </>
  );
}
###__INDEXA_FILE_END:src/App.tsx
###__INDEXA_FILE_BEGIN:src/components/ContextMenu.tsx
import { useEffect, useLayoutEffect, useRef, useState } from 'react';
import { Check } from 'lucide-react';
import { clampMenuPosition } from '../contextMenuLayout';

export type ContextMenuEntry =
  | { type: 'separator' }
  | {
      type: 'item';
      label: string;
      hint?: string;
      checked?: boolean;
      disabled?: boolean;
      onSelect: () => void;
    };

interface ContextMenuProps {
  x: number;
  y: number;
  entries: ContextMenuEntry[];
  onClose: () => void;
}

export function ContextMenu({ x, y, entries, onClose }: ContextMenuProps) {
  const menuRef = useRef<HTMLDivElement>(null);
  const [activeIndex, setActiveIndex] = useState<number>(-1);

  useLayoutEffect(() => {
    const el = menuRef.current;
    if (!el) return;
    el.style.setProperty('--menu-x', `${x}px`);
    el.style.setProperty('--menu-y', `${y}px`);
    const rect = el.getBoundingClientRect();
    const clamped = clampMenuPosition(
      { x, y },
      { width: rect.width, height: rect.height },
      { width: window.innerWidth, height: window.innerHeight },
      8
    );
    el.style.setProperty('--menu-x', `${clamped.x}px`);
    el.style.setProperty('--menu-y', `${clamped.y}px`);
    el.focus();
  }, [x, y, entries]);

  useEffect(() => {
    const onPointerDown = (e: PointerEvent) => {
      if (menuRef.current && !menuRef.current.contains(e.target as Node)) {
        onClose();
      }
    };
    const onDismiss = () => onClose();
    const enabledIndices = entries
      .map((entry, idx) => (entry.type === 'item' && !entry.disabled ? idx : -1))
      .filter((idx) => idx >= 0);

    const onKeyDown = (e: KeyboardEvent) => {
      if (e.key === 'Escape') {
        e.preventDefault();
        onClose();
        return;
      }
      if (enabledIndices.length === 0) return;

      if (e.key === 'ArrowDown') {
        e.preventDefault();
        setActiveIndex((prev) => {
          const pos = enabledIndices.indexOf(prev);
          return enabledIndices[(pos + 1) % enabledIndices.length];
        });
      } else if (e.key === 'ArrowUp') {
        e.preventDefault();
        setActiveIndex((prev) => {
          const pos = enabledIndices.indexOf(prev);
          return enabledIndices[(pos - 1 + enabledIndices.length) % enabledIndices.length];
        });
      } else if (e.key === 'Home') {
        e.preventDefault();
        setActiveIndex(enabledIndices[0]);
      } else if (e.key === 'End') {
        e.preventDefault();
        setActiveIndex(enabledIndices[enabledIndices.length - 1]);
      } else if (e.key === 'Enter' || e.key === ' ') {
        const entry = entries[activeIndex];
        if (entry && entry.type === 'item' && !entry.disabled) {
          e.preventDefault();
          entry.onSelect();
          onClose();
        }
      }
    };

    document.addEventListener('pointerdown', onPointerDown);
    document.addEventListener('keydown', onKeyDown);
    window.addEventListener('blur', onDismiss);
    window.addEventListener('resize', onDismiss);
    window.addEventListener('scroll', onDismiss, true);
    return () => {
      document.removeEventListener('pointerdown', onPointerDown);
      document.removeEventListener('keydown', onKeyDown);
      window.removeEventListener('blur', onDismiss);
      window.removeEventListener('resize', onDismiss);
      window.removeEventListener('scroll', onDismiss, true);
    };
  }, [entries, activeIndex, onClose]);

  return (
    <div
      ref={menuRef}
      role="menu"
      tabIndex={-1}
      className="fixed left-[var(--menu-x)] top-[var(--menu-y)] z-50 min-w-[220px] max-w-[280px] border border-neutral-700 bg-black py-1 shadow-[0_12px_32px_rgba(0,0,0,0.85)] focus:outline-none select-none"
      onContextMenu={(e) => e.preventDefault()}
    >
      {entries.map((entry, idx) => {
        if (entry.type === 'separator') {
          return <div key={`sep-${idx}`} role="separator" className="my-1 h-px bg-neutral-800" />;
        }
        const isActive = activeIndex === idx;
        return (
          <button
            key={`${entry.label}-${idx}`}
            type="button"
            role="menuitem"
            disabled={entry.disabled}
            onMouseEnter={() => {
              if (!entry.disabled) setActiveIndex(idx);
            }}
            onClick={() => {
              if (entry.disabled) return;
              entry.onSelect();
              onClose();
            }}
            className={`w-full px-3 py-1.5 text-left text-xs flex items-center justify-between gap-4 transition-colors ${
              entry.disabled
                ? 'text-neutral-600 cursor-not-allowed'
                : isActive
                  ? 'bg-white text-black cursor-pointer'
                  : 'bg-black text-neutral-200 hover:bg-white hover:text-black cursor-pointer'
            }`}
          >
            <span className="flex items-center gap-2 min-w-0 truncate">
              <span className="w-3 shrink-0 flex items-center justify-center">
                {entry.checked ? <Check className="w-3 h-3" strokeWidth={2.5} /> : null}
              </span>
              <span className="truncate">{entry.label}</span>
            </span>
            {entry.hint ? (
              <span
                className={`font-mono text-[10px] shrink-0 ${
                  entry.disabled
                    ? 'text-neutral-700'
                    : isActive
                      ? 'text-neutral-700'
                      : 'text-neutral-500'
                }`}
              >
                {entry.hint}
              </span>
            ) : null}
          </button>
        );
      })}
    </div>
  );
}
###__INDEXA_FILE_END:src/components/ContextMenu.tsx
###__INDEXA_FILE_BEGIN:src/components/Controls.tsx
import { useEffect, useId, useRef, useState } from 'react';
import { Check, ChevronDown } from 'lucide-react';

interface SharpCheckboxProps {
  checked: boolean;
  onChange: (checked: boolean) => void;
  label?: string;
  ariaLabel?: string;
  bordered?: boolean;
  className?: string;
  disabled?: boolean;
}

export function SharpCheckbox({
  checked,
  onChange,
  label,
  ariaLabel,
  bordered = false,
  className = '',
  disabled = false,
}: SharpCheckboxProps) {
  const baseClass = bordered
    ? 'h-8 px-2.5 border border-neutral-800 bg-black text-xs text-neutral-200 hover:border-neutral-500 hover:text-white transition-colors whitespace-nowrap shrink-0 flex items-center gap-2 cursor-pointer select-none disabled:opacity-40 disabled:cursor-not-allowed'
    : 'inline-flex items-center gap-2 cursor-pointer select-none text-left disabled:opacity-40 disabled:cursor-not-allowed';

  return (
    <button
      type="button"
      role="checkbox"
      aria-checked={checked}
      aria-label={ariaLabel ?? label}
      disabled={disabled}
      onClick={(e) => {
        e.stopPropagation();
        onChange(!checked);
      }}
      className={`${baseClass} ${className}`}
    >
      <span
        className={`w-3.5 h-3.5 shrink-0 border flex items-center justify-center transition-colors ${
          checked
            ? 'border-white bg-white text-black'
            : 'border-neutral-600 bg-black text-transparent hover:border-neutral-300'
        }`}
      >
        <Check className="w-2.5 h-2.5" strokeWidth={3} />
      </span>
      {label ? <span>{label}</span> : null}
    </button>
  );
}

export interface SelectOption<T extends string = string> {
  value: T;
  label: string;
}

interface SharpSelectProps<T extends string = string> {
  value: T;
  onChange: (value: T) => void;
  options: SelectOption<T>[];
  size?: 'sm' | 'md';
  placement?: 'up' | 'down';
  align?: 'left' | 'right';
  ariaLabel: string;
  className?: string;
}

export function SharpSelect<T extends string = string>({
  value,
  onChange,
  options,
  size = 'sm',
  placement = 'down',
  align = 'left',
  ariaLabel,
  className = '',
}: SharpSelectProps<T>) {
  const [open, setOpen] = useState(false);
  const [activeIndex, setActiveIndex] = useState(0);
  const rootRef = useRef<HTMLDivElement>(null);
  const listboxId = useId();

  const selectedIndex = Math.max(
    0,
    options.findIndex((o) => o.value === value)
  );
  const selected = options[selectedIndex];

  useEffect(() => {
    if (!open) return;
    setActiveIndex(selectedIndex);
    const onPointerDown = (e: PointerEvent) => {
      if (rootRef.current && !rootRef.current.contains(e.target as Node)) {
        setOpen(false);
      }
    };
    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape') {
        e.preventDefault();
        setOpen(false);
      } else if (e.key === 'ArrowDown') {
        e.preventDefault();
        setActiveIndex((prev) => (prev + 1) % options.length);
      } else if (e.key === 'ArrowUp') {
        e.preventDefault();
        setActiveIndex((prev) => (prev - 1 + options.length) % options.length);
      } else if (e.key === 'Home') {
        e.preventDefault();
        setActiveIndex(0);
      } else if (e.key === 'End') {
        e.preventDefault();
        setActiveIndex(options.length - 1);
      } else if (e.key === 'Enter' || e.key === ' ') {
        e.preventDefault();
        const opt = options[activeIndex];
        if (opt) {
          onChange(opt.value);
          setOpen(false);
        }
      }
    };
    document.addEventListener('pointerdown', onPointerDown);
    document.addEventListener('keydown', onKey);
    return () => {
      document.removeEventListener('pointerdown', onPointerDown);
      document.removeEventListener('keydown', onKey);
    };
  }, [open, activeIndex, options, onChange, selectedIndex]);

  const heightClass = size === 'md' ? 'h-8' : 'h-7';
  const placementClass = placement === 'up' ? 'bottom-full mb-1' : 'top-full mt-1';
  const alignClass = align === 'right' ? 'right-0' : 'left-0';

  return (
    <div ref={rootRef} className={`relative shrink-0 ${className}`}>
      <button
        type="button"
        aria-haspopup="listbox"
        aria-expanded={open}
        aria-controls={listboxId}
        aria-label={ariaLabel}
        onClick={() => setOpen((prev) => !prev)}
        className={`${heightClass} px-2.5 border bg-black font-mono text-[11px] text-neutral-200 flex items-center justify-between gap-2 transition-colors whitespace-nowrap w-full cursor-pointer ${
          open ? 'border-white text-white' : 'border-neutral-800 hover:border-neutral-500 hover:text-white'
        }`}
      >
        <span className="truncate">{selected?.label ?? ''}</span>
        <ChevronDown
          className={`w-3 h-3 text-neutral-500 shrink-0 transition-transform duration-150 ${
            open ? 'rotate-180 text-white' : ''
          }`}
          strokeWidth={1.7}
        />
      </button>
      {open ? (
        <ul
          id={listboxId}
          role="listbox"
          aria-label={ariaLabel}
          className={`absolute z-50 min-w-full w-max border border-neutral-700 bg-black py-0.5 ${placementClass} ${alignClass}`}
        >
          {options.map((opt, idx) => {
            const isSelected = opt.value === value;
            const isHighlighted = idx === activeIndex;
            return (
              <li key={opt.value} role="option" aria-selected={isSelected}>
                <button
                  type="button"
                  onMouseEnter={() => setActiveIndex(idx)}
                  onClick={() => {
                    onChange(opt.value);
                    setOpen(false);
                  }}
                  className={`w-full px-2.5 py-1.5 font-mono text-[11px] flex items-center justify-between gap-3 text-left transition-colors whitespace-nowrap cursor-pointer ${
                    isSelected
                      ? 'bg-white text-black font-medium'
                      : isHighlighted
                        ? 'bg-neutral-900 text-white'
                        : 'bg-black text-neutral-300'
                  }`}
                >
                  <span>{opt.label}</span>
                  {isSelected ? <Check className="w-3 h-3 shrink-0" strokeWidth={2.5} /> : null}
                </button>
              </li>
            );
          })}
        </ul>
      ) : null}
    </div>
  );
}
###__INDEXA_FILE_END:src/components/Controls.tsx
###__INDEXA_FILE_BEGIN:src/components/DesktopInfoDialog.tsx
import { useState } from 'react';
import { Download, X } from 'lucide-react';
import { downloadWindowsLauncherBat } from '../windowsLauncher';

interface DesktopInfoDialogProps {
  onOpenWebApp: () => void;
  onClose: () => void;
}

export function DesktopInfoDialog({ onOpenWebApp, onClose }: DesktopInfoDialogProps) {
  const [status, setStatus] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);

  const handleDownloadBat = async () => {
    setBusy(true);
    setStatus(null);
    try {
      const outcome = await downloadWindowsLauncherBat();
      setStatus(
        outcome === 'saved'
          ? 'Saved build_indexa_tauri.bat. Double-click it anywhere on Windows to build Indexa.exe.'
          : null
      );
    } catch (err) {
      setStatus(err instanceof Error ? err.message : 'Unable to download launcher script.');
    } finally {
      setBusy(false);
    }
  };

  return (
    <div
      className="fixed inset-0 z-50 bg-black/80 flex items-center justify-center p-4"
      onClick={onClose}
      role="dialog"
      aria-modal="true"
      aria-label="Desktop EXE Builder"
    >
      <div
        className="w-full max-w-lg border border-neutral-700 bg-black text-white"
        onClick={(e) => e.stopPropagation()}
      >
        <div className="px-4 py-3 border-b border-neutral-800 flex items-center justify-between gap-3">
          <h2 className="text-sm font-medium text-white">Windows Desktop App (Indexa.exe)</h2>
          <button
            type="button"
            onClick={onClose}
            aria-label="Close dialog"
            className="p-1 text-neutral-400 hover:text-white cursor-pointer"
          >
            <X className="w-4 h-4" strokeWidth={1.6} />
          </button>
        </div>
        <div className="p-4 space-y-3 text-xs leading-relaxed text-neutral-300">
          <p>
            Download <code className="font-mono text-neutral-100">build_indexa_tauri.bat</code> — a standalone, self-contained Windows builder that embeds the full React UI and Rust scanner source tree, installs Node.js / Rust / MSVC tools if needed, and outputs <code className="font-mono text-neutral-100">Indexa.exe</code> into your Downloads folder.
          </p>
          <p>
            Built with <code className="font-mono text-neutral-100">Tauri v2</code> + Windows WebView2 for a 1:1 UI match with the web app, native multi-threaded Rust scanning speed, and automatic memory trimming when unfocused or idle.
          </p>
          <pre className="border border-neutral-800 bg-neutral-950 p-2.5 font-mono text-[11px] text-neutral-200 overflow-x-auto">
            python3 scripts/sync_launcher_tauri.py   # refresh .bat after edits
          </pre>
          {status ? <p className="font-mono text-[11px] text-neutral-200">{status}</p> : null}
          <div className="pt-2 border-t border-neutral-900 flex flex-wrap items-center justify-end gap-2">
            <button
              type="button"
              disabled={busy}
              onClick={() => void handleDownloadBat()}
              className="h-8 px-3 border border-white bg-white text-black text-xs font-medium hover:bg-neutral-200 disabled:opacity-40 transition-colors inline-flex items-center gap-1.5 cursor-pointer"
            >
              <Download className="w-3.5 h-3.5" strokeWidth={1.6} />
              <span>Download build_indexa_tauri.bat</span>
            </button>
            <button
              type="button"
              onClick={() => {
                onClose();
                onOpenWebApp();
              }}
              className="h-8 px-3 border border-neutral-700 bg-black text-xs text-white hover:bg-white hover:text-black transition-colors cursor-pointer"
            >
              Open Web App
            </button>
          </div>
        </div>
      </div>
    </div>
  );
}
###__INDEXA_FILE_END:src/components/DesktopInfoDialog.tsx
###__INDEXA_FILE_BEGIN:src/components/GameDialPicker.tsx
import React, { useCallback, useEffect, useRef, useState } from 'react';
import type { GameDefinition, GameId } from '../games';

interface GameDialPickerProps {
  games: readonly GameDefinition[];
  value: GameId;
  onChange: (gameId: GameId) => void;
}

/**
 * 1:1 iOS-style 3D cylinder wheel dial picker modeled directly on Backwoods-Wiki TitleDialPicker.
 * Dynamically renders any number of games from GAME_REGISTRY.
 */
export function GameDialPicker({ games, value, onChange }: GameDialPickerProps) {
  const initialIndex = Math.max(
    0,
    games.findIndex((g) => g.id === value)
  );
  const [position, setPosition] = useState<number>(initialIndex);
  const [selectedIndex, setSelectedIndex] = useState<number>(initialIndex);
  const [isDragging, setIsDragging] = useState<boolean>(false);

  const dragStartY = useRef<number>(0);
  const dragStartPos = useRef<number>(0);
  const positionRef = useRef<number>(initialIndex);
  const valueRef = useRef<GameId>(value);
  const animFrameId = useRef<number | null>(null);
  const isSettling = useRef<boolean>(false);
  const onChangeRef = useRef(onChange);
  const gamesRef = useRef(games);

  onChangeRef.current = onChange;
  gamesRef.current = games;
  positionRef.current = position;
  valueRef.current = value;

  const itemHeight = 44;
  const viewportHeight = 48;

  const maxIndex = Math.max(0, games.length - 1);
  const widestCh = Math.max(...games.map((g) => g.dialWidthCh), 6);

  const animateToTarget = useCallback((targetIndex: number, notifyParent = true) => {
    if (animFrameId.current !== null) {
      cancelAnimationFrame(animFrameId.current);
      animFrameId.current = null;
    }

    const clamped = Math.max(0, Math.min(gamesRef.current.length - 1, targetIndex));
    isSettling.current = true;

    const step = () => {
      const prev = positionRef.current;
      const diff = clamped - prev;
      if (Math.abs(diff) < 0.005) {
        isSettling.current = false;
        animFrameId.current = null;
        positionRef.current = clamped;
        setPosition(clamped);
        setSelectedIndex(clamped);
        const chosen = gamesRef.current[clamped];
        if (notifyParent && chosen && chosen.id !== valueRef.current) {
          onChangeRef.current(chosen.id);
        }
        return;
      }
      const next = prev + diff * 0.22;
      positionRef.current = next;
      setPosition(next);
      animFrameId.current = requestAnimationFrame(step);
    };

    animFrameId.current = requestAnimationFrame(step);
  }, []);

  // Only sync when the controlled `value` prop actually changes externally.
  useEffect(() => {
    const idx = gamesRef.current.findIndex((g) => g.id === value);
    if (idx < 0 || isDragging) return;
    if (Math.round(positionRef.current) !== idx) {
      animateToTarget(idx, false);
    } else if (selectedIndex !== idx) {
      setSelectedIndex(idx);
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [value]);

  const handleDragEnd = useCallback(() => {
    if (!isDragging) return;
    setIsDragging(false);
    const targetIndex = Math.max(
      0,
      Math.min(gamesRef.current.length - 1, Math.round(positionRef.current))
    );
    animateToTarget(targetIndex);
  }, [isDragging, animateToTarget]);

  const handlePointerDown = (clientY: number) => {
    if (animFrameId.current !== null) {
      cancelAnimationFrame(animFrameId.current);
      animFrameId.current = null;
    }
    isSettling.current = false;
    setIsDragging(true);
    dragStartY.current = clientY;
    dragStartPos.current = positionRef.current;
  };

  const handlePointerMove = useCallback(
    (clientY: number) => {
      if (!isDragging) return;
      const deltaY = clientY - dragStartY.current;
      const posDelta = -deltaY / itemHeight;
      const rawPos = dragStartPos.current + posDelta;

      let boundedPos = rawPos;
      if (rawPos < 0) {
        boundedPos = rawPos * 0.3;
      } else if (rawPos > maxIndex) {
        boundedPos = maxIndex + (rawPos - maxIndex) * 0.3;
      }
      setPosition(boundedPos);
    },
    [isDragging, maxIndex]
  );

  useEffect(() => {
    if (!isDragging) return;
    const onMove = (e: MouseEvent) => handlePointerMove(e.clientY);
    const onUp = () => handleDragEnd();
    window.addEventListener('mousemove', onMove);
    window.addEventListener('mouseup', onUp);
    return () => {
      window.removeEventListener('mousemove', onMove);
      window.removeEventListener('mouseup', onUp);
    };
  }, [isDragging, handlePointerMove, handleDragEnd]);

  useEffect(() => {
    return () => {
      if (animFrameId.current !== null) {
        cancelAnimationFrame(animFrameId.current);
      }
    };
  }, []);

  const handleWheel = (e: React.WheelEvent) => {
    e.preventDefault();
    if (isDragging) return;
    const delta = e.deltaY > 0 ? 1 : -1;
    const nextIndex = Math.max(0, Math.min(maxIndex, selectedIndex + delta));
    if (nextIndex !== selectedIndex) {
      animateToTarget(nextIndex);
    }
  };

  const handleKeyDown = (e: React.KeyboardEvent) => {
    if (e.key === 'ArrowDown' || e.key === 'ArrowRight') {
      e.preventDefault();
      animateToTarget(Math.min(maxIndex, selectedIndex + 1));
    } else if (e.key === 'ArrowUp' || e.key === 'ArrowLeft') {
      e.preventDefault();
      animateToTarget(Math.max(0, selectedIndex - 1));
    }
  };

  const clampedPos = Math.max(0, Math.min(maxIndex, position));
  const lowIdx = Math.floor(clampedPos);
  const highIdx = Math.min(maxIndex, lowIdx + 1);
  const frac = clampedPos - lowIdx;
  const lowW = games[lowIdx]?.dialWidthCh ?? widestCh;
  const highW = games[highIdx]?.dialWidthCh ?? lowW;
  const displayWidthCh = lowW + (highW - lowW) * frac;

  return (
    <span
      role="listbox"
      aria-label="Select game"
      tabIndex={0}
      onKeyDown={handleKeyDown}
      onMouseDown={(e) => {
        e.preventDefault();
        handlePointerDown(e.clientY);
      }}
      onTouchStart={(e) => {
        if (e.touches.length === 1) {
          handlePointerDown(e.touches[0].clientY);
        }
      }}
      onTouchMove={(e) => {
        if (isDragging && e.touches.length === 1) {
          handlePointerMove(e.touches[0].clientY);
        }
      }}
      onTouchEnd={handleDragEnd}
      onWheel={handleWheel}
      style={{
        height: `${viewportHeight}px`,
        width: `${displayWidthCh}ch`,
      }}
      className={`relative inline-flex items-center justify-center align-middle overflow-hidden select-none touch-none ${
        isDragging ? 'cursor-grabbing' : 'cursor-grab'
      }`}
      title="Scroll, drag, or click to switch game"
    >
      <span
        className="relative w-full h-full flex items-center justify-center"
        style={{ perspective: '400px', transformStyle: 'preserve-3d' }}
      >
        {games.map((game, idx) => {
          const offset = idx - position;
          const absOffset = Math.abs(offset);
          if (absOffset > 2.0) return null;

          const translateY = offset * itemHeight;
          const rotateX = -offset * 35;
          const scale = Math.max(0.7, 1 - absOffset * 0.15);
          const opacity = Math.max(0, 1 - absOffset * 0.85);
          const isCenter = absOffset < 0.35;

          return (
            <span
              key={game.id}
              role="option"
              aria-selected={idx === selectedIndex}
              onClick={(e) => {
                e.stopPropagation();
                if (!isDragging) {
                  if (idx !== selectedIndex) {
                    animateToTarget(idx);
                  } else if (games.length > 1) {
                    animateToTarget((idx + 1) % games.length);
                  }
                }
              }}
              style={{
                height: `${itemHeight}px`,
                transform: `translateY(${translateY}px) rotateX(${rotateX}deg) scale(${scale})`,
                opacity,
                zIndex: Math.round(10 - absOffset * 2),
              }}
              className={`absolute left-0 right-0 flex items-center justify-center whitespace-nowrap font-editorial font-normal tracking-[-0.02em] select-none transition-colors duration-75 ${
                isCenter ? 'text-white' : 'text-neutral-500'
              }`}
            >
              {game.label}
            </span>
          );
        })}
      </span>
    </span>
  );
}
###__INDEXA_FILE_END:src/components/GameDialPicker.tsx
###__INDEXA_FILE_BEGIN:src/components/LandingView.tsx
interface LandingViewProps {
  onOpenApp: () => void;
  onOpenDesktopInfo: () => void;
}

export function LandingView({ onOpenApp, onOpenDesktopInfo }: LandingViewProps) {
  return (
    <div className="relative min-h-dvh w-full bg-black text-white flex flex-col items-center justify-center px-6 overflow-hidden select-none">
      <div className="pointer-events-none fixed inset-0 bg-quota-pattern opacity-100" />
      <main className="relative z-10 max-w-4xl flex flex-col items-center text-center">
        <h1 className="font-editorial font-normal leading-none tracking-[-0.03em] text-white text-[clamp(3.75rem,11vw,8.5rem)] animate-title-in">
          Indexa
        </h1>
        <div className="mt-10 flex flex-col sm:flex-row items-stretch sm:items-center justify-center gap-3 w-full sm:w-auto animate-cta-in">
          <button
            type="button"
            onClick={onOpenDesktopInfo}
            className="min-h-[44px] px-7 border border-neutral-700 bg-black text-white text-sm tracking-[0.14em] uppercase transition-colors duration-150 hover:bg-white hover:text-black hover:border-white whitespace-nowrap shrink-0 cursor-pointer"
          >
            Desktop Engine
          </button>
          <button
            type="button"
            onClick={onOpenApp}
            className="min-h-[44px] px-7 border border-neutral-700 bg-black text-white text-sm tracking-[0.14em] uppercase transition-colors duration-150 hover:bg-white hover:text-black hover:border-white whitespace-nowrap shrink-0 cursor-pointer"
          >
            Open Web App
          </button>
        </div>
      </main>
      <p className="absolute bottom-6 inset-x-6 z-10 text-center text-xs tracking-wide text-neutral-500">
        Minecraft Java 1.13+ save scanner · NeoForge, Forge, Fabric, Quilt · Modrinth &amp; CurseForge links
      </p>
    </div>
  );
}
###__INDEXA_FILE_END:src/components/LandingView.tsx
###__INDEXA_FILE_BEGIN:src/components/ProxyDialog.tsx
import { useState } from 'react';
import { X } from 'lucide-react';
import { isTauriApp } from '../desktopBridge';
import { clearResolverCache, getResolverCacheStats, normalizeCurseForgeInput } from '../modResolver';

interface ProxyDialogProps {
  proxyUrl: string;
  onSave: (url: string) => void;
  onReResolve: () => void;
  hasScan: boolean;
  onClose: () => void;
}

function formatCacheStats(): string {
  const { entries, bytes } = getResolverCacheStats();
  if (entries === 0) return 'Lookup cache: empty';
  const kb = bytes >= 1024 ? `${(bytes / 1024).toFixed(1)} KB` : `${bytes} B`;
  return `Lookup cache: ${entries} mods (${kb})`;
}

export function ProxyDialog({
  proxyUrl,
  onSave,
  onReResolve,
  hasScan,
  onClose,
}: ProxyDialogProps) {
  const [draft, setDraft] = useState(proxyUrl);
  const [cacheNotice, setCacheNotice] = useState<string>(formatCacheStats);
  const cfMode = normalizeCurseForgeInput(draft).mode;
  const webRawKeyWarning = !isTauriApp() && cfMode === 'apikey';

  return (
    <div
      className="fixed inset-0 z-50 bg-black/80 flex items-center justify-center p-4"
      onClick={onClose}
      role="dialog"
      aria-modal="true"
      aria-label="CurseForge Proxy Settings"
    >
      <div
        className="w-full max-w-md border border-neutral-700 bg-black text-white"
        onClick={(e) => e.stopPropagation()}
      >
        <div className="px-4 py-3 border-b border-neutral-800 flex items-center justify-between gap-3">
          <h2 className="text-sm font-medium text-white">Resolver Settings</h2>
          <button
            type="button"
            onClick={onClose}
            aria-label="Close settings"
            className="p-1 text-neutral-400 hover:text-white cursor-pointer"
          >
            <X className="w-4 h-4" strokeWidth={1.6} />
          </button>
        </div>
        <div className="p-4 space-y-4">
          <div className="space-y-1.5">
            <label htmlFor="cf-proxy-input" className="block text-xs text-neutral-300">
              {isTauriApp()
                ? 'CurseForge API Key or Proxy URL (optional)'
                : 'CurseForge Proxy URL (optional)'}
            </label>
            <input
              id="cf-proxy-input"
              type="text"
              spellCheck={false}
              value={draft}
              onChange={(e) => setDraft(e.target.value)}
              placeholder={
                isTauriApp()
                  ? '$2a$10$... or https://your-proxy.example.com/v1'
                  : 'https://your-proxy.example.com/v1'
              }
              className="w-full h-8 px-2.5 border border-neutral-800 bg-black font-mono text-[11px] text-white placeholder:text-neutral-600 focus:border-neutral-500 focus:outline-none"
            />
            <p className="text-[11px] leading-relaxed text-neutral-500">
              {webRawKeyWarning ? (
                <span className="text-neutral-300">
                  Direct API keys only work inside the desktop <code className="font-mono text-white">Indexa.exe</code> (browser CORS blocks direct CurseForge requests). On the web, supply an <code className="font-mono text-white">https://</code> proxy URL.
                </span>
              ) : isTauriApp() ? (
                <>
                  Modrinth resolves directly without credentials. Paste your CurseForge API key (quotes optional) or a proxy exposing <code className="font-mono text-neutral-300">/mods/search</code>.
                </>
              ) : (
                <>
                  Modrinth resolves directly without credentials. Leave blank to skip CurseForge safely, or supply a proxy exposing <code className="font-mono text-neutral-300">/mods/search</code>.
                </>
              )}
            </p>
          </div>
          <div className="pt-2 border-t border-neutral-900 flex flex-wrap items-center justify-between gap-2">
            <button
              type="button"
              onClick={() => {
                clearResolverCache();
                setCacheNotice('Lookup cache cleared (0 mods).');
              }}
              className="h-8 px-2.5 border border-neutral-800 bg-black text-xs text-neutral-300 hover:border-neutral-500 hover:text-white transition-colors cursor-pointer"
            >
              Clear Cache
            </button>
            <div className="flex items-center gap-2">
              {hasScan ? (
                <button
                  type="button"
                  onClick={() => {
                    onSave(draft);
                    onReResolve();
                    onClose();
                  }}
                  className="h-8 px-3 border border-neutral-700 bg-black text-xs text-white hover:bg-white hover:text-black transition-colors cursor-pointer"
                >
                  Save &amp; Re-resolve
                </button>
              ) : null}
              <button
                type="button"
                onClick={() => {
                  onSave(draft);
                  onClose();
                }}
                className="h-8 px-3 border border-white bg-white text-black text-xs font-medium hover:bg-neutral-200 transition-colors cursor-pointer"
              >
                Save
              </button>
            </div>
          </div>
          <p className="font-mono text-[11px] text-neutral-500">{cacheNotice}</p>
        </div>
      </div>
    </div>
  );
}
###__INDEXA_FILE_END:src/components/ProxyDialog.tsx
###__INDEXA_FILE_BEGIN:src/components/ReportDocument.tsx
import { ExternalLink } from 'lucide-react';
import type { ModBucket, ResolvedMod, ScanMetadata } from '../types';

export type PreviewTone = 'paper' | 'dark';

interface ReportDocumentProps {
  metadata: ScanMetadata;
  mods: ResolvedMod[];
  tone: PreviewTone;
  focusedModId?: string | null;
}

const BUCKET_META: Record<
  ModBucket,
  {
    label: string;
    partLabel: string;
    paperHeader: string;
    paperAccent: string;
  }
> = {
  active: {
    label: 'Active',
    partLabel: 'ACTIVE MODS',
    paperHeader: 'border-b border-emerald-200 bg-emerald-50/80',
    paperAccent: 'text-emerald-700',
  },
  required_dependency: {
    label: 'Required Dependency',
    partLabel: 'REQUIRED DEPENDENCIES',
    paperHeader: 'border-b border-blue-200 bg-blue-50/80',
    paperAccent: 'text-blue-700',
  },
  historical_removed: {
    label: 'Removed Trace',
    partLabel: 'HISTORICAL / REMOVED TRACES',
    paperHeader: 'border-b border-amber-200 bg-amber-50/80',
    paperAccent: 'text-amber-800',
  },
  unresolved: {
    label: 'Unresolved',
    partLabel: 'UNRESOLVED NAMESPACES',
    paperHeader: 'border-b border-neutral-300 bg-neutral-100',
    paperAccent: 'text-neutral-700',
  },
};

const BUCKET_ORDER: ModBucket[] = [
  'active',
  'required_dependency',
  'historical_removed',
  'unresolved',
];

const SOURCE_LABELS: Record<string, string> = {
  level_dat_modlist: 'level.dat mod list',
  level_dat_datapacks: 'level.dat datapacks',
  level_dat_worldgen: 'level.dat worldgen',
  level_dat_gamerules: 'level.dat gamerules',
  datapacks_folder: 'datapacks/',
  advancements: 'advancements/',
  stats: 'stats/',
  playerdata: 'playerdata/',
  global_data_dat: 'data/*.dat',
  serverconfig: 'serverconfig/',
  dimension_folder: 'dimensions/',
  sibling_mod_folder: 'save folder',
  region_block_palette: 'block palette',
  region_biome_palette: 'biome palette',
  region_structure: 'structures',
  region_tick: 'scheduled ticks',
  block_entity_container: 'container NBT',
  block_entity_component: 'data components',
  entity_data: 'entities/',
  poi_data: 'poi/',
};

export function ReportDocument({
  metadata,
  mods,
  tone,
  focusedModId = null,
}: ReportDocumentProps) {
  const isPaper = tone === 'paper';
  const sheetClass = isPaper
    ? 'bg-white text-neutral-950'
    : 'bg-black text-neutral-200';

  const grouped = BUCKET_ORDER.map((bucket) => ({
    bucket,
    items: mods.filter((m) => m.bucket === bucket),
  })).filter((g) => g.items.length > 0);

  let cardIndex = 0;

  return (
    <article
      className={`w-full ${sheetClass}`}
      aria-label={`${metadata.levelName} mod scan report`}
    >
      <header
        className={`pb-4 mb-5 border-b ${
          isPaper ? 'border-neutral-300' : 'border-neutral-800'
        }`}
      >
        <h1
          className={`flex flex-wrap items-baseline gap-x-2.5 gap-y-1 font-semibold tracking-[-0.015em] leading-tight [text-wrap:balance] ${
            isPaper
              ? 'text-[22px] sm:text-[24px] text-neutral-950'
              : 'text-[20px] sm:text-[22px] text-white'
          }`}
        >
          <span>{metadata.levelName}</span>
          {metadata.folderName ? (
            <span className="font-mono font-normal text-[12px] tracking-normal text-neutral-500">
              {metadata.folderName}
            </span>
          ) : null}
        </h1>
        <div
          className={`mt-2.5 flex flex-col gap-1 text-[11px] leading-[1.45] ${
            isPaper ? 'text-neutral-600' : 'text-neutral-500'
          }`}
        >
          <div className="flex flex-wrap items-baseline gap-x-4 gap-y-1">
            <span>
              <strong className={isPaper ? 'font-semibold text-neutral-800' : 'text-neutral-300'}>
                Version
              </strong>{' '}
              <span className="font-mono tabular-nums">{metadata.mcVersion}</span>
            </span>
            <span>
              <strong className={isPaper ? 'font-semibold text-neutral-800' : 'text-neutral-300'}>
                Loader
              </strong>{' '}
              <span className="font-mono">{metadata.loader}</span>
            </span>
            <span>
              <strong className={isPaper ? 'font-semibold text-neutral-800' : 'text-neutral-300'}>
                DataVersion
              </strong>{' '}
              <span className="font-mono tabular-nums">{metadata.dataVersion || '—'}</span>
            </span>
            <span>
              <strong className={isPaper ? 'font-semibold text-neutral-800' : 'text-neutral-300'}>
                Mods
              </strong>{' '}
              <span className="font-mono tabular-nums">{mods.length}</span>
            </span>
          </div>
          <div className="flex flex-wrap items-baseline gap-x-4 gap-y-1">
            <span>
              <strong className={isPaper ? 'font-semibold text-neutral-800' : 'text-neutral-300'}>
                Dimensions
              </strong>{' '}
              <span className="font-mono">{metadata.dimensions.join(', ')}</span>
            </span>
            <span>
              <strong className={isPaper ? 'font-semibold text-neutral-800' : 'text-neutral-300'}>
                Chunks
              </strong>{' '}
              <span className="font-mono tabular-nums">{metadata.totalChunksScanned}</span>
            </span>
            <span>
              <strong className={isPaper ? 'font-semibold text-neutral-800' : 'text-neutral-300'}>
                Block Entities
              </strong>{' '}
              <span className="font-mono tabular-nums">{metadata.totalBlockEntitiesScanned}</span>
            </span>
          </div>
          {(metadata.skippedBinaryCaches?.length || metadata.siblingFolders?.length) ? (
            <div className="flex flex-wrap items-baseline gap-x-4 gap-y-1">
              {metadata.siblingFolders && metadata.siblingFolders.length > 0 ? (
                <span>
                  <strong className={isPaper ? 'font-semibold text-neutral-800' : 'text-neutral-300'}>
                    Sibling folders
                  </strong>{' '}
                  <span className="font-mono">{metadata.siblingFolders.join(', ')}</span>
                </span>
              ) : null}
              {metadata.skippedBinaryCaches && metadata.skippedBinaryCaches.length > 0 ? (
                <span>
                  <strong className={isPaper ? 'font-semibold text-neutral-800' : 'text-neutral-300'}>
                    Caches detected (skipped)
                  </strong>{' '}
                  <span className="font-mono">{metadata.skippedBinaryCaches.join(', ')}</span>
                </span>
              ) : null}
            </div>
          ) : null}
        </div>
      </header>

      {grouped.length === 0 ? (
        <p className={`text-[13px] ${isPaper ? 'text-neutral-600' : 'text-neutral-400'}`}>
          No mods match the current filter.
        </p>
      ) : (
        <div className="space-y-4">
          {grouped.map((group) => {
            const meta = BUCKET_META[group.bucket];
            return (
              <section key={group.bucket} id={`section-${group.bucket}`} className="scroll-mt-4">
                <div className="my-4 flex items-center gap-3 select-none">
                  <div
                    className={`h-px flex-1 border-t border-dashed ${
                      isPaper ? 'border-neutral-300' : 'border-neutral-800'
                    }`}
                  />
                  <span
                    className={`font-mono text-[10.5px] uppercase tracking-[0.08em] ${
                      isPaper ? 'text-neutral-500' : 'text-neutral-500'
                    }`}
                  >
                    {meta.partLabel} ({group.items.length})
                  </span>
                  <div
                    className={`h-px flex-1 border-t border-dashed ${
                      isPaper ? 'border-neutral-300' : 'border-neutral-800'
                    }`}
                  />
                </div>

                <div className="space-y-3.5">
                  {group.items.map((mod) => {
                    cardIndex += 1;
                    const isFocused = focusedModId === mod.id;
                    return (
                      <section
                        key={mod.id}
                        id={`mod-card-${mod.id}`}
                        className={`cv-card scroll-mt-4 border ${
                          isPaper
                            ? isFocused
                              ? 'border-neutral-950 bg-white'
                              : 'border-neutral-300 bg-white'
                            : isFocused
                              ? 'border-white bg-black'
                              : 'border-neutral-800 bg-black'
                        }`}
                      >
                        <div
                          className={`flex flex-wrap items-center justify-between gap-2 ${
                            isPaper
                              ? `px-3 py-1.5 ${meta.paperHeader}`
                              : 'px-3.5 py-2 border-b border-neutral-800 bg-neutral-950'
                          }`}
                        >
                          <div className="flex flex-wrap items-baseline gap-x-2 gap-y-0.5 min-w-0">
                            <span
                              className={`tabular-nums ${
                                isPaper
                                  ? `text-[11px] font-semibold ${meta.paperAccent}`
                                  : 'text-[11px] font-mono font-medium uppercase tracking-[0.08em] text-neutral-200'
                              }`}
                            >
                              #{cardIndex} · {mod.displayName}
                            </span>
                            <span
                              className={`font-mono text-[10.5px] ${
                                isPaper ? 'text-neutral-600' : 'text-neutral-500'
                              }`}
                            >
                              {mod.id}
                              {mod.detectedVersion ? `@${mod.detectedVersion}` : ''}
                            </span>
                            {mod.environment === 'client' ? (
                              <span
                                className={`font-mono text-[10px] ${
                                  isPaper ? 'text-amber-800' : 'text-neutral-400'
                                }`}
                              >
                                client-only optional
                              </span>
                            ) : null}
                          </div>
                          <span
                            className={`font-mono text-[10.5px] tabular-nums shrink-0 ${
                              isPaper ? 'text-neutral-600' : 'text-neutral-500'
                            }`}
                          >
                            {meta.label} · {mod.totalHits} {mod.totalHits === 1 ? 'hit' : 'hits'}
                          </span>
                        </div>

                        <div className={isPaper ? 'px-3.5 py-2.5 space-y-2.5' : 'px-4 py-3 space-y-3'}>
                          {(mod.modrinth?.summary || mod.curseforge?.summary) ? (
                            <p
                              className={`text-[13px] leading-[1.55] ${
                                isPaper ? 'text-neutral-900' : 'text-neutral-200'
                              }`}
                            >
                              {mod.modrinth?.summary ?? mod.curseforge?.summary}
                            </p>
                          ) : null}

                          <div className="flex flex-wrap items-center gap-x-4 gap-y-1.5 text-[12px]">
                            {mod.modrinth ? (
                              <a
                                href={mod.modrinth.url}
                                target="_blank"
                                rel="noopener noreferrer"
                                className={`inline-flex items-center gap-1 underline underline-offset-2 ${
                                  isPaper
                                    ? 'text-blue-700 hover:text-blue-900'
                                    : 'text-white hover:text-neutral-300'
                                }`}
                              >
                                <span>Modrinth</span>
                                <ExternalLink className="w-3 h-3" strokeWidth={1.6} />
                              </a>
                            ) : null}
                            {mod.curseforge ? (
                              <a
                                href={mod.curseforge.url}
                                target="_blank"
                                rel="noopener noreferrer"
                                className={`inline-flex items-center gap-1 underline underline-offset-2 ${
                                  isPaper
                                    ? 'text-blue-700 hover:text-blue-900'
                                    : 'text-white hover:text-neutral-300'
                                }`}
                              >
                                <span>CurseForge</span>
                                <ExternalLink className="w-3 h-3" strokeWidth={1.6} />
                              </a>
                            ) : null}
                            {!mod.modrinth && !mod.curseforge ? (
                              <span
                                className={`font-mono text-[11px] ${
                                  isPaper ? 'text-neutral-500' : 'text-neutral-500'
                                }`}
                              >
                                No external page resolved yet
                              </span>
                            ) : null}
                            {(mod.modrinth || mod.curseforge) ? (
                              <span
                                className={`font-mono text-[10.5px] ${
                                  isPaper ? 'text-neutral-500' : 'text-neutral-500'
                                }`}
                              >
                                match: {(mod.modrinth ?? mod.curseforge)?.matchConfidence}
                                {(mod.modrinth ?? mod.curseforge)?.downloads
                                  ? ` · ${((mod.modrinth ?? mod.curseforge)?.downloads ?? 0).toLocaleString()} downloads`
                                  : ''}
                              </span>
                            ) : null}
                          </div>

                          {mod.evidence.length > 0 ? (
                            <div className="overflow-x-auto max-w-full min-w-0">
                              <table
                                className={`w-full border-collapse text-[12px] border ${
                                  isPaper ? 'border-neutral-300' : 'border-neutral-800'
                                }`}
                              >
                                <thead>
                                  <tr className={isPaper ? 'bg-neutral-100' : 'bg-neutral-950'}>
                                    <th
                                      className={`border px-2.5 py-1.5 text-left font-semibold ${
                                        isPaper ? 'border-neutral-300 text-neutral-900' : 'border-neutral-800 text-neutral-200'
                                      }`}
                                    >
                                      Source
                                    </th>
                                    <th
                                      className={`border px-2.5 py-1.5 text-left font-semibold ${
                                        isPaper ? 'border-neutral-300 text-neutral-900' : 'border-neutral-800 text-neutral-200'
                                      }`}
                                    >
                                      Location
                                    </th>
                                    <th
                                      className={`border px-2.5 py-1.5 text-right font-semibold tabular-nums ${
                                        isPaper ? 'border-neutral-300 text-neutral-900' : 'border-neutral-800 text-neutral-200'
                                      }`}
                                    >
                                      Hits
                                    </th>
                                    <th
                                      className={`border px-2.5 py-1.5 text-left font-semibold ${
                                        isPaper ? 'border-neutral-300 text-neutral-900' : 'border-neutral-800 text-neutral-200'
                                      }`}
                                    >
                                      Samples
                                    </th>
                                  </tr>
                                </thead>
                                <tbody>
                                  {mod.evidence.map((ev, eIdx) => (
                                    <tr
                                      key={`${ev.source}-${ev.location}-${eIdx}`}
                                      className={
                                        isPaper
                                          ? eIdx % 2 === 1
                                            ? 'bg-neutral-50/70'
                                            : 'bg-white'
                                          : 'bg-black'
                                      }
                                    >
                                      <td
                                        className={`border px-2.5 py-1.5 align-top whitespace-nowrap ${
                                          isPaper ? 'border-neutral-300 text-neutral-800' : 'border-neutral-800 text-neutral-300'
                                        }`}
                                      >
                                        {SOURCE_LABELS[ev.source] ?? ev.source}
                                      </td>
                                      <td
                                        className={`border px-2.5 py-1.5 align-top font-mono text-[11px] break-words ${
                                          isPaper ? 'border-neutral-300 text-neutral-700' : 'border-neutral-800 text-neutral-400'
                                        }`}
                                      >
                                        {ev.location}
                                      </td>
                                      <td
                                        className={`border px-2.5 py-1.5 align-top text-right font-mono text-[11px] tabular-nums ${
                                          isPaper ? 'border-neutral-300 text-neutral-800' : 'border-neutral-800 text-neutral-300'
                                        }`}
                                      >
                                        {ev.hitCount}
                                      </td>
                                      <td
                                        className={`border px-2.5 py-1.5 align-top font-mono text-[10.5px] break-words ${
                                          isPaper ? 'border-neutral-300 text-neutral-700' : 'border-neutral-800 text-neutral-300'
                                        }`}
                                      >
                                        {ev.samples.join(', ')}
                                      </td>
                                    </tr>
                                  ))}
                                </tbody>
                              </table>
                            </div>
                          ) : null}
                        </div>
                      </section>
                    );
                  })}
                </div>
              </section>
            );
          })}
        </div>
      )}
    </article>
  );
}
###__INDEXA_FILE_END:src/components/ReportDocument.tsx
###__INDEXA_FILE_BEGIN:src/components/WorkspaceView.tsx
import { useEffect, useMemo, useRef, useState } from 'react';
import {
  ChevronDown,
  ChevronUp,
  Download,
  FileDown,
  FileText,
  FolderOpen,
  History,
  RefreshCw,
  Search,
  Settings,
  Upload,
  X,
} from 'lucide-react';
import { SharpCheckbox, SharpSelect, type SelectOption } from './Controls';
import { GameDialPicker } from './GameDialPicker';
import { ReportDocument, type PreviewTone } from './ReportDocument';
import { isTauriApp } from '../desktopBridge';
import { GAME_REGISTRY, getGameDefinition, type GameId } from '../games';
import type { RecentWorldRecord } from '../recentWorlds';
import type { DiscoveredWorld } from '../saveDiscovery';
import { captureDataTransferResolver, type DroppedSavePayload } from '../scanner/dropEntries';
import type { ModBucket, ResolvedMod, ScanMetadata, ScanProgressEvent } from '../types';
import {
  buildCsvReport,
  buildJsonReport,
  buildMarkdownReport,
  defaultReportBase,
  downloadTextFile,
} from '../reportExport';

type BucketFilter = 'all' | ModBucket;
type BatchFormat = 'markdown' | 'json' | 'csv';

interface WorkspaceViewProps {
  activeGame: GameId;
  onChangeGame: (game: GameId) => void;
  status: ScanProgressEvent['stage'];
  progress: ScanProgressEvent;
  metadata: ScanMetadata | null;
  mods: ResolvedMod[];
  errorMessage: string | null;
  proxyUrl: string;
  hideClientOnly: boolean;
  onToggleHideClientOnly: (next: boolean) => void;
  tone: PreviewTone;
  onChangeTone: (tone: PreviewTone) => void;
  selectedIds: Set<string>;
  onToggleSelectId: (id: string, checked: boolean) => void;
  onSetSelectedIds: (ids: Set<string>) => void;
  focusedModId: string | null;
  onFocusMod: (id: string | null) => void;
  onReturnLanding: () => void;
  onOpenDesktopInfo: () => void;
  onOpenProxySettings: () => void;
  onRunDemo: () => void;
  onPickFolder: () => void;
  onPickZip: () => void;
  onLocateSaves: () => void;
  onDropPayload: (payload: DroppedSavePayload) => void;
  recentWorlds: RecentWorldRecord[];
  onOpenRecentWorld: (record: RecentWorldRecord) => void;
  onRemoveRecentWorld: (id: string) => void;
  onClearRecentWorlds: () => void;
  discoveredWorlds: DiscoveredWorld[];
  onOpenDiscoveredWorld: (world: DiscoveredWorld) => void;
  onClearDiscoveredWorlds: () => void;
  onCancelScan: () => void;
  onReResolve: () => void;
  onModRowContextMenu: (e: React.MouseEvent, mod: ResolvedMod) => void;
}

const BUCKET_FILTER_OPTIONS: SelectOption<BucketFilter>[] = [
  { value: 'all', label: 'All Buckets' },
  { value: 'active', label: 'Active' },
  { value: 'historical_removed', label: 'Removed' },
  { value: 'required_dependency', label: 'Dependencies' },
  { value: 'unresolved', label: 'Unresolved' },
];

const BATCH_FORMAT_OPTIONS: SelectOption<BatchFormat>[] = [
  { value: 'markdown', label: 'Markdown' },
  { value: 'json', label: 'JSON' },
  { value: 'csv', label: 'CSV' },
];

const BUCKET_SHORT_LABEL: Record<ModBucket, string> = {
  active: 'ACTIVE',
  historical_removed: 'REMOVED',
  required_dependency: 'DEP',
  unresolved: 'UNRESOLVED',
};

export function WorkspaceView({
  activeGame,
  onChangeGame,
  status,
  progress,
  metadata,
  mods,
  errorMessage,
  proxyUrl,
  hideClientOnly,
  onToggleHideClientOnly,
  tone,
  onChangeTone,
  selectedIds,
  onToggleSelectId,
  onSetSelectedIds,
  focusedModId,
  onFocusMod,
  onReturnLanding,
  onOpenDesktopInfo,
  onOpenProxySettings,
  onRunDemo,
  onPickFolder,
  onPickZip,
  onLocateSaves,
  onDropPayload,
  recentWorlds,
  onOpenRecentWorld,
  onRemoveRecentWorld,
  onClearRecentWorlds,
  discoveredWorlds,
  onOpenDiscoveredWorld,
  onClearDiscoveredWorlds,
  onCancelScan,
  onReResolve,
  onModRowContextMenu,
}: WorkspaceViewProps) {
  const gameDef = getGameDefinition(activeGame);
  const [search, setSearch] = useState('');
  const [searchFocused, setSearchFocused] = useState(false);
  const [bucketFilter, setBucketFilter] = useState<BucketFilter>('all');
  const [batchFormat, setBatchFormat] = useState<BatchFormat>('markdown');
  const [paneWidth, setPaneWidth] = useState(320);
  const [footerExpanded, setFooterExpanded] = useState(false);
  const [isDragging, setIsDragging] = useState(false);
  const [recentMenuOpen, setRecentMenuOpen] = useState(false);
  const [savesMenuOpen, setSavesMenuOpen] = useState(false);
  const [notice, setNotice] = useState<string | null>(null);
  const [onlyFocused, setOnlyFocused] = useState(false);

  const splitRef = useRef<HTMLDivElement>(null);
  const dragCounter = useRef(0);
  const scrollerRef = useRef<HTMLDivElement>(null);
  const searchInputRef = useRef<HTMLInputElement>(null);
  const recentMenuRef = useRef<HTMLDivElement>(null);
  const savesMenuRef = useRef<HTMLDivElement>(null);

  const isScanning = status === 'metadata' || status === 'deep_mca' || status === 'resolving';

  const clientOnlyCount = useMemo(
    () => mods.filter((m) => m.environment === 'client').length,
    [mods]
  );

  const visibleMods = useMemo(() => {
    const q = search.trim().toLowerCase();
    return mods.filter((m) => {
      if (hideClientOnly && m.environment === 'client') return false;
      if (bucketFilter !== 'all' && m.bucket !== bucketFilter) return false;
      if (!q) return true;
      return (
        m.id.toLowerCase().includes(q) ||
        m.displayName.toLowerCase().includes(q) ||
        m.evidence.some(
          (ev) =>
            ev.location.toLowerCase().includes(q) ||
            ev.samples.some((s) => s.toLowerCase().includes(q))
        )
      );
    });
  }, [mods, hideClientOnly, bucketFilter, search]);

  const reportMods = useMemo(() => {
    if (onlyFocused && focusedModId) {
      const found = visibleMods.find((m) => m.id === focusedModId);
      return found ? [found] : visibleMods;
    }
    return visibleMods;
  }, [onlyFocused, focusedModId, visibleMods]);

  const allVisibleSelected =
    visibleMods.length > 0 && visibleMods.every((m) => selectedIds.has(m.id));
  const selectedVisibleMods = visibleMods.filter((m) => selectedIds.has(m.id));
  const exportTargetMods = selectedVisibleMods.length > 0 ? selectedVisibleMods : visibleMods;

  useEffect(() => {
    if (!notice) return;
    const t = setTimeout(() => setNotice(null), 3200);
    return () => clearTimeout(t);
  }, [notice]);

  useEffect(() => {
    const onKeyDown = (e: KeyboardEvent) => {
      if ((e.ctrlKey || e.metaKey) && !e.altKey && e.key.toLowerCase() === 'f') {
        e.preventDefault();
        setRecentMenuOpen(false);
        setSavesMenuOpen(false);
        const input = searchInputRef.current;
        if (input) {
          input.focus();
          input.select();
        }
      }
    };
    window.addEventListener('keydown', onKeyDown);
    return () => window.removeEventListener('keydown', onKeyDown);
  }, []);

  useEffect(() => {
    if (!recentMenuOpen && !savesMenuOpen) return;
    const onPointerDown = (e: MouseEvent) => {
      if (recentMenuOpen && recentMenuRef.current && !recentMenuRef.current.contains(e.target as Node)) {
        setRecentMenuOpen(false);
      }
      if (savesMenuOpen && savesMenuRef.current && !savesMenuRef.current.contains(e.target as Node)) {
        setSavesMenuOpen(false);
      }
    };
    const onKeyDown = (e: KeyboardEvent) => {
      if (e.key === 'Escape') {
        setRecentMenuOpen(false);
        setSavesMenuOpen(false);
      }
    };
    window.addEventListener('mousedown', onPointerDown);
    window.addEventListener('keydown', onKeyDown);
    return () => {
      window.removeEventListener('mousedown', onPointerDown);
      window.removeEventListener('keydown', onKeyDown);
    };
  }, [recentMenuOpen, savesMenuOpen]);

  const handleToggleAll = (checked: boolean) => {
    const next = new Set(selectedIds);
    for (const m of visibleMods) {
      if (checked) next.add(m.id);
      else next.delete(m.id);
    }
    onSetSelectedIds(next);
  };

  const handleSelectMod = (mod: ResolvedMod) => {
    onFocusMod(mod.id);
    if (!onlyFocused) {
      const target = document.getElementById(`mod-card-${mod.id}`);
      if (target) {
        target.scrollIntoView({ behavior: 'smooth', block: 'start' });
      }
    }
  };

  const handleBatchExport = () => {
    if (!metadata || exportTargetMods.length === 0) return;
    const base = defaultReportBase(metadata);
    if (batchFormat === 'markdown') {
      downloadTextFile(
        buildMarkdownReport(metadata, exportTargetMods),
        `${base}.md`,
        'text/markdown;charset=utf-8'
      );
    } else if (batchFormat === 'json') {
      downloadTextFile(
        buildJsonReport(metadata, exportTargetMods),
        `${base}.json`,
        'application/json;charset=utf-8'
      );
    } else {
      downloadTextFile(
        buildCsvReport(exportTargetMods),
        `${base}.csv`,
        'text/csv;charset=utf-8'
      );
    }
    setNotice(`Exported ${exportTargetMods.length} mods as ${batchFormat.toUpperCase()}.`);
  };

  const startResize = (e: React.PointerEvent) => {
    e.preventDefault();
    const container = splitRef.current;
    if (!container) return;
    const rect = container.getBoundingClientRect();
    const onMove = (ev: PointerEvent) => {
      const maxW = Math.min(540, Math.max(250, rect.width - 340));
      const clamped = Math.min(Math.max(ev.clientX - rect.left, 250), maxW);
      setPaneWidth(clamped);
    };
    const onUp = () => {
      window.removeEventListener('pointermove', onMove);
      window.removeEventListener('pointerup', onUp);
    };
    window.addEventListener('pointermove', onMove);
    window.addEventListener('pointerup', onUp);
  };

  const handleSplitterKey = (e: React.KeyboardEvent) => {
    const containerWidth = splitRef.current?.getBoundingClientRect().width ?? 1200;
    const maxW = Math.min(540, Math.max(250, containerWidth - 340));
    if (e.key === 'ArrowLeft') {
      e.preventDefault();
      setPaneWidth((w) => Math.max(250, w - 20));
    } else if (e.key === 'ArrowRight') {
      e.preventDefault();
      setPaneWidth((w) => Math.min(maxW, w + 20));
    }
  };

  const handleDragEnter = (e: React.DragEvent) => {
    e.preventDefault();
    dragCounter.current += 1;
    setIsDragging(true);
  };
  const handleDragLeave = (e: React.DragEvent) => {
    e.preventDefault();
    dragCounter.current = Math.max(0, dragCounter.current - 1);
    if (dragCounter.current === 0) setIsDragging(false);
  };
  const handleDrop = (e: React.DragEvent) => {
    e.preventDefault();
    dragCounter.current = 0;
    setIsDragging(false);
    setRecentMenuOpen(false);
    const resolvePayload = captureDataTransferResolver(e.dataTransfer);
    void resolvePayload().then((payload) => {
      if (payload) {
        onDropPayload(payload);
      }
    });
  };

  const presentBuckets = useMemo(() => {
    const order: ModBucket[] = ['active', 'required_dependency', 'historical_removed', 'unresolved'];
    return order.filter((b) => reportMods.some((m) => m.bucket === b));
  }, [reportMods]);

  const bucketLabels: Record<ModBucket, string> = {
    active: 'Active',
    required_dependency: 'Deps',
    historical_removed: 'Removed',
    unresolved: 'Unresolved',
  };

  return (
    <div
      className="min-h-dvh md:h-dvh w-full bg-black text-white p-0 md:p-2 flex flex-col overflow-x-hidden"
      onDragEnter={handleDragEnter}
      onDragOver={(e) => e.preventDefault()}
      onDragLeave={handleDragLeave}
      onDrop={handleDrop}
    >
      <div
        className={`relative flex-1 min-h-0 flex flex-col border bg-black transition-colors duration-150 ${
          isDragging ? 'border-white' : 'border-neutral-800'
        }`}
      >
        <header className="border-b border-neutral-800 px-3 sm:px-5 py-2 flex flex-wrap items-center justify-between gap-2 bg-black shrink-0">
          <div className="flex items-center gap-4 min-w-0">
            <button
              type="button"
              onClick={onReturnLanding}
              className="font-editorial font-normal text-2xl leading-none text-white hover:text-neutral-300 transition-colors whitespace-nowrap shrink-0 cursor-pointer"
            >
              Indexa
            </button>
            <div className="flex items-center gap-3 border-l border-neutral-800 pl-3">
              {!isTauriApp() ? (
                <button
                  type="button"
                  onClick={onOpenDesktopInfo}
                  className="hidden sm:inline-block text-[11px] text-neutral-400 hover:text-white transition-colors whitespace-nowrap shrink-0 cursor-pointer"
                >
                  Desktop Engine
                </button>
              ) : null}
              <button
                type="button"
                onClick={onOpenProxySettings}
                className="text-[11px] text-neutral-400 hover:text-white transition-colors whitespace-nowrap shrink-0 inline-flex items-center gap-1 cursor-pointer"
              >
                <Settings className="w-3 h-3" strokeWidth={1.6} />
                <span>{proxyUrl ? 'Proxy Set' : 'Proxy'}</span>
              </button>
              {discoveredWorlds.length > 0 ? (
                <div ref={savesMenuRef} className="relative flex items-center">
                  <button
                    type="button"
                    onClick={() => {
                      setRecentMenuOpen(false);
                      setSavesMenuOpen((prev) => !prev);
                    }}
                    aria-expanded={savesMenuOpen}
                    aria-haspopup="menu"
                    className={`text-[11px] transition-colors whitespace-nowrap shrink-0 inline-flex items-center gap-1 cursor-pointer ${
                      savesMenuOpen ? 'text-white' : 'text-neutral-400 hover:text-white'
                    }`}
                  >
                    <FolderOpen className="w-3 h-3" strokeWidth={1.6} />
                    <span>Saves ({discoveredWorlds.length})</span>
                  </button>
                  {savesMenuOpen ? (
                    <div
                      role="menu"
                      aria-label="Detected saves"
                      className="absolute left-0 top-full mt-2 z-50 w-[330px] border border-neutral-700 bg-black shadow-[0_12px_32px_rgba(0,0,0,0.85)]"
                    >
                      <div className="px-3 py-1.5 border-b border-neutral-800 flex items-center justify-between gap-2">
                        <span className="font-mono text-[10px] uppercase tracking-[0.08em] text-neutral-500">
                          Detected Saves
                        </span>
                        <div className="flex items-center gap-2.5">
                          <button
                            type="button"
                            onClick={() => {
                              setSavesMenuOpen(false);
                              onLocateSaves();
                            }}
                            className="font-mono text-[10px] text-neutral-400 hover:text-white transition-colors cursor-pointer"
                          >
                            + Folder
                          </button>
                          <button
                            type="button"
                            onClick={() => {
                              onClearDiscoveredWorlds();
                              setSavesMenuOpen(false);
                            }}
                            className="font-mono text-[10px] text-neutral-500 hover:text-white transition-colors cursor-pointer"
                          >
                            Clear
                          </button>
                        </div>
                      </div>
                      <div className="divide-y divide-neutral-900 max-h-[280px] overflow-y-auto">
                        {discoveredWorlds.map((w) => (
                          <button
                            key={w.id}
                            type="button"
                            role="menuitem"
                            onClick={() => {
                              setSavesMenuOpen(false);
                              onOpenDiscoveredWorld(w);
                            }}
                            className="w-full px-3 py-2 text-left hover:bg-neutral-950 transition-colors cursor-pointer"
                          >
                            <div className="flex items-baseline gap-1.5 min-w-0">
                              <span className="text-xs font-medium text-neutral-200 truncate">
                                {w.levelName}
                              </span>
                              {w.folderName ? (
                                <span className="font-mono text-[10px] text-neutral-500 truncate">
                                  {w.folderName}
                                </span>
                              ) : null}
                            </div>
                            <div className="mt-0.5 font-mono text-[10px] text-neutral-500 truncate">
                              {w.mcVersion} · {w.launcherLabel}
                            </div>
                          </button>
                        ))}
                      </div>
                    </div>
                  ) : null}
                </div>
              ) : null}
              {recentWorlds.length > 0 ? (
                <div ref={recentMenuRef} className="relative flex items-center">
                  <button
                    type="button"
                    onClick={() => {
                      setSavesMenuOpen(false);
                      setRecentMenuOpen((prev) => !prev);
                    }}
                    aria-expanded={recentMenuOpen}
                    aria-haspopup="menu"
                    className={`text-[11px] transition-colors whitespace-nowrap shrink-0 inline-flex items-center gap-1 cursor-pointer ${
                      recentMenuOpen ? 'text-white' : 'text-neutral-400 hover:text-white'
                    }`}
                  >
                    <History className="w-3 h-3" strokeWidth={1.6} />
                    <span>Recent ({recentWorlds.length})</span>
                  </button>
                  {recentMenuOpen ? (
                    <div
                      role="menu"
                      aria-label="Recent worlds"
                      className="absolute left-0 top-full mt-2 z-50 w-[300px] border border-neutral-700 bg-black shadow-[0_12px_32px_rgba(0,0,0,0.85)]"
                    >
                      <div className="px-3 py-1.5 border-b border-neutral-800 flex items-center justify-between gap-2">
                        <span className="font-mono text-[10px] uppercase tracking-[0.08em] text-neutral-500">
                          Recent Worlds
                        </span>
                        <button
                          type="button"
                          onClick={() => {
                            onClearRecentWorlds();
                            setRecentMenuOpen(false);
                          }}
                          className="font-mono text-[10px] text-neutral-500 hover:text-white transition-colors cursor-pointer"
                        >
                          Clear
                        </button>
                      </div>
                      <div className="divide-y divide-neutral-900 max-h-[280px] overflow-y-auto">
                        {recentWorlds.map((rec) => (
                          <div
                            key={rec.id}
                            className="flex items-center justify-between gap-2 px-3 py-2 hover:bg-neutral-950 transition-colors"
                          >
                            <button
                              type="button"
                              role="menuitem"
                              onClick={() => {
                                setRecentMenuOpen(false);
                                onOpenRecentWorld(rec);
                              }}
                              className="flex-1 min-w-0 text-left cursor-pointer"
                            >
                              <div className="flex items-baseline gap-1.5 min-w-0">
                                <span className="text-xs font-medium text-neutral-200 hover:text-white truncate">
                                  {rec.levelName}
                                </span>
                                {rec.folderName ? (
                                  <span className="font-mono text-[10px] text-neutral-500 truncate">
                                    {rec.folderName}
                                  </span>
                                ) : null}
                              </div>
                              <div className="mt-0.5 font-mono text-[10px] text-neutral-500 truncate">
                                {rec.mcVersion} · {rec.loader} · {rec.modCount} mods
                              </div>
                            </button>
                            <button
                              type="button"
                              onClick={(e) => {
                                e.stopPropagation();
                                onRemoveRecentWorld(rec.id);
                              }}
                              aria-label={`Remove ${rec.levelName} from recent worlds`}
                              className="p-1 text-neutral-600 hover:text-white transition-colors shrink-0 cursor-pointer"
                            >
                              <X className="w-3 h-3" strokeWidth={1.6} />
                            </button>
                          </div>
                        ))}
                      </div>
                    </div>
                  ) : null}
                </div>
              ) : null}
            </div>
          </div>

          <div className="flex flex-wrap items-center gap-1.5">
            {isScanning ? (
              <button
                type="button"
                onClick={onCancelScan}
                className="h-8 px-2.5 border border-white bg-black text-xs text-white hover:bg-white hover:text-black transition-colors whitespace-nowrap shrink-0 flex items-center gap-1.5 cursor-pointer"
              >
                <X className="w-3.5 h-3.5" strokeWidth={1.6} />
                <span>Cancel Scan</span>
              </button>
            ) : metadata || gameDef.supportsDemo ? (
              <button
                type="button"
                onClick={metadata ? onReResolve : onRunDemo}
                className="h-8 px-2.5 border border-neutral-800 bg-black text-xs text-neutral-200 hover:border-neutral-500 hover:text-white transition-colors whitespace-nowrap shrink-0 flex items-center gap-1.5 cursor-pointer"
              >
                <RefreshCw className="w-3.5 h-3.5" strokeWidth={1.6} />
                <span>{metadata ? 'Re-resolve' : 'Demo World'}</span>
              </button>
            ) : null}
            <button
              type="button"
              onClick={onPickFolder}
              className="h-8 px-2.5 border border-neutral-800 bg-black text-xs text-neutral-200 hover:border-neutral-500 hover:text-white transition-colors whitespace-nowrap shrink-0 flex items-center gap-1.5 cursor-pointer"
            >
              <FolderOpen className="w-3.5 h-3.5" strokeWidth={1.6} />
              <span>Browse Folder</span>
            </button>
            <button
              type="button"
              onClick={onPickZip}
              className="h-8 px-2.5 border border-neutral-800 bg-black text-xs text-neutral-200 hover:border-neutral-500 hover:text-white transition-colors whitespace-nowrap shrink-0 flex items-center gap-1.5 cursor-pointer"
            >
              <FileDown className="w-3.5 h-3.5" strokeWidth={1.6} />
              <span>.zip</span>
            </button>
            <SharpCheckbox
              bordered
              checked={hideClientOnly}
              onChange={onToggleHideClientOnly}
              label={`Hide Client-Only (${clientOnlyCount})`}
            />
            <button
              type="button"
              disabled={!metadata || visibleMods.length === 0}
              onClick={() => {
                if (!metadata) return;
                downloadTextFile(
                  buildMarkdownReport(metadata, exportTargetMods),
                  `${defaultReportBase(metadata)}.md`,
                  'text/markdown;charset=utf-8'
                );
                setNotice('Exported Markdown report.');
              }}
              className="h-8 px-3 border border-white bg-white text-black text-xs font-medium hover:bg-neutral-200 disabled:opacity-40 disabled:cursor-not-allowed transition-colors whitespace-nowrap shrink-0 flex items-center gap-1.5 cursor-pointer"
            >
              <FileText className="w-3.5 h-3.5" strokeWidth={1.7} />
              <span>Export Markdown</span>
            </button>
          </div>
        </header>

        <div ref={splitRef} className="flex-1 min-h-0 flex flex-col md:flex-row overflow-hidden">
          <aside
            style={{ '--pane-w': `${paneWidth}px` } as React.CSSProperties}
            className="w-full md:w-[var(--pane-w)] shrink-0 border-b md:border-b-0 md:border-r border-neutral-800 flex flex-col min-h-[240px] max-h-[46vh] md:max-h-none md:min-h-0 bg-black"
          >
            <div className="p-2.5 border-b border-neutral-800 shrink-0 space-y-2">
              <div className="relative flex items-center">
                <Search
                  className="w-3.5 h-3.5 text-neutral-500 absolute left-2.5 pointer-events-none"
                  strokeWidth={1.6}
                />
                <input
                  ref={searchInputRef}
                  type="text"
                  value={search}
                  onChange={(e) => setSearch(e.target.value)}
                  onFocus={() => setSearchFocused(true)}
                  onBlur={() => setSearchFocused(false)}
                  onKeyDown={(e) => {
                    if (e.key === 'Escape') {
                      if (search) {
                        e.preventDefault();
                        setSearch('');
                      } else {
                        searchInputRef.current?.blur();
                      }
                    }
                  }}
                  placeholder="Filter mods, items, files…"
                  aria-label="Filter detected mods"
                  aria-keyshortcuts="Control+F"
                  className={`w-full h-8 pl-8 border border-neutral-800 bg-black text-xs text-white placeholder:text-neutral-600 focus:border-neutral-500 focus:outline-none ${
                    !searchFocused && !search ? 'pr-12' : 'pr-2.5'
                  }`}
                />
                {!searchFocused && !search ? (
                  <span className="pointer-events-none absolute right-2.5 font-mono text-[10px] text-neutral-600">
                    Ctrl+F
                  </span>
                ) : null}
              </div>
              <div className="flex items-center justify-between gap-2">
                <SharpSelect
                  value={bucketFilter}
                  onChange={setBucketFilter}
                  options={BUCKET_FILTER_OPTIONS}
                  ariaLabel="Filter by bucket"
                  className="w-[126px]"
                />
                <SharpCheckbox
                  checked={allVisibleSelected}
                  onChange={handleToggleAll}
                  disabled={visibleMods.length === 0}
                  label={
                    selectedVisibleMods.length > 0
                      ? `${selectedVisibleMods.length} selected`
                      : 'Select all'
                  }
                  className="font-mono text-[10.5px] text-neutral-400 hover:text-white"
                />
              </div>
            </div>

            <div className="flex-1 min-h-0 overflow-y-auto divide-y divide-neutral-900">
              {visibleMods.length === 0 ? (
                <div className="p-4 text-center space-y-2.5">
                  <p className="text-xs text-neutral-500">
                    {metadata
                      ? 'No mods match your search or bucket filter.'
                      : gameDef.supportsDemo
                        ? 'Load a save folder, .zip archive, or Demo World to inspect detected mods.'
                        : 'Load a save folder to inspect detected mods and CC.'}
                  </p>
                  {metadata ? (
                    <button
                      type="button"
                      onClick={() => {
                        setSearch('');
                        setBucketFilter('all');
                        onToggleHideClientOnly(false);
                      }}
                      className="h-8 px-3 border border-neutral-700 bg-black font-mono text-[11px] text-white hover:bg-white hover:text-black transition-colors cursor-pointer"
                    >
                      Clear Filters
                    </button>
                  ) : gameDef.supportsDemo ? (
                    <button
                      type="button"
                      onClick={onRunDemo}
                      className="h-8 px-3 border border-neutral-700 bg-black font-mono text-[11px] text-white hover:bg-white hover:text-black transition-colors cursor-pointer"
                    >
                      Load Demo World
                    </button>
                  ) : null}
                </div>
              ) : (
                visibleMods.map((mod) => {
                  const isActive = focusedModId === mod.id;
                  const isSelected = selectedIds.has(mod.id);
                  const topLocation = mod.evidence[0]?.location ?? '—';
                  return (
                    <div
                      key={mod.id}
                      onContextMenu={(e) => onModRowContextMenu(e, mod)}
                      className={`cv-row flex items-start gap-2.5 px-3 py-2.5 transition-colors ${
                        isActive
                          ? 'bg-neutral-900 text-white'
                          : 'bg-black text-neutral-300 hover:bg-neutral-950 hover:text-white'
                      }`}
                    >
                      <div className="pt-0.5 shrink-0">
                        <SharpCheckbox
                          checked={isSelected}
                          onChange={(checked) => onToggleSelectId(mod.id, checked)}
                          ariaLabel={`Select ${mod.displayName}`}
                        />
                      </div>
                      <button
                        type="button"
                        onClick={() => handleSelectMod(mod)}
                        className="flex-1 min-w-0 text-left cursor-pointer"
                      >
                        <div className="flex items-start justify-between gap-2">
                          <span className="text-[12.5px] font-medium leading-snug line-clamp-2">
                            {mod.displayName}
                          </span>
                          <span className="font-mono text-[11px] text-neutral-500 tabular-nums shrink-0 mt-0.5">
                            {mod.totalHits}
                          </span>
                        </div>
                        <div className="mt-1.5 flex items-center justify-between gap-2 font-mono text-[10.5px] text-neutral-500">
                          <span className="truncate">{topLocation}</span>
                          <span className="shrink-0 tabular-nums">
                            {mod.detectedVersion ?? 'unversioned'}
                          </span>
                        </div>
                        <div className="mt-1 flex items-center gap-2 font-mono text-[10px]">
                          <span className="uppercase tracking-[0.08em] text-neutral-400">
                            {BUCKET_SHORT_LABEL[mod.bucket]}
                          </span>
                          {mod.environment === 'client' ? (
                            <span className="text-neutral-500">CLIENT</span>
                          ) : null}
                          {mod.modrinth ? (
                            <span className="text-neutral-300">MR</span>
                          ) : null}
                          {mod.curseforge ? (
                            <span className="text-neutral-300">CF</span>
                          ) : null}
                        </div>
                      </button>
                    </div>
                  );
                })
              )}
            </div>

            {visibleMods.length > 0 ? (
              <div className="p-2 border-t border-neutral-800 bg-black shrink-0 flex items-center gap-1.5">
                <SharpSelect
                  value={batchFormat}
                  onChange={setBatchFormat}
                  options={BATCH_FORMAT_OPTIONS}
                  placement="up"
                  ariaLabel="Batch export format"
                  className="w-[122px]"
                />
                <button
                  type="button"
                  onClick={handleBatchExport}
                  className="flex-1 h-7 px-2 border border-neutral-700 bg-black font-mono text-[11px] text-white hover:bg-white hover:text-black transition-colors flex items-center justify-center gap-1.5 whitespace-nowrap truncate cursor-pointer"
                >
                  <Download className="w-3 h-3 shrink-0" strokeWidth={1.6} />
                  <span className="truncate">Export {exportTargetMods.length}</span>
                </button>
              </div>
            ) : null}
          </aside>

          <div
            role="separator"
            aria-orientation="vertical"
            aria-label="Resize mod list sidebar"
            tabIndex={0}
            onPointerDown={startResize}
            onKeyDown={handleSplitterKey}
            className="hidden md:flex w-[5px] shrink-0 -mx-[2px] z-10 cursor-col-resize items-center justify-center group hover:bg-neutral-800/70 transition-colors"
          >
            <div className="w-px h-full bg-transparent group-hover:bg-neutral-500" />
          </div>

          <main className="flex-1 min-w-0 min-h-0 flex flex-col bg-[#0a0a0a]">
            <div className="border-b border-neutral-800 bg-black px-3 sm:px-5 py-2 flex items-center justify-between gap-4 shrink-0">
              <div className="flex items-center gap-2">
                <div className="flex border border-neutral-800">
                  <button
                    type="button"
                    onClick={() => onChangeTone('paper')}
                    className={`h-7 px-2.5 text-[11px] transition-colors whitespace-nowrap cursor-pointer ${
                      tone === 'paper'
                        ? 'bg-white text-black font-medium'
                        : 'bg-black text-neutral-400 hover:text-white'
                    }`}
                  >
                    Light View
                  </button>
                  <button
                    type="button"
                    onClick={() => onChangeTone('dark')}
                    className={`h-7 px-2.5 text-[11px] border-l border-neutral-800 transition-colors whitespace-nowrap cursor-pointer ${
                      tone === 'dark'
                        ? 'bg-white text-black font-medium'
                        : 'bg-black text-neutral-400 hover:text-white'
                    }`}
                  >
                    Dark View
                  </button>
                </div>
              </div>
            </div>

            {!metadata ? (
              <div className="relative flex-1 flex flex-col items-center justify-center p-8 text-center bg-black overflow-y-auto">
                <div className="pointer-events-none absolute inset-0 bg-quota-pattern opacity-60" />
                <div className="relative z-10 w-full max-w-md space-y-4 my-auto">
                  <h2 className="font-editorial font-normal text-3xl sm:text-4xl tracking-[-0.02em] text-white inline-flex items-center justify-center gap-2 flex-wrap">
                    {errorMessage ? (
                      'Unable to Read Save'
                    ) : (
                      <>
                        <span>Drop a</span>
                        <GameDialPicker
                          games={GAME_REGISTRY}
                          value={activeGame}
                          onChange={onChangeGame}
                        />
                        <span>Save</span>
                      </>
                    )}
                  </h2>
                  <p className="text-xs sm:text-sm leading-relaxed text-neutral-400">
                    {errorMessage ? errorMessage : gameDef.emptySubtitle}
                  </p>
                  {!errorMessage && gameDef.warningNote ? (
                    <div className="border border-neutral-800 bg-neutral-950 px-3 py-2 text-left text-[11px] leading-relaxed text-neutral-400">
                      <span className="font-mono uppercase tracking-[0.08em] text-neutral-300 mr-1.5">
                        Note:
                      </span>
                      {gameDef.warningNote}
                    </div>
                  ) : null}
                  <div className="flex flex-wrap items-center justify-center gap-2 pt-1">
                    <button
                      type="button"
                      onClick={onPickFolder}
                      className="h-9 px-4 border border-white bg-white text-black text-xs font-medium hover:bg-neutral-200 transition-colors cursor-pointer"
                    >
                      {gameDef.browseLabel}
                    </button>
                    <button
                      type="button"
                      onClick={onLocateSaves}
                      className="h-9 px-3.5 border border-neutral-700 bg-black text-white text-xs hover:bg-white hover:text-black transition-colors cursor-pointer"
                    >
                      Locate Saves
                    </button>
                    <button
                      type="button"
                      onClick={onPickZip}
                      className="h-9 px-3.5 border border-neutral-700 bg-black text-white text-xs hover:bg-white hover:text-black transition-colors cursor-pointer"
                    >
                      Import .zip
                    </button>
                    {gameDef.supportsDemo ? (
                      <button
                        type="button"
                        onClick={onRunDemo}
                        className="h-9 px-3.5 border border-neutral-800 bg-black text-neutral-200 text-xs hover:border-neutral-500 hover:text-white transition-colors cursor-pointer"
                      >
                        Demo World
                      </button>
                    ) : null}
                  </div>
                  {discoveredWorlds.length > 0 ? (
                    <div className="pt-3 w-full text-left">
                      <div className="mb-1.5 flex items-center justify-between gap-2">
                        <span className="font-mono text-[10px] uppercase tracking-[0.08em] text-neutral-500">
                          Detected Saves ({discoveredWorlds.length})
                        </span>
                        <div className="flex items-center gap-3">
                          <button
                            type="button"
                            onClick={onLocateSaves}
                            className="font-mono text-[10px] text-neutral-400 hover:text-white transition-colors cursor-pointer"
                          >
                            + Folder
                          </button>
                          <button
                            type="button"
                            onClick={onClearDiscoveredWorlds}
                            className="font-mono text-[10px] text-neutral-500 hover:text-white transition-colors cursor-pointer"
                          >
                            Clear
                          </button>
                        </div>
                      </div>
                      <div className="border border-neutral-800 bg-black divide-y divide-neutral-900 max-h-[210px] overflow-y-auto">
                        {discoveredWorlds.map((w) => (
                          <button
                            key={w.id}
                            type="button"
                            onClick={() => onOpenDiscoveredWorld(w)}
                            className="w-full px-3 py-2 text-left hover:bg-neutral-950 transition-colors cursor-pointer"
                          >
                            <div className="flex items-baseline gap-2 min-w-0">
                              <span className="text-xs font-medium text-neutral-200 hover:text-white truncate">
                                {w.levelName}
                              </span>
                              {w.folderName ? (
                                <span className="font-mono text-[10.5px] text-neutral-500 truncate">
                                  {w.folderName}
                                </span>
                              ) : null}
                            </div>
                            <div className="mt-0.5 font-mono text-[10.5px] text-neutral-500 truncate">
                              {w.mcVersion} · {w.launcherLabel}
                            </div>
                          </button>
                        ))}
                      </div>
                    </div>
                  ) : null}
                  {recentWorlds.length > 0 ? (
                    <div className="pt-3 w-full text-left">
                      <div className="mb-1.5 flex items-center justify-between gap-2">
                        <span className="font-mono text-[10px] uppercase tracking-[0.08em] text-neutral-500">
                          Recent Worlds
                        </span>
                        <button
                          type="button"
                          onClick={onClearRecentWorlds}
                          className="font-mono text-[10px] text-neutral-500 hover:text-white transition-colors cursor-pointer"
                        >
                          Clear
                        </button>
                      </div>
                      <div className="border border-neutral-800 bg-black divide-y divide-neutral-900">
                        {recentWorlds.map((rec) => (
                          <div
                            key={rec.id}
                            className="flex items-center justify-between gap-2 px-3 py-2 hover:bg-neutral-950 transition-colors"
                          >
                            <button
                              type="button"
                              onClick={() => onOpenRecentWorld(rec)}
                              className="flex-1 min-w-0 text-left cursor-pointer"
                            >
                              <div className="flex items-baseline gap-2 min-w-0">
                                <span className="text-xs font-medium text-neutral-200 hover:text-white truncate">
                                  {rec.levelName}
                                </span>
                                {rec.folderName ? (
                                  <span className="font-mono text-[10.5px] text-neutral-500 truncate">
                                    {rec.folderName}
                                  </span>
                                ) : null}
                              </div>
                              <div className="mt-0.5 font-mono text-[10.5px] text-neutral-500 truncate">
                                {rec.mcVersion} · {rec.loader} · {rec.modCount} mods
                              </div>
                            </button>
                            <button
                              type="button"
                              onClick={() => onRemoveRecentWorld(rec.id)}
                              aria-label={`Remove ${rec.levelName} from recent worlds`}
                              className="p-1 text-neutral-600 hover:text-white transition-colors shrink-0 cursor-pointer"
                            >
                              <X className="w-3.5 h-3.5" strokeWidth={1.6} />
                            </button>
                          </div>
                        ))}
                      </div>
                    </div>
                  ) : null}
                </div>
              </div>
            ) : (
              <div
                ref={scrollerRef}
                className={`flex-1 min-h-0 overflow-y-auto px-5 py-5 sm:px-8 sm:py-6 ${
                  tone === 'paper' ? 'bg-white paper-scrollbar' : 'bg-black'
                }`}
              >
                <div
                  className={`mb-4 w-full flex flex-wrap items-center justify-between gap-2 text-[11px] font-mono ${
                    tone === 'paper' ? 'text-neutral-600' : 'text-neutral-500'
                  }`}
                >
                  <div className="flex flex-wrap items-center gap-2">
                    <span>{tone === 'paper' ? 'Light view' : 'Dark view'}</span>
                    {presentBuckets.length > 0 ? (
                      <span className="flex flex-wrap items-center gap-1.5">
                        {presentBuckets.map((b, i) => (
                          <span key={b} className="inline-flex items-center gap-1.5">
                            {i === 0 ? (
                              <span className={tone === 'paper' ? 'text-neutral-400' : 'text-neutral-700'}>·</span>
                            ) : (
                              <span className={tone === 'paper' ? 'text-neutral-400' : 'text-neutral-700'}>/</span>
                            )}
                            <button
                              type="button"
                              onClick={() => {
                                setOnlyFocused(false);
                                document
                                  .getElementById(`section-${b}`)
                                  ?.scrollIntoView({ behavior: 'smooth', block: 'start' });
                              }}
                              className={`underline underline-offset-2 cursor-pointer ${
                                tone === 'paper'
                                  ? 'text-neutral-800 hover:text-black'
                                  : 'text-neutral-300 hover:text-white'
                              }`}
                            >
                              {bucketLabels[b]}
                            </button>
                          </span>
                        ))}
                      </span>
                    ) : null}
                  </div>
                  <div className="flex items-center gap-3">
                    {focusedModId ? (
                      <button
                        type="button"
                        onClick={() => setOnlyFocused((prev) => !prev)}
                        className={`underline underline-offset-2 cursor-pointer ${
                          tone === 'paper'
                            ? 'text-neutral-800 hover:text-black'
                            : 'text-neutral-300 hover:text-white'
                        }`}
                      >
                        {onlyFocused ? 'Show full report' : 'Focus selected'}
                      </button>
                    ) : null}
                    <span>{isScanning ? progress.message : 'Everything runs locally'}</span>
                  </div>
                </div>

                {isScanning && progress.filesTotal > 0 ? (
                  <div className="w-full mb-3">
                    <div className={`h-px w-full overflow-hidden ${tone === 'paper' ? 'bg-neutral-200' : 'bg-neutral-800'}`}>
                      <div
                        className={`h-full transition-transform duration-150 origin-left ${tone === 'paper' ? 'bg-black' : 'bg-white'}`}
                        style={{
                          transform: `scaleX(${Math.min(
                            1,
                            Math.max(0.05, progress.filesDone / progress.filesTotal)
                          )})`,
                        }}
                      />
                    </div>
                  </div>
                ) : null}

                <ReportDocument
                  metadata={metadata}
                  mods={reportMods}
                  tone={tone}
                  focusedModId={focusedModId}
                />
              </div>
            )}
          </main>
        </div>

        {isDragging ? (
          <div className="pointer-events-none absolute inset-0 z-40 bg-black/85 border border-white flex flex-col items-center justify-center p-6 text-center">
            <Upload className="w-6 h-6 text-white mb-3" strokeWidth={1.5} />
            <p className="text-sm font-medium tracking-wide text-white">
              Drop save folder or .zip archive
            </p>
            <p className="mt-1 font-mono text-[11px] text-neutral-400">
              Strict binary NBT &amp; .mca scanning runs locally in your browser
            </p>
          </div>
        ) : null}

        <footer className="border-t border-neutral-800 bg-black shrink-0">
          {footerExpanded ? (
            <div className="px-3 sm:px-4 py-2 border-b border-neutral-900 font-mono text-[11px] text-neutral-400 flex flex-wrap gap-x-5 gap-y-1">
              <span>Stage: {progress.stage}</span>
              <span>Files: {progress.filesDone}/{progress.filesTotal}</span>
              <span>Chunks: {progress.chunksScanned}</span>
              <span>Block Entities: {progress.blockEntitiesScanned}</span>
              <span>Elapsed: {progress.elapsedMs}ms</span>
              <span>CurseForge Proxy: {proxyUrl ? 'configured' : 'unset (Modrinth only)'}</span>
            </div>
          ) : null}
          <div className="px-3 sm:px-4 py-1.5 flex items-center justify-between gap-3 font-mono text-[11px] text-neutral-500">
            <span className={`truncate ${notice ? 'text-neutral-200' : ''}`}>
              {notice ??
                (metadata
                  ? `${metadata.levelName} · ${metadata.mcVersion} (${metadata.loader}) · ${progress.message}`
                  : progress.message)}
            </span>
            <button
              type="button"
              onClick={() => setFooterExpanded((prev) => !prev)}
              aria-label={footerExpanded ? 'Collapse scan details' : 'Expand scan details'}
              aria-expanded={footerExpanded}
              className="text-neutral-400 hover:text-white transition-colors shrink-0 cursor-pointer"
            >
              {footerExpanded ? (
                <ChevronDown className="w-3.5 h-3.5" strokeWidth={1.6} />
              ) : (
                <ChevronUp className="w-3.5 h-3.5" strokeWidth={1.6} />
              )}
            </button>
          </div>
        </footer>
      </div>
    </div>
  );
}
###__INDEXA_FILE_END:src/components/WorkspaceView.tsx
###__INDEXA_FILE_BEGIN:src/contextMenuLayout.ts
export interface MenuPoint {
  x: number;
  y: number;
}

export interface MenuSize {
  width: number;
  height: number;
}

export function clampMenuPosition(
  anchor: MenuPoint,
  menu: MenuSize,
  viewport: MenuSize,
  margin = 8
): MenuPoint {
  let x = anchor.x;
  let y = anchor.y;

  if (x + menu.width + margin > viewport.width) {
    x = anchor.x - menu.width;
  }
  if (y + menu.height + margin > viewport.height) {
    y = anchor.y - menu.height;
  }

  const maxX = Math.max(margin, viewport.width - menu.width - margin);
  const maxY = Math.max(margin, viewport.height - menu.height - margin);

  return {
    x: Math.min(Math.max(x, margin), maxX),
    y: Math.min(Math.max(y, margin), maxY),
  };
}
###__INDEXA_FILE_END:src/contextMenuLayout.ts
###__INDEXA_FILE_BEGIN:src/desktopBridge.ts
import type { SaveFileEntry, ScanProgressEvent, ScanResult } from './types';

interface TauriInternals {
  invoke: <T = unknown>(cmd: string, args?: Record<string, unknown>) => Promise<T>;
  transformCallback?: (callback: (payload: unknown) => void, once?: boolean) => number;
}

interface DesktopWindow extends Window {
  __INDEXA_DESKTOP__?: boolean;
  __INDEXA_TOKEN__?: string;
  __TAURI_INTERNALS__?: TauriInternals;
}

interface NativePickSaveResponse {
  cancelled?: boolean;
  rootDir?: string;
  files?: Array<{ path: string; size: number }>;
}

export function isTauriApp(): boolean {
  return typeof window !== 'undefined' && Boolean((window as DesktopWindow).__TAURI_INTERNALS__);
}

export function isDesktopApp(): boolean {
  if (isTauriApp()) {
    return true;
  }
  if (typeof window !== 'undefined' && (window as DesktopWindow).__INDEXA_DESKTOP__ === true) {
    return true;
  }
  return import.meta.env.VITE_INDEXA_DESKTOP === '1';
}

export function getDesktopToken(): string {
  if (typeof window === 'undefined') return '';
  return (window as DesktopWindow).__INDEXA_TOKEN__ ?? '';
}

export async function tauriInvoke<T>(cmd: string, args?: Record<string, unknown>): Promise<T> {
  const internals = (window as DesktopWindow).__TAURI_INTERNALS__;
  if (!internals) {
    throw new Error('Tauri runtime is not available.');
  }
  return internals.invoke<T>(cmd, args);
}

export async function tauriListen<T>(
  event: string,
  handler: (payload: T) => void
): Promise<() => void> {
  const internals = (window as DesktopWindow).__TAURI_INTERNALS__;
  if (!internals || typeof internals.transformCallback !== 'function') {
    return () => {};
  }
  const callbackId = internals.transformCallback((ev: unknown) => {
    const wrapped = ev as { payload?: T };
    if (wrapped && 'payload' in wrapped && wrapped.payload !== undefined) {
      handler(wrapped.payload);
    } else {
      handler(ev as T);
    }
  });
  try {
    const eventId = await internals.invoke<number>('plugin:event|listen', {
      event,
      target: { kind: 'Any' },
      handler: callbackId,
    });
    return () => {
      void internals.invoke('plugin:event|unlisten', { event, eventId }).catch(() => {});
    };
  } catch {
    return () => {};
  }
}

export function trimNativeMemory(): void {
  if (!isTauriApp()) return;
  void tauriInvoke('trim_memory').catch(() => {});
}

export async function tauriCurseForgeSearch<T>(params: {
  apiKey: string;
  query: string;
  mcVersion?: string;
  modLoaderType?: number | null;
}): Promise<T> {
  return tauriInvoke<T>('curseforge_search', {
    apiKey: params.apiKey,
    query: params.query,
    mcVersion: params.mcVersion ?? null,
    modLoaderType: params.modLoaderType ?? null,
  });
}

export function openExternalUrl(url: string): void {
  if (isTauriApp()) {
    void tauriInvoke('open_external_url', { url }).catch(() => {
      window.open(url, '_blank', 'noopener,noreferrer');
    });
    return;
  }
  window.open(url, '_blank', 'noopener,noreferrer');
}

export async function tauriPickAndScan(
  mode: 'folder' | 'zip' | 'sims3-folder',
  onProgress?: (event: ScanProgressEvent) => void
): Promise<{ cancelled: boolean; result?: ScanResult }> {
  const unlisten = onProgress
    ? await tauriListen<ScanProgressEvent>('scan-progress', onProgress)
    : () => {};
  try {
    const cmd =
      mode === 'zip'
        ? 'pick_and_scan_zip'
        : mode === 'sims3-folder'
          ? 'pick_and_scan_sims3_save'
          : 'pick_and_scan_save';
    const res = await tauriInvoke<ScanResult | null>(cmd);
    if (!res) {
      return { cancelled: true };
    }
    return { cancelled: false, result: res };
  } finally {
    unlisten();
  }
}

export async function pickNativeSaveFolder(): Promise<{
  cancelled: boolean;
  rootDir: string;
  entries: SaveFileEntry[];
}> {
  const token = getDesktopToken();
  const headers: HeadersInit = token ? { 'X-Indexa-Token': token } : {};
  const query = token ? `?t=${encodeURIComponent(token)}` : '';
  const response = await fetch(`./api/pick-save${query}`, {
    method: 'POST',
    headers,
    cache: 'no-store',
  });
  if (!response.ok) {
    throw new Error(`Desktop bridge returned ${response.status}`);
  }
  const data = (await response.json()) as NativePickSaveResponse;
  if (data.cancelled || !data.rootDir) {
    return { cancelled: true, rootDir: '', entries: [] };
  }
  const entries: SaveFileEntry[] = (data.files ?? []).map((file) => ({
    path: file.path,
    size: file.size,
    readBytes: async () => {
      const params = new URLSearchParams();
      if (token) params.set('t', token);
      params.set('root', data.rootDir ?? '');
      params.set('path', file.path);
      const fileRes = await fetch(`./api/read-file?${params.toString()}`, {
        headers,
        cache: 'no-store',
      });
      if (!fileRes.ok) {
        throw new Error(`Failed reading ${file.path} (${fileRes.status})`);
      }
      return new Uint8Array(await fileRes.arrayBuffer());
    },
  }));
  return { cancelled: false, rootDir: data.rootDir, entries };
}
###__INDEXA_FILE_END:src/desktopBridge.ts
###__INDEXA_FILE_BEGIN:src/games.ts
export type GameId = 'minecraft' | 'sims3';

export interface GameDefinition {
  id: GameId;
  label: string;
  dialWidthCh: number;
  emptySubtitle: string;
  warningNote?: string;
  browseLabel: string;
  locateLabel: string;
  idleStatus: string;
  supportsModApis: boolean;
  supportsZip: boolean;
  supportsDemo: boolean;
  supportsClientFilter: boolean;
}

/**
 * Dynamic registry of supported games.
 * Add a new entry here to extend the iOS dial picker and workspace automatically.
 */
export const GAME_REGISTRY: readonly GameDefinition[] = [
  {
    id: 'minecraft',
    label: 'Minecraft',
    dialWidthCh: 9.2,
    emptySubtitle:
      'Drop a Java 1.13+ world folder or .zip archive to parse level.dat, data/*.dat, and Anvil .mca chunks locally.',
    browseLabel: 'Browse Folder',
    locateLabel: 'Locate Saves',
    idleStatus: 'Ready to scan a Java 1.13+ save folder or .zip archive',
    supportsModApis: true,
    supportsZip: true,
    supportsDemo: true,
    supportsClientFilter: true,
  },
  {
    id: 'sims3',
    label: 'Sims 3',
    dialWidthCh: 6.4,
    emptySubtitle:
      'Drop or browse a .sims3 save folder or your Documents\\Electronic Arts\\The Sims 3 folder to parse DBPF containers locally.',
    warningNote:
      'Most accurate when your Documents\\Electronic Arts\\The Sims 3 folder (and Base Game/DLC install) is present — lets Indexa exclude official DLC and match CC TGIs to exact .package / .dbc / .ebc filenames.',
    browseLabel: 'Browse .sims3',
    locateLabel: 'Locate Saves',
    idleStatus: 'Ready to scan a The Sims 3 (.sims3) save or user folder',
    supportsModApis: false,
    supportsZip: false,
    supportsDemo: false,
    supportsClientFilter: false,
  },
] as const;

export function getGameDefinition(id: GameId): GameDefinition {
  return GAME_REGISTRY.find((g) => g.id === id) ?? GAME_REGISTRY[0];
}
###__INDEXA_FILE_END:src/games.ts
###__INDEXA_FILE_BEGIN:src/index.css
@import "tailwindcss";

@theme {
  --font-sans: "Geist", ui-sans-serif, system-ui, -apple-system, sans-serif;
  --font-mono: "Geist Mono", ui-monospace, SFMono-Regular, Menlo, Monaco, Consolas, monospace;
}

*,
*::before,
*::after {
  border-radius: 0px;
}

html,
body {
  background-color: #000000;
  color: #ffffff;
  font-family: var(--font-sans);
  overflow-x: hidden;
}

.font-editorial {
  font-family: "Times New Roman", Times, Georgia, serif;
}

::selection {
  background-color: #ffffff;
  color: #000000;
}

button:focus-visible,
a:focus-visible,
input:focus-visible,
select:focus-visible {
  outline: 1px solid #ffffff;
  outline-offset: 2px;
}

.bg-quota-pattern {
  background-image:
    repeating-linear-gradient(
      to bottom,
      rgba(255, 255, 255, 0.048) 0px,
      rgba(255, 255, 255, 0.048) 1px,
      transparent 1px,
      transparent 28px
    ),
    repeating-linear-gradient(
      to right,
      rgba(255, 255, 255, 0.024) 0px,
      rgba(255, 255, 255, 0.024) 1px,
      transparent 1px,
      transparent 180px
    );
  mask-image: radial-gradient(
    ellipse 78% 72% at 50% 50%,
    rgba(0, 0, 0, 0.95) 0%,
    rgba(0, 0, 0, 0.45) 62%,
    transparent 100%
  );
  -webkit-mask-image: radial-gradient(
    ellipse 78% 72% at 50% 50%,
    rgba(0, 0, 0, 0.95) 0%,
    rgba(0, 0, 0, 0.45) 62%,
    transparent 100%
  );
}

@keyframes fadeInRise {
  from {
    opacity: 0;
    transform: translateY(10px);
  }
  to {
    opacity: 1;
    transform: translateY(0);
  }
}

.animate-title-in {
  animation: fadeInRise 420ms cubic-bezier(0.16, 1, 0.3, 1) both;
}

.animate-cta-in {
  animation: fadeInRise 380ms cubic-bezier(0.16, 1, 0.3, 1) 110ms both;
}

@media (prefers-reduced-motion: reduce) {
  .animate-title-in,
  .animate-cta-in {
    animation: none !important;
  }
}

* {
  scrollbar-width: thin;
  scrollbar-color: #262626 #000000;
}

*::-webkit-scrollbar {
  width: 6px;
  height: 6px;
}

*::-webkit-scrollbar-track {
  background: #000000;
}

*::-webkit-scrollbar-thumb {
  background: #262626;
}

*::-webkit-scrollbar-thumb:hover {
  background: #404040;
}

.paper-scrollbar {
  color-scheme: light;
  scrollbar-width: thin;
  scrollbar-color: #c4c4c4 #f3f3f3;
}

.paper-scrollbar::-webkit-scrollbar-track {
  background: #f3f3f3;
}

.paper-scrollbar::-webkit-scrollbar-thumb {
  background: #c4c4c4;
}

.paper-scrollbar::-webkit-scrollbar-thumb:hover {
  background: #9a9a9a;
}

.cv-card {
  content-visibility: auto;
  contain-intrinsic-size: auto 120px;
}

.cv-row {
  content-visibility: auto;
  contain-intrinsic-size: auto 66px;
}
###__INDEXA_FILE_END:src/index.css
###__INDEXA_FILE_BEGIN:src/main.tsx
import {createRoot} from 'react-dom/client';
import App from './App.tsx';
import './index.css';

createRoot(document.getElementById('root')!).render(<App />);
###__INDEXA_FILE_END:src/main.tsx
###__INDEXA_FILE_BEGIN:src/modResolver.ts
import { isTauriApp, tauriCurseForgeSearch } from './desktopBridge';
import { MODRINTH_SLUG_HINTS, isLikelyClientOnly, normalizeModId } from './scanner/filters';
import type { DetectedMod, ModPlatformLink, ResolvedMod, ScanMetadata } from './types';

const MODRINTH_API = 'https://api.modrinth.com/v2';
const CACHE_STORAGE_KEY = 'indexa_resolver_cache_v3';
const CACHE_TTL_MS = 1000 * 60 * 60 * 24 * 14;
const MAX_CACHE_ENTRIES = 400;
const MAX_CACHED_SUMMARY_CHARS = 180;
const MAX_CONCURRENCY = 4;

interface CacheEntry {
  timestamp: number;
  link: ModPlatformLink | null;
}

type CacheMap = Record<string, CacheEntry>;

const memoryCache = new Map<string, CacheEntry>();
let storageLoaded = false;

function compactCachedLink(link: ModPlatformLink | null): ModPlatformLink | null {
  if (!link) return null;
  const cleanSummary = link.summary.trim();
  const shortSummary =
    cleanSummary.length > MAX_CACHED_SUMMARY_CHARS
      ? `${cleanSummary.slice(0, MAX_CACHED_SUMMARY_CHARS - 1).trimEnd()}…`
      : cleanSummary;
  return {
    provider: link.provider,
    projectId: link.projectId,
    slug: link.slug,
    title: link.title,
    summary: shortSummary,
    url: link.url,
    downloads: link.downloads,
    environment: link.environment,
    matchConfidence: link.matchConfidence,
    requiredDependencies: link.requiredDependencies.slice(0, 8),
  };
}

function loadCache(): void {
  if (storageLoaded) return;
  storageLoaded = true;
  if (typeof localStorage === 'undefined') return;
  try {
    const raw = localStorage.getItem(CACHE_STORAGE_KEY);
    if (!raw) return;
    const parsed = JSON.parse(raw) as CacheMap;
    const now = Date.now();
    for (const [k, v] of Object.entries(parsed)) {
      if (v && v.link && typeof v.timestamp === 'number' && now - v.timestamp < CACHE_TTL_MS) {
        memoryCache.set(k, { timestamp: v.timestamp, link: compactCachedLink(v.link) });
      }
    }
  } catch {
    // ignore storage errors
  }
}

export function setCacheEntryForTest(key: string, link: ModPlatformLink | null, timestamp = Date.now()): void {
  loadCache();
  memoryCache.set(key, { timestamp, link: compactCachedLink(link) });
}

export function saveCache(): void {
  if (typeof localStorage === 'undefined') return;
  try {
    const now = Date.now();
    const entries = Array.from(memoryCache.entries())
      .filter(([, v]) => Boolean(v.link) && now - v.timestamp < CACHE_TTL_MS)
      .sort((a, b) => b[1].timestamp - a[1].timestamp)
      .slice(0, MAX_CACHE_ENTRIES);

    if (entries.length === 0) {
      localStorage.removeItem(CACHE_STORAGE_KEY);
      return;
    }

    let limit = entries.length;
    while (limit > 0) {
      const obj: CacheMap = {};
      for (let i = 0; i < limit; i += 1) {
        const [k, v] = entries[i];
        obj[k] = { timestamp: v.timestamp, link: compactCachedLink(v.link) };
      }
      try {
        localStorage.setItem(CACHE_STORAGE_KEY, JSON.stringify(obj));
        return;
      } catch {
        limit = Math.floor(limit / 2);
      }
    }
  } catch {
    // ignore quota errors
  }
}

export function getResolverCacheStats(): { entries: number; bytes: number } {
  loadCache();
  if (typeof localStorage === 'undefined') {
    let entries = 0;
    for (const v of memoryCache.values()) {
      if (v.link) entries += 1;
    }
    return { entries, bytes: 0 };
  }
  try {
    const raw = localStorage.getItem(CACHE_STORAGE_KEY);
    if (!raw) return { entries: 0, bytes: 0 };
    const parsed = JSON.parse(raw) as CacheMap;
    return { entries: Object.keys(parsed).length, bytes: raw.length };
  } catch {
    return { entries: 0, bytes: 0 };
  }
}

export function clearResolverCache(): void {
  memoryCache.clear();
  if (typeof localStorage !== 'undefined') {
    try {
      localStorage.removeItem(CACHE_STORAGE_KEY);
    } catch {
      // ignore
    }
  }
}

export function scoreModCandidate(params: {
  queryId: string;
  candidateSlug: string;
  candidateTitle: string;
  versionAndLoaderConfirmed: boolean;
  downloads?: number;
}): number {
  const qLower = params.queryId.trim().toLowerCase();
  const sLower = params.candidateSlug.trim().toLowerCase();
  const tLower = params.candidateTitle.trim().toLowerCase();
  const hintSlug = MODRINTH_SLUG_HINTS[qLower];
  const qNorm = normalizeModId(hintSlug ?? qLower);
  const sNorm = normalizeModId(sLower);
  const tNorm = normalizeModId(tLower);

  let identityScore = 0;
  if (
    qLower === sLower ||
    qLower === sLower.replace(/-/g, '_') ||
    (hintSlug && sLower === hintSlug)
  ) {
    identityScore = 0.55;
  } else if (qNorm && (qNorm === sNorm || qNorm === tNorm)) {
    identityScore = 0.45;
  } else if (qNorm && qNorm.length >= 4 && (sNorm.startsWith(qNorm) || tNorm.startsWith(qNorm))) {
    identityScore = 0.4;
  } else if (qNorm && qNorm.length >= 5 && (sNorm.includes(qNorm) || tNorm.includes(qNorm))) {
    identityScore = 0.3;
  } else {
    return 0;
  }

  let score = identityScore;
  if (params.versionAndLoaderConfirmed) {
    score += 0.25;
  }

  if (params.downloads && params.downloads > 0) {
    const boost = Math.min(0.15, Math.log10(params.downloads + 1) * 0.02);
    score += boost;
  }

  return Math.min(1, Number(score.toFixed(4)));
}

export function confidenceFromScore(score: number): ModPlatformLink['matchConfidence'] {
  if (score >= 0.8) return 'exact';
  if (score >= 0.55) return 'high';
  if (score >= 0.35) return 'medium';
  return 'low';
}

export function mapModrinthEnvironment(
  clientSide?: string,
  serverSide?: string
): ModPlatformLink['environment'] {
  const c = (clientSide ?? '').toLowerCase();
  const s = (serverSide ?? '').toLowerCase();
  if (c === 'required' && s === 'unsupported') return 'client';
  if (s === 'required' && c === 'unsupported') return 'server';
  if (c === 'required' && (s === 'required' || s === 'optional')) return 'both';
  if (c === 'optional' && s === 'required') return 'both';
  if (c === 'optional' && s === 'optional') return 'both';
  return 'unknown';
}

function curseForgeLoaderEnum(loader: ScanMetadata['loader']): number | null {
  switch (loader) {
    case 'forge':
      return 1;
    case 'fabric':
      return 4;
    case 'quilt':
      return 5;
    case 'neoforge':
      return 6;
    default:
      return null;
  }
}

async function fetchWithRetry(
  url: string,
  signal?: AbortSignal,
  maxRetries = 2
): Promise<Response> {
  let attempt = 0;
  while (true) {
    const timeoutController = new AbortController();
    const timer = setTimeout(() => timeoutController.abort(), 8000);
    const onAbort = () => timeoutController.abort();
    signal?.addEventListener('abort', onAbort);
    try {
      const res = await fetch(url, { signal: timeoutController.signal });
      if (res.status === 429 && attempt < maxRetries) {
        const retryAfter = Number(res.headers.get('Retry-After') ?? '0');
        const waitMs =
          Number.isFinite(retryAfter) && retryAfter > 0
            ? Math.min(5000, retryAfter * 1000)
            : 400 * Math.pow(2, attempt);
        attempt += 1;
        await new Promise((r) => setTimeout(r, waitMs));
        continue;
      }
      return res;
    } finally {
      clearTimeout(timer);
      signal?.removeEventListener('abort', onAbort);
    }
  }
}

interface ModrinthHit {
  project_id: string;
  slug: string;
  title: string;
  description: string;
  downloads: number;
  icon_url?: string;
  client_side?: string;
  server_side?: string;
  versions?: string[];
  categories?: string[];
}

interface ModrinthProjectDetail {
  id: string;
  slug: string;
  title: string;
  description: string;
  downloads: number;
  icon_url?: string;
  client_side?: string;
  server_side?: string;
  game_versions?: string[];
  loaders?: string[];
}

interface ModrinthVersion {
  dependencies?: Array<{
    project_id?: string | null;
    dependency_type?: string;
  }>;
}

async function fetchRequiredDeps(
  projectId: string,
  mcVersion: string,
  loader: ScanMetadata['loader'],
  signal?: AbortSignal
): Promise<string[]> {
  const hasSpecificVersion = mcVersion && mcVersion !== 'Unknown';
  const hasSpecificLoader = loader !== 'unknown' && loader !== 'vanilla';
  if (!hasSpecificVersion && !hasSpecificLoader) return [];
  const params = new URLSearchParams();
  if (hasSpecificVersion) params.set('game_versions', JSON.stringify([mcVersion]));
  if (hasSpecificLoader) params.set('loaders', JSON.stringify([loader]));
  try {
    const vRes = await fetchWithRetry(
      `${MODRINTH_API}/project/${encodeURIComponent(projectId)}/version?${params.toString()}`,
      signal,
      1
    );
    if (!vRes.ok) return [];
    const versions = (await vRes.json()) as ModrinthVersion[];
    const deps = new Set<string>();
    for (const d of versions[0]?.dependencies ?? []) {
      if (d.dependency_type === 'required' && d.project_id) {
        deps.add(d.project_id);
      }
    }
    return Array.from(deps);
  } catch {
    return [];
  }
}

async function lookupModrinth(
  modId: string,
  mcVersion: string,
  loader: ScanMetadata['loader'],
  signal?: AbortSignal
): Promise<{ link: ModPlatformLink | null; reachable: boolean }> {
  loadCache();
  const cacheKey = `modrinth|${normalizeModId(modId)}|${mcVersion}|${loader}`;
  const cached = memoryCache.get(cacheKey);
  if (cached) {
    return { link: cached.link, reachable: true };
  }

  const lowerId = modId.trim().toLowerCase();
  const hintSlug = MODRINTH_SLUG_HINTS[lowerId];
  const candidateSlugs = Array.from(
    new Set([hintSlug, lowerId.replace(/^mr_/, ''), lowerId.replace(/^mr_/, '').replace(/_/g, '-')].filter((s): s is string => Boolean(s)))
  );

  const hasSpecificVersion = mcVersion && mcVersion !== 'Unknown';
  const hasSpecificLoader = loader !== 'unknown' && loader !== 'vanilla';

  for (const slug of candidateSlugs) {
    try {
      const directRes = await fetchWithRetry(
        `${MODRINTH_API}/project/${encodeURIComponent(slug)}`,
        signal,
        1
      );
      if (directRes.ok) {
        const proj = (await directRes.json()) as ModrinthProjectDetail;
        const confirmsVer = Boolean(
          (!hasSpecificVersion || proj.game_versions?.includes(mcVersion)) &&
            (!hasSpecificLoader || proj.loaders?.includes(loader))
        );
        const score = scoreModCandidate({
          queryId: modId,
          candidateSlug: proj.slug,
          candidateTitle: proj.title,
          versionAndLoaderConfirmed: confirmsVer,
          downloads: proj.downloads,
        });
        if (score >= 0.45) {
          const requiredDependencies = await fetchRequiredDeps(proj.id, mcVersion, loader, signal);
          const link: ModPlatformLink = {
            provider: 'modrinth',
            projectId: proj.id,
            slug: proj.slug,
            title: proj.title,
            summary: proj.description,
            url: `https://modrinth.com/mod/${proj.slug}`,
            iconUrl: proj.icon_url,
            downloads: proj.downloads,
            environment: mapModrinthEnvironment(proj.client_side, proj.server_side),
            matchConfidence: confidenceFromScore(score),
            requiredDependencies,
          };
          memoryCache.set(cacheKey, { timestamp: Date.now(), link: compactCachedLink(link) });
          return { link, reachable: true };
        }
      }
    } catch {
      return { link: null, reachable: false };
    }
  }

  const queryTerm = (hintSlug ?? lowerId.replace(/^mr_/, '')).replace(/[_-]+/g, ' ');
  const facets: string[][] = [['project_type:mod']];
  if (hasSpecificVersion) {
    facets.push([`versions:${mcVersion}`]);
  }
  if (hasSpecificLoader) {
    facets.push([`categories:${loader}`]);
  }

  const buildUrl = (useFacets: string[][]) =>
    `${MODRINTH_API}/search?query=${encodeURIComponent(queryTerm)}&facets=${encodeURIComponent(
      JSON.stringify(useFacets)
    )}&index=downloads&limit=8`;

  try {
    let res = await fetchWithRetry(buildUrl(facets), signal);
    if (!res.ok) {
      return { link: null, reachable: false };
    }
    let data = (await res.json()) as { hits?: ModrinthHit[] };
    let hits = data.hits ?? [];
    let versionConfirmed = hasSpecificVersion && hasSpecificLoader;

    if (hits.length === 0 && facets.length > 1) {
      versionConfirmed = false;
      res = await fetchWithRetry(buildUrl([['project_type:mod']]), signal);
      if (res.ok) {
        data = (await res.json()) as { hits?: ModrinthHit[] };
        hits = data.hits ?? [];
      }
    }

    if (hits.length === 0) {
      memoryCache.set(cacheKey, { timestamp: Date.now(), link: null });
      return { link: null, reachable: true };
    }

    let bestHit: ModrinthHit | null = null;
    let bestScore = -1;

    for (const hit of hits) {
      const confirmsVer =
        versionConfirmed ||
        Boolean(
          hasSpecificVersion &&
            hit.versions?.includes(mcVersion) &&
            (!hasSpecificLoader || hit.categories?.includes(loader))
        );
      const score = scoreModCandidate({
        queryId: modId,
        candidateSlug: hit.slug,
        candidateTitle: hit.title,
        versionAndLoaderConfirmed: confirmsVer,
        downloads: hit.downloads,
      });
      if (score > bestScore) {
        bestScore = score;
        bestHit = hit;
      }
    }

    if (!bestHit || bestScore < 0.4) {
      memoryCache.set(cacheKey, { timestamp: Date.now(), link: null });
      return { link: null, reachable: true };
    }

    const requiredDependencies = await fetchRequiredDeps(bestHit.project_id, mcVersion, loader, signal);

    const link: ModPlatformLink = {
      provider: 'modrinth',
      projectId: bestHit.project_id,
      slug: bestHit.slug,
      title: bestHit.title,
      summary: bestHit.description,
      url: `https://modrinth.com/mod/${bestHit.slug}`,
      iconUrl: bestHit.icon_url,
      downloads: bestHit.downloads,
      environment: mapModrinthEnvironment(bestHit.client_side, bestHit.server_side),
      matchConfidence: confidenceFromScore(bestScore),
      requiredDependencies,
    };

    memoryCache.set(cacheKey, { timestamp: Date.now(), link: compactCachedLink(link) });
    return { link, reachable: true };
  } catch {
    return { link: null, reachable: false };
  }
}

interface CurseForgeMod {
  id: number;
  slug: string;
  name: string;
  summary: string;
  downloadCount?: number;
  links?: { websiteUrl?: string };
  logo?: { url?: string };
  latestFilesIndexes?: Array<{ gameVersion?: string; modLoader?: number }>;
  latestFiles?: Array<{
    dependencies?: Array<{ modId: number; relationType: number }>;
  }>;
}

export function normalizeCurseForgeInput(raw?: string): {
  mode: 'none' | 'proxy' | 'apikey';
  value: string;
} {
  const cleaned = (raw ?? '').trim().replace(/^["']+|["']+$/g, '').trim();
  if (!cleaned) return { mode: 'none', value: '' };
  if (/^https?:\/\//i.test(cleaned)) {
    return { mode: 'proxy', value: cleaned.replace(/\/+$/, '') };
  }
  return { mode: 'apikey', value: cleaned };
}

export async function lookupCurseForge(
  modId: string,
  mcVersion: string,
  loader: ScanMetadata['loader'],
  proxyOrKey?: string,
  signal?: AbortSignal
): Promise<{ link: ModPlatformLink | null; reachable: boolean }> {
  const cfInput = normalizeCurseForgeInput(proxyOrKey);
  if (cfInput.mode === 'none') {
    return { link: null, reachable: false };
  }
  if (cfInput.mode === 'apikey' && !isTauriApp()) {
    // Raw API keys require the desktop Tauri runtime (Rust bypasses browser CORS).
    return { link: null, reachable: false };
  }

  loadCache();
  const keyTag =
    cfInput.mode === 'proxy'
      ? cfInput.value
      : `direct:${cfInput.value.slice(-8)}`;
  const cacheKey = `curseforge|${keyTag}|${normalizeModId(modId)}|${mcVersion}|${loader}`;
  const cached = memoryCache.get(cacheKey);
  if (cached) {
    return { link: cached.link, reachable: true };
  }

  const queryTerm = modId.replace(/^mr_/, '').replace(/[_-]+/g, ' ');
  const loaderEnum = curseForgeLoaderEnum(loader);

  try {
    let payload: { data?: CurseForgeMod[] };
    let versionConfirmed = Boolean(mcVersion && mcVersion !== 'Unknown' && loaderEnum !== null);
    if (cfInput.mode === 'apikey') {
      payload = await tauriCurseForgeSearch<{ data?: CurseForgeMod[] }>({
        apiKey: cfInput.value,
        query: queryTerm,
        mcVersion: mcVersion && mcVersion !== 'Unknown' ? mcVersion : undefined,
        modLoaderType: loaderEnum,
      });
      if ((payload.data?.length ?? 0) === 0 && (mcVersion !== 'Unknown' || loaderEnum !== null)) {
        versionConfirmed = false;
        payload = await tauriCurseForgeSearch<{ data?: CurseForgeMod[] }>({
          apiKey: cfInput.value,
          query: queryTerm,
          mcVersion: undefined,
          modLoaderType: null,
        });
      }
    } else {
      const fetchProxy = async (withFilters: boolean): Promise<{ data?: CurseForgeMod[] } | null> => {
        const params = new URLSearchParams({
          gameId: '432',
          classId: '6',
          searchFilter: queryTerm,
          pageSize: '8',
        });
        if (withFilters) {
          if (mcVersion && mcVersion !== 'Unknown') {
            params.set('gameVersion', mcVersion);
          }
          if (loaderEnum !== null) {
            params.set('modLoaderType', String(loaderEnum));
          }
        }
        const res = await fetchWithRetry(`${cfInput.value}/mods/search?${params.toString()}`, signal, 1);
        if (!res.ok) return null;
        return (await res.json()) as { data?: CurseForgeMod[] };
      };
      const first = await fetchProxy(true);
      if (!first) {
        return { link: null, reachable: false };
      }
      payload = first;
      if ((payload.data?.length ?? 0) === 0 && (mcVersion !== 'Unknown' || loaderEnum !== null)) {
        versionConfirmed = false;
        const fallback = await fetchProxy(false);
        if (fallback) payload = fallback;
      }
    }
    const items = payload.data ?? [];
    if (items.length === 0) {
      memoryCache.set(cacheKey, { timestamp: Date.now(), link: null });
      return { link: null, reachable: true };
    }

    let best: CurseForgeMod | null = null;
    let bestScore = -1;
    for (const item of items) {
      const score = scoreModCandidate({
        queryId: modId,
        candidateSlug: item.slug,
        candidateTitle: item.name,
        versionAndLoaderConfirmed: versionConfirmed,
        downloads: item.downloadCount,
      });
      if (score > bestScore) {
        bestScore = score;
        best = item;
      }
    }

    if (!best || bestScore < 0.28) {
      memoryCache.set(cacheKey, { timestamp: Date.now(), link: null });
      return { link: null, reachable: true };
    }

    const reqDeps = Array.from(
      new Set(
        (best.latestFiles?.[0]?.dependencies ?? [])
          .filter((d) => d.relationType === 3)
          .map((d) => String(d.modId))
      )
    );

    const link: ModPlatformLink = {
      provider: 'curseforge',
      projectId: String(best.id),
      slug: best.slug,
      title: best.name,
      summary: best.summary,
      url: best.links?.websiteUrl ?? `https://www.curseforge.com/minecraft/mc-mods/${best.slug}`,
      iconUrl: best.logo?.url,
      downloads: best.downloadCount,
      environment: isLikelyClientOnly(best.slug) ? 'client' : 'unknown',
      matchConfidence: confidenceFromScore(bestScore),
      requiredDependencies: reqDeps,
    };

    memoryCache.set(cacheKey, { timestamp: Date.now(), link: compactCachedLink(link) });
    return { link, reachable: true };
  } catch {
    return { link: null, reachable: false };
  }
}

export function formatDisplayName(id: string): string {
  return id
    .replace(/^mr_/, '')
    .split(/[_-]+/)
    .filter(Boolean)
    .map((part) => (part.length <= 3 ? part.toUpperCase() : part[0].toUpperCase() + part.slice(1)))
    .join(' ');
}

export interface ResolveOptions {
  curseforgeProxyUrl?: string;
  signal?: AbortSignal;
  onProgress?: (done: number, total: number, currentModId: string) => void;
  onUpdate?: (mods: ResolvedMod[]) => void;
}

export function toInitialResolvedMods(mods: DetectedMod[]): ResolvedMod[] {
  return mods.map((m) => ({
    ...m,
    displayName: formatDisplayName(m.id),
    environment: isLikelyClientOnly(m.id) ? 'client' : 'unknown',
  }));
}

export async function resolveMods(
  mods: DetectedMod[],
  metadata: ScanMetadata,
  options: ResolveOptions = {}
): Promise<ResolvedMod[]> {
  const results = toInitialResolvedMods(mods);
  const existingProjectIds = new Set<string>();
  const existingNormIds = new Set<string>(mods.map((m) => normalizeModId(m.id)));
  const pendingDepIds = new Set<string>();

  let index = 0;
  let completed = 0;
  let aborted = false;

  const worker = async () => {
    while (index < results.length) {
      if (options.signal?.aborted) {
        aborted = true;
        return;
      }
      const currentIdx = index;
      index += 1;
      const mod = results[currentIdx];

      const [mr, cf] = await Promise.all([
        lookupModrinth(mod.id, metadata.mcVersion, metadata.loader, options.signal),
        lookupCurseForge(
          mod.id,
          metadata.mcVersion,
          metadata.loader,
          options.curseforgeProxyUrl,
          options.signal
        ),
      ]);

      const next: ResolvedMod = { ...mod };
      if (mr.link) {
        next.modrinth = mr.link;
        next.displayName = mr.link.title;
        next.environment = mr.link.environment;
        existingProjectIds.add(mr.link.projectId);
        existingNormIds.add(normalizeModId(mr.link.slug));
        if (next.bucket === 'active') {
          for (const depId of mr.link.requiredDependencies) {
            pendingDepIds.add(depId);
          }
        }
      }
      if (cf.link) {
        next.curseforge = cf.link;
        if (!mr.link) {
          next.displayName = cf.link.title;
          if (cf.link.environment !== 'unknown') next.environment = cf.link.environment;
        }
      }
      if ((mr.link || cf.link) && next.bucket === 'unresolved') {
        next.bucket = 'historical_removed';
      } else if (!mr.link && !cf.link && mr.reachable && next.bucket !== 'active') {
        next.bucket = 'unresolved';
      }

      results[currentIdx] = next;
      completed += 1;
      options.onProgress?.(completed, results.length, mod.id);
      if (completed % 3 === 0 || completed === results.length) {
        options.onUpdate?.([...results]);
      }
    }
  };

  await Promise.all(Array.from({ length: Math.min(MAX_CONCURRENCY, results.length || 1) }, worker));

  if (!aborted && pendingDepIds.size > 0) {
    const missingDeps = Array.from(pendingDepIds).filter((id) => !existingProjectIds.has(id)).slice(0, 12);
    if (missingDeps.length > 0) {
      try {
        const res = await fetchWithRetry(
          `${MODRINTH_API}/projects?ids=${encodeURIComponent(JSON.stringify(missingDeps))}`,
          options.signal,
          1
        );
        if (res.ok) {
          const projects = (await res.json()) as Array<{
            id: string;
            slug: string;
            title: string;
            description: string;
            downloads?: number;
            icon_url?: string;
            client_side?: string;
            server_side?: string;
          }>;
          for (const proj of projects) {
            if (existingNormIds.has(normalizeModId(proj.slug))) continue;
            existingNormIds.add(normalizeModId(proj.slug));
            results.push({
              id: proj.slug,
              bucket: 'required_dependency',
              totalHits: 0,
              displayName: proj.title,
              environment: mapModrinthEnvironment(proj.client_side, proj.server_side),
              evidence: [
                {
                  source: 'level_dat_modlist',
                  location: 'Modrinth dependency graph',
                  hitCount: 1,
                  samples: [`required:${proj.id}`],
                },
              ],
              modrinth: {
                provider: 'modrinth',
                projectId: proj.id,
                slug: proj.slug,
                title: proj.title,
                summary: proj.description,
                url: `https://modrinth.com/mod/${proj.slug}`,
                iconUrl: proj.icon_url,
                downloads: proj.downloads,
                environment: mapModrinthEnvironment(proj.client_side, proj.server_side),
                matchConfidence: 'exact',
                requiredDependencies: [],
              },
            });
          }
        }
      } catch {
        // non-fatal dependency hydration failure
      }
    }
  }

  saveCache();
  options.onUpdate?.([...results]);
  return results;
}
###__INDEXA_FILE_END:src/modResolver.ts
###__INDEXA_FILE_BEGIN:src/recentWorlds.ts
import type { ResolvedMod, ScanMetadata, ScanResult } from './types';

export type RecentSourceKind = 'folder' | 'zip' | 'demo';

export interface RecentWorldRecord {
  id: string;
  levelName: string;
  folderName?: string;
  mcVersion: string;
  loader: string;
  modCount: number;
  sourceKind: RecentSourceKind;
  savedAt: number;
  metadata: ScanMetadata;
  mods: ResolvedMod[];
}

const RECENT_STORAGE_KEY = 'indexa_recent_worlds_v1';
const MAX_RECENT_WORLDS = 5;

export function makeRecentWorldId(
  metadata: Pick<ScanMetadata, 'levelName' | 'folderName' | 'mcVersion' | 'loader'>,
  sourceKind: RecentSourceKind
): string {
  const folder = (metadata.folderName ?? '').trim().toLowerCase();
  const level = metadata.levelName.trim().toLowerCase();
  return `${sourceKind}|${folder || level}|${metadata.mcVersion}|${metadata.loader}`;
}

export function loadRecentWorlds(): RecentWorldRecord[] {
  try {
    if (typeof localStorage === 'undefined') return [];
    const raw = localStorage.getItem(RECENT_STORAGE_KEY);
    if (!raw) return [];
    const parsed = JSON.parse(raw) as unknown;
    if (!Array.isArray(parsed)) return [];
    return parsed
      .filter(
        (item): item is RecentWorldRecord =>
          Boolean(item) &&
          typeof item === 'object' &&
          typeof (item as RecentWorldRecord).id === 'string' &&
          typeof (item as RecentWorldRecord).levelName === 'string' &&
          (item as RecentWorldRecord).sourceKind !== 'demo' &&
          Boolean((item as RecentWorldRecord).metadata) &&
          Array.isArray((item as RecentWorldRecord).mods)
      )
      .slice(0, MAX_RECENT_WORLDS);
  } catch {
    return [];
  }
}

export function saveRecentWorldsList(list: RecentWorldRecord[]): RecentWorldRecord[] {
  const trimmed = list.slice(0, MAX_RECENT_WORLDS);
  try {
    if (typeof localStorage === 'undefined') return trimmed;
    if (trimmed.length === 0) {
      localStorage.removeItem(RECENT_STORAGE_KEY);
      return [];
    }
    let candidate = trimmed;
    while (candidate.length > 0) {
      try {
        localStorage.setItem(RECENT_STORAGE_KEY, JSON.stringify(candidate));
        return candidate;
      } catch {
        candidate = candidate.slice(0, candidate.length - 1);
      }
    }
  } catch {
    // Ignore storage failures
  }
  return trimmed;
}

export function upsertRecentWorld(
  current: RecentWorldRecord[],
  scanResult: ScanResult,
  resolvedMods: ResolvedMod[],
  sourceKind: RecentSourceKind
): RecentWorldRecord[] {
  if (sourceKind === 'demo') {
    return current.filter((item) => item.sourceKind !== 'demo');
  }
  const id = makeRecentWorldId(scanResult.metadata, sourceKind);
  const entry: RecentWorldRecord = {
    id,
    levelName: scanResult.metadata.levelName,
    folderName: scanResult.metadata.folderName,
    mcVersion: scanResult.metadata.mcVersion,
    loader: scanResult.metadata.loader,
    modCount: resolvedMods.length,
    sourceKind,
    savedAt: Date.now(),
    metadata: scanResult.metadata,
    mods: resolvedMods,
  };
  const next = [entry, ...current.filter((item) => item.id !== id)].slice(0, MAX_RECENT_WORLDS);
  return saveRecentWorldsList(next);
}

export function removeRecentWorldById(
  current: RecentWorldRecord[],
  id: string
): RecentWorldRecord[] {
  return saveRecentWorldsList(current.filter((item) => item.id !== id));
}

export function clearAllRecentWorlds(): RecentWorldRecord[] {
  return saveRecentWorldsList([]);
}
###__INDEXA_FILE_END:src/recentWorlds.ts
###__INDEXA_FILE_BEGIN:src/reportExport.ts
import type { ResolvedMod, ScanMetadata } from './types';

function sanitizeFilename(name: string): string {
  return name.trim().replace(/[<>:"/\\|?*\x00-\x1f]+/g, '-').replace(/\s+/g, '-') || 'indexa-report';
}

export function defaultReportBase(metadata: ScanMetadata): string {
  const raw = metadata.folderName?.trim() || metadata.levelName;
  const slug = raw
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-+|-+$/g, '');
  return slug ? `${slug}-mods` : 'indexa-mods';
}

export function buildMarkdownReport(metadata: ScanMetadata, mods: ResolvedMod[]): string {
  const lines: string[] = [
    `# ${metadata.levelName}${metadata.folderName ? ` (${metadata.folderName})` : ''} — Mod Scan Report`,
    '',
    ...(metadata.folderName ? [`- **Folder:** \`${metadata.folderName}\``] : []),
    `- **Minecraft Version:** ${metadata.mcVersion} (DataVersion ${metadata.dataVersion})`,
    `- **Loader:** ${metadata.loader}`,
    `- **Dimensions:** ${metadata.dimensions.join(', ')}`,
    `- **Chunks Scanned:** ${metadata.totalChunksScanned}`,
    `- **Block Entities Scanned:** ${metadata.totalBlockEntitiesScanned}`,
    `- **Total Mods Indexed:** ${mods.length}`,
    '',
    '| Mod | ID | Version | Bucket | Environment | Hits | Links |',
    '| --- | --- | --- | --- | --- | ---: | --- |',
  ];

  for (const mod of mods) {
    const links: string[] = [];
    if (mod.modrinth) links.push(`[Modrinth](${mod.modrinth.url})`);
    if (mod.curseforge) links.push(`[CurseForge](${mod.curseforge.url})`);
    lines.push(
      `| ${mod.displayName} | \`${mod.id}\` | ${mod.detectedVersion ?? '—'} | ${mod.bucket} | ${mod.environment} | ${mod.totalHits} | ${links.join(' · ') || '—'} |`
    );
  }

  lines.push('');
  return lines.join('\n');
}

export function buildJsonReport(metadata: ScanMetadata, mods: ResolvedMod[]): string {
  return JSON.stringify({ metadata, mods }, null, 2);
}

export function buildCsvReport(mods: ResolvedMod[]): string {
  const esc = (v: string | number | undefined) => {
    const s = String(v ?? '');
    return /[",\n]/.test(s) ? `"${s.replace(/"/g, '""')}"` : s;
  };
  const header = ['id', 'display_name', 'version', 'bucket', 'environment', 'hits', 'modrinth_url', 'curseforge_url'];
  const rows = mods.map((m) =>
    [
      m.id,
      m.displayName,
      m.detectedVersion ?? '',
      m.bucket,
      m.environment,
      m.totalHits,
      m.modrinth?.url ?? '',
      m.curseforge?.url ?? '',
    ]
      .map(esc)
      .join(',')
  );
  return [header.join(','), ...rows].join('\n');
}

export function downloadTextFile(content: string, filename: string, mimeType: string): void {
  const blob = new Blob([content], { type: mimeType });
  const url = URL.createObjectURL(blob);
  const a = document.createElement('a');
  a.href = url;
  a.download = sanitizeFilename(filename);
  document.body.appendChild(a);
  a.click();
  a.remove();
  setTimeout(() => URL.revokeObjectURL(url), 1000);
}
###__INDEXA_FILE_END:src/reportExport.ts
###__INDEXA_FILE_BEGIN:src/saveDiscovery.ts
import { asCompound, asString, parseNbtBytes } from './scanner/nbt';
import type { SaveFileEntry } from './types';

export interface DiscoveredWorld {
  id: string;
  levelName: string;
  folderName: string;
  mcVersion: string;
  launcherLabel: string;
  loadEntries: () => Promise<SaveFileEntry[]>;
}

interface DirectoryHandleLike {
  kind: 'directory' | 'file';
  name: string;
  values: () => AsyncIterable<DirectoryHandleLike | FileHandleLike>;
  getFileHandle?: (name: string) => Promise<FileHandleLike>;
}

interface FileHandleLike {
  kind: 'file';
  name: string;
  getFile: () => Promise<File>;
}

const SKIP_WALK_DIRS = new Set([
  'region',
  'entities',
  'poi',
  'dim-1',
  'dim1',
  'dimensions',
  'data',
  'playerdata',
  'stats',
  'advancements',
  'datapacks',
  'serverconfig',
  'mods',
  'libraries',
  'assets',
  'logs',
  'resourcepacks',
  'shaderpacks',
  'screenshots',
  'crash-reports',
  'config',
  'backups',
  '.git',
  'node_modules',
]);

export function inferLauncherLabel(pathParts: string[]): string {
  const clean = pathParts.map((p) => p.trim()).filter(Boolean);
  const low = clean.map((p) => p.toLowerCase());

  for (let i = 0; i < low.length; i += 1) {
    const seg = low[i];
    if ((seg === 'modrinthapp' || seg === 'com.modrinth.theseus') && low[i + 1] === 'profiles' && clean[i + 2]) {
      return `Modrinth (${clean[i + 2]})`;
    }
    if (seg === 'curseforge' && low[i + 1] === 'minecraft' && low[i + 2] === 'instances' && clean[i + 3]) {
      return `CurseForge (${clean[i + 3]})`;
    }
    if (
      (seg === 'prismlauncher' ||
        seg === 'pollymc' ||
        seg === 'multimc' ||
        seg === 'ultimmc' ||
        seg === 'fjordlauncher') &&
      low[i + 1] === 'instances' &&
      clean[i + 2]
    ) {
      const brand =
        seg === 'prismlauncher'
          ? 'Prism'
          : seg === 'pollymc'
            ? 'PollyMC'
            : seg === 'ultimmc'
              ? 'UltimMC'
              : seg === 'fjordlauncher'
                ? 'Fjord'
                : 'MultiMC';
      return `${brand} (${clean[i + 2]})`;
    }
    if (seg === 'atlauncher' && low[i + 1] === 'instances' && clean[i + 2]) {
      return `ATLauncher (${clean[i + 2]})`;
    }
    if ((seg === 'gdlauncher_next' || seg === 'gdlauncher_carbon') && low[i + 1] === 'instances' && clean[i + 2]) {
      return `GDLauncher (${clean[i + 2]})`;
    }
    if (seg === '.tlauncher') {
      return 'Legacy Launcher';
    }
    if (seg === 'versions' && clean[i + 1] && low[i + 2] === 'saves') {
      return `Versioned (${clean[i + 1]})`;
    }
    if (seg === 'instances' && clean[i + 1] && low[i + 2] === 'saves') {
      return `Instance (${clean[i + 1]})`;
    }
    if (seg === 'profiles' && clean[i + 1] && low[i + 2] === 'saves') {
      return `Profile (${clean[i + 1]})`;
    }
  }

  const savesIdx = low.lastIndexOf('saves');
  if (savesIdx > 0) {
    const parent = clean[savesIdx - 1];
    const parentLow = low[savesIdx - 1];
    if (parentLow === '.minecraft' || parentLow === 'minecraft') {
      if (savesIdx >= 2 && low[savesIdx - 2] !== 'instances' && low[savesIdx - 2] !== 'saves') {
        return clean[savesIdx - 2];
      }
      return '.minecraft';
    }
    return parent;
  }

  return 'Folder';
}

export function peekLevelDatSummary(
  bytes: Uint8Array,
  fallbackFolder: string
): { levelName: string; mcVersion: string } {
  try {
    const root = parseNbtBytes(bytes, { skipNumericArrays: true });
    const data = asCompound(root.Data);
    const levelName = asString(data?.LevelName)?.trim() || fallbackFolder;
    const versionComp = asCompound(data?.Version);
    const mcVersion = asString(versionComp?.Name)?.trim() || 'Unknown';
    return { levelName, mcVersion };
  } catch {
    return { levelName: fallbackFolder, mcVersion: 'Unknown' };
  }
}

export async function discoverWorldsFromEntries(
  entries: SaveFileEntry[]
): Promise<{ mode: 'single' } | { mode: 'multi'; worlds: DiscoveredWorld[] }> {
  const levelDatEntries = entries.filter((e) => {
    const norm = e.path.replace(/\\/g, '/').replace(/^\/+/, '');
    const low = norm.toLowerCase();
    return low === 'level.dat' || low.endsWith('/level.dat');
  });

  if (levelDatEntries.length <= 1) {
    return { mode: 'single' };
  }

  const worlds: DiscoveredWorld[] = [];
  const seenPrefixes = new Set<string>();

  for (const ldat of levelDatEntries) {
    const norm = ldat.path.replace(/\\/g, '/').replace(/^\/+/, '');
    const slashIdx = norm.lastIndexOf('/');
    const prefix = slashIdx >= 0 ? norm.slice(0, slashIdx) : '';
    const prefixKey = prefix.toLowerCase();
    if (seenPrefixes.has(prefixKey)) continue;
    seenPrefixes.add(prefixKey);

    const parts = prefix ? prefix.split('/').filter(Boolean) : [];
    const folderName = parts[parts.length - 1] || 'world';
    const launcherLabel = inferLauncherLabel(parts.slice(0, -1));

    let summary = { levelName: folderName, mcVersion: 'Unknown' };
    try {
      const bytes = await ldat.readBytes();
      summary = peekLevelDatSummary(bytes, folderName);
    } catch {
      // Keep fallback summary
    }

    const worldPrefix = prefix ? `${prefix}/` : '';
    const slice = entries
      .filter((e) => {
        const ep = e.path.replace(/\\/g, '/').replace(/^\/+/, '');
        return worldPrefix ? ep.startsWith(worldPrefix) : true;
      })
      .map((e) => ({
        ...e,
        path: worldPrefix
          ? `${folderName}/${e.path.replace(/\\/g, '/').replace(/^\/+/, '').slice(worldPrefix.length)}`
          : e.path,
      }));

    worlds.push({
      id: `${prefix || folderName}|${summary.levelName}`,
      levelName: summary.levelName,
      folderName,
      mcVersion: summary.mcVersion,
      launcherLabel,
      loadEntries: async () => slice,
    });
  }

  if (worlds.length <= 1) {
    return { mode: 'single' };
  }

  worlds.sort((a, b) => a.levelName.localeCompare(b.levelName));
  return { mode: 'multi', worlds };
}

async function collectDirHandleFiles(
  dir: DirectoryHandleLike,
  prefix: string,
  out: SaveFileEntry[]
): Promise<void> {
  for await (const handle of dir.values()) {
    const rel = prefix ? `${prefix}/${handle.name}` : handle.name;
    if (handle.kind === 'file') {
      const fh = handle as FileHandleLike;
      const file = await fh.getFile();
      out.push({
        path: rel,
        size: file.size,
        readBytes: async () => new Uint8Array(await file.arrayBuffer()),
      });
    } else if (handle.kind === 'directory') {
      await collectDirHandleFiles(handle as DirectoryHandleLike, rel, out);
    }
  }
}

export function supportsDirectoryPicker(): boolean {
  return typeof window !== 'undefined' && typeof (window as unknown as { showDirectoryPicker?: unknown }).showDirectoryPicker === 'function';
}

export async function pickLauncherFolderAndDiscover(): Promise<
  | { cancelled: true }
  | { cancelled: false; worlds: DiscoveredWorld[]; singleEntries?: SaveFileEntry[]; singleFolderName?: string }
> {
  const picker = (window as unknown as {
    showDirectoryPicker?: (opts?: { mode?: 'read' | 'readwrite' }) => Promise<DirectoryHandleLike>;
  }).showDirectoryPicker;
  if (!picker) {
    return { cancelled: true };
  }

  let root: DirectoryHandleLike;
  try {
    root = await picker({ mode: 'read' });
  } catch {
    return { cancelled: true };
  }

  const found: Array<{ handle: DirectoryHandleLike; parts: string[]; levelFile: FileHandleLike }> = [];

  const walk = async (dir: DirectoryHandleLike, parts: string[], depth: number): Promise<void> => {
    let levelFile: FileHandleLike | null = null;
    const subdirs: DirectoryHandleLike[] = [];
    try {
      for await (const child of dir.values()) {
        if (child.kind === 'file' && child.name.toLowerCase() === 'level.dat') {
          levelFile = child as FileHandleLike;
        } else if (child.kind === 'directory') {
          const lowName = child.name.toLowerCase();
          if (!SKIP_WALK_DIRS.has(lowName)) {
            subdirs.push(child as DirectoryHandleLike);
          }
        }
      }
    } catch {
      return;
    }

    if (levelFile) {
      found.push({ handle: dir, parts, levelFile });
      return;
    }
    if (depth >= 5) return;

    for (const sub of subdirs) {
      await walk(sub, [...parts, sub.name], depth + 1);
      if (found.length >= 60) break;
    }
  };

  await walk(root, [root.name], 0);

  if (found.length === 1) {
    const only = found[0];
    const entries: SaveFileEntry[] = [];
    await collectDirHandleFiles(only.handle, only.handle.name, entries);
    return { cancelled: false, worlds: [], singleEntries: entries, singleFolderName: only.handle.name };
  }

  const worlds: DiscoveredWorld[] = [];
  for (const item of found) {
    const folderName = item.parts[item.parts.length - 1] || item.handle.name;
    const launcherLabel = inferLauncherLabel(item.parts.slice(0, -1));
    let summary = { levelName: folderName, mcVersion: 'Unknown' };
    try {
      const f = await item.levelFile.getFile();
      const bytes = new Uint8Array(await f.arrayBuffer());
      summary = peekLevelDatSummary(bytes, folderName);
    } catch {
      // Keep fallback
    }
    worlds.push({
      id: `${item.parts.join('/')}|${summary.levelName}`,
      levelName: summary.levelName,
      folderName,
      mcVersion: summary.mcVersion,
      launcherLabel,
      loadEntries: async () => {
        const out: SaveFileEntry[] = [];
        await collectDirHandleFiles(item.handle, folderName, out);
        return out;
      },
    });
  }

  worlds.sort((a, b) => a.levelName.localeCompare(b.levelName));
  return { cancelled: false, worlds };
}
###__INDEXA_FILE_END:src/saveDiscovery.ts
###__INDEXA_FILE_BEGIN:src/scanner/demoWorld.ts
import { gzipSync } from 'fflate';
import { buildMcaArchive } from './mca';
import { encodeNbtCompound, nbt } from './nbtWriter';
import type { SaveFileEntry } from '../types';

const encoder = new TextEncoder();

export function createDemoSaveEntries(): SaveFileEntry[] {
  const levelDatRaw = encodeNbtCompound({
    Data: nbt.compound({
      LevelName: nbt.str('Eldergrove Survival'),
      DataVersion: nbt.int(3955),
      Version: nbt.compound({
        Name: nbt.str('1.21.1'),
        Id: nbt.int(3955),
      }),
      ServerBrands: nbt.list('string', [nbt.str('neoforge')]),
      DataPacks: nbt.compound({
        Enabled: nbt.list('string', [
          nbt.str('vanilla'),
          nbt.str('mod:create'),
          nbt.str('mod:ars_nouveau'),
          nbt.str('mod:farmersdelight'),
          nbt.str('mod:waystones'),
        ]),
        Disabled: nbt.list('string', []),
      }),
      WorldGenSettings: nbt.compound({
        dimensions: nbt.compound({
          'minecraft:overworld': nbt.compound({
            type: nbt.str('minecraft:overworld'),
          }),
          'alexscaves:magnetic_caves': nbt.compound({
            type: nbt.str('alexscaves:magnetic_caves'),
          }),
        }),
      }),
      GameRules: nbt.compound({
        doDaylightCycle: nbt.str('true'),
        'create:maxKineticSpeed': nbt.str('256'),
      }),
    }),
    fml: nbt.compound({
      LoadingModList: nbt.list('compound', [
        nbt.compound({ ModId: nbt.str('create'), ModVersion: nbt.str('6.0.2') }),
        nbt.compound({ ModId: nbt.str('ars_nouveau'), ModVersion: nbt.str('5.3.1') }),
        nbt.compound({ ModId: nbt.str('farmersdelight'), ModVersion: nbt.str('1.2.6') }),
        nbt.compound({ ModId: nbt.str('waystones'), ModVersion: nbt.str('21.1.4') }),
        nbt.compound({ ModId: nbt.str('sophisticatedbackpacks'), ModVersion: nbt.str('3.20.17') }),
        nbt.compound({ ModId: nbt.str('mr_dungeons_andtaverns'), ModVersion: nbt.str('4.4.4') }),
        nbt.compound({ ModId: nbt.str('jei'), ModVersion: nbt.str('19.21.0') }),
        nbt.compound({ ModId: nbt.str('sodium'), ModVersion: nbt.str('0.6.5') }),
        nbt.compound({ ModId: nbt.str('iris'), ModVersion: nbt.str('1.8.1') }),
        nbt.compound({ ModId: nbt.str('forgified_fabric_api'), ModVersion: nbt.str('0.107.0') }),
        nbt.compound({ ModId: nbt.str('fabric_api_base'), ModVersion: nbt.str('0.4.42') }),
        nbt.compound({ ModId: nbt.str('fabric_networking_api_v1'), ModVersion: nbt.str('4.3.0') }),
      ]),
    }),
  });

  // Pack fake ASCII resource-like strings into TAG_Long_Array to verify zero raw-byte false positives
  const fakePackedGarbage = encoder.encode('xyzzy:not_a_real_mod_block012345');
  const garbageLongs = new BigInt64Array(4);
  const garbageView = new DataView(fakePackedGarbage.buffer, fakePackedGarbage.byteOffset, 32);
  for (let i = 0; i < 4; i += 1) {
    garbageLongs[i] = garbageView.getBigInt64(i * 8, false);
  }

  const chunk0Raw = encodeNbtCompound({
    sections: nbt.list('compound', [
      nbt.compound({
        Y: nbt.byte(4),
        block_states: nbt.compound({
          palette: nbt.list('compound', [
            nbt.compound({ Name: nbt.str('minecraft:stone') }),
            nbt.compound({ Name: nbt.str('create:cogwheel') }),
            nbt.compound({ Name: nbt.str('create:mechanical_press') }),
            nbt.compound({ Name: nbt.str('farmersdelight:cooking_pot') }),
            nbt.compound({ Name: nbt.str('waystones:waystone') }),
          ]),
          data: nbt.longArray(garbageLongs),
        }),
        biomes: nbt.compound({
          palette: nbt.list('string', [
            nbt.str('minecraft:plains'),
            nbt.str('nova_structures:ancient_grove'),
          ]),
        }),
      }),
    ]),
    structures: nbt.compound({
      starts: nbt.compound({
        'nova_structures:illager_camp': nbt.compound({}),
      }),
      references: nbt.compound({}),
    }),
    block_ticks: nbt.list('compound', [
      nbt.compound({ i: nbt.str('create:belt') }),
    ]),
    fluid_ticks: nbt.list('compound', []),
    block_entities: nbt.list('compound', [
      nbt.compound({
        id: nbt.str('minecraft:chest'),
        Items: nbt.list('compound', [
          nbt.compound({ id: nbt.str('ars_nouveau:amplify_arrow'), Count: nbt.byte(16) }),
          nbt.compound({ id: nbt.str('farmersdelight:tomato'), Count: nbt.byte(8) }),
          nbt.compound({
            id: nbt.str('minecraft:shulker_box'),
            components: nbt.compound({
              'minecraft:container': nbt.list('compound', [
                nbt.compound({
                  item: nbt.compound({
                    id: nbt.str('mekanism:atomic_disassembler'),
                  }),
                }),
              ]),
              'minecraft:enchantments': nbt.compound({
                levels: nbt.compound({
                  'ars_nouveau:mana_boost': nbt.int(3),
                }),
              }),
            }),
          }),
        ]),
      }),
      nbt.compound({
        id: nbt.str('minecraft:barrel'),
        Items: nbt.list('compound', [
          nbt.compound({ id: nbt.str('botania:mana_pearl'), Count: nbt.byte(4) }),
        ]),
      }),
      nbt.compound({
        id: nbt.str('create:depot'),
        HeldItem: nbt.compound({
          Item: nbt.compound({
            id: nbt.str('create:precision_mechanism'),
          }),
        }),
      }),
    ]),
  });

  const entitiesChunkRaw = encodeNbtCompound({
    Entities: nbt.list('compound', [
      nbt.compound({
        id: nbt.str('minecraft:villager'),
        Offers: nbt.compound({
          Recipes: nbt.list('compound', [
            nbt.compound({
              buy: nbt.compound({ id: nbt.str('minecraft:emerald') }),
              sell: nbt.compound({ id: nbt.str('waystones:warp_stone') }),
            }),
          ]),
        }),
      }),
      nbt.compound({
        id: nbt.str('alexsmobs:crow'),
        HandItems: nbt.list('compound', [
          nbt.compound({ id: nbt.str('ars_nouveau:source_gem') }),
        ]),
      }),
    ]),
  });

  const poiChunkRaw = encodeNbtCompound({
    Sections: nbt.compound({
      '4': nbt.compound({
        Records: nbt.list('compound', [
          nbt.compound({ type: nbt.str('waystones:waystone_poi') }),
        ]),
      }),
    }),
  });

  const backpacksDat = gzipSync(
    encodeNbtCompound({
      data: nbt.compound({
        backpacks: nbt.list('compound', [
          nbt.compound({
            id: nbt.str('sophisticatedbackpacks:netherite_backpack'),
            contents: nbt.list('compound', [
              nbt.compound({ id: nbt.str('create:wrench') }),
              nbt.compound({ id: nbt.str('ars_nouveau:spell_book') }),
              nbt.compound({ id: nbt.str('quark:ancient_tome') }),
            ]),
          }),
        ]),
      }),
    })
  );

  const randomSeqDat = gzipSync(
    encodeNbtCompound({
      data: nbt.compound({
        sequences: nbt.compound({
          'mekanism:chests/factory_loot': nbt.compound({}),
          'farmersdelight:chests/fd_village_butcher': nbt.compound({}),
        }),
      }),
    })
  );

  const playerDat = gzipSync(
    encodeNbtCompound({
      Inventory: nbt.list('compound', [
        nbt.compound({ id: nbt.str('create:extendo_grip') }),
        nbt.compound({ id: nbt.str('sophisticatedbackpacks:backpack') }),
      ]),
      Dimension: nbt.str('minecraft:overworld'),
    })
  );

  const advancementsJson = JSON.stringify({
    'create:root': { criteria: { has_create: { conditions: {} } } },
    'farmersdelight:main/root': { criteria: { 'minecraft.mined': {} } },
    'supplementaries:adventure/globe': { done: true },
  });

  const statsJson = JSON.stringify({
    stats: {
      'minecraft:crafted': {
        'create:brass_casing': 24,
        'ars_nouveau:archwood_chest': 2,
      },
      'minecraft:mined': {
        'mekanism:osmium_ore': 19,
      },
    },
  });

  const regionMca = buildMcaArchive([chunk0Raw]);
  const entitiesMca = buildMcaArchive([entitiesChunkRaw]);
  const poiMca = buildMcaArchive([poiChunkRaw]);
  const levelDatGz = gzipSync(levelDatRaw);

  return [
    { path: 'level.dat', size: levelDatGz.byteLength, readBytes: async () => levelDatGz },
    { path: 'region/r.0.0.mca', size: regionMca.byteLength, readBytes: async () => regionMca },
    { path: 'entities/r.0.0.mca', size: entitiesMca.byteLength, readBytes: async () => entitiesMca },
    { path: 'poi/r.0.0.mca', size: poiMca.byteLength, readBytes: async () => poiMca },
    { path: 'data/sophisticatedbackpacks.dat', size: backpacksDat.byteLength, readBytes: async () => backpacksDat },
    { path: 'data/random_sequences.dat', size: randomSeqDat.byteLength, readBytes: async () => randomSeqDat },
    { path: 'playerdata/00000000-0000-0000-0000-000000000001.dat', size: playerDat.byteLength, readBytes: async () => playerDat },
    {
      path: 'advancements/00000000-0000-0000-0000-000000000001.json',
      size: advancementsJson.length,
      readBytes: async () => encoder.encode(advancementsJson),
    },
    {
      path: 'stats/00000000-0000-0000-0000-000000000001.json',
      size: statsJson.length,
      readBytes: async () => encoder.encode(statsJson),
    },
    { path: 'serverconfig/create-server.toml', size: 12, readBytes: async () => encoder.encode('# config\n') },
    { path: 'dimensions/alexscaves/magnetic_caves/region/r.0.0.mca', size: 0, readBytes: async () => new Uint8Array(0) },
    { path: 'DistantHorizons.sqlite', size: 1024, readBytes: async () => new Uint8Array(0) },
    { path: 'ftbquests/quests/chapters/start.snbt', size: 10, readBytes: async () => encoder.encode('{}') },
  ];
}
###__INDEXA_FILE_END:src/scanner/demoWorld.ts
###__INDEXA_FILE_BEGIN:src/scanner/dropEntries.ts
import type { SaveFileEntry } from '../types';

export type DroppedSavePayload =
  | { kind: 'zip'; file: File }
  | { kind: 'entries'; entries: SaveFileEntry[]; folderName?: string }
  | { kind: 'files'; files: File[] };

interface WebkitEntryLike {
  isFile: boolean;
  isDirectory: boolean;
  name: string;
  fullPath: string;
  file?: (success: (file: File) => void, error?: (err: unknown) => void) => void;
  createReader?: () => {
    readEntries: (
      success: (entries: WebkitEntryLike[]) => void,
      error?: (err: unknown) => void
    ) => void;
  };
}

function getAsEntry(item: DataTransferItem): WebkitEntryLike | null {
  try {
    const fn = (item as unknown as { webkitGetAsEntry?: () => unknown }).webkitGetAsEntry;
    return typeof fn === 'function' ? (fn.call(item) as WebkitEntryLike | null) : null;
  } catch {
    return null;
  }
}

function readFileFromEntry(entry: WebkitEntryLike): Promise<File | null> {
  return new Promise((resolve) => {
    if (!entry.file) {
      resolve(null);
      return;
    }
    entry.file(
      (file) => resolve(file),
      () => resolve(null)
    );
  });
}

function readDirectoryBatch(
  reader: NonNullable<WebkitEntryLike['createReader']> extends () => infer R ? R : never
): Promise<WebkitEntryLike[]> {
  return new Promise((resolve) => {
    reader.readEntries(
      (batch) => resolve(batch),
      () => resolve([])
    );
  });
}

async function collectEntryFiles(
  entry: WebkitEntryLike,
  out: SaveFileEntry[]
): Promise<void> {
  if (entry.isFile) {
    const file = await readFileFromEntry(entry);
    if (!file) return;
    const relPath = entry.fullPath.replace(/^\/+/, '') || file.name;
    out.push({
      path: relPath,
      size: file.size,
      readBytes: async () => new Uint8Array(await file.arrayBuffer()),
    });
    return;
  }
  if (entry.isDirectory && entry.createReader) {
    const reader = entry.createReader();
    while (true) {
      const batch = await readDirectoryBatch(reader);
      if (!batch || batch.length === 0) break;
      for (const child of batch) {
        await collectEntryFiles(child, out);
      }
    }
  }
}

export function inferFolderNameFromEntries(entries: SaveFileEntry[]): string | undefined {
  const firstWithSlash = entries.find((e) => e.path.includes('/'));
  if (!firstWithSlash) return undefined;
  const top = firstWithSlash.path.split('/')[0]?.trim();
  return top || undefined;
}

export function captureDataTransferResolver(
  dataTransfer: DataTransfer
): () => Promise<DroppedSavePayload | null> {
  // DataTransferItem.webkitGetAsEntry() and FileList must be captured synchronously inside onDrop.
  const rawFiles = Array.from(dataTransfer.files ?? []);
  const rawItems = Array.from(dataTransfer.items ?? []);
  const entries = rawItems
    .map(getAsEntry)
    .filter((entry): entry is WebkitEntryLike => Boolean(entry));

  return async () => {
    if (entries.length > 0) {
      if (entries.length === 1 && entries[0].isFile && /\.zip$/i.test(entries[0].name)) {
        const file = await readFileFromEntry(entries[0]);
        if (file) return { kind: 'zip', file };
      }

      const collected: SaveFileEntry[] = [];
      for (const rootEntry of entries) {
        await collectEntryFiles(rootEntry, collected);
      }
      if (collected.length > 0) {
        if (collected.length === 1 && /\.zip$/i.test(collected[0].path) && rawFiles[0]) {
          return { kind: 'zip', file: rawFiles[0] };
        }
        const rootDir = entries.find((e) => e.isDirectory)?.name;
        return {
          kind: 'entries',
          entries: collected,
          folderName: rootDir || inferFolderNameFromEntries(collected),
        };
      }
    }

    if (rawFiles.length === 0) return null;
    if (rawFiles.length === 1 && /\.zip$/i.test(rawFiles[0].name)) {
      return { kind: 'zip', file: rawFiles[0] };
    }
    return { kind: 'files', files: rawFiles };
  };
}
###__INDEXA_FILE_END:src/scanner/dropEntries.ts
###__INDEXA_FILE_BEGIN:src/scanner/engine.ts
import { unzipSync } from 'fflate';
import {
  KNOWN_SIBLING_FOLDERS,
  SKIPPED_CACHE_PATTERN,
  parseValidResourceLocation,
  resolveCanonicalAlias,
  shouldCollapseBundledSubmodule,
} from './filters';
import { scanMcaBytes, type McaFileGroup } from './mca';
import { asCompound, asList, asNumber, asString, parseNbtBytes, walkNbtStrings } from './nbt';
import type {
  DetectedMod,
  EvidenceRecord,
  EvidenceSource,
  ModBucket,
  SaveFileEntry,
  ScanMetadata,
  ScanProgressEvent,
  ScanResult,
} from '../types';

const SAMPLE_CAP = 8;

interface ModAccumulator {
  id: string;
  detectedVersion?: string;
  inLoadingModList: boolean;
  hasLiveEvidence: boolean;
  totalHits: number;
  evidenceByKey: Map<string, EvidenceRecord>;
}

class EvidenceCollector {
  readonly activeModIds = new Set<string>();
  readonly mods = new Map<string, ModAccumulator>();

  registerActiveMod(id: string, version?: string): void {
    const clean = id.trim().toLowerCase();
    if (!clean || clean === 'minecraft' || clean === 'neoforge' || clean === 'forge' || clean === 'fabricloader') {
      return;
    }
    this.activeModIds.add(clean);
    const acc = this.getOrCreate(clean);
    acc.inLoadingModList = true;
    acc.hasLiveEvidence = true;
    if (version && !acc.detectedVersion) {
      acc.detectedVersion = version;
    }
    this.addEvidence(clean, 'level_dat_modlist', 'level.dat (fml.LoadingModList)', version ? `${clean}@${version}` : clean, 1);
  }

  private getOrCreate(id: string): ModAccumulator {
    let acc = this.mods.get(id);
    if (!acc) {
      acc = {
        id,
        inLoadingModList: false,
        hasLiveEvidence: false,
        totalHits: 0,
        evidenceByKey: new Map(),
      };
      this.mods.set(id, acc);
    }
    return acc;
  }

  addEvidence(
    rawModId: string,
    source: EvidenceSource,
    location: string,
    sample: string,
    count = 1
  ): void {
    const canonical = resolveCanonicalAlias(rawModId, this.activeModIds);
    const acc = this.getOrCreate(canonical);
    acc.totalHits += count;

    if (
      source === 'level_dat_modlist' ||
      source === 'level_dat_datapacks' ||
      source === 'playerdata' ||
      source === 'region_block_palette' ||
      source === 'entity_data'
    ) {
      acc.hasLiveEvidence = true;
    }

    const key = `${source}|${location}`;
    let rec = acc.evidenceByKey.get(key);
    if (!rec) {
      rec = { source, location, hitCount: 0, samples: [] };
      acc.evidenceByKey.set(key, rec);
    }
    rec.hitCount += count;
    if (sample && rec.samples.length < SAMPLE_CAP && !rec.samples.includes(sample)) {
      rec.samples.push(sample);
    }
  }

  addResourceString(rawText: string, source: EvidenceSource, location: string): void {
    const parsed = parseValidResourceLocation(rawText);
    if (!parsed) return;
    this.addEvidence(parsed.namespace, source, location, parsed.full, 1);
  }

  snapshot(hasAuthoritativeModList: boolean): DetectedMod[] {
    const result: DetectedMod[] = [];
    for (const acc of this.mods.values()) {
      if (shouldCollapseBundledSubmodule(acc.id, this.activeModIds)) {
        continue;
      }
      let bucket: ModBucket;
      if (hasAuthoritativeModList) {
        bucket = acc.inLoadingModList ? 'active' : 'historical_removed';
      } else {
        bucket = acc.hasLiveEvidence || acc.totalHits >= 2 ? 'active' : 'historical_removed';
      }

      const evidence = Array.from(acc.evidenceByKey.values()).sort((a, b) => b.hitCount - a.hitCount);
      result.push({
        id: acc.id,
        detectedVersion: acc.detectedVersion,
        bucket,
        totalHits: acc.totalHits,
        evidence,
      });
    }

    result.sort((a, b) => {
      const order: Record<ModBucket, number> = {
        active: 0,
        required_dependency: 1,
        historical_removed: 2,
        unresolved: 3,
      };
      if (order[a.bucket] !== order[b.bucket]) {
        return order[a.bucket] - order[b.bucket];
      }
      return b.totalHits - a.totalHits || a.id.localeCompare(b.id);
    });

    return result;
  }
}

export function normalizeSaveEntries(entries: SaveFileEntry[]): {
  entries: SaveFileEntry[];
  rootPrefix: string;
} {
  const cleaned = entries.map((e) => ({
    ...e,
    path: e.path.replace(/\\/g, '/').replace(/^\/+/, ''),
  }));

  const levelDat = cleaned.find((e) => /(^|\/)level\.dat$/i.test(e.path));
  const rootPrefix = levelDat ? levelDat.path.slice(0, levelDat.path.length - 'level.dat'.length) : '';

  const relative = cleaned
    .filter((e) => (rootPrefix ? e.path.startsWith(rootPrefix) : true))
    .map((e) => ({
      ...e,
      path: rootPrefix ? e.path.slice(rootPrefix.length) : e.path,
    }));

  return { entries: relative, rootPrefix };
}

export function entriesFromZipBytes(zipBytes: Uint8Array): SaveFileEntry[] {
  const archive = unzipSync(zipBytes);
  return Object.entries(archive)
    .filter(([name]) => !name.endsWith('/'))
    .map(([name, data]) => ({
      path: name,
      size: data.byteLength,
      readBytes: async () => data,
    }));
}

function detectLoader(brands: string[], hasFml: boolean): ScanMetadata['loader'] {
  const joined = brands.join(' ').toLowerCase();
  if (joined.includes('neoforge')) return 'neoforge';
  if (joined.includes('forge') || hasFml) return 'forge';
  if (joined.includes('quilt')) return 'quilt';
  if (joined.includes('fabric')) return 'fabric';
  if (joined.includes('vanilla')) return 'vanilla';
  return 'unknown';
}

function collectJsonStrings(value: unknown, onStr: (s: string) => void, depth = 0): void {
  if (depth > 32 || value === null || value === undefined) return;
  if (typeof value === 'string') {
    onStr(value);
    return;
  }
  if (Array.isArray(value)) {
    for (const item of value) {
      collectJsonStrings(item, onStr, depth + 1);
    }
    return;
  }
  if (typeof value === 'object') {
    for (const [k, v] of Object.entries(value as Record<string, unknown>)) {
      onStr(k);
      collectJsonStrings(v, onStr, depth + 1);
    }
  }
}

export interface RunScanCallbacks {
  folderName?: string;
  onProgress?: (event: ScanProgressEvent) => void;
  onPartialResult?: (result: ScanResult) => void;
  signal?: AbortSignal;
}

export async function runTwoStageSaveScan(
  rawEntries: SaveFileEntry[],
  callbacks: RunScanCallbacks = {}
): Promise<ScanResult> {
  const startTime = Date.now();
  const elapsed = () => Math.max(0, Date.now() - startTime);
  const { entries, rootPrefix } = normalizeSaveEntries(rawEntries);
  const prefixFolder = rootPrefix.split('/').filter(Boolean).pop();
  const saveFolderName = prefixFolder || callbacks.folderName?.trim() || undefined;
  const collector = new EvidenceCollector();
  const decoder = new TextDecoder('utf-8', { fatal: false });

  const dimensions = new Set<string>(['minecraft:overworld']);
  const skippedBinaryCaches: string[] = [];
  const siblingFolders = new Set<string>();

  let levelName = saveFolderName ?? 'Unknown World';
  let mcVersion = 'Unknown';
  let dataVersion = 0;
  let loader: ScanMetadata['loader'] = 'unknown';
  let hasAuthoritativeModList = false;

  const emitProgress = (
    stage: ScanProgressEvent['stage'],
    message: string,
    filesDone: number,
    filesTotal: number,
    chunksScanned: number,
    blockEntitiesScanned: number,
    currentDimension?: string
  ) => {
    callbacks.onProgress?.({
      stage,
      message,
      filesDone,
      filesTotal,
      chunksScanned,
      blockEntitiesScanned,
      currentDimension,
      elapsedMs: elapsed(),
    });
  };

  emitProgress('metadata', 'Reading level.dat and world metadata…', 0, entries.length, 0, 0);

  const levelDatEntry = entries.find((e) => e.path === 'level.dat');
  if (levelDatEntry) {
    try {
      const nbt = parseNbtBytes(await levelDatEntry.readBytes(), { skipNumericArrays: true });
      const data = asCompound(nbt.Data) ?? nbt;

      levelName = asString(data.LevelName) ?? levelName;
      const versionObj = asCompound(data.Version);
      mcVersion = asString(versionObj?.Name) ?? mcVersion;
      dataVersion = asNumber(data.DataVersion) ?? dataVersion;

      const brandsRaw = asList(data.ServerBrands) ?? [];
      const brands = brandsRaw.map((b) => asString(b)).filter((b): b is string => Boolean(b));

      const fml =
        asCompound(nbt.fml) ??
        asCompound(data.fml) ??
        asCompound(nbt.FML) ??
        asCompound(data.FML);
      const loadingList = asList(fml?.LoadingModList) ?? asList(fml?.ModList) ?? [];
      if (loadingList.length > 0) {
        hasAuthoritativeModList = true;
        for (const itemRaw of loadingList) {
          const item = asCompound(itemRaw);
          const modId = asString(item?.ModId) ?? asString(item?.modId);
          const modVer = asString(item?.ModVersion) ?? asString(item?.modVersion);
          if (modId) {
            collector.registerActiveMod(modId, modVer);
          }
        }
      }

      loader = detectLoader(brands, hasAuthoritativeModList);

      const dataPacks = asCompound(data.DataPacks);
      const allPacks = [
        ...(asList(dataPacks?.Enabled) ?? []),
        ...(asList(dataPacks?.Disabled) ?? []),
      ];
      for (const packRaw of allPacks) {
        const pack = asString(packRaw);
        if (!pack) continue;
        const modMatch = pack.match(/^mod(?:\/|:)([a-z0-9_.-]+)/i);
        if (modMatch) {
          collector.addEvidence(modMatch[1], 'level_dat_datapacks', 'level.dat (DataPacks)', pack, 1);
        }
      }

      const worldGen = asCompound(data.WorldGenSettings);
      const dims = asCompound(worldGen?.dimensions);
      if (dims) {
        for (const dimId of Object.keys(dims)) {
          dimensions.add(dimId);
          collector.addResourceString(dimId, 'level_dat_worldgen', 'level.dat (WorldGenSettings)');
          walkNbtStrings(dims[dimId], (text) => {
            collector.addResourceString(text, 'level_dat_worldgen', `level.dat (WorldGenSettings: ${dimId})`);
          });
        }
      }

      const gameRules = asCompound(data.GameRules);
      if (gameRules) {
        for (const key of Object.keys(gameRules)) {
          collector.addResourceString(key, 'level_dat_gamerules', 'level.dat (GameRules)');
        }
      }
    } catch {
      emitProgress('metadata', 'Warning: could not fully parse level.dat', 0, entries.length, 0, 0);
    }
  }

  for (const entry of entries) {
    if (SKIPPED_CACHE_PATTERN.test(entry.path)) {
      skippedBinaryCaches.push(entry.path);
      continue;
    }

    for (const rule of KNOWN_SIBLING_FOLDERS) {
      if (rule.match.test(entry.path)) {
        siblingFolders.add(entry.path.split('/')[0]);
        collector.addEvidence(rule.modId, 'sibling_mod_folder', entry.path.split('/')[0], entry.path, 1);
      }
    }

    const dimMatch = entry.path.match(/^dimensions\/([a-z0-9_.-]+)\/([a-z0-9_.-]+)\//i);
    if (dimMatch) {
      const ns = dimMatch[1].toLowerCase();
      const dim = dimMatch[2].toLowerCase();
      dimensions.add(`${ns}:${dim}`);
      collector.addEvidence(ns, 'dimension_folder', `dimensions/${ns}/${dim}/`, `${ns}:${dim}`, 1);
    }

    if (entry.path.startsWith('DIM-1/')) dimensions.add('minecraft:the_nether');
    if (entry.path.startsWith('DIM1/')) dimensions.add('minecraft:the_end');

    const dpMatch = entry.path.match(/^datapacks\/[^/]+\/data\/([a-z0-9_.-]+)\//i);
    if (dpMatch) {
      collector.addEvidence(dpMatch[1], 'datapacks_folder', entry.path.split('/').slice(0, 2).join('/'), entry.path, 1);
    }

    const cfgMatch = entry.path.match(/^(?:serverconfig|defaultconfigs)\/([a-z0-9_.-]+?)(?:-(?:server|common|client))?\.toml$/i);
    if (cfgMatch) {
      collector.addEvidence(cfgMatch[1], 'serverconfig', entry.path, cfgMatch[1], 1);
    }
  }

  const metadataFiles = entries.filter((e) => {
    const p = e.path;
    if (SKIPPED_CACHE_PATTERN.test(p)) return false;
    if (/^advancements\/[^/]+\.json$/i.test(p)) return true;
    if (/^stats\/[^/]+\.json$/i.test(p)) return true;
    if (/^playerdata\/(?!.*_old\.dat$)[^/]+\.dat$/i.test(p)) return true;
    if (/(?:^|\/)data\/(?!map_\d+\.dat$).+\.dat$/i.test(p) && !/(?:^|\/)datapacks\//i.test(p)) return true;
    if (/^datapacks\/[^/]+\.zip$/i.test(p)) return true;
    return false;
  });

  for (let i = 0; i < metadataFiles.length; i += 1) {
    if (callbacks.signal?.aborted) break;
    const entry = metadataFiles[i];
    try {
      const bytes = await entry.readBytes();
      if (/^advancements\//i.test(entry.path)) {
        const json = JSON.parse(decoder.decode(bytes));
        collectJsonStrings(json, (s) => collector.addResourceString(s, 'advancements', entry.path));
      } else if (/^stats\//i.test(entry.path)) {
        const json = JSON.parse(decoder.decode(bytes));
        collectJsonStrings(json, (s) => collector.addResourceString(s, 'stats', entry.path));
      } else if (/^playerdata\//i.test(entry.path)) {
        const nbt = parseNbtBytes(bytes, { skipNumericArrays: true });
        walkNbtStrings(nbt, (s) => collector.addResourceString(s, 'playerdata', entry.path));
      } else if (/^data\//i.test(entry.path) || (/(?:^|\/)data\//i.test(entry.path) && !/(?:^|\/)datapacks\//i.test(entry.path))) {
        const nbt = parseNbtBytes(bytes, { skipNumericArrays: true });
        walkNbtStrings(nbt, (s) => collector.addResourceString(s, 'global_data_dat', entry.path));
      } else if (/^datapacks\/.*\.zip$/i.test(entry.path)) {
        const dpEntries = unzipSync(bytes);
        for (const dpPath of Object.keys(dpEntries)) {
          const m = dpPath.match(/(?:^|\/)data\/([a-z0-9_.-]+)\//i);
          if (m) {
            collector.addEvidence(m[1], 'datapacks_folder', entry.path, dpPath, 1);
          }
        }
      }
    } catch {
      continue;
    }
  }

  const mcaEntries = entries.filter((e) => {
    return /(^|\/)(region|entities|poi)\/r\.-?\d+\.-?\d+\.mca$/i.test(e.path);
  });
  const mccByDir = new Map<string, Map<string, SaveFileEntry>>();
  for (const e of entries) {
    if (/(^|\/)(region|entities|poi)\/c\.-?\d+\.-?\d+\.mcc$/i.test(e.path)) {
      const idx = e.path.lastIndexOf('/');
      const dir = idx >= 0 ? e.path.slice(0, idx).toLowerCase() : '';
      const fname = idx >= 0 ? e.path.slice(idx + 1).toLowerCase() : e.path.toLowerCase();
      let bucket = mccByDir.get(dir);
      if (!bucket) {
        bucket = new Map();
        mccByDir.set(dir, bucket);
      }
      bucket.set(fname, e);
    }
  }

  const stage1Metadata: ScanMetadata = {
    levelName,
    folderName: saveFolderName,
    mcVersion,
    dataVersion,
    loader,
    dimensions: Array.from(dimensions).sort(),
    totalMcaFiles: mcaEntries.length,
    totalChunksScanned: 0,
    totalBlockEntitiesScanned: 0,
    elapsedMs: elapsed(),
    skippedBinaryCaches,
    siblingFolders: Array.from(siblingFolders),
  };

  callbacks.onPartialResult?.({
    metadata: stage1Metadata,
    mods: collector.snapshot(hasAuthoritativeModList),
  });

  let totalChunksScanned = 0;
  let totalBlockEntitiesScanned = 0;
  let filesDone = 0;
  let lastEmit = Date.now();
  let cancelled = false;

  for (let i = 0; i < mcaEntries.length; i += 1) {
    if (callbacks.signal?.aborted) {
      cancelled = true;
      break;
    }

    const entry = mcaEntries[i];
    const parts = entry.path.split('/');
    const fileName = parts[parts.length - 1];
    const folderName = parts[parts.length - 2]?.toLowerCase() ?? 'region';
    const group: McaFileGroup =
      folderName === 'entities' ? 'entities' : folderName === 'poi' ? 'poi' : 'region';

    const dimLabel = entry.path.startsWith('DIM-1/')
      ? 'minecraft:the_nether'
      : entry.path.startsWith('DIM1/')
        ? 'minecraft:the_end'
        : entry.path.match(/^dimensions\/([^/]+)\/([^/]+)\//)
          ? `${entry.path.split('/')[1]}:${entry.path.split('/')[2]}`
          : 'minecraft:overworld';

    try {
      const bytes = await entry.readBytes();
      const dirKey = entry.path.includes('/')
        ? entry.path.slice(0, entry.path.lastIndexOf('/')).toLowerCase()
        : '';
      const dirMccs = mccByDir.get(dirKey);
      let externalChunks: Map<string, Uint8Array> | undefined;
      if (dirMccs && dirMccs.size > 0) {
        externalChunks = new Map();
        for (const [mccName, mccEntry] of dirMccs.entries()) {
          try {
            externalChunks.set(mccName, await mccEntry.readBytes());
          } catch {
            continue;
          }
        }
      }
      const stats = scanMcaBytes(
        bytes,
        fileName,
        group,
        (hit) => collector.addResourceString(hit.resourceId, hit.source, hit.location),
        () => Boolean(callbacks.signal?.aborted),
        externalChunks
      );
      totalChunksScanned += stats.chunksScanned;
      totalBlockEntitiesScanned += stats.blockEntitiesScanned;
      filesDone = i + 1;
      if (callbacks.signal?.aborted) {
        cancelled = true;
        break;
      }
    } catch {
      filesDone = i + 1;
      continue;
    }

    const now = Date.now();
    if (now - lastEmit > 160 || i === mcaEntries.length - 1) {
      lastEmit = now;
      emitProgress(
        'deep_mca',
        `Scanning ${dimLabel} (${fileName})`,
        filesDone,
        mcaEntries.length,
        totalChunksScanned,
        totalBlockEntitiesScanned,
        dimLabel
      );
      await new Promise((r) => setTimeout(r, 0));
    } else if (now - lastEmit >= 16) {
      await new Promise((r) => setTimeout(r, 0));
    }
  }

  const finalMetadata: ScanMetadata = {
    levelName,
    folderName: saveFolderName,
    mcVersion,
    dataVersion,
    loader,
    dimensions: Array.from(dimensions).sort(),
    totalMcaFiles: mcaEntries.length,
    totalChunksScanned,
    totalBlockEntitiesScanned,
    elapsedMs: elapsed(),
    skippedBinaryCaches,
    siblingFolders: Array.from(siblingFolders),
  };

  const finalResult: ScanResult = {
    metadata: finalMetadata,
    mods: collector.snapshot(hasAuthoritativeModList),
  };

  emitProgress(
    cancelled ? 'cancelled' : 'complete',
    cancelled ? 'Scan cancelled — Stage 1 metadata preserved' : 'Scan complete',
    filesDone,
    mcaEntries.length,
    totalChunksScanned,
    totalBlockEntitiesScanned
  );

  return finalResult;
}
###__INDEXA_FILE_END:src/scanner/engine.ts
###__INDEXA_FILE_BEGIN:src/scanner/filters.ts
export const RESOURCE_LOCATION_RE = /^[a-z][a-z0-9_.-]{1,63}:[a-z0-9_./-]{1,128}$/;

export const IGNORED_NAMESPACES = new Set([
  'minecraft',
  'vanilla',
  'realms',
  'neoforge',
  'forge',
  'fabric',
  'quilt',
  'c',
  'builtin',
  'mod',
  'http',
  'https',
  'file',
  'java',
  'sun',
  'org',
  'com',
  'net',
]);

export const KNOWN_NAMESPACE_ALIASES: Record<string, string> = {
  nova_structures: 'mr_dungeons_andtaverns',
  dungeons_and_taverns: 'mr_dungeons_andtaverns',
  incendium: 'mr_incendium',
  nullscape: 'mr_nullscape',
  terralith: 'mr_terralith',
  structory: 'mr_structory',
  tectonic: 'mr_tectonic',
  geophilic: 'mr_geophilic',
  lithostitched: 'lithostitched',
  ctov: 'mr_choice_theorems_overhauled_village',
  yungsapi: 'yungsapi',
  betterdeserttemples: 'yungsbetterdeserttemples',
  betterdungeons: 'yungsbetterdungeons',
  betterstrongholds: 'yungsbetterstrongholds',
  bettermineshafts: 'yungsbettermineshafts',
  betterfortresses: 'yungsbetterfortresses',
  betterjungletemples: 'yungsbetterjungletemples',
  betteroceanmonuments: 'yungsbetteroceanmonuments',
  betterwitchhuts: 'yungsbetterwitchhuts',
  betterendisland: 'yungsbetterendisland',
  sophisticatedbackpacks: 'sophisticatedbackpacks',
  sophisticatedcore: 'sophisticatedcore',
  curios: 'curios',
  trinkets: 'trinkets',
  jei: 'jei',
  rei: 'roughlyenoughitems',
  emi: 'emi',
  jade: 'jade',
  ae2: 'ae2',
  mekanism: 'mekanism',
  ars_nouveau: 'ars_nouveau',
  create: 'create',
  waystones: 'waystones',
  farmersdelight: 'farmersdelight',
  alexscaves: 'alexscaves',
  alexsmobs: 'alexsmobs',
  citadel: 'citadel',
  xaerominimap: 'xaeros-minimap',
  xaeroworldmap: 'xaeros-world-map',
  journeymap: 'journeymap',
  ftbquests: 'ftbquests',
  ftbchunks: 'ftbchunks',
  ftblibrary: 'ftblibrary',
  sodium: 'sodium',
  iris: 'iris',
  embeddium: 'embeddium',
  oculus: 'oculus',
  distant_horizons: 'distanthorizons',
  distanthorizons: 'distanthorizons',
  exposure: 'exposure',
  securitycraft: 'securitycraft',
  computercraft: 'computercraft',
  compactmachines: 'compactmachines',
  botania: 'botania',
  quark: 'quark',
  supplementaries: 'supplementaries',
  moonlight: 'moonlight',
  towns_and_towers: 'towns-and-towers',
};

export const MODRINTH_SLUG_HINTS: Record<string, string> = {
  farmersdelight: 'farmers-delight',
  sophisticatedbackpacks: 'sophisticated-backpacks',
  sophisticatedcore: 'sophisticated-core',
  alexscaves: 'alexs-caves',
  alexsmobs: 'alexs-mobs',
  mr_dungeons_andtaverns: 'dungeons-and-taverns',
  nova_structures: 'dungeons-and-taverns',
  mr_incendium: 'incendium',
  mr_nullscape: 'nullscape',
  mr_terralith: 'terralith',
  mr_structory: 'structory',
  mr_tectonic: 'tectonic',
  mr_geophilic: 'geophilic',
  mr_choice_theorems_overhauled_village: 'choice-theorems-overhauled-village',
  yungsapi: 'yungs-api',
  yungsbetterdeserttemples: 'yungs-better-desert-temples',
  yungsbetterdungeons: 'yungs-better-dungeons',
  yungsbetterstrongholds: 'yungs-better-strongholds',
  yungsbettermineshafts: 'yungs-better-mineshafts',
  yungsbetterfortresses: 'yungs-better-nether-fortresses',
  yungsbetterjungletemples: 'yungs-better-jungle-temples',
  yungsbetteroceanmonuments: 'yungs-better-ocean-monuments',
  yungsbetterwitchhuts: 'yungs-better-witch-huts',
  yungsbetterendisland: 'yungs-better-end-island',
  roughlyenoughitems: 'rei',
  ars_nouveau: 'ars-nouveau',
  xaerominimap: 'xaeros-minimap',
  xaeroworldmap: 'xaeros-world-map',
  distanthorizons: 'distanthorizons',
  compactmachines: 'compact-machines',
  computercraft: 'cc-tweaked',
  forgified_fabric_api: 'forgified-fabric-api',
  ftbquests: 'ftb-quests',
  ftbchunks: 'ftb-chunks',
  ftblibrary: 'ftb-library',
};

export const CLIENT_ONLY_HINTS = new Set([
  'sodium',
  'iris',
  'embeddium',
  'oculus',
  'indium',
  'rubidium',
  'xaerominimap',
  'xaeros-minimap',
  'xaeroworldmap',
  'xaeros-world-map',
  'journeymap',
  'modmenu',
  'entity_texture_features',
  'entity_model_features',
  'immediatelyfast',
  'entityculling',
  'continuity',
  'dynamic_fps',
  'sound_physics_remastered',
  'presencefootsteps',
  'appleskin',
  'mouse_tweaks',
  'mousetweaks',
  'controlling',
  'searchables',
  'iris_shaders',
  'lambdynamiclights',
  'fresh_animations',
  'distanthorizons',
]);

export const KNOWN_SIBLING_FOLDERS: Array<{ match: RegExp; modId: string }> = [
  { match: /^computercraft(\/|$)/i, modId: 'computercraft' },
  { match: /^betterdeserttemples(\/|$)/i, modId: 'betterdeserttemples' },
  { match: /^exposures(\/|$)/i, modId: 'exposure' },
  { match: /^baritone(\/|$)/i, modId: 'baritone' },
  { match: /^xaeromap\.txt$/i, modId: 'xaeroworldmap' },
  { match: /^journeymap(\/|$)/i, modId: 'journeymap' },
  { match: /^ftbquests(\/|$)/i, modId: 'ftbquests' },
  { match: /^ftbchunks(\/|$)/i, modId: 'ftbchunks' },
  { match: /^ae2(\/|$)/i, modId: 'ae2' },
  { match: /^compactmachines(\/|$)/i, modId: 'compactmachines' },
];

export const SKIPPED_CACHE_PATTERN = /\.(sqlite|sqlite3|db|db-wal|db-shm)$/i;

export function parseValidResourceLocation(raw: string): { namespace: string; path: string; full: string } | null {
  const trimmed = raw.trim();
  if (!trimmed || trimmed.length > 195) return null;

  const lower = trimmed.toLowerCase();
  if (lower.startsWith('http:') || lower.startsWith('https:') || lower.startsWith('file:')) {
    return null;
  }

  if (lower.startsWith('minecraft.')) {
    return null;
  }

  if (!RESOURCE_LOCATION_RE.test(lower)) {
    return null;
  }

  const colonIdx = lower.indexOf(':');
  const namespace = lower.slice(0, colonIdx);
  const path = lower.slice(colonIdx + 1);

  if (IGNORED_NAMESPACES.has(namespace)) {
    return null;
  }

  if (/^has_[a-z0-9_]+$/i.test(namespace)) {
    return null;
  }

  if (namespace.includes('.') && /^(minecraft|java|org|com|net)\./.test(namespace)) {
    return null;
  }

  return { namespace, path, full: lower };
}

export function normalizeModId(id: string): string {
  return id
    .trim()
    .toLowerCase()
    .replace(/^mr_/, '')
    .replace(/_v\d+([._]\d+)*$/, '')
    .replace(/[-_]+/g, '');
}

export function resolveCanonicalAlias(
  namespace: string,
  activeModIds: Set<string>
): string {
  const lower = namespace.toLowerCase();
  if (activeModIds.has(lower)) return lower;

  const mapped = KNOWN_NAMESPACE_ALIASES[lower];
  if (mapped) {
    if (activeModIds.has(mapped)) return mapped;
    const normMapped = normalizeModId(mapped);
    for (const active of activeModIds) {
      if (normalizeModId(active) === normMapped) {
        return active;
      }
    }
    return mapped;
  }

  const normNs = normalizeModId(lower);
  for (const active of activeModIds) {
    if (normalizeModId(active) === normNs) {
      return active;
    }
  }

  return lower;
}

export function shouldCollapseBundledSubmodule(modId: string, allActiveIds: Set<string>): boolean {
  const lower = modId.toLowerCase();
  if (
    lower.startsWith('fabric_') &&
    lower !== 'fabric_api' &&
    (allActiveIds.has('forgified_fabric_api') || allActiveIds.has('fabric_api') || allActiveIds.has('fabric-api'))
  ) {
    return true;
  }
  if (lower.startsWith('c2me_') && lower !== 'c2me' && allActiveIds.has('c2me')) {
    return true;
  }
  return false;
}

export function isLikelyClientOnly(modId: string): boolean {
  const lower = modId.toLowerCase();
  return CLIENT_ONLY_HINTS.has(lower) || CLIENT_ONLY_HINTS.has(normalizeModId(lower));
}
###__INDEXA_FILE_END:src/scanner/filters.ts
###__INDEXA_FILE_BEGIN:src/scanner/mca.ts
import { gunzipSync, unzlibSync, zlibSync } from 'fflate';
import { asCompound, asList, asString, parseRawNbtCompound, walkNbtStrings } from './nbt';
import type { EvidenceSource } from '../types';

export interface McaHit {
  resourceId: string;
  source: EvidenceSource;
  location: string;
}

export interface McaScanStats {
  chunksScanned: number;
  blockEntitiesScanned: number;
}

export type McaFileGroup = 'region' | 'entities' | 'poi';

const SECTOR_BYTES = 4096;
const HEADER_ENTRIES = 1024;

export function buildMcaArchive(chunks: Uint8Array[]): Uint8Array {
  const header = new Uint8Array(SECTOR_BYTES * 2);
  const view = new DataView(header.buffer);
  const bodies: Uint8Array[] = [];
  let currentSector = 2;

  chunks.forEach((rawChunk, index) => {
    if (index >= HEADER_ENTRIES) return;
    const compressed = zlibSync(rawChunk, { level: 6 });
    const totalLen = compressed.byteLength + 1;
    const paddedSectors = Math.ceil((totalLen + 4) / SECTOR_BYTES);
    const sectorBuf = new Uint8Array(paddedSectors * SECTOR_BYTES);
    const sectorView = new DataView(sectorBuf.buffer);
    sectorView.setUint32(0, totalLen, false);
    sectorBuf[4] = 2;
    sectorBuf.set(compressed, 5);
    bodies.push(sectorBuf);

    const locEntry = ((currentSector & 0xffffff) << 8) | (paddedSectors & 0xff);
    view.setUint32(index * 4, locEntry >>> 0, false);
    currentSector += paddedSectors;
  });

  const out = new Uint8Array(currentSector * SECTOR_BYTES);
  out.set(header, 0);
  let offset = SECTOR_BYTES * 2;
  for (const body of bodies) {
    out.set(body, offset);
    offset += body.byteLength;
  }
  return out;
}

function decompressChunkPayload(bytes: Uint8Array, compressionType: number): Uint8Array | null {
  if (compressionType === 1) {
    return gunzipSync(bytes);
  }
  if (compressionType === 2) {
    return unzlibSync(bytes);
  }
  if (compressionType === 3) {
    return bytes;
  }
  return null;
}

function parseRegionCoords(fileName: string): [number, number] | null {
  const m = fileName.match(/^r\.(-?\d+)\.(-?\d+)\.mca$/i);
  if (!m) return null;
  return [Number.parseInt(m[1], 10), Number.parseInt(m[2], 10)];
}

export function scanMcaBytes(
  bytes: Uint8Array,
  fileName: string,
  group: McaFileGroup,
  onHit: (hit: McaHit) => void,
  shouldAbort?: () => boolean,
  externalChunks?: Map<string, Uint8Array>
): McaScanStats {
  const stats: McaScanStats = { chunksScanned: 0, blockEntitiesScanned: 0 };
  if (bytes.byteLength < SECTOR_BYTES * 2) {
    return stats;
  }

  const view = new DataView(bytes.buffer, bytes.byteOffset, bytes.byteLength);
  const regionCoords = parseRegionCoords(fileName);

  for (let i = 0; i < HEADER_ENTRIES; i += 1) {
    if (shouldAbort?.()) break;

    const entry = view.getUint32(i * 4, false);
    const sectorOffset = entry >>> 8;
    const sectorCount = entry & 0xff;
    if (sectorOffset === 0 || sectorCount === 0) continue;

    const byteStart = sectorOffset * SECTOR_BYTES;
    if (byteStart + 5 > bytes.byteLength) continue;

    const length = view.getUint32(byteStart, false);
    const compFlag = bytes[byteStart + 4];
    const isExternal = (compFlag & 0x80) !== 0;
    const compressionType = compFlag & 0x7f;

    let compressedSlice: Uint8Array | null = null;
    if (isExternal) {
      if (regionCoords && externalChunks) {
        const cx = regionCoords[0] * 32 + (i & 31);
        const cz = regionCoords[1] * 32 + (i >> 5);
        compressedSlice = externalChunks.get(`c.${cx}.${cz}.mcc`) ?? null;
      }
      if (!compressedSlice) continue;
    } else {
      if (length <= 1 || byteStart + 4 + length > bytes.byteLength) continue;
      compressedSlice = bytes.subarray(byteStart + 5, byteStart + 4 + length);
    }

    let decompressed: Uint8Array | null = null;
    try {
      decompressed = decompressChunkPayload(compressedSlice, compressionType);
    } catch {
      continue;
    }
    if (!decompressed) continue;

    let root;
    try {
      root = parseRawNbtCompound(decompressed, { skipNumericArrays: true });
    } catch {
      continue;
    }

    stats.chunksScanned += 1;
    const level = asCompound(root.Level) ?? root;

    if (group === 'region') {
      // Chunk-level mod attachments / capabilities (NeoForge, Forge, Cardinal Components, Fabric)
      for (const attKey of [
        'neoforge:attachments',
        'ForgeCaps',
        'cardinal_components',
        'fabric:attachments',
      ]) {
        const att = asCompound(level[attKey]);
        if (att) {
          walkNbtStrings(att, (text) => {
            onHit({ resourceId: text, source: 'block_entity_component', location: `${attKey} (${fileName})` });
          });
        }
        if (level !== root) {
          const rootAtt = asCompound(root[attKey]);
          if (rootAtt) {
            walkNbtStrings(rootAtt, (text) => {
              onHit({ resourceId: text, source: 'block_entity_component', location: `${attKey} (${fileName})` });
            });
          }
        }
      }

      const sections = asList(level.sections) ?? asList(level.Sections) ?? [];
      for (const secRaw of sections) {
        const sec = asCompound(secRaw);
        if (!sec) continue;

        const blockStates = asCompound(sec.block_states);
        const palette = asList(blockStates?.palette) ?? asList(sec.Palette) ?? [];
        for (const pRaw of palette) {
          const p = asCompound(pRaw);
          const name = asString(p?.Name);
          if (name) {
            onHit({ resourceId: name, source: 'region_block_palette', location: fileName });
          }
        }

        const biomes = asCompound(sec.biomes);
        const biomePalette = asList(biomes?.palette) ?? [];
        for (const bRaw of biomePalette) {
          const biomeName = asString(bRaw);
          if (biomeName) {
            onHit({ resourceId: biomeName, source: 'region_biome_palette', location: fileName });
          }
        }
      }

      const structures = asCompound(level.structures) ?? asCompound(level.Structures);
      if (structures) {
        const starts = asCompound(structures.starts) ?? asCompound(structures.Starts);
        if (starts) {
          for (const key of Object.keys(starts)) {
            onHit({ resourceId: key, source: 'region_structure', location: fileName });
          }
        }
        const refs = asCompound(structures.references) ?? asCompound(structures.References);
        if (refs) {
          for (const key of Object.keys(refs)) {
            onHit({ resourceId: key, source: 'region_structure', location: fileName });
          }
        }
      }

      const blockTicks = asList(level.block_ticks) ?? asList(level.TileTicks) ?? [];
      for (const tickRaw of blockTicks) {
        const tick = asCompound(tickRaw);
        const id = asString(tick?.i);
        if (id) onHit({ resourceId: id, source: 'region_tick', location: fileName });
      }
      const fluidTicks = asList(level.fluid_ticks) ?? asList(level.LiquidTicks) ?? [];
      for (const tickRaw of fluidTicks) {
        const tick = asCompound(tickRaw);
        const id = asString(tick?.i);
        if (id) onHit({ resourceId: id, source: 'region_tick', location: fileName });
      }

      const blockEntities = asList(level.block_entities) ?? asList(level.TileEntities) ?? [];
      for (const beRaw of blockEntities) {
        const be = asCompound(beRaw);
        if (!be) continue;
        stats.blockEntitiesScanned += 1;
        const beId = asString(be.id) ?? 'unknown_block_entity';
        const location = `${beId} (${fileName})`;

        onHit({ resourceId: beId, source: 'block_entity_container', location });
        walkNbtStrings(be, (text, keyPath) => {
          const isComponent =
            keyPath.includes('.components') ||
            keyPath.includes('enchantment') ||
            keyPath.includes('potion') ||
            keyPath.includes('trim') ||
            keyPath.includes('banner') ||
            keyPath.includes('jukebox');
          onHit({
            resourceId: text,
            source: isComponent ? 'block_entity_component' : 'block_entity_container',
            location,
          });
        });
      }
    } else if (group === 'entities') {
      const entities = asList(level.Entities) ?? [];
      for (const entRaw of entities) {
        const ent = asCompound(entRaw);
        if (!ent) continue;
        const entId = asString(ent.id) ?? 'unknown_entity';
        const location = `${entId} (${fileName})`;
        onHit({ resourceId: entId, source: 'entity_data', location });
        walkNbtStrings(ent, (text) => {
          onHit({ resourceId: text, source: 'entity_data', location });
        });
      }
    } else if (group === 'poi') {
      const sections = asCompound(level.Sections) ?? asCompound(level.sections);
      if (sections) {
        for (const secKey of Object.keys(sections)) {
          const sec = asCompound(sections[secKey]);
          const records = asList(sec?.Records) ?? [];
          for (const recRaw of records) {
            const rec = asCompound(recRaw);
            const recType = asString(rec?.type);
            if (recType) {
              onHit({ resourceId: recType, source: 'poi_data', location: fileName });
            }
          }
        }
      }
    }
  }

  return stats;
}
###__INDEXA_FILE_END:src/scanner/mca.ts
###__INDEXA_FILE_BEGIN:src/scanner/nbt.ts
import { gunzipSync, unzlibSync } from 'fflate';

export const TAG_END = 0;
export const TAG_BYTE = 1;
export const TAG_SHORT = 2;
export const TAG_INT = 3;
export const TAG_LONG = 4;
export const TAG_FLOAT = 5;
export const TAG_DOUBLE = 6;
export const TAG_BYTE_ARRAY = 7;
export const TAG_STRING = 8;
export const TAG_LIST = 9;
export const TAG_COMPOUND = 10;
export const TAG_INT_ARRAY = 11;
export const TAG_LONG_ARRAY = 12;

export type NbtCompound = { [key: string]: NbtValue };
export type NbtValue =
  | number
  | bigint
  | string
  | Uint8Array
  | Int32Array
  | BigInt64Array
  | NbtValue[]
  | NbtCompound;

export interface NbtParseOptions {
  maxDepth?: number;
  maxStringLength?: number;
  maxArrayLength?: number;
  skipNumericArrays?: boolean;
  namelessRoot?: boolean;
}

const DEFAULT_MAX_DEPTH = 128;
const DEFAULT_MAX_STRING = 65536;
const DEFAULT_MAX_ARRAY = 8_388_608;

const textDecoder = new TextDecoder('utf-8', { fatal: false });

class NbtReader {
  private readonly bytes: Uint8Array;
  private readonly view: DataView;
  private offset = 0;
  private readonly maxDepth: number;
  private readonly maxStringLength: number;
  private readonly maxArrayLength: number;
  private readonly skipNumericArrays: boolean;

  constructor(bytes: Uint8Array, options: NbtParseOptions = {}) {
    this.bytes = bytes;
    this.view = new DataView(bytes.buffer, bytes.byteOffset, bytes.byteLength);
    this.maxDepth = options.maxDepth ?? DEFAULT_MAX_DEPTH;
    this.maxStringLength = options.maxStringLength ?? DEFAULT_MAX_STRING;
    this.maxArrayLength = options.maxArrayLength ?? DEFAULT_MAX_ARRAY;
    this.skipNumericArrays = options.skipNumericArrays ?? true;
  }

  private ensure(count: number): void {
    if (count < 0 || this.offset + count > this.bytes.byteLength) {
      throw new Error(`NBT unexpected EOF at offset ${this.offset}, need ${count} bytes`);
    }
  }

  readByte(): number {
    this.ensure(1);
    const value = this.view.getInt8(this.offset);
    this.offset += 1;
    return value;
  }

  readUByte(): number {
    this.ensure(1);
    const value = this.bytes[this.offset];
    this.offset += 1;
    return value;
  }

  readShort(): number {
    this.ensure(2);
    const value = this.view.getInt16(this.offset, false);
    this.offset += 2;
    return value;
  }

  readUShort(): number {
    this.ensure(2);
    const value = this.view.getUint16(this.offset, false);
    this.offset += 2;
    return value;
  }

  readInt(): number {
    this.ensure(4);
    const value = this.view.getInt32(this.offset, false);
    this.offset += 4;
    return value;
  }

  readLong(): bigint {
    this.ensure(8);
    const value = this.view.getBigInt64(this.offset, false);
    this.offset += 8;
    return value;
  }

  readFloat(): number {
    this.ensure(4);
    const value = this.view.getFloat32(this.offset, false);
    this.offset += 4;
    return value;
  }

  readDouble(): number {
    this.ensure(8);
    const value = this.view.getFloat64(this.offset, false);
    this.offset += 8;
    return value;
  }

  readString(): string {
    const length = this.readUShort();
    if (length > this.maxStringLength) {
      throw new Error(`NBT string too large: ${length}`);
    }
    this.ensure(length);
    const slice = this.bytes.subarray(this.offset, this.offset + length);
    this.offset += length;
    return textDecoder.decode(slice);
  }

  readPayload(tagType: number, depth: number): NbtValue {
    if (depth > this.maxDepth) {
      throw new Error(`NBT nesting depth exceeded ${this.maxDepth}`);
    }
    switch (tagType) {
      case TAG_BYTE:
        return this.readByte();
      case TAG_SHORT:
        return this.readShort();
      case TAG_INT:
        return this.readInt();
      case TAG_LONG:
        return this.readLong();
      case TAG_FLOAT:
        return this.readFloat();
      case TAG_DOUBLE:
        return this.readDouble();
      case TAG_BYTE_ARRAY: {
        const len = this.readInt();
        if (len < 0 || len > this.maxArrayLength) {
          throw new Error(`Invalid NBT byte array length: ${len}`);
        }
        this.ensure(len);
        const start = this.offset;
        this.offset += len;
        return this.skipNumericArrays ? new Uint8Array(0) : this.bytes.slice(start, this.offset);
      }
      case TAG_STRING:
        return this.readString();
      case TAG_LIST: {
        const itemType = this.readUByte();
        const len = this.readInt();
        if (len < 0 || len > this.maxArrayLength) {
          throw new Error(`Invalid NBT list length: ${len}`);
        }
        if (len === 0 || itemType === TAG_END) {
          return [];
        }
        if (
          this.skipNumericArrays &&
          (itemType === TAG_BYTE ||
            itemType === TAG_SHORT ||
            itemType === TAG_INT ||
            itemType === TAG_LONG ||
            itemType === TAG_FLOAT ||
            itemType === TAG_DOUBLE)
        ) {
          const width =
            itemType === TAG_BYTE
              ? 1
              : itemType === TAG_SHORT
                ? 2
                : itemType === TAG_INT || itemType === TAG_FLOAT
                  ? 4
                  : 8;
          this.ensure(len * width);
          this.offset += len * width;
          return [];
        }
        const items: NbtValue[] = new Array(len);
        for (let i = 0; i < len; i += 1) {
          items[i] = this.readPayload(itemType, depth + 1);
        }
        return items;
      }
      case TAG_COMPOUND: {
        const obj: NbtCompound = Object.create(null);
        while (true) {
          const childType = this.readUByte();
          if (childType === TAG_END) {
            break;
          }
          const name = this.readString();
          obj[name] = this.readPayload(childType, depth + 1);
        }
        return obj;
      }
      case TAG_INT_ARRAY: {
        const len = this.readInt();
        if (len < 0 || len > this.maxArrayLength) {
          throw new Error(`Invalid NBT int array length: ${len}`);
        }
        const byteCount = len * 4;
        this.ensure(byteCount);
        if (this.skipNumericArrays) {
          this.offset += byteCount;
          return new Int32Array(0);
        }
        const out = new Int32Array(len);
        for (let i = 0; i < len; i += 1) {
          out[i] = this.view.getInt32(this.offset + i * 4, false);
        }
        this.offset += byteCount;
        return out;
      }
      case TAG_LONG_ARRAY: {
        const len = this.readInt();
        if (len < 0 || len > this.maxArrayLength) {
          throw new Error(`Invalid NBT long array length: ${len}`);
        }
        const byteCount = len * 8;
        this.ensure(byteCount);
        if (this.skipNumericArrays) {
          this.offset += byteCount;
          return new BigInt64Array(0);
        }
        const out = new BigInt64Array(len);
        for (let i = 0; i < len; i += 1) {
          out[i] = this.view.getBigInt64(this.offset + i * 8, false);
        }
        this.offset += byteCount;
        return out;
      }
      default:
        throw new Error(`Unknown NBT tag type: ${tagType} at offset ${this.offset - 1}`);
    }
  }

  readRoot(nameless = false): { name: string; value: NbtCompound } {
    const rootType = this.readUByte();
    if (rootType !== TAG_COMPOUND) {
      throw new Error(`Expected TAG_Compound root, got tag type ${rootType}`);
    }
    const name = nameless ? '' : this.readString();
    const value = this.readPayload(TAG_COMPOUND, 0) as NbtCompound;
    return { name, value };
  }
}

export function isGzip(bytes: Uint8Array): boolean {
  return bytes.length >= 2 && bytes[0] === 0x1f && bytes[1] === 0x8b;
}

export function isZlib(bytes: Uint8Array): boolean {
  if (bytes.length < 2) return false;
  const cmf = bytes[0];
  const flg = bytes[1];
  return (cmf & 0x0f) === 8 && (cmf >> 4) <= 7 && ((cmf << 8) | flg) % 31 === 0;
}

export function decompressAuto(bytes: Uint8Array): Uint8Array {
  if (isGzip(bytes)) {
    return gunzipSync(bytes);
  }
  if (isZlib(bytes)) {
    return unzlibSync(bytes);
  }
  return bytes;
}

export function parseNbtBytes(bytes: Uint8Array, options: NbtParseOptions = {}): NbtCompound {
  const raw = decompressAuto(bytes);
  const reader = new NbtReader(raw, options);
  return reader.readRoot(options.namelessRoot ?? false).value;
}

export function parseRawNbtCompound(bytes: Uint8Array, options: NbtParseOptions = {}): NbtCompound {
  const reader = new NbtReader(bytes, options);
  return reader.readRoot(options.namelessRoot ?? false).value;
}

export function asCompound(value: NbtValue | undefined): NbtCompound | undefined {
  if (value && typeof value === 'object' && !Array.isArray(value) && !(value instanceof Uint8Array) && !(value instanceof Int32Array) && !(value instanceof BigInt64Array)) {
    return value as NbtCompound;
  }
  return undefined;
}

export function asList(value: NbtValue | undefined): NbtValue[] | undefined {
  return Array.isArray(value) ? value : undefined;
}

export function asString(value: NbtValue | undefined): string | undefined {
  return typeof value === 'string' ? value : undefined;
}

export function asNumber(value: NbtValue | undefined): number | undefined {
  return typeof value === 'number' ? value : undefined;
}

export function walkNbtStrings(
  value: NbtValue | undefined,
  onString: (text: string, keyPath: string) => void,
  path = '',
  depth = 0
): void {
  if (value === undefined || value === null || depth > 64) return;
  if (typeof value === 'string') {
    onString(value, path);
    return;
  }
  if (Array.isArray(value)) {
    for (let i = 0; i < value.length; i += 1) {
      walkNbtStrings(value[i], onString, `${path}[]`, depth + 1);
    }
    return;
  }
  const comp = asCompound(value);
  if (comp) {
    for (const key of Object.keys(comp)) {
      onString(key, `${path}.${key}#key`);
      walkNbtStrings(comp[key], onString, path ? `${path}.${key}` : key, depth + 1);
    }
  }
}
###__INDEXA_FILE_END:src/scanner/nbt.ts
###__INDEXA_FILE_BEGIN:src/scanner/nbtWriter.ts
import {
  TAG_BYTE,
  TAG_BYTE_ARRAY,
  TAG_COMPOUND,
  TAG_END,
  TAG_INT,
  TAG_INT_ARRAY,
  TAG_LIST,
  TAG_LONG,
  TAG_LONG_ARRAY,
  TAG_SHORT,
  TAG_STRING,
} from './nbt';

const encoder = new TextEncoder();

class ByteBuilder {
  private chunks: Uint8Array[] = [];
  private total = 0;

  pushBytes(bytes: Uint8Array): void {
    this.chunks.push(bytes);
    this.total += bytes.byteLength;
  }

  pushU8(v: number): void {
    this.pushBytes(new Uint8Array([v & 0xff]));
  }

  pushU16(v: number): void {
    const b = new Uint8Array(2);
    new DataView(b.buffer).setUint16(0, v, false);
    this.pushBytes(b);
  }

  pushI16(v: number): void {
    const b = new Uint8Array(2);
    new DataView(b.buffer).setInt16(0, v, false);
    this.pushBytes(b);
  }

  pushI32(v: number): void {
    const b = new Uint8Array(4);
    new DataView(b.buffer).setInt32(0, v, false);
    this.pushBytes(b);
  }

  pushI64(v: bigint): void {
    const b = new Uint8Array(8);
    new DataView(b.buffer).setBigInt64(0, v, false);
    this.pushBytes(b);
  }

  pushString(str: string): void {
    const bytes = encoder.encode(str);
    this.pushU16(bytes.byteLength);
    this.pushBytes(bytes);
  }

  build(): Uint8Array {
    const out = new Uint8Array(this.total);
    let offset = 0;
    for (const chunk of this.chunks) {
      out.set(chunk, offset);
      offset += chunk.byteLength;
    }
    return out;
  }
}

export type WritableTag =
  | { type: 'byte'; value: number }
  | { type: 'short'; value: number }
  | { type: 'int'; value: number }
  | { type: 'long'; value: bigint }
  | { type: 'string'; value: string }
  | { type: 'byteArray'; value: Uint8Array }
  | { type: 'intArray'; value: Int32Array }
  | { type: 'longArray'; value: BigInt64Array }
  | { type: 'list'; itemType: WritableTag['type'] | 'end'; items: WritableTag[] }
  | { type: 'compound'; entries: Record<string, WritableTag> };

function tagId(type: WritableTag['type'] | 'end'): number {
  switch (type) {
    case 'end':
      return TAG_END;
    case 'byte':
      return TAG_BYTE;
    case 'short':
      return TAG_SHORT;
    case 'int':
      return TAG_INT;
    case 'long':
      return TAG_LONG;
    case 'byteArray':
      return TAG_BYTE_ARRAY;
    case 'string':
      return TAG_STRING;
    case 'list':
      return TAG_LIST;
    case 'compound':
      return TAG_COMPOUND;
    case 'intArray':
      return TAG_INT_ARRAY;
    case 'longArray':
      return TAG_LONG_ARRAY;
  }
}

function writePayload(b: ByteBuilder, tag: WritableTag): void {
  switch (tag.type) {
    case 'byte':
      b.pushU8(tag.value);
      return;
    case 'short':
      b.pushI16(tag.value);
      return;
    case 'int':
      b.pushI32(tag.value);
      return;
    case 'long':
      b.pushI64(tag.value);
      return;
    case 'string':
      b.pushString(tag.value);
      return;
    case 'byteArray':
      b.pushI32(tag.value.length);
      b.pushBytes(tag.value);
      return;
    case 'intArray':
      b.pushI32(tag.value.length);
      for (let i = 0; i < tag.value.length; i += 1) {
        b.pushI32(tag.value[i]);
      }
      return;
    case 'longArray':
      b.pushI32(tag.value.length);
      for (let i = 0; i < tag.value.length; i += 1) {
        b.pushI64(tag.value[i]);
      }
      return;
    case 'list':
      b.pushU8(tagId(tag.itemType));
      b.pushI32(tag.items.length);
      for (const item of tag.items) {
        writePayload(b, item);
      }
      return;
    case 'compound':
      for (const [key, value] of Object.entries(tag.entries)) {
        b.pushU8(tagId(value.type));
        b.pushString(key);
        writePayload(b, value);
      }
      b.pushU8(TAG_END);
      return;
  }
}

export function encodeNbtCompound(
  entries: Record<string, WritableTag>,
  rootName = ''
): Uint8Array {
  const b = new ByteBuilder();
  b.pushU8(TAG_COMPOUND);
  b.pushString(rootName);
  writePayload(b, { type: 'compound', entries });
  return b.build();
}

export const nbt = {
  byte: (value: number): WritableTag => ({ type: 'byte', value }),
  short: (value: number): WritableTag => ({ type: 'short', value }),
  int: (value: number): WritableTag => ({ type: 'int', value }),
  long: (value: bigint): WritableTag => ({ type: 'long', value }),
  str: (value: string): WritableTag => ({ type: 'string', value }),
  longArray: (value: BigInt64Array): WritableTag => ({ type: 'longArray', value }),
  compound: (entries: Record<string, WritableTag>): WritableTag => ({ type: 'compound', entries }),
  list: (itemType: WritableTag['type'] | 'end', items: WritableTag[]): WritableTag => ({
    type: 'list',
    itemType,
    items,
  }),
};
###__INDEXA_FILE_END:src/scanner/nbtWriter.ts
###__INDEXA_FILE_BEGIN:src/scannerBridge.ts
import { isDesktopApp, isTauriApp, pickNativeSaveFolder, tauriPickAndScan } from './desktopBridge';
import { createDemoSaveEntries } from './scanner/demoWorld';
import { entriesFromZipBytes, runTwoStageSaveScan } from './scanner/engine';
import type { SaveFileEntry, ScanProgressEvent, ScanResult } from './types';

export interface ScannerBridgeOptions {
  folderName?: string;
  onProgress?: (event: ScanProgressEvent) => void;
  onPartialResult?: (result: ScanResult) => void;
  signal?: AbortSignal;
}

export function isDesktopBridge(): boolean {
  return isDesktopApp();
}

export async function pickAndScanNativeSave(
  options: ScannerBridgeOptions = {}
): Promise<{ cancelled: boolean; result?: ScanResult }> {
  if (isTauriApp()) {
    return tauriPickAndScan('folder', options.onProgress);
  }
  const picked = await pickNativeSaveFolder();
  if (picked.cancelled) {
    return { cancelled: true };
  }
  const folderName = picked.rootDir.split(/[\\/]/).filter(Boolean).pop();
  const result = await scanSaveEntries(picked.entries, { ...options, folderName });
  return { cancelled: false, result };
}

export async function pickAndScanNativeZip(
  options: ScannerBridgeOptions = {}
): Promise<{ cancelled: boolean; result?: ScanResult }> {
  return tauriPickAndScan('zip', options.onProgress);
}

export async function pickAndScanNativeSims3(
  options: ScannerBridgeOptions = {}
): Promise<{ cancelled: boolean; result?: ScanResult }> {
  return tauriPickAndScan('sims3-folder', options.onProgress);
}

export async function scanSaveEntries(
  entries: SaveFileEntry[],
  options: ScannerBridgeOptions = {}
): Promise<ScanResult> {
  return runTwoStageSaveScan(entries, {
    folderName: options.folderName,
    onProgress: options.onProgress,
    onPartialResult: options.onPartialResult,
    signal: options.signal,
  });
}

export async function scanZipFile(
  file: File,
  options: ScannerBridgeOptions = {}
): Promise<ScanResult> {
  const buf = new Uint8Array(await file.arrayBuffer());
  const entries = entriesFromZipBytes(buf);
  const folderName = file.name.replace(/\.zip$/i, '').trim() || undefined;
  return scanSaveEntries(entries, { ...options, folderName });
}

export async function scanFileList(
  files: FileList | File[],
  options: ScannerBridgeOptions = {}
): Promise<ScanResult> {
  const arr = Array.from(files);
  if (arr.length === 1 && /\.zip$/i.test(arr[0].name)) {
    return scanZipFile(arr[0], options);
  }
  const entries: SaveFileEntry[] = arr.map((f) => ({
    path: (f as File & { webkitRelativePath?: string }).webkitRelativePath || f.name,
    size: f.size,
    readBytes: async () => new Uint8Array(await f.arrayBuffer()),
  }));
  return scanSaveEntries(entries, options);
}

export async function scanDemoWorld(
  options: ScannerBridgeOptions = {}
): Promise<ScanResult> {
  const entries = createDemoSaveEntries();
  return scanSaveEntries(entries, { ...options, folderName: 'eldergrove-survival' });
}
###__INDEXA_FILE_END:src/scannerBridge.ts
###__INDEXA_FILE_BEGIN:src/types.ts
export type ModBucket =
  | 'active'
  | 'historical_removed'
  | 'required_dependency'
  | 'unresolved';

export type EvidenceSource =
  | 'level_dat_modlist'
  | 'level_dat_datapacks'
  | 'level_dat_worldgen'
  | 'level_dat_gamerules'
  | 'datapacks_folder'
  | 'advancements'
  | 'stats'
  | 'playerdata'
  | 'global_data_dat'
  | 'serverconfig'
  | 'dimension_folder'
  | 'sibling_mod_folder'
  | 'region_block_palette'
  | 'region_biome_palette'
  | 'region_structure'
  | 'region_tick'
  | 'block_entity_container'
  | 'block_entity_component'
  | 'entity_data'
  | 'poi_data';

export interface EvidenceRecord {
  source: EvidenceSource;
  location: string;
  hitCount: number;
  samples: string[];
}

export interface DetectedMod {
  id: string;
  detectedVersion?: string;
  bucket: ModBucket;
  totalHits: number;
  evidence: EvidenceRecord[];
}

export interface ModPlatformLink {
  provider: 'modrinth' | 'curseforge';
  projectId: string;
  slug: string;
  title: string;
  summary: string;
  url: string;
  iconUrl?: string;
  downloads?: number;
  environment: 'client' | 'server' | 'both' | 'unknown';
  matchConfidence: 'exact' | 'high' | 'medium' | 'low';
  requiredDependencies: string[];
}

export interface ResolvedMod extends DetectedMod {
  displayName: string;
  environment: 'client' | 'server' | 'both' | 'unknown';
  modrinth?: ModPlatformLink;
  curseforge?: ModPlatformLink;
}

export interface ScanMetadata {
  levelName: string;
  folderName?: string;
  mcVersion: string;
  dataVersion: number;
  loader: 'neoforge' | 'forge' | 'fabric' | 'quilt' | 'vanilla' | 'sims3' | 'unknown';
  dimensions: string[];
  totalMcaFiles: number;
  totalChunksScanned: number;
  totalBlockEntitiesScanned: number;
  elapsedMs: number;
  skippedBinaryCaches?: string[];
  siblingFolders?: string[];
}

export interface ScanProgressEvent {
  stage:
    | 'idle'
    | 'metadata'
    | 'deep_mca'
    | 'resolving'
    | 'complete'
    | 'cancelled'
    | 'error';
  message: string;
  filesDone: number;
  filesTotal: number;
  chunksScanned: number;
  blockEntitiesScanned: number;
  currentDimension?: string;
  elapsedMs: number;
}

export interface ScanResult {
  metadata: ScanMetadata;
  mods: DetectedMod[];
}

export interface SaveFileEntry {
  path: string;
  size: number;
  readBytes: () => Promise<Uint8Array>;
}
###__INDEXA_FILE_END:src/types.ts
###__INDEXA_FILE_BEGIN:src/useSaveScanner.ts
import { useCallback, useEffect, useRef, useState } from 'react';
import { resolveMods, toInitialResolvedMods } from './modResolver';
import {
  clearAllRecentWorlds,
  loadRecentWorlds,
  removeRecentWorldById,
  upsertRecentWorld,
  type RecentSourceKind,
  type RecentWorldRecord,
} from './recentWorlds';
import {
  discoverWorldsFromEntries,
  pickLauncherFolderAndDiscover,
  supportsDirectoryPicker,
  type DiscoveredWorld,
} from './saveDiscovery';
import { trimNativeMemory } from './desktopBridge';
import {
  pickAndScanNativeSave,
  pickAndScanNativeSims3,
  pickAndScanNativeZip,
  scanDemoWorld,
  scanFileList,
  scanSaveEntries,
  scanZipFile,
} from './scannerBridge';
import type { ResolvedMod, SaveFileEntry, ScanProgressEvent, ScanResult } from './types';

const PROXY_STORAGE_KEY = 'indexa_curseforge_proxy_url';

const IDLE_PROGRESS: ScanProgressEvent = {
  stage: 'idle',
  message: 'Ready to scan a Java 1.13+ save folder or .zip archive',
  filesDone: 0,
  filesTotal: 0,
  chunksScanned: 0,
  blockEntitiesScanned: 0,
  elapsedMs: 0,
};

export type ScanSource =
  | { kind: 'demo' }
  | { kind: 'native' }
  | { kind: 'native-zip' }
  | { kind: 'native-sims3' }
  | { kind: 'zip'; file: File }
  | { kind: 'files'; files: FileList | File[] }
  | { kind: 'entries'; entries: SaveFileEntry[]; folderName?: string }
  | { kind: 'recent'; record: RecentWorldRecord }
  | { kind: 'discovered'; world: DiscoveredWorld };

export function useSaveScanner() {
  const [status, setStatus] = useState<ScanProgressEvent['stage']>('idle');
  const [progress, setProgress] = useState<ScanProgressEvent>(IDLE_PROGRESS);
  const [scanResult, setScanResult] = useState<ScanResult | null>(null);
  const [resolvedMods, setResolvedMods] = useState<ResolvedMod[]>([]);
  const [errorMessage, setErrorMessage] = useState<string | null>(null);
  const [recentWorlds, setRecentWorlds] = useState<RecentWorldRecord[]>(loadRecentWorlds);
  const [discoveredWorlds, setDiscoveredWorlds] = useState<DiscoveredWorld[]>([]);
  const [activeSourceKind, setActiveSourceKind] = useState<RecentSourceKind>('folder');
  const [proxyUrl, setProxyUrlState] = useState<string>(() => {
    if (typeof localStorage === 'undefined') return '';
    return localStorage.getItem(PROXY_STORAGE_KEY) ?? '';
  });

  const abortRef = useRef<AbortController | null>(null);

  useEffect(() => {
    const onIdleBlur = () => {
      if (document.hidden || !document.hasFocus()) {
        trimNativeMemory();
      }
    };
    window.addEventListener('blur', onIdleBlur);
    document.addEventListener('visibilitychange', onIdleBlur);
    return () => {
      window.removeEventListener('blur', onIdleBlur);
      document.removeEventListener('visibilitychange', onIdleBlur);
      abortRef.current?.abort();
    };
  }, []);

  const setProxyUrl = useCallback((url: string) => {
    const clean = url.trim();
    setProxyUrlState(clean);
    if (typeof localStorage !== 'undefined') {
      try {
        if (clean) {
          localStorage.setItem(PROXY_STORAGE_KEY, clean);
        } else {
          localStorage.removeItem(PROXY_STORAGE_KEY);
        }
      } catch {
        // ignore storage failures
      }
    }
  }, []);

  const removeRecentWorld = useCallback((id: string) => {
    setRecentWorlds((prev) => removeRecentWorldById(prev, id));
  }, []);

  const clearRecentWorlds = useCallback(() => {
    setRecentWorlds(clearAllRecentWorlds());
  }, []);

  const clearDiscoveredWorlds = useCallback(() => {
    setDiscoveredWorlds([]);
  }, []);

  const runScan = useCallback(
    async (source: ScanSource) => {
      abortRef.current?.abort();

      if (source.kind === 'recent') {
        const rec = source.record;
        const restored: ScanResult = {
          metadata: rec.metadata,
          mods: rec.mods,
        };
        setErrorMessage(null);
        setActiveSourceKind(rec.sourceKind);
        setScanResult(restored);
        setResolvedMods(rec.mods);
        setStatus('complete');
        setProgress({
          stage: 'complete',
          message: `Reopened recent world · ${rec.mods.length} mods`,
          filesDone: rec.metadata.totalMcaFiles,
          filesTotal: rec.metadata.totalMcaFiles,
          chunksScanned: rec.metadata.totalChunksScanned,
          blockEntitiesScanned: rec.metadata.totalBlockEntitiesScanned,
          elapsedMs: rec.metadata.elapsedMs,
        });
        setRecentWorlds((prev) => upsertRecentWorld(prev, restored, rec.mods, rec.sourceKind));
        return;
      }

      const controller = new AbortController();
      abortRef.current = controller;

      const sourceKind: RecentSourceKind =
        source.kind === 'demo' ? 'demo' : source.kind === 'zip' ? 'zip' : 'folder';
      setActiveSourceKind(sourceKind);

      setErrorMessage(null);
      setStatus('metadata');
      setProgress({
        ...IDLE_PROGRESS,
        stage: 'metadata',
        message: source.kind === 'native' ? 'Waiting for folder selection…' : 'Opening save archive…',
      });

      const bridgeOptions = {
        signal: controller.signal,
        onProgress: (ev: ScanProgressEvent) => {
          setProgress(ev);
          setStatus(ev.stage);
        },
        onPartialResult: (partial: ScanResult) => {
          setScanResult(partial);
          setResolvedMods(toInitialResolvedMods(partial.mods));
        },
      };

      try {
        let result: ScanResult;
        if (source.kind === 'demo') {
          result = await scanDemoWorld(bridgeOptions);
        } else if (source.kind === 'native') {
          const native = await pickAndScanNativeSave(bridgeOptions);
          if (native.cancelled || !native.result) {
            setStatus('idle');
            setProgress(IDLE_PROGRESS);
            return;
          }
          result = native.result;
        } else if (source.kind === 'native-zip') {
          const native = await pickAndScanNativeZip(bridgeOptions);
          if (native.cancelled || !native.result) {
            setStatus('idle');
            setProgress(IDLE_PROGRESS);
            return;
          }
          result = native.result;
        } else if (source.kind === 'native-sims3') {
          const native = await pickAndScanNativeSims3(bridgeOptions);
          if (native.cancelled || !native.result) {
            setStatus('idle');
            setProgress(IDLE_PROGRESS);
            return;
          }
          result = native.result;
        } else if (source.kind === 'zip') {
          result = await scanZipFile(source.file, bridgeOptions);
        } else if (source.kind === 'discovered') {
          const entries = await source.world.loadEntries();
          result = await scanSaveEntries(entries, {
            ...bridgeOptions,
            folderName: source.world.folderName,
          });
        } else if (source.kind === 'entries') {
          const discovery = await discoverWorldsFromEntries(source.entries);
          if (discovery.mode === 'multi') {
            setDiscoveredWorlds(discovery.worlds);
            setScanResult(null);
            setResolvedMods([]);
            setStatus('idle');
            setProgress({
              ...IDLE_PROGRESS,
              message: `Located ${discovery.worlds.length} saves — choose a world to scan`,
            });
            return;
          }
          result = await scanSaveEntries(source.entries, {
            ...bridgeOptions,
            folderName: source.folderName,
          });
        } else {
          const arr = Array.from(source.files);
          if (!(arr.length === 1 && /\.zip$/i.test(arr[0].name))) {
            const entries: SaveFileEntry[] = arr.map((f) => ({
              path: (f as File & { webkitRelativePath?: string }).webkitRelativePath || f.name,
              size: f.size,
              readBytes: async () => new Uint8Array(await f.arrayBuffer()),
            }));
            const discovery = await discoverWorldsFromEntries(entries);
            if (discovery.mode === 'multi') {
              setDiscoveredWorlds(discovery.worlds);
              setScanResult(null);
              setResolvedMods([]);
              setStatus('idle');
              setProgress({
                ...IDLE_PROGRESS,
                message: `Located ${discovery.worlds.length} saves — choose a world to scan`,
              });
              return;
            }
          }
          result = await scanFileList(source.files, bridgeOptions);
        }

        const initialResolved = toInitialResolvedMods(result.mods);
        setScanResult(result);
        setResolvedMods(initialResolved);
        setRecentWorlds((prev) => upsertRecentWorld(prev, result, initialResolved, sourceKind));

        if (controller.signal.aborted) {
          setStatus('cancelled');
          return;
        }

        if (result.metadata.loader === 'sims3') {
          setStatus('complete');
          setProgress((prev) => ({
            ...prev,
            stage: 'complete',
            message: `Scanned ${result.metadata.totalChunksScanned} DBPF entries · ${initialResolved.length} mods/traces indexed`,
          }));
          return;
        }

        setStatus('resolving');
        setProgress((prev) => ({
          ...prev,
          stage: 'resolving',
          message: `Resolving ${result.mods.length} mods on Modrinth${proxyUrl ? ' & CurseForge' : ''}…`,
        }));

        const resolved = await resolveMods(result.mods, result.metadata, {
          curseforgeProxyUrl: proxyUrl,
          signal: controller.signal,
          onProgress: (done, total, currentModId) => {
            setProgress((prev) => ({
              ...prev,
              stage: 'resolving',
              message: `Resolving ${currentModId} (${done}/${total})`,
              filesDone: done,
              filesTotal: total,
            }));
          },
          onUpdate: (updated) => {
            setResolvedMods(updated);
          },
        });

        setResolvedMods(resolved);
        setRecentWorlds((prev) => upsertRecentWorld(prev, result, resolved, sourceKind));
        setStatus(controller.signal.aborted ? 'cancelled' : 'complete');
        setProgress((prev) => ({
          ...prev,
          stage: controller.signal.aborted ? 'cancelled' : 'complete',
          message: controller.signal.aborted
            ? 'Resolution cancelled'
            : `Scanned ${result.metadata.totalChunksScanned} chunks · ${resolved.length} mods indexed`,
        }));
      } catch (err) {
        const msg = err instanceof Error ? err.message : 'Unable to scan save files.';
        setScanResult(null);
        setResolvedMods([]);
        setErrorMessage(msg);
        setStatus('error');
        setProgress((prev) => ({ ...prev, stage: 'error', message: msg }));
      }
    },
    [proxyUrl]
  );

  const locateSavesFolder = useCallback(async (): Promise<{ useFallback: boolean }> => {
    if (!supportsDirectoryPicker()) {
      return { useFallback: true };
    }
    const res = await pickLauncherFolderAndDiscover();
    if (res.cancelled) {
      return { useFallback: false };
    }
    if (res.singleEntries) {
      await runScan({
        kind: 'entries',
        entries: res.singleEntries,
        folderName: res.singleFolderName,
      });
      return { useFallback: false };
    }
    setDiscoveredWorlds(res.worlds);
    if (res.worlds.length > 0) {
      setErrorMessage(null);
      setStatus('idle');
      setProgress({
        ...IDLE_PROGRESS,
        message: `Located ${res.worlds.length} saves — choose a world to scan`,
      });
    } else {
      setErrorMessage('No worlds containing level.dat were found inside that folder.');
      setStatus('error');
    }
    return { useFallback: false };
  }, [runScan]);

  const reResolve = useCallback(async () => {
    if (!scanResult) return;
    abortRef.current?.abort();
    const controller = new AbortController();
    abortRef.current = controller;

    setStatus('resolving');
    setProgress((prev) => ({
      ...prev,
      stage: 'resolving',
      message: `Re-resolving ${scanResult.mods.length} mods…`,
    }));

    const resolved = await resolveMods(scanResult.mods, scanResult.metadata, {
      curseforgeProxyUrl: proxyUrl,
      signal: controller.signal,
      onProgress: (done, total, currentModId) => {
        setProgress((prev) => ({
          ...prev,
          stage: 'resolving',
          message: `Resolving ${currentModId} (${done}/${total})`,
          filesDone: done,
          filesTotal: total,
        }));
      },
      onUpdate: (updated) => {
        setResolvedMods(updated);
      },
    });
    setResolvedMods(resolved);
    setRecentWorlds((prev) => upsertRecentWorld(prev, scanResult, resolved, activeSourceKind));
    setStatus(controller.signal.aborted ? 'cancelled' : 'complete');
  }, [scanResult, proxyUrl, activeSourceKind]);

  const cancelScan = useCallback(() => {
    abortRef.current?.abort();
    setStatus('cancelled');
    setProgress((prev) => ({
      ...prev,
      stage: 'cancelled',
      message: 'Scan cancelled — Stage 1 metadata preserved',
    }));
  }, []);

  const reset = useCallback(() => {
    abortRef.current?.abort();
    setScanResult(null);
    setResolvedMods([]);
    setErrorMessage(null);
    setStatus('idle');
    setProgress(IDLE_PROGRESS);
  }, []);

  return {
    status,
    progress,
    scanResult,
    resolvedMods,
    errorMessage,
    recentWorlds,
    discoveredWorlds,
    proxyUrl,
    setProxyUrl,
    removeRecentWorld,
    clearRecentWorlds,
    clearDiscoveredWorlds,
    locateSavesFolder,
    startScan: runScan,
    reResolve,
    cancelScan,
    reset,
  };
}
###__INDEXA_FILE_END:src/useSaveScanner.ts
###__INDEXA_FILE_BEGIN:src/windowsLauncher.ts
export async function downloadWindowsLauncherBat(): Promise<'saved' | 'cancelled'> {
  const res = await fetch('./build_indexa_tauri.bat', { cache: 'no-store' });
  if (!res.ok) {
    throw new Error(`Launcher script unavailable (${res.status}). Run scripts/sync_launcher_tauri.py to regenerate.`);
  }
  const content = await res.text();
  const blob = new Blob([content], { type: 'application/octet-stream' });

  const win = window as unknown as {
    showSaveFilePicker?: (options?: {
      suggestedName?: string;
      types?: Array<{ description?: string; accept: Record<string, string[]> }>;
    }) => Promise<{
      createWritable: () => Promise<{ write: (data: Blob) => Promise<void>; close: () => Promise<void> }>;
    }>;
  };
  if (typeof win.showSaveFilePicker === 'function') {
    try {
      const handle = await win.showSaveFilePicker({
        suggestedName: 'build_indexa_tauri.bat',
        types: [{ description: 'Windows Batch Launcher', accept: { 'application/octet-stream': ['.bat'] } }],
      });
      const writable = await handle.createWritable();
      await writable.write(blob);
      await writable.close();
      return 'saved';
    } catch (error) {
      if (error instanceof DOMException && error.name === 'AbortError') {
        return 'cancelled';
      }
    }
  }
  const url = URL.createObjectURL(blob);
  const link = document.createElement('a');
  link.href = url;
  link.download = 'build_indexa_tauri.bat';
  document.body.appendChild(link);
  link.click();
  document.body.removeChild(link);
  window.setTimeout(() => URL.revokeObjectURL(url), 1000);
  return 'saved';
}
###__INDEXA_FILE_END:src/windowsLauncher.ts
###__INDEXA_B64_BEGIN:src-tauri/icons/icon.ico
AAABAAkAEBAAAAEAIABoBAAAlgAAABQUAAABACAAuAYAAP4EAAAYGAAAAQAgAIgJAAC2CwAAICAAAAEAIACoEAAAPhUAACgoAAABACAAaBoAAOYlAAAwMAAA
AQAgAKglAABOQAAAQEAAAAEAIACgAAAA9mUAAICAAAABACAA0wEAAJZmAAAAAAAAAQAgAB0EAABpaAAAKAAAABAAAAAgAAAAAQAgAAAAAABABAAAAAAAAAAA
AAAAAAAAAAAAAC4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA////////////////////////////////////
////////AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/
AAAA/wAAAP8AAAD/AAAA/////////////////////////////////wAAAP8AAAD/AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA////
////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP///////////wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD///////////8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA////////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP///////////wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD///////////8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8uLi7/Li4u/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA////////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/AAAA/wAAAP8AAAD/////////////////
////////////////AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/
Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAKAAAABQAAAAoAAAAAQAgAAAAAACQBgAAAAAAAAAAAAAAAAAAAAAAAC4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/
Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/AAAA/wAAAP8AAAD//////////////////////////////////////////////////////wAA
AP8AAAD/AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/////////////////////////////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4u
Lv8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA////////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD///////////8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP///////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA////////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/////////
//8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP///////////wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA////////////AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD///////////8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP///////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4u
Lv8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP////////////////////////////////8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4u
Lv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACgAAAAYAAAAMAAAAAEAIAAAAAAAYAkAAAAAAAAAAAAAAAAAAAAAAAAuLi7/Li4u/y4uLv8uLi7/Li4u/y4u
Lv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4u
Lv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP////////////////////////////////////////////////////////////////8AAAD/AAAA/wAAAP8AAAD/
AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA////////////////////////////////////////////AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA////////////AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA////////////AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA////////////AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA////////////
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA////
////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA////////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA////////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA////////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA////////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA////////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA////////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA////////////////////////////////////////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4u
Lv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/
Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAoAAAAIAAAAEAAAAABACAAAAAAAIAQAAAAAAAAAAAAAAAAAAAAAAAALi4u/y4uLv8uLi7/
Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4u
Lv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4u
Lv8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/////////////////////////////////////////////////////////////////////////////////
/////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA////////////////////////////
////////////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD///////////8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP///////////wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA////////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8uLi7/Li4u/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD///////////8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP///////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA////////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD///////////8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP///////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
Li4u/y4uLv8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA////////////AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD///////////8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP///////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA////
////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD///////////8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP///////////wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA////////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8uLi7/
Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD///////////8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP//////
/////////////////////////////////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/Li4u/y4uLv8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/
Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4u
Lv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAKAAAACgAAABQAAAAAQAgAAAA
AABAGgAAAAAAAAAAAAAAAAAAAAAAAC4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/
Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4u
Lv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA////////////////////////////////////////////////////
////////////////////////////////////////////////////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP//////////////////////////////////////////////////////////////////////////////
/////////////////////////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4u
Lv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP//////////////////////////////////////
////////////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/////////////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/////////////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP////////////////8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/////////
////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/////////////////wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP////////////////8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/////////////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/////////////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4u
Lv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP////////////////8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/////////////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/////////////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP////////////////8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/////////
////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/////////////////wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP////////////////8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/////////////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/////////////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4u
Lv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP////////////////8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/////////////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/////////////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP//////////////////////////////////////////////////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4u
Lv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4u
Lv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/
Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACgAAAAwAAAA
YAAAAAEAIAAAAAAAgCUAAAAAAAAAAAAAAAAAAAAAAAAAAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4u
Lv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/
Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAA
AP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP//////////////////////
//////////////////////////////////////////////////////////////////////////////////////////////////////////8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP//////
////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
//8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/
Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP//////////////////////////////
//////////////////////////////////8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP//////////////
//////////////////////////////////////////////////8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD//////////////////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD//////////////////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD//////////////////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD//////////////////////wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD//////////////////////wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/////////////////
/////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAA
AP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
/////////////////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD//////////////////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD//////////////////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD//////////////////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD//////////////////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD//////////////////////wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD//////////////////////wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/
Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/////////
/////////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD//////////////////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD//////////////////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD//////////////////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD//////////////////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD//////////////////////wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD//////////////////////wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/////////////////
/////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAA
AP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
/////////////////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD//////////////////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP////////////////////////////////////////////////////////////////8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP////////////////////////////////////////////////////////////////8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/
Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4u
Lv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/
Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AACJUE5HDQoaCgAAAA1JSERSAAAAQAAAAEAIAgAAACUL5okAAABnSURBVHja7dqxFQAQDEDBTGT/7SjVPCkS9ydweVQR0aBRtg0oOncAAAAAAACALoB5GEDy
FXp+XAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAGxqAsKUEuAPMzAC8AQAAAIBPAbU/f5duAfFw2lyjOlZXAAAAAElFTkSuQmCCiVBORw0KGgoAAAANSUhEUgAA
AIAAAACACAIAAABMXPacAAABmklEQVR42u3dQZGDMACG0UpAyQ4SkIIEJKwDpCABCUhAAhLa/7THQncbGmbfd05yyBsgJ3K7Sbp96fQA1AfgTXDm+wYAAAAA
AAAAAAAAAAAAAAAAIAAABACAAAAQAAACAODkuq77LlYWB7BTtulerCwO4OgTMI7jPM/ruv5lxzM9i2QpT8Dva5pmGIZt247vewZnSib6BryTYVmWI7ufYdVu
/bVPQW3bHgHIMKegUu0+BBngGFqwfE6fA2QAgE8eUis5aAIAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADAaU3T9BwgAwAUbPcn9hkA4MOXa9T/FrokwEtXm1RucA2AXMKQG0f6vs8P0V+6PuPnXZSJ
mZ5FarvPwSU+AAC4yA0AAAAAAAAAAAAAAAAlAe6XDQAAAAAAAHAKcgoSAAACAEAAAAgAAAEAIAAA9E4AnRmAmgCkf9oDJgAvDbL70g0AAAAASUVORK5CYIKJ
UE5HDQoaCgAAAA1JSERSAAABAAAAAQAIAgAAANMQPzEAAAPkSURBVHja7dvRbYMwGIVRRmAEJugMjMAIjMAIbMIIjMJI6VXyVuWhkknB9fkGMNaPj4TVtOsk
SZIkNduX1EAACAAABAAAAuA9ADci/df7LQACAAABAIAAAEAAACAAABAAAAgAAASABIAEgASABIAEgASABIAEgASABIAEgASABIAEgASABIAEgASABIAEgASA
BIAEgASABIAEgASABIAEgASABIAEgASABMBne1SbdwcAAAIAAAAAAAAAAErr+358Nk3Tuq7bth3HcdX5zqOzgWwjm3ntKtvzjgC4QEWOYM7i35z7PCiPc9YB
uF3DMHyUQRbPI8wZgFs3z/MnTn+WNVsAGjXg9ANQWSd+C2Up8wSgvvvAWQB89wNQZfu+l5/+LGKSAFTZsizlALKISQJQZfnLVDmALGKSALR7DXABAKBr+XdE
ZggAAAIAAAEAgAAAQAAAIAAAEAAACAAABAAAAgAAAQCAAABAAAAgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAEAAACAAABAIAA
AEAAACAAABAAAAgAAAQAAAIAAAEAgAAAQAAAIAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAQAAAIAAAEAAAC
AAABAIAAAEAAACAAABAAAAgAAAQAAAIAAAEAgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAEAAACAAABAAAAgAAAQCAAABAAAAg
AAAQAAAIAAAEAAACAAABAIAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAQAAAIAAAEAAACAAABAAAAgAAAQCA
AABAANypYRjKAWQRkwSgysZxLAeQRUwSgCpblqUcQBYxSQCqbN/3cgBZxCQBaPQC4BoAQK1t23YWgCxlngDU1DzPj1PLgqYKQKOnnwEAqvnuP/HL5+23kPsA
ALer7/tpmj569H8wyOPyUJMH4IKzPj7LEVzXNWfxOI7HReXR2UC2kc28dkUFAN0Nf89zVd4dAAAIAAAAAAAAAAAQAAAIAAAEAAACAAABAIAAAEAAACAAABAA
EgASABIAEgASABIAEgCd/1lpNwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACQAJAAkACQAJAAkACQAJAAkACQAJAAkACQAJAAkACQAJAAkA
CQAJAAkACQAJAAkACQABAIAAAEAA/A6A9F8DQAAAIAAAEACSJEmSGuobty68WxBRUE0AAAAASUVORK5CYII=
###__INDEXA_B64_END:src-tauri/icons/icon.ico
###__INDEXA_B64_BEGIN:public/favicon.ico
AAABAAkAEBAAAAEAIABoBAAAlgAAABQUAAABACAAuAYAAP4EAAAYGAAAAQAgAIgJAAC2CwAAICAAAAEAIACoEAAAPhUAACgoAAABACAAaBoAAOYlAAAwMAAA
AQAgAKglAABOQAAAQEAAAAEAIACgAAAA9mUAAICAAAABACAA0wEAAJZmAAAAAAAAAQAgAB0EAABpaAAAKAAAABAAAAAgAAAAAQAgAAAAAABABAAAAAAAAAAA
AAAAAAAAAAAAAC4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA////////////////////////////////////
////////AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/
AAAA/wAAAP8AAAD/AAAA/////////////////////////////////wAAAP8AAAD/AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA////
////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP///////////wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD///////////8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA////////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP///////////wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD///////////8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8uLi7/Li4u/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA////////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/AAAA/wAAAP8AAAD/////////////////
////////////////AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/
Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAKAAAABQAAAAoAAAAAQAgAAAAAACQBgAAAAAAAAAAAAAAAAAAAAAAAC4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/
Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/AAAA/wAAAP8AAAD//////////////////////////////////////////////////////wAA
AP8AAAD/AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/////////////////////////////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4u
Lv8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA////////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD///////////8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP///////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA////////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/////////
//8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP///////////wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA////////////AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD///////////8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP///////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4u
Lv8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP////////////////////////////////8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4u
Lv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACgAAAAYAAAAMAAAAAEAIAAAAAAAYAkAAAAAAAAAAAAAAAAAAAAAAAAuLi7/Li4u/y4uLv8uLi7/Li4u/y4u
Lv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4u
Lv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP////////////////////////////////////////////////////////////////8AAAD/AAAA/wAAAP8AAAD/
AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA////////////////////////////////////////////AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA////////////AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA////////////AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA////////////AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA////////////
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA////
////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA////////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA////////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA////////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA////////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA////////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA////////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA////////////////////////////////////////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4u
Lv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/
Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAoAAAAIAAAAEAAAAABACAAAAAAAIAQAAAAAAAAAAAAAAAAAAAAAAAALi4u/y4uLv8uLi7/
Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4u
Lv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4u
Lv8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/////////////////////////////////////////////////////////////////////////////////
/////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA////////////////////////////
////////////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD///////////8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP///////////wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA////////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8uLi7/Li4u/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD///////////8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP///////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA////////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD///////////8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP///////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
Li4u/y4uLv8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA////////////AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD///////////8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP///////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA////
////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD///////////8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP///////////wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA////////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8uLi7/
Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD///////////8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP//////
/////////////////////////////////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/Li4u/y4uLv8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/
Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4u
Lv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAKAAAACgAAABQAAAAAQAgAAAA
AABAGgAAAAAAAAAAAAAAAAAAAAAAAC4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/
Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4u
Lv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA////////////////////////////////////////////////////
////////////////////////////////////////////////////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP//////////////////////////////////////////////////////////////////////////////
/////////////////////////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4u
Lv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP//////////////////////////////////////
////////////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/////////////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/////////////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP////////////////8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/////////
////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/////////////////wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP////////////////8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/////////////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/////////////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4u
Lv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP////////////////8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/////////////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/////////////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP////////////////8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/////////
////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/////////////////wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP////////////////8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/////////////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/////////////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4u
Lv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP////////////////8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/////////////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/////////////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP//////////////////////////////////////////////////////AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4uLv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/y4u
Lv8uLi7/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8uLi7/Li4u/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4u
Lv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/
Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACgAAAAwAAAA
YAAAAAEAIAAAAAAAgCUAAAAAAAAAAAAAAAAAAAAAAAAAAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4u
Lv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/
Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAA
AP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP//////////////////////
//////////////////////////////////////////////////////////////////////////////////////////////////////////8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP//////
////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
//8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/
Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP//////////////////////////////
//////////////////////////////////8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP//////////////
//////////////////////////////////////////////////8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD//////////////////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD//////////////////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD//////////////////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD//////////////////////wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD//////////////////////wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/////////////////
/////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAA
AP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
/////////////////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD//////////////////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD//////////////////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD//////////////////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD//////////////////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD//////////////////////wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD//////////////////////wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/
Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/////////
/////////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD//////////////////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD//////////////////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD//////////////////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD//////////////////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD//////////////////////wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD//////////////////////wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/////////////////
/////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAA
AP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
/////////////////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD//////////////////////wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP////////////////////////////////////////////////////////////////8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP////////////////////////////////////////////////////////////////8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/
Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/Li4u/wAAAP8AAAD/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4u
Lv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/
Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/y4uLv8uLi7/Li4u/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAA
AP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/
AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAD/AAAA/wAAAP8AAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AACJUE5HDQoaCgAAAA1JSERSAAAAQAAAAEAIAgAAACUL5okAAABnSURBVHja7dqxFQAQDEDBTGT/7SjVPCkS9ydweVQR0aBRtg0oOncAAAAAAACALoB5GEDy
FXp+XAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAGxqAsKUEuAPMzAC8AQAAAIBPAbU/f5duAfFw2lyjOlZXAAAAAElFTkSuQmCCiVBORw0KGgoAAAANSUhEUgAA
AIAAAACACAIAAABMXPacAAABmklEQVR42u3dQZGDMACG0UpAyQ4SkIIEJKwDpCABCUhAAhLa/7THQncbGmbfd05yyBsgJ3K7Sbp96fQA1AfgTXDm+wYAAAAA
AAAAAAAAAAAAAAAAIAAABACAAAAQAAACAODkuq77LlYWB7BTtulerCwO4OgTMI7jPM/ruv5lxzM9i2QpT8Dva5pmGIZt247vewZnSib6BryTYVmWI7ufYdVu
/bVPQW3bHgHIMKegUu0+BBngGFqwfE6fA2QAgE8eUis5aAIAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADAaU3T9BwgAwAUbPcn9hkA4MOXa9T/FrokwEtXm1RucA2AXMKQG0f6vs8P0V+6PuPnXZSJ
mZ5FarvPwSU+AAC4yA0AAAAAAAAAAAAAAAAlAe6XDQAAAAAAAHAKcgoSAAACAEAAAAgAAAEAIAAA9E4AnRmAmgCkf9oDJgAvDbL70g0AAAAASUVORK5CYIKJ
UE5HDQoaCgAAAA1JSERSAAABAAAAAQAIAgAAANMQPzEAAAPkSURBVHja7dvRbYMwGIVRRmAEJugMjMAIjMAIbMIIjMJI6VXyVuWhkknB9fkGMNaPj4TVtOsk
SZIkNduX1EAACAAABAAAAuA9ADci/df7LQACAAABAIAAAEAAACAAABAAAAgAAASABIAEgASABIAEgASABIAEgASABIAEgASABIAEgASABIAEgASABIAEgASA
BIAEgASABIAEgASABIAEgASABIAEgASABMBne1SbdwcAAAIAAAAAAAAAAErr+358Nk3Tuq7bth3HcdX5zqOzgWwjm3ntKtvzjgC4QEWOYM7i35z7PCiPc9YB
uF3DMHyUQRbPI8wZgFs3z/MnTn+WNVsAGjXg9ANQWSd+C2Up8wSgvvvAWQB89wNQZfu+l5/+LGKSAFTZsizlALKISQJQZfnLVDmALGKSALR7DXABAKBr+XdE
ZggAAAIAAAEAgAAAQAAAIAAAEAAACAAABAAAAgAAAQCAAABAAAAgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAEAAACAAABAIAA
AEAAACAAABAAAAgAAAQAAAIAAAEAgAAAQAAAIAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAQAAAIAAAEAAAC
AAABAIAAAEAAACAAABAAAAgAAAQAAAIAAAEAgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAEAAACAAABAAAAgAAAQCAAABAAAAg
AAAQAAAIAAAEAAACAAABAIAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAQAAAIAAAEAAACAAABAAAAgAAAQCA
AABAANypYRjKAWQRkwSgysZxLAeQRUwSgCpblqUcQBYxSQCqbN/3cgBZxCQBaPQC4BoAQK1t23YWgCxlngDU1DzPj1PLgqYKQKOnnwEAqvnuP/HL5+23kPsA
ALer7/tpmj569H8wyOPyUJMH4IKzPj7LEVzXNWfxOI7HReXR2UC2kc28dkUFAN0Nf89zVd4dAAAIAAAAAAAAAAAQAAAIAAAEAAACAAABAIAAAEAAACAAABAA
EgASABIAEgASABIAEgCd/1lpNwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACQAJAAkACQAJAAkACQAJAAkACQAJAAkACQAJAAkACQAJAAkA
CQAJAAkACQAJAAkACQABAIAAAEAA/A6A9F8DQAAAIAAAEACSJEmSGuobty68WxBRUE0AAAAASUVORK5CYII=
###__INDEXA_B64_END:public/favicon.ico
###__INDEXA_B64_BEGIN:public/icon-256.png
iVBORw0KGgoAAAANSUhEUgAAAQAAAAEACAIAAADTED8xAAAD40lEQVR42u3bUY2EMBiF0ZGABBSsBiQgAQlIwAkSkIIk9mbmbTNvhYXC+QS0zT89CU12Xy9J
kiRJj+1HekAACAAABAAAAuA7AC8i3fV9C4AAAEAAACAAABAAAAgAAAQAAAIAAAEgASABIAEgASABIAEgASABIAEgASABIAEgASABIAEgASABIAEgASABIAEg
ASABIAEgASABIAEgASABIAEgASABIAEgAXBsW7X57QAAQAAAAAAAAAAAQGlN03Tv+r6fpmme53Vdz7rf2ToHyDFymM+pcjy/EQAnqMgVzF38n3ufjbKduw7A
5Wrb9lAGWTxbmDMAl24YhiNuf5Y1WwAeasDtB6CydvwWylLmCUB974G9APjuB6DKlmUpv/1ZxCQBqLJxHMsBZBGTBKDKuq4rB5BFTBKA5z4DPAAAqDh/zwMA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAIAAAEAAACAAABAAAAgAAAQAAAIAAAEAgAAAQAAAIAAAEAAACAAABAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACAAABAIAAAEAAACAAABAAAAgAAAQAAAIAAAEAgAAAQAAAIAAAEAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAIAAAEAAACAAABAIAAAEAAACAAABAAAAgAAAQAAAIAAAEAgAAAQAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACAAABAAAAgAAAQCAAABAAAAgAAAQAAAIAAAEAAACAAABAIAAAEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
AAAAAAAAAADcq7ZtywFkEZMEoMq6risHkEVMEoAqG8exHEAWMUkAqmxZlnIAWcQkAXjoA8AzAIBam+d5LwBZyjwBqKlhGLZdy4KmCsBDbz8DAFTz3b/jl8/X
byHvAQAuV9M0fd8fevX/MMh22dTkATjhrnfvcgWnacpdXNd1O6lsnQPkGDnM51RUALB/W7X57QAAQAAAAAAAAAAAgAAAQAAAIAAAEAAACAAABAAAAgAAAQCA
AJAAkACQAJAAkACQAJAAuEyb/LcNAAIAAAEAgAAAQAAAIAAAEAAACAAABAAAAuBmACQAJAAkACQAJAAkACQABAAAAgAAAQCAAABAAAAgAAAQAAAIAAAEAAAC
QAJAAkACQAJAAkACQAJAAkACQAJAug8A6a4BIAAAEAAACABJkiRJD+oXty68Wz6zMBcAAAAASUVORK5CYII=
###__INDEXA_B64_END:public/icon-256.png
