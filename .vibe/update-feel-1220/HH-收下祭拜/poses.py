"""HH 新畫的像素圖：側面的走、跑、跪、舉手、俯身、額頭貼地，和六種物資的小包。
村民畫一套樣板（字是部位），四種長相各換一次顏色。朝右畫，朝左由畫的人左右翻。
用法：python poses.py 預覽.png　（被 make.py 匯入時只給資料）
部位：H 頭髮、J 頭髮亮、C 衣服亮、D 衣服暗、E 下身、s 皮膚、S 皮膚暗、k 墨線、n 嘴、.
"""

import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "Y-工具"))

BODY = {
    "stand": [
        "..kkkk..",
        ".kHJHHk.",
        ".kHHssk.",
        ".kHsksk.",
        "..kssk..",
        ".kCCDk..",
        ".kCsDk..",
        ".kDDDk..",
        "..E.E...",
        "..k.kk..",
    ],
    "step": [
        "..kkkk..",
        ".kHJHHk.",
        ".kHHssk.",
        ".kHsksk.",
        "..kssk..",
        ".kCCDk..",
        ".kCCsk..",
        ".kDDDk..",
        ".E...E..",
        ".kk..kk.",
    ],
    # 跑：上身往前傾一格，腳跨大；兩格輪流
    "runA": [
        "...kkkk.",
        "..kHJHHk",
        "..kHHssk",
        "..kHsksk",
        "...kssk.",
        ".kkCCDks",
        "skCCDDk.",
        "..kDDDk.",
        ".EE..EE.",
        "kk....kk",
    ],
    "runB": [
        "...kkkk.",
        "..kHJHHk",
        "..kHHssk",
        "..kHsksk",
        "...kssk.",
        "..kCCDk.",
        "..kCsDk.",
        "..kDDDk.",
        "...EE...",
        "...kkk..",
    ],
    "kneel": [
        "...kkkk...",
        "..kHJHHk..",
        "..kHHssk..",
        "..kHsksk..",
        "...kssk...",
        "..kCCCss..",
        "..kCCDk...",
        ".kkDDDDk..",
        "kkEEEEEk..",
    ],
    "praise": [
        "........s.s",
        "...kkkk.s.s",
        "..kHJHskC.C",
        "..kHsskkCkC",
        "..kHssnkCC.",
        "...kssskC..",
        "..kCCCCDk..",
        "..kCCDk....",
        ".kkDDDDk...",
        "kkEEEEEk...",
    ],
    "lean": [
        "......kkkk..",
        "...kkkHJHHk.",
        "..kCCkHHssk.",
        "..kCCkHsksk.",
        ".kCCDDkssk..",
        ".kDDDk.ks...",
        "kkEEEEk.ss..",
    ],
    "down": [
        "..kkkk........",
        ".kCCCCkkkkk...",
        "kCCCDDkHJHHk..",
        "kDDDDkkHHHsk..",
        "kkEEEEkCCDksss",
    ],
}

FOLK = {
    "villager": {"H": "n", "J": "h", "C": "y", "D": "Y", "E": "b"},
    "farmer": {"H": "Y", "J": "y", "C": "l", "D": "L", "E": "b"},
    "smith": {"H": "h", "J": "h", "C": "g", "D": "B", "E": "I"},
    "scholar": {"H": "a", "J": "w", "C": "u", "D": "U", "E": "U"},
}

# 物資的小包：一包十份，疊成一堆
GOODS = {
    "stone": [".kkkkk.", "kgaggGk", "kggggGk", "kggGGGk", ".kkkkk."],
    "grain": ["..kyk..", ".kcYck.", "kcyyyAk", "kccyccA", ".kkkkk."],
    "paint": [".kkkkk.", "kooorrk", "keeeeEk", "keeeEEk", ".kkkkk."],
    "wood": [".kkkkk.", "kyYkyYk", "kYbkYbk", "kbBkbBk", ".kkkkk."],
    "hide": ["kk...kk", "kckkkSk", ".kccSk.", "kccSSSk", "kkkkkkk"],
    "clay": [".kkkkk.", "..keEk.", ".keceEk", ".keeeEk", ".kkkkk."],
}


def hat(rows, ink):
    """農夫的草帽：帽子那一排前後都多出帽簷。"""
    out = []
    for row in rows:
        spot = row.find("kHJH")
        if spot >= 0:
            end = max(row.find("k", spot + 4), row.find("s", spot + 4) if "s" in row else -1)
            cells = list(row)
            cells[spot] = ink
            if spot > 0:
                cells[spot - 1] = ink
            for at in (end, end + 1):
                if 0 <= at < len(cells) and cells[at] in ".k":
                    cells[at] = ink
            row = "".join(cells)
        out.append(row)
    return out


def folk():
    made = {}
    for name, inks in FOLK.items():
        for pose, rows in BODY.items():
            if name == "farmer":
                rows = hat(rows, "Y")
            made[f"{name}_{pose}"] = ["".join(inks.get(c, c) for c in r) for r in rows]
    return made


def every():
    made = folk()
    made.update({f"good_{k}": v for k, v in GOODS.items()})
    return made


if __name__ == "__main__":
    import sprite_sheet as sheet
    from PIL import Image

    inks, zoom, items = sheet.palette(False), 9, every()
    for name, rows in items.items():
        assert len({len(r) for r in rows}) == 1, (name, [len(r) for r in rows])
        assert not {c for r in rows for c in r if c != "." and c not in inks}, name
    per = len(BODY)
    names = list(items)
    lines = [names[i : i + per] for i in range(0, len(names), per)]
    image = Image.new("RGB", (16 * zoom * per, 13 * zoom * len(lines)), (156, 200, 115))
    for y, line in enumerate(lines):
        for x, name in enumerate(line):
            rows = items[name]
            left, top = (x * 16 + 1) * zoom, ((y + 1) * 13 - 1 - len(rows)) * zoom
            for r, row in enumerate(rows):
                for c, key in enumerate(row):
                    if key != ".":
                        image.paste(inks[key], (left + c * zoom, top + r * zoom, left + (c + 1) * zoom, top + (r + 1) * zoom))
    image.save(sys.argv[1])
    print(len(items), "張")
