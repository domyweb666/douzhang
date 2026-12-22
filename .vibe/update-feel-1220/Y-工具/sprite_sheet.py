"""把 ios-native/Douzhang/UI/PixelArt*.swift 裡的像素圖畫成一張總覽 PNG，本機就能看（不用等 CI）。

用法（在 worktree 根目錄）：
    python .vibe/update-feel-1220/Y-工具/sprite_sheet.py 輸出.png [--dark] [--only 檔名片段] [--zoom 8]

順便檢查：每行一樣寬、字都在色盤裡。有問題印出來，結束碼 1。
"""

import re
import sys
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[3] / "ios-native" / "Douzhang"
SPRITE = re.compile(r"static let (\w+) = PixelSprite\(\[(.*?)\]\)", re.S)
ROW = re.compile(r'"([^"\n]*)"')
INK = re.compile(r'"(.)": TintPair\(0x([0-9A-Fa-f]{6}), 0x([0-9A-Fa-f]{6})\)')


def palette(dark):
    text = (ROOT / "Design" / "TokensTribeArt.swift").read_text(encoding="utf-8")
    inks = {}
    for key, light, deep in INK.findall(text):
        value = deep if dark else light
        inks[key] = tuple(int(value[i : i + 2], 16) for i in (0, 2, 4))
    return inks


def sprites(only):
    found = []
    for path in sorted((ROOT / "UI").glob("PixelArt*.swift")):
        if only and only not in path.name:
            continue
        for name, body in SPRITE.findall(path.read_text(encoding="utf-8")):
            found.append((path.stem.replace("PixelArt", ""), name, ROW.findall(body)))
    return found


def main():
    args = sys.argv[1:]
    if not args:
        print(__doc__)
        return 2
    dark = "--dark" in args
    only = args[args.index("--only") + 1] if "--only" in args else None
    zoom = int(args[args.index("--zoom") + 1]) if "--zoom" in args else 8
    inks = palette(dark)
    items = sprites(only)
    bad = []
    for group, name, rows in items:
        widths = {len(row) for row in rows}
        if len(widths) > 1:
            bad.append(f"{group}.{name}: 每行不一樣寬 {sorted(widths)}")
        unknown = {ch for row in rows for ch in row if ch != "." and ch not in inks}
        if unknown:
            bad.append(f"{group}.{name}: 色盤沒有 {sorted(unknown)}")

    cell_w, cell_h, per_row = 28 * zoom // 2, 26 * zoom, 8
    cell_w = max(cell_w, 22 * zoom)
    lines = (len(items) + per_row - 1) // per_row
    back = (60, 74, 52) if dark else (201, 168, 119)
    sheet = Image.new("RGB", (cell_w * per_row, cell_h * max(1, lines)), back)
    draw = ImageDraw.Draw(sheet)
    for index, (group, name, rows) in enumerate(items):
        left = (index % per_row) * cell_w + zoom
        foot = (index // per_row + 1) * cell_h - 3 * zoom
        top = foot - len(rows) * zoom
        for y, row in enumerate(rows):
            for x, key in enumerate(row):
                if key in inks:
                    box = [left + x * zoom, top + y * zoom, left + (x + 1) * zoom - 1, top + (y + 1) * zoom - 1]
                    draw.rectangle(box, fill=inks[key])
        width = max((len(row) for row in rows), default=0)
        label = f"{group}.{name} {width}x{len(rows)}"
        draw.text((left, foot + zoom // 2), label, fill=(255, 255, 255) if dark else (40, 30, 30))
    sheet.save(args[0])
    print(f"{len(items)} 張 → {args[0]}")
    for line in bad:
        print("壞：", line)
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
