#!/usr/bin/env python3
"""成就貼紙第二版：17 張都用部落的像素圖拼，程式畫的，沒有生圖。

用法（在 repo 根目錄跑，要 Pillow）：
    python .uiux/成就貼紙-2026-12-23/make_stickers.py [總覽圖路徑]

圖從 ios-native/Douzhang/UI/PixelArt*.swift 與 FlagView.swift 直接讀，色碼讀 TokensTribeArt.swift，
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
for name in glob.glob(f"{APP}/UI/PixelArt*.swift") + [f"{APP}/UI/FlagView.swift"]:
    part = os.path.basename(name)[:-6].replace("PixelArt", "")
    for found in re.finditer(r"static let (\w+) = PixelSprite\(\[(.*?)\]\)", read(name), re.S):
        SPRITES[f"{part}.{found[1]}"] = re.findall(r'"([^"]*)"', found[2])

# 部落沒有的三樣：草鞋、月曆、沙漏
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

# 每張：（哪張圖, 往右幾格, 往下幾格, 標籤色）由後往前疊
STICKERS = {
    "beans1": [("Scenery.campfire", 0, 0, RED)],
    "beans10": [("sandal", 0, 0, RED), ("sandal", 9, 2, RED)],
    "beans50": [("Places.river", 0, 0, RED)],
    "beans100": [("FlagView.large", 0, 0, RED), ("Smalls.spark", 19, 16, RED), ("Smalls.spark", 11, 18, RED)],
    "beans300": [
        ("Nameless.hut", 0, 0, RED), ("Nameless.hut", 15, 0, GREEN), ("Spirits.villager", 1, 9, RED),
        ("Spirits.farmer", 11, 10, RED), ("Folk.smith", 21, 9, RED),
    ],
    "days10": [("calendar", 0, 0, RED)],
    "day4": [
        ("FlagView.small", 0, 0, RED), ("FlagView.small", 12, 0, YELLOW),
        ("FlagView.small", 0, 12, GREEN), ("FlagView.small", 12, 12, PINK),
    ],
    "day8": [("Scenery.sun", 9, 0, RED), ("Earth.barn", 0, 5, RED)],
    "long50": [("SceneryMore.pine", 0, 0, RED), ("Spirits.villager", 9, 5, RED), ("Keeps.cane", 16, 3, RED)],
    "flow": [("SceneryMore.anvilAlt", 0, 0, RED)],
    "minutes1000": [("hourglass", 0, 0, RED)],
    "minutes6000": [("SceneryMore.mountain", 0, 8, RED), ("FlagView.small", 11, -3, RED)],
    "clue": [("Wisdom.tablet", 0, 0, RED)],
    "thought": [("Spirits.chatter", 0, 0, RED)],
    "ping": [("Spirits.knocker", 0, 0, RED)],
    "tags3": [("FlagView.small", 0, 5, RED), ("FlagView.small", 9, 0, YELLOW), ("FlagView.small", 18, 5, GREEN)],
    "done": [("Strength.range", 0, 0, RED)],
}


def shade(color):
    ink = PALETTE["k"]
    return tuple(round(ink[i] + (color[i] - ink[i]) * 0.72) for i in range(3))


def cells(parts):
    grid = {}
    for name, left, top, tag in parts:
        colors = {**PALETTE, "T": rgb(tag), "t": shade(rgb(tag))}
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
