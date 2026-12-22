"""把擺出來的那排、遠遠的人影、頭上有泡泡的村民疊在地平線附近畫一張，本機看擋不擋得到（算法照 PixelShelf／PixelTrek）。

用法（在 worktree 根目錄）：python .vibe/update-feel-1220/Y-工具/field_mock.py 輸出.png [--dark]
由上到下四格：石器擺 6 樣、城邦擺 6 樣加兩個學會的儀式、城邦計時中有人影、待機有泡泡。
只畫地平線與第一排，不是整個場景。
"""

import sys

from PIL import Image, ImageDraw

import sprite_sheet as sheet

COLS, ROWS, ZOOM, LINE = 120, 56, 8, 26
SKY = {"stone": ((243, 217, 181), (59, 47, 58)), "city": ((159, 212, 245), (24, 40, 74))}
GROUND = {"stone": ((201, 168, 119), (92, 74, 56)), "city": ((217, 205, 176), (78, 74, 64))}
ITEMS = ["berries", "dog", "fruitTree", "hotSpring", "drum", "mountainFlag"]


def main():
    dark = "--dark" in sys.argv
    inks = sheet.palette(dark)
    art = {name: rows for _, name, rows in sheet.sprites(None)}
    image = Image.new("RGB", (COLS * ZOOM, ROWS * ZOOM * 4 + 30))
    draw = ImageDraw.Draw(image)

    def stamp(name, col, foot, base):
        rows = art[name]
        for y, row in enumerate(rows):
            for x, key in enumerate(row):
                if key in inks:
                    left, top = (col + x) * ZOOM, (base + foot - len(rows) + y) * ZOOM
                    draw.rectangle([left, top, left + ZOOM - 1, top + ZOOM - 1], fill=inks[key])

    def share(name, part, foot, base):
        stamp(name, round((COLS - len(art[name][0])) * part), foot, base)

    for index, (era, learned, trek, ask) in enumerate(
        [("stone", False, False, False), ("city", True, False, False), ("city", True, True, False), ("stone", False, False, True)]
    ):
        base = index * ROWS
        draw.rectangle([0, base * ZOOM, COLS * ZOOM, (base + LINE) * ZOOM], fill=SKY[era][dark])
        draw.rectangle([0, (base + LINE) * ZOOM, COLS * ZOOM, (base + ROWS) * ZOOM], fill=GROUND[era][dark])
        if era == "city":
            for col in range(0, COLS + 1, len(art["rampart"][0])):
                stamp("rampart", col, LINE + 2, base)
            for name, part in [("spire", 0.05), ("cypress", 0.2), ("cypress", 0.27), ("gatehouse", 0.48), ("cypress", 0.7), ("spire", 0.97)]:
                share(name, part, LINE + 2, base)
        else:
            for name, part in [("rock", 0.06), ("bareTree", 0.3), ("rock", 0.62), ("bareTree", 0.9)]:
                share(name, part, LINE + 2, base)
        left, right = (17, 15) if learned else (0, 0)
        pitch, start = 18, (COLS - 106) // 2
        if start < max(left, right):
            free = COLS - left - right
            pitch = min(18, max(12, (free - 16) // 5))
            start = left + (free - (5 * pitch + 16)) // 2
        if not ask and not trek:
            for seat, name in enumerate(ITEMS):
                stamp(name, start + seat * pitch + (16 - len(art[name][0])) // 2, LINE + 4, base)
        if trek:
            for seat in range(4):
                stamp("stride" if seat % 2 else "pass", 45 + seat * 5, LINE + 4, base)
        for seat, name in enumerate(["axe", "hut", "tower", "longhouse", "pot", "woodpile"]):
            stamp(name, 3 + seat * 19 + (19 - len(art[name][0])) // 2, LINE + (20 if era == "city" else 25), base)
        if learned:
            stamp("hollow", 1, LINE + 8, base)
            stamp("gatekeeper", COLS - 1 - len(art["gatekeeper"][0]), LINE + 8, base)
        if ask:
            stamp("villager", 34, LINE + 28, base)
            stamp("bubble", 34, LINE + 17, base)
    image.save(sys.argv[1])


main()
