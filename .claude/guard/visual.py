"""Design-to-device visual gate. Standard library only (no pip install)."""
from __future__ import annotations

import hashlib
import json
import re
import shutil
import struct
import subprocess
import tempfile
import zlib
from datetime import datetime, timezone
from pathlib import Path

from rules import GENERATED, ROOT, strip_comments

CHECKS = ROOT / ".claude/guard/visual"
VERIFIED = ROOT / ".claude/guard/verified.json"
CONFIG = ROOT / ".claude/guard/config.json"


# ---------------------------------------------------------------- which files
def is_ui(path: str, src: str) -> bool:
    if path.startswith(("lib/src/core/widgets/", "lib/src/config/themes/")):
        return True
    if not path.startswith("lib/src/features/") or "/presentation/" not in path:
        return False
    if "/view/" in path or "/widgets/" in path:
        return True
    return bool(re.search(r"extends\s+(?:StatelessWidget|StatefulWidget|State<|CustomPainter)", src))


def fingerprint(path: str) -> str:
    """Ignores comments and whitespace so formatting does not reopen a check."""
    code = strip_comments((ROOT / path).read_text(encoding="utf-8"))
    return hashlib.sha256(re.sub(r"\s+", "", code).replace(",)", ")").encode()).hexdigest()[:16]


def ui_files() -> list:
    out = []
    for f in sorted((ROOT / "lib").rglob("*.dart")):
        path = f.relative_to(ROOT).as_posix()
        if not path.endswith(GENERATED) and is_ui(path, f.read_text(encoding="utf-8")):
            out.append(path)
    return out


def load_verified() -> dict:
    return json.loads(VERIFIED.read_text()) if VERIFIED.exists() else {}


def save_verified(data: dict) -> None:
    VERIFIED.parent.mkdir(parents=True, exist_ok=True)
    VERIFIED.write_text(json.dumps(data, indent=2, sort_keys=True) + "\n")


def unverified() -> list:
    verified = load_verified()
    return [p for p in ui_files() if verified.get(p, {}).get("hash") != fingerprint(p)]


def accept(paths, source: str) -> None:
    data = load_verified()
    for path in paths:
        data[path] = {"hash": fingerprint(path), "by": source}
    save_verified(data)


# ------------------------------------------------------------------------ png
def read_png(file: Path):
    """Returns (width, height, bytearray RGB); alpha is flattened on white."""
    raw = file.read_bytes()
    if raw[:8] != b"\x89PNG\r\n\x1a\n":
        raise ValueError(f"{file} is not a PNG")
    pos, idat, palette, header = 8, [], b"", None
    while pos < len(raw):
        size, kind = struct.unpack(">I4s", raw[pos:pos + 8])
        body = raw[pos + 8:pos + 8 + size]
        if kind == b"IHDR":
            header = struct.unpack(">IIBBBBB", body)
        elif kind == b"PLTE":
            palette = body
        elif kind == b"IDAT":
            idat.append(body)
        pos += size + 12
    width, height, depth, color, _, _, interlace = header
    if interlace or depth not in (8, 16):
        raise ValueError(f"{file}: export a non-interlaced 8 or 16 bit PNG")
    channels = {0: 1, 2: 3, 3: 1, 4: 2, 6: 4}[color]
    bpp = channels * depth // 8
    stride = width * bpp
    data = zlib.decompress(b"".join(idat))
    out, prev, i = bytearray(width * height * 3), bytearray(stride), 0
    for y in range(height):
        mode, row = data[i], bytearray(data[i + 1:i + 1 + stride])
        i += stride + 1
        if mode == 1:
            for x in range(bpp, stride):
                row[x] = (row[x] + row[x - bpp]) & 255
        elif mode == 2:
            row = bytearray((a + b) & 255 for a, b in zip(row, prev))
        elif mode == 3:
            for x in range(stride):
                left = row[x - bpp] if x >= bpp else 0
                row[x] = (row[x] + (left + prev[x]) // 2) & 255
        elif mode == 4:
            for x in range(stride):
                a = row[x - bpp] if x >= bpp else 0
                b = prev[x]
                c = prev[x - bpp] if x >= bpp else 0
                p = a + b - c
                pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
                row[x] = (row[x] + (a if pa <= pb and pa <= pc else b if pb <= pc else c)) & 255
        prev = row
        step = depth // 8
        o = y * width * 3
        if color in (2, 6):
            for k in range(3):
                out[o + k:o + width * 3:3] = row[k * step::bpp]
            if color == 6:
                alpha = row[3 * step::bpp]
                for x, a in enumerate(alpha):
                    if a != 255:
                        for k in range(3):
                            j = o + x * 3 + k
                            out[j] = (out[j] * a + 255 * (255 - a)) // 255
        else:
            for x in range(width):
                v = row[x * bpp]
                rgb = palette[v * 3:v * 3 + 3] if color == 3 else (v, v, v)
                out[o + x * 3:o + x * 3 + 3] = bytes(rgb)
    return width, height, out


def write_png(file: Path, width: int, height: int, rgb) -> None:
    def chunk(kind, body):
        return struct.pack(">I", len(body)) + kind + body + struct.pack(">I", zlib.crc32(kind + body))

    rows = b"".join(b"\x00" + bytes(rgb[y * width * 3:(y + 1) * width * 3]) for y in range(height))
    file.write_bytes(b"\x89PNG\r\n\x1a\n"
                     + chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0))
                     + chunk(b"IDAT", zlib.compress(rows, 6)) + chunk(b"IEND", b""))


def resize(image, width: int, height: int):
    """Box-filter resample."""
    w, h, px = image
    if (w, h) == (width, height):
        return px
    xs = [(x * w // width, max(x * w // width + 1, (x + 1) * w // width)) for x in range(width)]
    out = bytearray(width * height * 3)
    o = 0
    for y in range(height):
        y0 = y * h // height
        y1 = max(y0 + 1, (y + 1) * h // height)
        for x0, x1 in xs:
            n = (x1 - x0) * (y1 - y0)
            for k in range(3):
                total = 0
                for yy in range(y0, y1):
                    start = (yy * w + x0) * 3 + k
                    total += sum(px[start:start + (x1 - x0) * 3:3])
                out[o] = total // n
                o += 1
    return out


# -------------------------------------------------------------------- capture
def capture(target: Path, device: str) -> str:
    """Screenshot of the running simulator or connected device."""
    errors = []
    if device in ("auto", "ios") and shutil.which("xcrun"):
        r = subprocess.run(["xcrun", "simctl", "io", "booted", "screenshot", str(target)],
                           capture_output=True, text=True)
        if r.returncode == 0:
            return "ios-simulator"
        errors.append(r.stderr.strip())
    if device in ("auto", "android") and shutil.which("adb"):
        r = subprocess.run(["adb", "exec-out", "screencap", "-p"], capture_output=True)
        if r.returncode == 0 and r.stdout.startswith(b"\x89PNG"):
            target.write_bytes(r.stdout)
            return "android"
        errors.append(r.stderr.decode(errors="replace").strip())
    if shutil.which("flutter"):
        r = subprocess.run(["flutter", "screenshot", "--out", str(target)], capture_output=True, text=True)
        if r.returncode == 0 and target.exists():
            return "flutter-screenshot"
        errors.append(r.stderr.strip())
    raise ValueError("No screenshot: boot a simulator or connect a device and run the app. " + " | ".join(errors))


# -------------------------------------------------------------------- compare
def compare(screen: str, design: Path, covers: list, actual: Path | None = None, device: str = "auto",
            ignore_top: float = 0.0, ignore_bottom: float = 0.0, masks=()) -> dict:
    cfg = json.loads(CONFIG.read_text())
    if not re.fullmatch(r"[a-z0-9_\-]+", screen):
        raise ValueError("--screen: lowercase letters, digits, _ or -")
    covers = [Path(c).as_posix() for c in covers]
    missing = [c for c in covers if not (ROOT / c).is_file()]
    if missing:
        raise ValueError(f"--covers: no such file: {', '.join(missing)}")
    folder = CHECKS / screen
    folder.mkdir(parents=True, exist_ok=True)
    if actual is None:
        with tempfile.TemporaryDirectory() as tmp:
            shot = Path(tmp) / "actual.png"
            source = capture(shot, device)
            shutil.copy(shot, folder / "actual.png")
    else:
        source = f"manual file {actual.name}"
        if actual.resolve() != (folder / "actual.png").resolve():
            shutil.copy(actual, folder / "actual.png")
    if design.resolve() != (folder / "design.png").resolve():
        shutil.copy(design, folder / "design.png")

    d, a = read_png(folder / "design.png"), read_png(folder / "actual.png")
    if d[:2] == a[:2] and d[2] == a[2]:
        raise ValueError("design and actual are pixel identical: the design must come from Figma, not the device")
    ratio_d, ratio_a = d[1] / d[0], a[1] / a[0]
    if abs(ratio_d - ratio_a) / ratio_d > cfg["aspect_tolerance"]:
        raise ValueError(f"aspect differs (design {d[0]}x{d[1]}, device {a[0]}x{a[1]}): "
                         "use a simulator that matches the design frame")
    width = cfg["compare_width"]
    height = round(width * ratio_d)
    dp, ap = resize(d, width, height), resize(a, width, height)

    boxes = [(0.0, 0.0, 1.0, ignore_top), (0.0, 1.0 - ignore_bottom, 1.0, ignore_bottom), *masks]
    masked = bytearray(width * height)
    for x, y, w, h in boxes:
        x0, x1 = max(0, int(x * width)), min(width, int((x + w) * width))
        for row in range(max(0, int(y * height)), min(height, int((y + h) * height))):
            if x1 > x0:
                masked[row * width + x0:row * width + x1] = b"\x01" * (x1 - x0)
    masked_share = sum(masked) / len(masked)
    if masked_share > cfg["max_masked"]:
        raise ValueError(f"masked {masked_share:.0%} of the screen (max {cfg['max_masked']:.0%})")

    cols, rows = cfg["grid"]
    cells, counts = [0] * (cols * rows), [0] * (cols * rows)
    diff = bytearray(width * height * 3)
    tol, bad, total = cfg["channel_tolerance"], 0, 0
    for y in range(height):
        for x in range(width):
            p = y * width + x
            j = p * 3
            if masked[p]:
                diff[j:j + 3] = b"\x80\x80\x80"
                continue
            cell = y * rows // height * cols + x * cols // width
            counts[cell] += 1
            total += 1
            if (abs(dp[j] - ap[j]) > tol or abs(dp[j + 1] - ap[j + 1]) > tol
                    or abs(dp[j + 2] - ap[j + 2]) > tol):
                bad += 1
                cells[cell] += 1
                diff[j:j + 3] = b"\xff\x00\x00"
            else:
                g = 170 + (dp[j] + dp[j + 1] + dp[j + 2]) // 9
                diff[j:j + 3] = bytes((g, g, g))
    write_png(folder / "diff.png", width, height, diff)
    gap, row3 = b"\xff\x00\xff" * 8, width * 3
    side = b"".join(dp[y * row3:(y + 1) * row3] + gap + ap[y * row3:(y + 1) * row3]
                    + gap + diff[y * row3:(y + 1) * row3] for y in range(height))
    write_png(folder / "side_by_side.png", width * 3 + 16, height, side)

    mismatch = bad / total
    worst = sorted(((cells[i] / counts[i], i) for i in range(len(cells)) if counts[i]), reverse=True)[:5]
    passed = mismatch <= cfg["max_mismatch"] and worst[0][0] <= cfg["max_cell_mismatch"]
    report = {
        "screen": screen, "passed": passed, "mismatch": round(mismatch, 4),
        "worst_regions": [{"left": f"{i % cols / cols:.0%}", "top": f"{i // cols / rows:.0%}",
                           "mismatch": round(v, 3)} for v, i in worst if v > 0],
        "screenshot_source": source, "ignored_top": ignore_top, "ignored_bottom": ignore_bottom,
        "masks": [list(m) for m in masks], "covers": covers,
        "checked_at": datetime.now(timezone.utc).isoformat(timespec="seconds"),
    }
    (folder / "report.json").write_text(json.dumps(report, indent=2) + "\n")
    if passed:
        accept(covers, f"visual:{screen}")
    return report
