"""專注部落 icon 草稿產生器（3-2 發想）。

每張草稿＝一張像素圖（幾行字，一個字一格）＋一個底。輸出：
  <輸出>/svg/<檔名>.svg     1024 viewBox、底是 id="bg"，給 icon_lab 量
  <輸出>/png/<檔名>.png     512×512 彩色（不切圓角）
  <輸出>/png/剪影-<圖名>.png 512×512 塗黑

用法：python make_drafts.py <輸出資料夾>
色碼照 ios-native/Douzhang/Design/TokensTribeArt.swift 的淺色那一欄，改圖只改 ART。
"""

import sys
from pathlib import Path

from PIL import Image

INK = {
    "k": "2B2329", "w": "FFFFFF", "c": "E9D8B8", "g": "B9B2A6", "G": "7F786E",
    "b": "B5824F", "B": "7A5231", "y": "E8C96A", "Y": "C39A3E", "l": "8CC25A", "L": "4E8B3A",
    "r": "E8542E", "o": "F29E38", "f": "FFD95A", "s": "F2C9A0", "S": "D9A87C", "n": "4A3A2C",
    "h": "6B4A32", "d": "F2C14E", "m": "D09A4A", "M": "9A6C2E", "R": "B8342C",
    "T": "F04438", "t": "A8322B",
    # icon 另外加的：腮紅
    "p": "F5A99B",
}

# 底色：照介面改版（甲 像素當家）gen.mjs 的 DAY／NIGHT
PLUM, NIGHT, SKY, PARCH, GRASS, SOIL, GOLD, DEEP = "49334F", "22364A", "A9D6EA", "F4E9CF", "9CC873", "5B4032", "FFD95A", "3E7CB1"

ART = {
    "營火": [
        "......rr......",
        "......rrr.....",
        ".....rror.....",
        ".....rooor....",
        "....rrofor.r..",
        "..r.roffoorr..",
        "..rrroffforr..",
        ".rrooffffoorr.",
        ".rroffwwffoor.",
        ".rroffwwffoor.",
        "..rrofffforr..",
        "..kBBrrrrBBk..",
        ".kbbbBBBBbbbk.",
        "kggGkggGGkgGGk",
        ".kkk.kkkk.kkk.",
    ],
    "圖騰": [
        "...kkkkkkkk...",
        "...kTTTTTtk...",
        "...kTTTTTtk...",
        "...kbbbbbBk...",
        "kkkkbkbbkBkkkk",
        "kTTkbkbbkBkTtk",
        "kTTkbbbbbBkTtk",
        "ktTkbwwwbBkTtk",
        "kkkkbbbbbBkkkk",
        "...kTTTTTtk...",
        "...kbbbbbBk...",
        "...kbkbbkBk...",
        "...kbbnnbBk...",
        "...kbbnnbBk...",
        "...kttttttk...",
        "..kGggggGGGk..",
    ],
    "村民": [
        "s......s",
        "s......s",
        "Y.kkkk.Y",
        "YknnnnkY",
        "YnssssnY",
        "YskssksY",
        "YssnnsSY",
        "kyyyyyYk",
        "kBBBBBBk",
        ".kyyyYk.",
        ".bB..bB.",
        ".kk..kk.",
    ],
    "臉": [
        "...kkkkkkkkkk...",
        "..knnnnnnnnnnk..",
        ".knnnhhnnnnnnnk.",
        ".kTTTTTTTTTTTtk.",
        ".knssssssssssnk.",
        ".kssssssssssssk.",
        ".ksskksssskkssk.",
        ".ksskksssskkssk.",
        ".kssssssssssSSk.",
        ".ksppssnnssppSk.",
        ".kssssssssssSSk.",
        "..kssssssssSSk..",
        "...kkkkkkkkkk...",
    ],
    "太陽": [
        ".......oo.......",
        ".......oo.......",
        "..o..........o..",
        "...o..oooo..o...",
        ".....offffo.....",
        "....offffffo....",
        "...offwwfffdo...",
        "oo.offwffffdo.oo",
        "oo.offfffffdo.oo",
        "...offffffddo...",
        "....offffddo....",
        ".....oddddo.....",
        "...o..oooo..o...",
        "..o..........o..",
        ".......oo.......",
        ".......oo.......",
    ],
    "日出": [
        ".......oo.......",
        ".......oo.......",
        "..o..........o..",
        "...o..oooo..o...",
        ".....offffo.....",
        "....offffffo....",
        "...offwwfffdo...",
        "...offwffffdo...",
        "...offfffffdo...",
    ],
    "茅草屋": [
        ".......kk.......",
        "......kyyk......",
        ".....kyyYyk.....",
        "....kyyyyYYk....",
        "...kyyYyyyyYk...",
        "..kyyyyyYyyYYk..",
        ".kyYyyyyyyYyyYk.",
        "kYYYYYYYYYYYYYYk",
        "..kbbkTTTtkbBk..",
        "..kbbkTTttkbBk..",
        "..kbBkTtTtkbBk..",
        "..kkkkkkkkkkkk..",
    ],
    "旗": [
        ".d........",
        "dmd.......",
        ".kkkkkkkk.",
        ".krrrrrRk.",
        ".krmmdrRk.",
        ".krmMmrRk.",
        ".krrmrRRk.",
        ".krrrrRRk.",
        ".krRkkrRk.",
        ".kkk..kkk.",
        ".k........",
        ".k........",
        ".k........",
        "kGk.......",
        "kgGk......",
        "kgGGk.....",
    ],
}

# 草稿：(檔名, 圖, 一邊幾格, 底色, 地面色或 None, 地面佔幾格)
# 有地面的，圖的腳踩在地平線下一格；沒有的置中
DRAFTS = [
    ("A1-營火-土棕", "營火", 18, SOIL, None, 0),
    ("A2-營火-羊皮紙", "營火", 18, PARCH, None, 0),
    ("A3-營火-梅紫", "營火", 18, PLUM, None, 0),
    ("A4-營火-夜藍", "營火", 18, NIGHT, None, 0),
    ("B1-圖騰-天藍", "圖騰", 20, SKY, None, 0),
    ("B2-圖騰-金黃", "圖騰", 20, GOLD, None, 0),
    ("B3-圖騰-草綠", "圖騰", 20, GRASS, None, 0),
    ("C1-村民-天藍草地", "村民", 16, SKY, GRASS, 4),
    ("C2-村民-羊皮紙", "村民", 16, PARCH, None, 0),
    ("C3-臉-天藍", "臉", 16, SKY, None, 0),
    ("C4-臉-草綠", "臉", 16, GRASS, None, 0),
    ("D1-太陽-深藍", "太陽", 20, DEEP, None, 0),
    ("D2-太陽-梅紫", "太陽", 20, PLUM, None, 0),
    ("D3-日出-天藍土", "日出", 18, SKY, SOIL, 6),
    ("D4-日出-深藍土", "日出", 18, DEEP, SOIL, 6),
    ("E1-茅草屋-天藍草地", "茅草屋", 20, SKY, GRASS, 6),
    ("E2-茅草屋-羊皮紙", "茅草屋", 20, PARCH, None, 0),
    ("E3-茅草屋-土棕", "茅草屋", 20, SOIL, None, 0),
    ("F1-旗-羊皮紙", "旗", 20, PARCH, None, 0),
    ("F2-旗-天藍", "旗", 20, SKY, None, 0),
    ("F3-旗-金黃", "旗", 20, GOLD, None, 0),
]


def rgb(code):
    return tuple(int(code[i : i + 2], 16) for i in (0, 2, 4))


def place(rows, side, ground_rows, sunk):
    """回傳圖左上角在第幾格。sunk：日出那種，圖的底剛好切在地平線上。"""
    width, height = len(rows[0]), len(rows)
    left = (side - width) // 2
    if ground_rows:
        horizon = side - ground_rows
        top = horizon - height if sunk else horizon - height + 1
    else:
        top = (side - height) // 2
    return left, top


def cells(rows, left, top):
    for y, row in enumerate(rows):
        x = 0
        while x < len(row):
            key = row[x]
            run = 1
            while x + run < len(row) and row[x + run] == key:
                run += 1
            if key != ".":
                yield left + x, top + y, run, key
            x += run


def svg(name, art, side, back, ground, ground_rows):
    rows = ART[art]
    left, top = place(rows, side, ground_rows, art == "日出")
    cell = 1024 / side
    out = ['<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" shape-rendering="crispEdges">', '<g id="bg">', f'<rect width="1024" height="1024" fill="#{back}"/>']
    if ground:
        y = (side - ground_rows) * cell
        out.append(f'<rect y="{y:.2f}" width="1024" height="{1024 - y:.2f}" fill="#{ground}"/>')
    out.append("</g>")
    out.append('<g id="layer-subject">')
    for x, y, run, key in cells(rows, left, top):
        out.append(f'<rect x="{x * cell:.2f}" y="{y * cell:.2f}" width="{run * cell + 0.5:.2f}" height="{cell + 0.5:.2f}" fill="#{INK[key]}"/>')
    out.append("</g></svg>")
    return "\n".join(out)


def png(art, side, back, ground, ground_rows, size=512):
    rows = ART[art]
    left, top = place(rows, side, ground_rows, art == "日出")
    small = Image.new("RGB", (side, side), rgb(back))
    if ground:
        for y in range(side - ground_rows, side):
            for x in range(side):
                small.putpixel((x, y), rgb(ground))
    for x, y, run, key in cells(rows, left, top):
        for dx in range(run):
            if 0 <= x + dx < side and 0 <= y < side:
                small.putpixel((x + dx, y), rgb(INK[key]))
    return small.resize((size, size), Image.NEAREST)


def silhouette(art, side, size=512):
    rows = ART[art]
    left, top = place(rows, side, 0, False)
    small = Image.new("RGB", (side, side), (255, 255, 255))
    for x, y, run, _ in cells(rows, left, top):
        for dx in range(run):
            small.putpixel((x + dx, y), (0, 0, 0))
    return small.resize((size, size), Image.NEAREST)


def main():
    out = Path(sys.argv[1])
    (out / "svg").mkdir(parents=True, exist_ok=True)
    (out / "png").mkdir(parents=True, exist_ok=True)
    for art, rows in ART.items():
        widths = {len(row) for row in rows}
        unknown = {ch for row in rows for ch in row if ch != "." and ch not in INK}
        if len(widths) > 1 or unknown:
            sys.exit(f"{art}：每行寬 {sorted(widths)}、色盤沒有 {sorted(unknown)}")
    sides = {}
    for name, art, side, back, ground, ground_rows in DRAFTS:
        (out / "svg" / f"{name}.svg").write_text(svg(name, art, side, back, ground, ground_rows), encoding="utf-8")
        png(art, side, back, ground, ground_rows).save(out / "png" / f"{name}.png")
        sides.setdefault(art, side)
    for art, side in sides.items():
        silhouette(art, side).save(out / "png" / f"剪影-{art}.png")
    print(f"{len(DRAFTS)} 張草稿、{len(sides)} 張剪影 → {out}")


if __name__ == "__main__":
    main()
