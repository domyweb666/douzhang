# 番茄小丸子商店展示圖：模擬器截圖（1206×2622）＋兩行大標＋一句描述 → 6.9 吋（1320×2868）PNG。
# 版型照豆鍵（E:\豆鍵\.aso\截圖\make_screenshots.py）：手機放大、從底部出血，重點那一塊可以放大跳出手機框。
# 顏色換成番茄小丸子：底奶油白 #F6F3ED、大標深藕紫 #49334F、第二行番茄紅。
# App 畫面本身也是奶油白，所以手機一定要有深色邊框才分得開。
# 用法：python -I .aso/截圖/make_screenshots.py
# 原圖來源：GitHub Actions run 49461930815 的 screens（場景名見 ios-native/scripts/screens.sh），挑用到的放 raw/。
# 輸出：out/6.9/（asc_screenshots.py 上傳讀這裡，檔名排序就是商店順序）、out/總覽.png、out/備選/（不上傳）。
import shutil
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

sys.stdout.reconfigure(encoding="utf-8")
HERE = Path(__file__).parent
RAW = HERE / "raw"
OUT = HERE / "out"
FONT = r"C:\Windows\Fonts\NotoSansTC-VF.ttf"
SIZE = (1320, 2868)

BG_TOP, BG_BOTTOM = (246, 243, 237), (236, 229, 218)  # 奶油白，往下稍微深一點
PURPLE = (73, 51, 79)      # 深藕紫 #49334F：大標第一行
TOMATO = (226, 66, 54)     # 番茄紅：大標第二行
MUTED = (122, 106, 126)    # 描述句
BEZEL = (43, 33, 48)       # 手機邊框（藕紫壓深）
SHADOW = (60, 40, 60)

# name 檔名｜raw 原圖｜title 大標（兩行時第二行番茄紅）｜sub 描述句
# phone 手機寬（1206 寬時），預設 1000、底部出血；要整支露出就調小
# pops 把原圖裡的一塊稍微放大、跳出手機外：[(x0, y0, x1, y1, 倍率, 圓角)]，座標是原圖像素
SHOTS = [
    dict(name="01-番茄在長", raw="30-home-focus-late.png",
         title=["計時的時候", "番茄在長"], sub="從綠變紅，紅了就是到點"),
    # 罐子在畫面最底下，手機縮小讓整支露出來，番茄才不會被切掉
    dict(name="02-罐子", raw="02-home-idle.png", phone=880,
         title=["收下的番茄", "掉進這週的罐子"], sub="傾斜手機，番茄跟著滾"),
    dict(name="03-番茄架", raw="09-rack-week.png",
         title=["每天做了什麼", "番茄架上看得到"], sub="天、3 天、週、月"),
    dict(name="04-記一筆", raw="29-rack-stats-end.png",
         title=["冒出念頭", "先記一筆"], sub="作廢只記一筆，不扣任何東西"),
    # 試過把底下「記了什麼、作廢的原因」那張卡放大跳出：卡太靠底，被往上推、蓋住閱讀那列又露出原卡尾巴，拿掉
    dict(name="05-休息", raw="27-rhythm.png",
         title=["休息怎麼算", "自己定"], sub="照我設的、智能計時、不計時"),
    # 22-full 會出現價格，不用；25-theme 底下的「購買」區被出血切掉，看不到價格
    dict(name="06-完整版", raw="25-theme.png",
         title=["完整版付一次", "一直能用"], sub="iCloud 同步、擋 app、聚焦模式、另外六套主題"),
    dict(name="07-不用帳號", raw="12-settings.png",
         title=["不用帳號", "番茄存在手機裡"], sub="可以匯出備份，iCloud 同步預設關"),
    # 只有一行大標，手機放大到整支剛好收在底部上方（phone="fit"），下面才不會空一截
    dict(name="08-深色", raw="13-home-idle-dark.png", phone="fit",
         title=["晚上也不刺眼"], sub="手機切深色，跟著切"),
]

# 備選（不上傳）：第 3 張換成月曆那張，給多米比
ALTS = [
    dict(name="03-番茄架-月曆", raw="10-rack-month.png",
         title=["每天做了什麼", "番茄架上看得到"], sub="天、3 天、週、月"),
]


def font(size, weight=900):
    f = ImageFont.truetype(FONT, int(size))
    f.set_variation_by_axes([weight])
    return f


def fit(d, text, size, max_w, weight=900):
    """字太長就縮到放得下。"""
    f = font(size, weight)
    while d.textlength(text, font=f) > max_w:
        size -= 2
        f = font(size, weight)
    return f


def center(d, w, y, text, f, fill):
    d.text(((w - d.textlength(text, font=f)) / 2, y), text, font=f, fill=fill)


def gradient(size):
    w, h = size
    col = Image.new("RGB", (1, h))
    for y in range(h):
        t = y / (h - 1)
        col.putpixel((0, y), tuple(int(a + (b - a) * t) for a, b in zip(BG_TOP, BG_BOTTOM)))
    return col.resize(size)


def mask(size, radius):
    ss = 3
    m = Image.new("L", (size[0] * ss, size[1] * ss), 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, size[0] * ss - 1, size[1] * ss - 1], radius * ss, fill=255)
    return m.resize(size, Image.LANCZOS)


def shadow(im, box, radius, blur, alpha=70, dy=18):
    sh = Image.new("RGBA", im.size, (0, 0, 0, 0))
    x0, y0, x1, y1 = box
    ImageDraw.Draw(sh).rounded_rectangle([x0, y0 + dy, x1, y1 + dy], radius, fill=(*SHADOW, alpha))
    return Image.alpha_composite(im.convert("RGBA"), sh.filter(ImageFilter.GaussianBlur(blur))).convert("RGB")


def compose(size, raw, title, sub, phone=1000, pops=None, name=None):
    w, h = size
    k = w / 1206
    im = gradient(size)
    d = ImageDraw.Draw(im)
    size_t = min(fit(d, t, 138 * k, w * 0.9).size for t in title)
    ft = font(size_t)
    y = 110 * k
    for i, t in enumerate(title):
        center(d, w, y, t, ft, TOMATO if i == len(title) - 1 and len(title) > 1 else PURPLE)
        y += size_t * 1.22
    y += 40 * k
    center(d, w, y, sub, fit(d, sub, 56 * k, w * 0.9, 500), MUTED)
    y += 120 * k
    shot = Image.open(RAW / raw).convert("RGB")
    if phone == "fit":  # 整支露出、底部留 70 的邊
        phone = (h - 70 * k - 18 * k - (y + 30 * k)) / k * shot.width / shot.height
    sc = phone * k / shot.width
    pw, ph = int(shot.width * sc), int(shot.height * sc)
    x, top = (w - pw) // 2, int(y + 30 * k)
    r, b = int(92 * k * phone / 1000), int(18 * k)
    im = shadow(im, (x - b, top - b, x + pw + b, top + ph + b), r + b, int(w * 0.025))
    ImageDraw.Draw(im).rounded_rectangle([x - b, top - b, x + pw + b, top + ph + b], r + b, fill=BEZEL)
    im.paste(shot.resize((pw, ph), Image.LANCZOS), (x, top), mask((pw, ph), r))
    for x0, y0, x1, y1, zoom, rad in pops or []:
        piece = shot.crop((x0, y0, x1, y1))
        qw, qh = int(piece.width * sc * zoom), int(piece.height * sc * zoom)
        cx, cy = x + (x0 + x1) / 2 * sc, top + (y0 + y1) / 2 * sc
        qx = int(min(max(cx - qw / 2, 14 * k), w - qw - 14 * k))
        qy = int(min(cy - qh / 2, h - qh - 30 * k))
        qr = int(rad * sc * zoom)
        im = shadow(im, (qx, qy, qx + qw, qy + qh), qr, int(w * 0.022), alpha=90, dy=16)
        im.paste(piece.resize((qw, qh), Image.LANCZOS), (qx, qy), mask((qw, qh), qr))
    return im.convert("RGB")


def main():
    out69, alt = OUT / "6.9", OUT / "備選"
    for p in (out69, alt):
        shutil.rmtree(p, ignore_errors=True)
        p.mkdir(parents=True)
    for s in SHOTS:
        compose(SIZE, **s).save(out69 / f"{s['name']}.png", optimize=True)
    for s in ALTS:
        compose(SIZE, **s).save(alt / f"{s['name']}.png", optimize=True)
    # 總覽給人看（不用上傳）：縮小並排，一排 4 張
    W = 330
    H = int(W * SIZE[1] / SIZE[0])
    gap, cols = 16, 4
    rows = (len(SHOTS) + cols - 1) // cols
    sheet = Image.new("RGB", (W * cols + gap * (cols + 1), H * rows + gap * (rows + 1)), (255, 255, 255))
    for i, s in enumerate(SHOTS):
        im = Image.open(out69 / f"{s['name']}.png").resize((W, H), Image.LANCZOS)
        sheet.paste(im, (gap + (i % cols) * (W + gap), gap + (i // cols) * (H + gap)))
    sheet.save(OUT / "總覽.png", optimize=True)
    print("完成", len(SHOTS), "張＋備選", len(ALTS), "張")


if __name__ == "__main__":
    main()
