"""成就貼紙依類別排成總覽圖（深綠底、四類各一列、每張下標代號與名稱）。

用法：python -I docs/make_sticker_sheet.py <貼紙資料夾> <輸出.jpg>
例：python -I docs/make_sticker_sheet.py .uiux/成就原型-2026-12-09/貼紙 .uiux/成就原型-2026-12-09/貼紙/總覽.jpg
讀 <貼紙資料夾>/<代號>.png（加過白邊的版本），名稱與分類寫在下面 CATS。
"""
import os
import sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter

CATS = [
    ("收番茄", [("beans1", "第一顆熟了"), ("beans10", "一小籃"), ("beans50", "半箱"), ("beans100", "百顆番茄"), ("beans300", "一片番茄田"), ("days10", "十個番茄日")]),
    ("專注", [("day4", "一輪"), ("day8", "滿滿一天"), ("long50", "長長一顆"), ("flow", "欲罷不能"), ("minutes1000", "一千分鐘"), ("minutes6000", "一百小時")]),
    ("隨手記", [("clue", "寫給自己"), ("thought", "念頭先放著"), ("ping", "有人找也不慌"), ("tags3", "三種番茄"), ("done", "提早做完")]),
]
COLS, CELL, GAP, PAD = 6, 220, 14, 36
FONTS = ["C:/Windows/Fonts/msjh.ttc", "C:/Windows/Fonts/msjhbd.ttc", "C:/Windows/Fonts/mingliu.ttc"]


def main(src, out):
    font_path = next((f for f in FONTS if os.path.exists(f)), None)

    def font(size):
        return ImageFont.truetype(font_path, size) if font_path else ImageFont.load_default()

    fh, fl, fs = font(34), font(22), font(18)
    W = PAD * 2 + COLS * CELL + (COLS - 1) * GAP
    row_h = CELL + 62
    H = PAD + len(CATS) * (52 + row_h) + PAD
    img = Image.new("RGB", (W, H))
    # 深綠漸層底
    top, bot = (15, 74, 54), (15, 74, 54)  # 純 #0F4A36
    d = ImageDraw.Draw(img)
    for y in range(H):
        t = y / (H - 1)
        d.line([(0, y), (W, y)], fill=tuple(round(a + (b - a) * t) for a, b in zip(top, bot)))
    cream, dim = (248, 234, 210), (190, 196, 180)
    y = PAD
    for name, items in CATS:
        d.text((PAD, y), f"{name}　{len(items)} 張", font=fh, fill=cream)
        y += 52
        for i, (code, label) in enumerate(items):
            x = PAD + i * (CELL + GAP)
            st = Image.open(os.path.join(src, code + ".png")).convert("RGBA").resize((CELL - 20, CELL - 20), Image.LANCZOS)
            sh = Image.new("RGBA", st.size, (0, 0, 0, 0))
            sh.putalpha(st.split()[3].point(lambda v: v * 0.45).filter(ImageFilter.GaussianBlur(6)))
            img.paste(sh, (x + 10, y + 16), sh)
            img.paste(st, (x + 10, y + 8), st)
            d.text((x + CELL // 2, y + CELL + 6), code, font=fs, fill=dim, anchor="ma")
            d.text((x + CELL // 2, y + CELL + 30), label, font=fl, fill=cream, anchor="ma")
        y += row_h
    img.save(out, quality=86)
    print("ok", W, H, "font" if font_path else "nofont")


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    main(sys.argv[1], sys.argv[2])
