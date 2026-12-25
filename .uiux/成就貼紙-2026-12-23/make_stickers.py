#!/usr/bin/env python3
"""成就貼紙第二版：17 張都用部落的像素圖拼，程式畫的，沒有生圖。

用法（在 repo 根目錄跑，要 Pillow）：
    python .uiux/成就貼紙-2026-12-23/make_stickers.py [總覽圖路徑]

圖從 ios-native/Douzhang/UI/PixelArt*.swift 直接讀，色碼讀 TokensTribeArt.swift，
外面描兩格白邊，存成 480×480 蓋掉 Assets.xcassets/Stickers/<成就代號>。
"""
import glob
import os
import re
import sys

from PIL import Image

APP = "ios-native/Douzhang"
OUT = f"{APP}/Assets.xcassets/Stickers"
SIDE = 480
EDGE = 2

RED, YELLOW, ORANGE, GREEN, PINK = "F04438", "FFC928", "F28B45", "83B95A", "E99BC0"


def read(path):
    with open(path, encoding="utf-8") as file:
        return file.read()


def rgb(code):
    return tuple(int(code[i:i + 2], 16) for i in (0, 2, 4))


PALETTE = {
    key: rgb(light)
    for key, light in re.findall(r'"(.)": TintPair\(0x(\w+),', read(f"{APP}/Design/TokensTribeArt.swift"))
}
SPRITES = {}
for name in glob.glob(f"{APP}/UI/PixelArt*.swift"):
    part = os.path.basename(name)[:-6].replace("PixelArt", "")
    for found in re.finditer(r"static let (\w+) = PixelSprite\(\[(.*?)\]\)", read(name), re.S):
        SPRITES[f"{part}.{found[1]}"] = re.findall(r'"([^"]*)"', found[2])

# 部落沒有的五樣：草鞋、月曆、沙漏、寫著 100 的路牌、分成四份的輪子（後兩樣 12-25 取代旗子）
SPRITES["sandal"] = [
    "..kkkk..", ".kyyyyk.", "kyyYyyyk", "kyrkkryk", "kyrYYryk", "kyyrryyk", "kYyrryYk", ".kyyyyk.",
    ".kYyyYk.", ".kyyyyk.", "kyyYyyyk", "krrrrrrk", "kyyYyyyk", "kYyyyyYk", ".kYYYYk.", "..kkkk..",
]
SPRITES["calendar"] = [
    "...kk......kk...", "...kGk....kGk...", ".kkkGkkkkkkGkkk.", "krrrrrrrrrrrrrrk", "krrrrrrrrrrrrrrk",
    "kRRRRRRRRRRRRRRk", "kwwwwwwwwwwwwwwk", "kwoowoowoowLLwwk", "kwoowoowoowLLwwk", "kwwwwwwwwwwwwwwk",
    "kwoowLLwoowoowwk", "kwoowLLwoowoowwk", "kwwwwwwwwwwwwwwk", "kwLLwoowLLwoowwk", "kwLLwoowLLwoowwk",
    "kaaaaaaaaaaaaaak", ".kkkkkkkkkkkkkk.",
]
SPRITES["hourglass"] = [
    "kkkkkkkkkkkk", "kbbbbbbbbbBk", "kkkkkkkkkkkk", ".kwqqqqqqqk.", ".kwqqqqqqqk.", ".kwyyyyyyYk.",
    "..kyyyyyYk..", "...kyyyYk...", "....kyYk....", "....kqyk....", "...kwqyqk...", "..kwqqyqqk..",
    ".kwqqyyqqqk.", ".kwqyyyyYqk.", ".kwyyyyyyYk.", "kkkkkkkkkkkk", "kbbbbbbbbbBk", "kkkkkkkkkkkk",
]

SPRITES["signpost"] = [
    ".........kkk..........",
    ".........kbBk.........",
    "kkkkkkkkkkkkkkkkkk....",
    "kmmmmmmmmmmmmmmmmmk...",
    "kyyyykyykkkykkkyyymk..",
    "kyyykkyykykykykyyyymk.",
    "kyyyykyykykykykyyyyymk",
    "kyyyykyykykykykyyyyyYk",
    "kyyyykyykykykykyyyyYk.",
    "kyyykkkykkkykkkyyyYk..",
    "kYYYYYYYYYYYYYYYYYk...",
    "kkkkkkkkkkkkkkkkkk....",
    ".........kbBk.........",
    ".........kbBk.........",
    ".........kbBk.........",
    "...l.....kbBk....l....",
    "..lLl..kkkbBkkk.lLl...",
    "..LLLlkgagbBgGGkLLL...",
    ".lllllkggGgGgGGkllll..",
    ".LLLLLLkkkkkkkkLLLLL..",
]


def quarter_wheel():
    """一輪＝四趟：圓輪子分成四塊顏色，中間木頭的十字與輪軸。色塊的字 1–4 在 cells 裡換成標籤色"""
    size, middle = 21, 10
    rows = []
    for y in range(size):
        line = ""
        for x in range(size):
            dx, dy = x - middle, y - middle
            far = dx * dx + dy * dy
            if far > 108:
                line += "."
            elif far > 88:
                line += "k"
            elif far > 58:
                line += "b" if dx + dy < 4 else "B"
            elif far > 46:
                line += "k"
            elif far <= 5:
                line += "f" if far <= 1 else "k"
            elif abs(dx) == 1 or abs(dy) == 1:
                line += "k"
            elif dx == 0 or dy == 0:
                line += "b"
            else:
                line += "1234"[(dx > 0) + 2 * (dy > 0)]
        rows.append(line)
    return rows


SPRITES["wheel4"] = quarter_wheel()
QUARTERS = {"1": RED, "2": YELLOW, "3": GREEN, "4": PINK}

# 每張：（哪張圖, 往右幾格, 往下幾格, 標籤色）由後往前疊
STICKERS = {
    "beans1": [("Scenery.campfire", 0, 0, RED)],
    "beans10": [("sandal", 0, 0, RED), ("sandal", 9, 2, RED)],
    "beans50": [("Places.river", 0, 0, RED)],
    "beans100": [("signpost", 0, 1, RED), ("Smalls.spark", 14, 14, RED), ("Smalls.spark", 19, 0, RED)],
    "beans300": [
        ("Nameless.hut", 0, 0, RED), ("Nameless.hut", 15, 0, GREEN), ("Spirits.villager", 1, 9, RED),
        ("Spirits.farmer", 11, 10, RED), ("Folk.smith", 21, 9, RED),
    ],
    "days10": [("calendar", 0, 0, RED)],
    "day4": [("wheel4", 0, 0, RED)],
    "day8": [("Scenery.sun", 9, 0, RED), ("Earth.barn", 0, 5, RED)],
    "long50": [("SceneryMore.pine", 0, 0, RED), ("Spirits.villager", 9, 5, RED), ("Keeps.cane", 16, 3, RED)],
    "flow": [("SceneryMore.anvilAlt", 0, 0, RED)],
    "minutes1000": [("hourglass", 0, 0, RED)],
    "minutes6000": [("Places.mountain", 0, 10, RED), ("Poses.villagerRaise", 3, 0, RED)],
    "clue": [("Wisdom.tablet", 0, 0, RED)],
    "thought": [("Spirits.chatter", 0, 0, RED)],
    "ping": [("Spirits.knocker", 0, 0, RED)],
    "tags3": [("Smalls.pot", 6, 0, YELLOW), ("Smalls.pot", 0, 9, RED), ("Smalls.pot", 12, 9, GREEN)],
    "done": [("Strength.range", 0, 0, RED)],
}


def shade(color):
    ink = PALETTE["k"]
    return tuple(round(ink[i] + (color[i] - ink[i]) * 0.72) for i in range(3))


def cells(parts):
    grid = {}
    for name, left, top, tag in parts:
        colors = {**PALETTE, "T": rgb(tag), "t": shade(rgb(tag))}
        colors.update({key: rgb(code) for key, code in QUARTERS.items()})
        for row, line in enumerate(SPRITES[name]):
            for col, key in enumerate(line):
                if key != ".":
                    grid[(left + col, top + row)] = colors[key]
    return grid


def outlined(grid):
    """外面描白邊；被圍住的小洞也補白，剪影才是一整塊"""
    reach = range(-EDGE, EDGE + 1)
    around = [(x, y) for x in reach for y in reach if abs(x) + abs(y) <= EDGE + 1]
    white = {(x + dx, y + dy) for x, y in grid for dx, dy in around}
    xs, ys = [x for x, _ in white], [y for _, y in white]
    left, right, top, bottom = min(xs) - 1, max(xs) + 1, min(ys) - 1, max(ys) + 1
    outside, queue = {(left, top)}, [(left, top)]
    while queue:
        x, y = queue.pop()
        for spot in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            inside = left <= spot[0] <= right and top <= spot[1] <= bottom
            if inside and spot not in outside and spot not in white:
                outside.add(spot)
                queue.append(spot)
    full = {
        (x, y): (255, 255, 255)
        for x in range(left, right + 1) for y in range(top, bottom + 1) if (x, y) not in outside
    }
    return {**full, **grid}


def draw(parts):
    grid = outlined(cells(parts))
    xs, ys = [x for x, _ in grid], [y for _, y in grid]
    wide, tall = max(xs) - min(xs) + 1, max(ys) - min(ys) + 1
    unit = (SIDE - 16) // max(wide, tall)
    image = Image.new("RGBA", (SIDE, SIDE), (255, 255, 255, 0))
    left, top = (SIDE - wide * unit) // 2, (SIDE - tall * unit) // 2
    for (x, y), color in grid.items():
        spot = (left + (x - min(xs)) * unit, top + (y - min(ys)) * unit)
        image.paste((*color, 255), (*spot, spot[0] + unit, spot[1] + unit))
    return image


def main():
    images = {code: draw(parts) for code, parts in STICKERS.items()}
    for code, image in images.items():
        image.save(f"{OUT}/{code}.imageset/{code}.png", optimize=True)
    if len(sys.argv) > 1:
        sheet = Image.new("RGB", (6 * 250, 3 * 250), (30, 70, 50))
        for index, image in enumerate(images.values()):
            small = image.resize((230, 230), Image.NEAREST)
            sheet.paste(small, (index % 6 * 250 + 10, index // 6 * 250 + 10), small)
        sheet.save(sys.argv[1])
    print(f"{len(images)} 張")


if __name__ == "__main__":
    main()
