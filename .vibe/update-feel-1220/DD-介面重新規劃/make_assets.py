"""把專注部落的像素圖轉成設計稿要用的素材（只讀 repo，寫到 scratchpad）。

用法：python make_assets.py <worktree 根目錄> <輸出資料夾>

12-24 第二輪加的：深色那一組（d- 開頭、field-idle-dark）、工地（蓋到一半的水井）、選地模式（金色的＋）。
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
INKS_DARK = sheet.palette(True)
ART = {}
for _, name, rows in sheet.sprites(None):
    ART.setdefault(name, rows)

# 農耕時代的地（TokensTribeLooks）：淺色、深色各一組。小點、＋、還沒開墾的那塊是照程式的淡度先混好的顏色
LAND = {
    False: {"grass": (0x9C, 0xC8, 0x73), "speck": (0x8B, 0xBA, 0x66), "plus": (0x7C, 0xAA, 0x5B), "locked": (0x93, 0xBB, 0x6D)},
    True: {"grass": (0x3E, 0x5A, 0x34), "speck": (0x34, 0x4E, 0x2C), "plus": (0x70, 0x82, 0x62), "locked": (0x4C, 0x65, 0x41)},
}
GOLD = (0xFF, 0xD9, 0x5A)
GHOST = (0x8E, 0x8E, 0x93)
GHOST_PART = 0.35


def stamp(image, name, left, foot, inks=INKS, share=1.0, under=None):
    """share 小於 1：下面那幾成照顏色畫，上面還沒蓋的畫成淡灰（under 是底色；沒給就用半透明）。"""
    rows = ART[name]
    top = foot - len(rows)
    built_from = len(rows) - round(len(rows) * share)
    for y, row in enumerate(rows):
        for x, key in enumerate(row):
            if key not in inks or not (0 <= left + x < image.width and 0 <= top + y < image.height):
                continue
            if y >= built_from:
                image.putpixel((left + x, top + y), inks[key] + (255,))
            elif under is None:
                image.putpixel((left + x, top + y), GHOST + (round(255 * GHOST_PART),))
            else:
                mixed = tuple(round(GHOST[i] * GHOST_PART + under[i] * (1 - GHOST_PART)) for i in range(3))
                image.putpixel((left + x, top + y), mixed + (255,))


def single(name, dark=False, share=1.0, filename=None):
    rows = ART[name]
    image = Image.new("RGBA", (len(rows[0]), len(rows)), (0, 0, 0, 0))
    stamp(image, name, 0, len(rows), INKS_DARK if dark else INKS, share)
    image.save(OUT / (filename or f"{'d' if dark else 's'}-{name}.png"))


def field(filename, width, folk, dark=False, site=None, gold=False):
    """site：{(排, 欄): (圖, 蓋到幾成)}，疊在原本的擺法上。gold：空地的＋變金色（選地模式）。"""
    horizon, pitch, cell, rows_open = 16, 15, 19, 3
    height = 108
    inks = INKS_DARK if dark else INKS
    land = LAND[dark]
    image = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    for y in range(horizon, height):
        for x in range(width):
            image.putpixel((x, y), land["grass"] + (255,))
    rng = random.Random(7)
    for _ in range(width // 2):
        x, y = rng.randrange(1, width - 3), rng.randrange(horizon + 3, height - 2)
        for dx in range(2):
            image.putpixel((x + dx, y), land["speck"] + (255,))
    for col in range(0, width, 8):
        stamp(image, "fence", col, horizon + 2, inks)
    for part in (0.1, 0.48, 0.86):
        stamp(image, "tree", round((width - 14) * part), horizon + 2, inks)
    margin = (width - cell * 6) // 2
    start = horizon + 8
    plan = {
        (0, 0): "axe", (0, 1): "kiln", (0, 2): "chatter",
        (1, 0): "wheat", (1, 1): "field", (1, 3): "knocker",
        (2, 0): "mural", (2, 2): "totem", (2, 4): "woodpile",
    }
    site = site or {}
    for row in range(4):
        foot = start + pitch * (row + 1) - 2
        for col in range(6):
            left = margin + cell * col
            if row >= rows_open:
                for y in range(foot - 13, foot):
                    for x in range(left + 2, left + cell - 2):
                        image.putpixel((x, y), land["locked"] + (255,))
                continue
            if (row, col) in site:
                name, share = site[(row, col)]
                stamp(image, name, left + (cell - len(ART[name][0])) // 2, foot, inks, share, land["grass"])
                continue
            name = plan.get((row, col))
            if name:
                stamp(image, name, left + (cell - len(ART[name][0])) // 2, foot, inks)
            else:
                cx, cy = left + cell // 2, foot - 6
                for d in (-1, 0, 1):
                    image.putpixel((cx + d, cy), (GOLD if gold else land["plus"]) + (255,))
                    image.putpixel((cx, cy + d), (GOLD if gold else land["plus"]) + (255,))
    foot = start + pitch * 4 + 13
    stamp(image, "campfire", width // 2 - 6, foot, inks)
    for name, part in folk:
        stamp(image, name, round((width - 8) * part), foot, inks)
    stamp(image, "wheat", width - 20, foot, inks)
    image.save(OUT / filename)
    print(filename, "margin", margin, "start", start, "pitch", pitch, "cell", cell)


for name in [
    "sun", "cloud", "campfire", "villager", "farmer", "field", "well", "barn", "mill", "market",
    "wheat", "rock", "mural", "totem", "woodpile", "pot", "tent", "axe", "kiln", "sunstone",
    "range", "hut", "chatter", "knocker", "villagerRaise",
    "knots", "abacus", "stable", "longhouse",
]:
    single(name)
for name in ["sun", "cloud", "field", "well", "barn", "wheat", "rock", "totem", "woodpile"]:
    single(name, dark=True)
single("well", share=0.25, filename="s-well-site.png")

FOLK = [("villager", 0.34), ("farmer", 0.6), ("villager", 0.74)]
field("field-idle.png", 130, FOLK)
field("field-cheer.png", 130, [("villagerRaise", 0.34), ("farmerRaise", 0.6), ("villagerRaise", 0.74)])
field("field-window.png", 118, FOLK)
field("field-idle-dark.png", 130, FOLK, dark=True)
field("field-site.png", 130, FOLK, site={(1, 2): ("well", 0.25)})
field("field-plant.png", 130, FOLK, gold=True)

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
