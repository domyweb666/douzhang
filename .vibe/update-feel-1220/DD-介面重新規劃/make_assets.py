"""把專注部落的像素圖轉成設計稿要用的素材（只讀 repo，寫到 scratchpad）。

用法：python make_assets.py <worktree 根目錄> <輸出資料夾>
"""

import random
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(sys.argv[1])
OUT = Path(sys.argv[2])
OUT.mkdir(parents=True, exist_ok=True)
sys.path.insert(0, str(ROOT / ".vibe" / "update-feel-1220" / "Y-工具"))
import sprite_sheet as sheet  # noqa: E402

INKS = sheet.palette(False)
ART = {}
for _, name, rows in sheet.sprites(None):
    ART.setdefault(name, rows)

GRASS = (0x9C, 0xC8, 0x73)
SPECK = (0x8B, 0xBA, 0x66)
PLUS = (0x7C, 0xAA, 0x5B)
LOCKED = (0x93, 0xBB, 0x6D)


def stamp(image, name, left, foot):
    rows = ART[name]
    top = foot - len(rows)
    for y, row in enumerate(rows):
        for x, key in enumerate(row):
            if key in INKS and 0 <= left + x < image.width and 0 <= top + y < image.height:
                image.putpixel((left + x, top + y), INKS[key] + (255,))


def single(name):
    rows = ART[name]
    image = Image.new("RGBA", (len(rows[0]), len(rows)), (0, 0, 0, 0))
    stamp(image, name, 0, len(rows))
    image.save(OUT / f"s-{name}.png")


def field(filename, width, folk):
    horizon, pitch, cell, rows_open = 16, 15, 19, 3
    height = 108
    image = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    for y in range(horizon, height):
        for x in range(width):
            image.putpixel((x, y), GRASS + (255,))
    rng = random.Random(7)
    for _ in range(width // 2):
        x, y = rng.randrange(1, width - 3), rng.randrange(horizon + 3, height - 2)
        for dx in range(2):
            image.putpixel((x + dx, y), SPECK + (255,))
    for col in range(0, width, 8):
        stamp(image, "fence", col, horizon + 2)
    for part in (0.1, 0.48, 0.86):
        stamp(image, "tree", round((width - 14) * part), horizon + 2)
    margin = (width - cell * 6) // 2
    start = horizon + 8
    plan = {
        (0, 0): "axe", (0, 1): "kiln", (0, 2): "chatter",
        (1, 0): "wheat", (1, 1): "field", (1, 3): "knocker",
        (2, 0): "mural", (2, 2): "totem", (2, 4): "woodpile",
    }
    for row in range(4):
        foot = start + pitch * (row + 1) - 2
        for col in range(6):
            left = margin + cell * col
            if row >= rows_open:
                for y in range(foot - 13, foot):
                    for x in range(left + 2, left + cell - 2):
                        image.putpixel((x, y), LOCKED + (255,))
                continue
            name = plan.get((row, col))
            if name:
                stamp(image, name, left + (cell - len(ART[name][0])) // 2, foot)
            else:
                cx, cy = left + cell // 2, foot - 6
                for d in (-1, 0, 1):
                    image.putpixel((cx + d, cy), PLUS + (255,))
                    image.putpixel((cx, cy + d), PLUS + (255,))
    foot = start + pitch * 4 + 13
    stamp(image, "campfire", width // 2 - 6, foot)
    for name, part in folk:
        stamp(image, name, round((width - 8) * part), foot)
    stamp(image, "wheat", width - 20, foot)
    image.save(OUT / filename)
    print(filename, "margin", margin, "start", start, "pitch", pitch, "cell", cell)


for name in [
    "sun", "cloud", "campfire", "villager", "farmer", "field", "well", "barn", "mill", "market",
    "wheat", "rock", "mural", "totem", "woodpile", "pot", "tent", "axe", "kiln", "sunstone",
    "range", "hut", "chatter", "knocker", "villagerRaise",
]:
    single(name)

field("field-idle.png", 130, [("villager", 0.34), ("farmer", 0.6), ("villager", 0.74)])
field("field-cheer.png", 130, [("villagerRaise", 0.34), ("farmerRaise", 0.6), ("villagerRaise", 0.74)])
field("field-window.png", 118, [("villager", 0.34), ("farmer", 0.6), ("villager", 0.74)])

SHOTS = {
    "now-home.jpg": ".aso/截圖/raw/35-tribe-built.png",
    "now-focus.jpg": ".aso/截圖/raw/48-focus-dawn.png",
    "now-menu.jpg": ".aso/截圖/raw/40-tribe-menu.png",
    "now-settings.jpg": ".vibe/update-feel-1220/screens/12-settings.png",
}
for target, source in SHOTS.items():
    shot = Image.open(ROOT / source).convert("RGB")
    shot = shot.resize((780, round(shot.height * 780 / shot.width)), Image.LANCZOS)
    shot.save(OUT / target, quality=86)
    print(target, shot.size)
