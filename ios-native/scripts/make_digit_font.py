"""把點陣數字（Shared/PixelDigitArt.swift 的字形二）做成一個只有數字與冒號的字型檔。

鎖定畫面那張卡的倒數是系統自己跳的字（Text(timerInterval:)），畫不了格子圖，只能換字型。
字形只有一份，在 PixelDigitArt.swift；改了字形要重跑這支，測試（LiveLockTests）會查兩邊一不一樣。

用法：python scripts/make_digit_font.py            重做 Shared/PixelDigits.ttf，做完自己對一次
      python scripts/make_digit_font.py --check    只對現有的檔，不重做
要 fontTools；對的時候要 Pillow。
"""
import os
import pathlib
import re
import sys

from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen

HERE = pathlib.Path(__file__).resolve().parent
ART = HERE.parent / "Shared" / "PixelDigitArt.swift"
OUT = HERE.parent / "Shared" / "PixelDigits.ttf"

# 進字型的字：倒數只會出現這幾個
KEPT = "0123456789:"
# 一格幾個單位；一個字 9 格高，所以字級 = 9 × 一格幾點（45 點的字一格 5 點）
CELL = 100
# 字與字中間空幾格（跟 WidgetTokens.digitGap、Tokens.Pixel.digitGap 同一個數）
GAP = 2
NAME = "DouzhangPixelDigits"
GLYPH_NAMES = {
    "0": "zero", "1": "one", "2": "two", "3": "three", "4": "four",
    "5": "five", "6": "six", "7": "seven", "8": "eight", "9": "nine", ":": "colon",
}
# 檔裡的時間寫死：同樣的字形每次做出來的檔一個位元組都不差
os.environ["SOURCE_DATE_EPOCH"] = "1798329600"


def glyph_rows():
    """從 Swift 檔讀每個字的格子：「#」有、「.」空。"""
    text = ART.read_text(encoding="utf-8")
    found = {}
    for key, body in re.findall(r'"(.)": \[(.*?)\]', text, re.S):
        found[key] = re.findall(r'"([#.]+)"', body)
    rows = {key: found[key] for key in KEPT}
    tall = {len(value) for value in rows.values()}
    assert len(tall) == 1, f"每個字要一樣高：{tall}"
    return rows, tall.pop()


def outline(rows, tall):
    """一列裡連著的格子畫成一個長方形。字型的 y 往上，第一列在最上面。"""
    pen = TTGlyphPen(None)
    for row, line in enumerate(rows):
        top = (tall - row) * CELL
        for run in re.finditer(r"#+", line):
            left, right = run.start() * CELL, run.end() * CELL
            pen.moveTo((left, top))
            pen.lineTo((right, top))
            pen.lineTo((right, top - CELL))
            pen.lineTo((left, top - CELL))
            pen.closePath()
    return pen.glyph()


def build():
    rows, tall = glyph_rows()
    order = [".notdef"] + [GLYPH_NAMES[key] for key in KEPT]
    glyphs = {".notdef": TTGlyphPen(None).glyph()}
    widths = {".notdef": ((6 + GAP) * CELL, 0)}
    for key in KEPT:
        glyphs[GLYPH_NAMES[key]] = outline(rows[key], tall)
        widths[GLYPH_NAMES[key]] = ((len(rows[key][0]) + GAP) * CELL, 0)
    builder = FontBuilder(tall * CELL, isTTF=True)
    builder.setupGlyphOrder(order)
    builder.setupCharacterMap({ord(key): GLYPH_NAMES[key] for key in KEPT})
    builder.setupGlyf(glyphs)
    builder.setupHorizontalMetrics(widths)
    # 整個字剛好一行高，上下不留：字級幾點，畫出來就幾點高
    builder.setupHorizontalHeader(ascent=tall * CELL, descent=0)
    builder.setupNameTable({
        "familyName": "Douzhang Pixel Digits",
        "styleName": "Regular",
        "psName": NAME,
    })
    builder.setupOS2(
        sTypoAscender=tall * CELL, sTypoDescender=0, sTypoLineGap=0,
        usWinAscent=tall * CELL, usWinDescent=0,
    )
    builder.setupPost(isFixedPitch=0)
    builder.font["head"].created = builder.font["head"].modified = 0
    builder.save(OUT)
    print(f"做好 {OUT.name}：{OUT.stat().st_size} 位元組")


def check():
    """用字型把每個字畫出來，一格一格跟 Swift 檔對。"""
    from PIL import Image, ImageDraw, ImageFont

    rows, tall = glyph_rows()
    side = 10
    font = ImageFont.truetype(str(OUT), tall * side)
    wrong = 0
    for key in KEPT:
        wide = len(rows[key][0])
        image = Image.new("L", ((wide + GAP) * side, tall * side), 0)
        ImageDraw.Draw(image).text((0, 0), key, font=font, fill=255)
        for row, line in enumerate(rows[key]):
            for col in range(wide + GAP):
                lit = image.getpixel((col * side + side // 2, row * side + side // 2)) > 127
                want = col < wide and line[col] == "#"
                if lit != want:
                    wrong += 1
                    print(f"「{key}」第 {row} 列第 {col} 格不一樣")
        advance = font.getlength(key)
        if advance != (wide + GAP) * side:
            wrong += 1
            print(f"「{key}」佔 {advance}，該佔 {(wide + GAP) * side}")
    print(f"不一樣的地方: {wrong}")
    return wrong


if "--check" not in sys.argv:
    build()
sys.exit(1 if check() else 0)
