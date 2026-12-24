#!/usr/bin/env python3
"""Build and sync build_indexa.bat (root & public) as an independent offline Indexa.exe builder."""

from __future__ import annotations

import argparse
import base64
import io
import os
import shutil
import subprocess
import sys
import tempfile
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PS_PATH = ROOT / "src" / "scripts" / "build_desktop.ps1"
CS_PATH = ROOT / "src" / "scripts" / "IndexaDesktop.cs"
SVG_PATH = ROOT / "public" / "favicon.svg"
PNG_PATH = ROOT / "public" / "icon-256.png"
ICO_PATH = ROOT / "public" / "favicon.ico"
ROOT_BAT = ROOT / "build_indexa.bat"
GENERATED_BAT = ROOT / "public" / "build_indexa.bat"
TARGETS = (ROOT_BAT, GENERATED_BAT)

BOOTSTRAP_PS = "\n".join(
    [
        "$ErrorActionPreference = 'Stop'",
        "$batPath = $env:SCRIPT_PATH",
        "if (-not $batPath -or -not [System.IO.File]::Exists($batPath)) { throw 'Launcher script path was not found.' }",
        "$raw = [System.IO.File]::ReadAllText($batPath, [System.Text.Encoding]::UTF8)",
        "$sTag = '#__PS' + '_START__'",
        "$eTag = '#__PS' + '_END__'",
        "$sIdx = $raw.IndexOf($sTag, [System.StringComparison]::Ordinal)",
        "$eIdx = $raw.IndexOf($eTag, [System.StringComparison]::Ordinal)",
        "if ($sIdx -lt 0 -or $eIdx -le $sIdx) { throw 'Missing embedded PowerShell builder section.' }",
        "$psBody = $raw.Substring($sIdx + $sTag.Length, $eIdx - ($sIdx + $sTag.Length)).Trim()",
        "$tmpPs = [System.IO.Path]::Combine([System.IO.Path]::GetTempPath(), 'indexa-build-' + [Guid]::NewGuid().ToString('N') + '.ps1')",
        "try {",
        "  [System.IO.File]::WriteAllText($tmpPs, $psBody, (New-Object System.Text.UTF8Encoding($true)))",
        "  & $tmpPs",
        "  exit $LASTEXITCODE",
        "} finally {",
        "  if ([System.IO.File]::Exists($tmpPs)) { [System.IO.File]::Delete($tmpPs) }",
        "}",
    ]
)

BOOTSTRAP_B64 = base64.b64encode(BOOTSTRAP_PS.encode("utf-16-le")).decode("ascii")

BAT_HEADER = "\r\n".join(
    [
        "@echo off",
        "setlocal EnableExtensions",
        "title Indexa - Build Desktop App",
        'set "SCRIPT_PATH=%~f0"',
        f"powershell -NoProfile -ExecutionPolicy Bypass -EncodedCommand {BOOTSTRAP_B64}",
        "if errorlevel 1 (",
        "  echo.",
        "  echo Build failed.",
        '  if /i not "%~1"=="--no-pause" pause',
        "  exit /b 1",
        ")",
        'if /i not "%~1"=="--no-pause" pause',
        "exit /b 0",
        "REM ================== EMBEDDED PAYLOAD ==================",
        "#__PS_START__",
    ]
)

FIXED_ZIP_TIME = (2026, 1, 1, 0, 0, 0)


def wrap_b64(data: bytes, width: int = 76) -> str:
    encoded = base64.b64encode(data).decode("ascii")
    return "\n".join(encoded[i : i + width] for i in range(0, len(encoded), width))


def extract_section(text: str, name: str) -> str:
    start_tag = f"#__{name}_START__"
    end_tag = f"#__{name}_END__"
    s = text.find(start_tag)
    e = text.find(end_tag)
    if s < 0 or e <= s:
        raise AssertionError(f"Missing section {name}")
    return text[s + len(start_tag) : e]


ICON_SPECS = (
    (16,  1, 0,  2,  8, 1,  3, 11,  8, 1, 13),
    (24,  1, 0,  4, 10, 2,  5, 16, 12, 1, 19),
    (32,  1, 0,  4, 12, 2,  6, 22, 16, 2, 26),
    (48,  1, 1,  6, 18, 3,  9, 34, 24, 2, 39),
    (64,  2, 1,  8, 24, 4, 12, 46, 32, 3, 52),
    (128, 2, 3, 14, 46, 6, 25, 97, 62, 5, 105),
    (256, 4, 6, 28, 92, 12, 51, 195, 124, 10, 210),
)


def _render_icon_frame(convert_bin: str, spec: tuple[int, ...], out_path: Path) -> None:
    size, border, inset, stem_w, serif_w, serif_h, top_y, bot_y, bar_w, bar_h, bar_y = spec
    cx = size // 2
    stem_x0 = cx - stem_w // 2
    stem_x1 = stem_x0 + stem_w - 1
    serif_x0 = cx - serif_w // 2
    serif_x1 = serif_x0 + serif_w - 1
    bar_x0 = cx - bar_w // 2
    bar_x1 = bar_x0 + bar_w - 1
    b_outer = inset + border // 2 if border > 1 else inset
    b_far = size - 1 - b_outer
    bar_y1 = bar_y + bar_h - 1

    if size >= 128:
        font_size = round(216 * (size / 256))
        glyph_h = bot_y - top_y
        cmd = [
            convert_bin, "-size", f"{size}x{size}", "xc:#000000",
            "-fill", "none", "-stroke", "#2E2E2E", "-strokewidth", str(border),
            "-draw", f"rectangle {b_outer},{b_outer} {b_far},{b_far}",
            "-stroke", "none", "-fill", "#FFFFFF",
            "-draw", f"rectangle {bar_x0},{bar_y} {bar_x1},{bar_y1}",
            "(", "-size", f"{size*2}x{size*2}", "xc:none", "-fill", "#FFFFFF",
            "-font", "Liberation-Serif", "-pointsize", str(font_size * 2),
            "-gravity", "Center", "-annotate", "+0+0", "I",
            "-trim", "+repage", "-filter", "LanczosSharp", "-resize", f"x{glyph_h}",
            "-level", "15%,85%", ")",
            "-gravity", "North", "-geometry", f"+0+{top_y}", "-composite",
            "-strip", f"PNG32:{out_path}",
        ]
    else:
        top_serif_y1 = top_y + serif_h - 1
        bot_serif_y0 = bot_y - serif_h + 1
        cmd = [
            convert_bin, "-size", f"{size}x{size}", "xc:#000000",
            "+antialias",
            "-fill", "none", "-stroke", "#2E2E2E", "-strokewidth", str(border),
            "-draw", f"rectangle {b_outer},{b_outer} {b_far},{b_far}",
            "-stroke", "none", "-fill", "#FFFFFF",
            "-draw", f"rectangle {serif_x0},{top_y} {serif_x1},{top_serif_y1}",
            "-draw", f"rectangle {stem_x0},{top_y} {stem_x1},{bot_y}",
            "-draw", f"rectangle {serif_x0},{bot_serif_y0} {serif_x1},{bot_y}",
            "-draw", f"rectangle {bar_x0},{bar_y} {bar_x1},{bar_y1}",
            "-strip", f"PNG32:{out_path}",
        ]
    subprocess.run(cmd, check=True)


def _pack_png_ico(frames: list[tuple[int, bytes]]) -> bytes:
    import struct
    header = struct.pack("<HHH", 0, 1, len(frames))
    offset = 6 + 16 * len(frames)
    entries: list[bytes] = []
    blobs: list[bytes] = []
    for size, data in frames:
        dim = 0 if size >= 256 else size
        entries.append(struct.pack("<BBBBHHII", dim, dim, 0, 0, 1, 32, len(data), offset))
        blobs.append(data)
        offset += len(data)
    return header + b"".join(entries) + b"".join(blobs)


def ensure_icons() -> bytes:
    """Ensure favicon.svg, icon-256.png, and crisp 7-frame favicon.ico exist."""
    SVG_PATH.parent.mkdir(parents=True, exist_ok=True)
    if not SVG_PATH.is_file():
        SVG_PATH.write_text(
            '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 256 256">\n'
            '  <rect width="256" height="256" fill="#000000" />\n'
            '  <rect x="6" y="6" width="244" height="244" fill="none" stroke="#2E2E2E" stroke-width="4" />\n'
            '  <text x="128" y="196" text-anchor="middle" font-family="Times New Roman, Times, Georgia, serif" font-size="216" fill="#FFFFFF">I</text>\n'
            '  <rect x="66" y="210" width="124" height="10" fill="#FFFFFF" />\n'
            '</svg>\n',
            encoding="utf-8",
        )
    if not PNG_PATH.is_file() or not ICO_PATH.is_file():
        convert_bin = shutil.which("convert") or shutil.which("magick")
        if not convert_bin:
            raise FileNotFoundError(f"Missing icon files ({PNG_PATH}, {ICO_PATH}) and ImageMagick not found.")
        frames: list[tuple[int, bytes]] = []
        with tempfile.TemporaryDirectory(prefix="indexa-ico-") as td:
            for spec in ICON_SPECS:
                fp = Path(td) / f"icon-{spec[0]}.png"
                _render_icon_frame(convert_bin, spec, fp)
                blob = fp.read_bytes()
                frames.append((spec[0], blob))
                if spec[0] == 256 and not PNG_PATH.is_file():
                    PNG_PATH.write_bytes(blob)
        if not ICO_PATH.is_file():
            ICO_PATH.write_bytes(_pack_png_ico(frames))
    data = ICO_PATH.read_bytes()
    if data[:4] != b"\x00\x00\x01\x00":
        raise ValueError(f"Invalid ICO header in {ICO_PATH}")
    return data


def build_desktop_bundle_zip() -> bytes:
    env = os.environ.copy()
    env["VITE_INDEXA_DESKTOP"] = "1"
    env["VITE_BASE_PATH"] = "./"
    vite_bin = ROOT / "node_modules" / ".bin" / ("vite.cmd" if os.name == "nt" else "vite")
    with tempfile.TemporaryDirectory(prefix="indexa-vite-") as tmp_dir:
        out_dir = Path(tmp_dir)
        cmd = [str(vite_bin), "build", "--outDir", str(out_dir), "--emptyOutDir"]
        if not vite_bin.exists():
            cmd = ["npx", "vite", "build", "--outDir", str(out_dir), "--emptyOutDir"]
        res = subprocess.run(cmd, cwd=ROOT, env=env, capture_output=True, text=True)
        if res.returncode != 0:
            sys.stderr.write(res.stdout)
            sys.stderr.write(res.stderr)
            raise RuntimeError(f"Desktop Vite build failed with exit code {res.returncode}")

        files = sorted(
            p
            for p in out_dir.rglob("*")
            if p.is_file()
            and "assets/aistudio/" not in p.relative_to(out_dir).as_posix()
            and not p.relative_to(out_dir).as_posix().endswith(".bat")
        )
        if not any(p.relative_to(out_dir).as_posix() == "index.html" for p in files):
            raise RuntimeError("Desktop Vite build did not produce index.html")

        buf = io.BytesIO()
        with zipfile.ZipFile(buf, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=9) as zf:
            for file_path in files:
                rel = file_path.relative_to(out_dir).as_posix()
                info = zipfile.ZipInfo(rel, date_time=FIXED_ZIP_TIME)
                info.compress_type = zipfile.ZIP_DEFLATED
                info.external_attr = 0o644 << 16
                zf.writestr(info, file_path.read_bytes())
        return buf.getvalue()


def build_payload() -> tuple[bytes, str, bytes, bytes]:
    ico_bytes = ensure_icons()
    ps = PS_PATH.read_text(encoding="utf-8").replace("\r\n", "\n").strip()
    cs_bytes = CS_PATH.read_bytes().replace(b"\r\n", b"\n")
    app_zip = build_desktop_bundle_zip()
    body = "\n".join(
        [
            ps,
            "#__PS_END__",
            "#__CS_B64_START__",
            wrap_b64(cs_bytes),
            "#__CS_B64_END__",
            "#__APP_ZIP_B64_START__",
            wrap_b64(app_zip),
            "#__APP_ZIP_B64_END__",
            "#__ICO_B64_START__",
            wrap_b64(ico_bytes),
            "#__ICO_B64_END__",
        ]
    )
    blob = f"{BAT_HEADER}\r\n{body.replace(chr(10), chr(13) + chr(10))}\r\n".encode("utf-8")
    return blob, ps, cs_bytes, ico_bytes


def verify_blob(blob: bytes, expected_ps: str, expected_cs: bytes, expected_ico: bytes) -> None:
    if b"\r\n" not in blob:
        raise AssertionError("Generated .bat is missing CRLF line endings")
    stripped = blob.replace(b"\r\n", b"")
    if b"\n" in stripped or b"\r" in stripped:
        raise AssertionError("Generated .bat contains non-CRLF line endings")
    text = blob.decode("utf-8").replace("\r\n", "\n")
    if extract_section(text, "PS").strip() != expected_ps:
        raise AssertionError("Embedded PowerShell builder mismatch")
    if base64.b64decode("".join(extract_section(text, "CS_B64").split())) != expected_cs:
        raise AssertionError("Embedded IndexaDesktop.cs mismatch")
    embedded_zip = base64.b64decode("".join(extract_section(text, "APP_ZIP_B64").split()))
    with zipfile.ZipFile(io.BytesIO(embedded_zip), "r") as zf:
        names = set(zf.namelist())
        if "index.html" not in names:
            raise AssertionError("Embedded app.zip missing index.html")
        if any("aistudio/" in n for n in names):
            raise AssertionError("Embedded app.zip unexpectedly contains aistudio assets")
    if base64.b64decode("".join(extract_section(text, "ICO_B64").split())) != expected_ico:
        raise AssertionError("Embedded indexa.ico does not match public/favicon.ico")


def main() -> int:
    parser = argparse.ArgumentParser(description="Build and sync self-contained Indexa.exe .bat builder.")
    parser.add_argument("--check", action="store_true", help="Verify generated launchers match source files.")
    args = parser.parse_args()

    if args.check:
        expected_ico = ensure_icons()
        expected_ps = PS_PATH.read_text(encoding="utf-8").replace("\r\n", "\n").strip()
        expected_cs = CS_PATH.read_bytes().replace(b"\r\n", b"\n")
        blobs: list[bytes] = []
        for target in TARGETS:
            if not target.is_file():
                print(f"MISSING: {target.relative_to(ROOT)}", file=sys.stderr)
                return 1
            data = target.read_bytes()
            verify_blob(data, expected_ps, expected_cs, expected_ico)
            blobs.append(data)
        if blobs[0] != blobs[1]:
            print("OUT OF SYNC: root and public build_indexa.bat differ", file=sys.stderr)
            return 1
        print(f"OK: build_indexa.bat synced and verified ({len(blobs[0])} bytes).")
        return 0

    payload, expected_ps, expected_cs, expected_ico = build_payload()
    verify_blob(payload, expected_ps, expected_cs, expected_ico)
    for target in TARGETS:
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(payload)
    print(f"Synced build_indexa.bat and public/build_indexa.bat ({len(payload)} bytes, verified).")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
