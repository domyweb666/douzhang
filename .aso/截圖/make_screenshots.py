# 番茄小丸子商店展示圖：模擬器截圖（1206×2622）＋兩行大標＋一句描述 → 6.9 吋（1320×2868）PNG。
# 版型照豆鍵（E:\豆鍵\.aso\截圖\make_screenshots.py）：手機放大、從底部出血，重點那一塊可以放大跳出手機框。
# 顏色換成番茄小丸子：底奶油白 #F6F3ED、大標深藕紫 #49334F、第二行番茄紅。
# App 畫面本身也是奶油白，所以手機一定要有深色邊框才分得開。
#
# 2026-12-22 改成部落版 1.1.0 的清單（對應與理由在 1.1-截圖計畫.md）。1.0 那八張（罐子、傾斜手機）作廢。
# 用法：
#   python -I .aso/截圖/make_screenshots.py --check   只看 raw/ 缺哪幾張，不動 out/
#   python -I .aso/截圖/make_screenshots.py           合成繁中那組 → out/6.9/
#   python -I .aso/截圖/make_screenshots.py --en      另外多出英文字那組 → out/en-GB/6.9/（預設不出，沿用繁中）
#   加 --all 連選做的兩張一起出
# 原圖來源：GitHub Actions 的 ios-native-ci 跑完的 screens 附件（場景名見 ios-native/scripts/screens.sh），
# 把 SHOTS 用到的那幾張 png 放進 raw/，檔名不要改。要用 tfn-19 同一份程式跑出來的那一輪，舊的 raw 不要混用。
# 輸出：out/6.9/（asc_screenshots.py 上傳讀這裡，檔名排序就是商店順序）、out/總覽.png。
# raw/ 缺任何一張就停，out/ 原樣不動。
import shutil
import sys
from pathlib import Path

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

# name 檔名｜raw 原圖｜title 大標（兩行時第二行番茄紅）｜sub 描述句｜name_en、title_en、sub_en 英文那組
# phone 手機寬（1206 寬時），預設 1000、底部出血；"fit" 是整支露出、收在底部上方
#   部落的地面在畫面下半，出血會把它切掉，所以部落那幾張一律 "fit"
# pops 把原圖裡的一塊稍微放大、跳出手機外：[(x0, y0, x1, y1, 倍率, 圓角)]，座標是原圖像素
SHOTS = [
    # 農耕時代、蓋了幾樣、一個工地：開始鈕、物資列、部落都在一張裡
    dict(name="01-部落", raw="35-tribe-built.png", phone="fit",
         title=["番茄鐘", "專注的時間拿去蓋部落"], sub="專注一分鐘，換一份物資",
         name_en="01-village", title_en=["A Pomodoro timer", "that builds a village"],
         sub_en="Each focused minute earns one unit of supplies"),
    # 計時中剛開始：太陽剛冒頭、清晨色
    dict(name="02-太陽", raw="48-focus-dawn.png", phone="fit",
         title=["計時的時候", "部落的太陽升起來"], sub="番茄從綠變紅，紅了就是到點",
         name_en="02-sunrise", title_en=["While the timer runs", "the sun rises"],
         sub_en="The tomato turns red when time's up"),
    # 點空地開的選單（半頁）。上面的數字是物資份數，不是錢
    dict(name="03-選地", raw="40-tribe-menu.png", phone="fit",
         title=["點一塊空地", "自己選要蓋什麼"], sub="小東西 50 份，大房子可以先送一部分",
         name_en="03-build", title_en=["Tap an empty plot", "choose what to build"],
         sub_en="Small things cost 50. Pay for houses in parts"),
    # 村民定格在舉手那一格、地上有光點
    dict(name="04-村民拜", raw="45-tribe-worship.png", phone="fit",
         title=["物資送過去", "村民會拜"], sub="一個標籤一種物資：工作換石頭，閱讀換顏料",
         name_en="04-bow", title_en=["Send supplies", "the villagers bow"],
         sub_en="Each tag earns its own: Work gives stone, Reading pigment"),
    # 點蓋好的房子（半頁）：「這幾顆番茄蓋的」那一區
    dict(name="05-哪幾顆", raw="44-tribe-done.png", phone="fit",
         title=["這棟房子", "是哪幾顆番茄蓋的"], sub="點蓋好的房子就看得到",
         name_en="05-sources", title_en=["Which tomatoes", "paid for this house"],
         sub_en="Tap any finished building to see"),
    # 城邦時代、六排蓋到八成滿
    dict(name="06-城邦", raw="54-tribe-city.png", phone="fit",
         title=["專注滿 500 小時", "部落變成城邦"], sub="石器、農耕、青銅、鐵器、城邦，每個時代多開一排地",
         name_en="06-city", title_en=["500 hours of focus", "and it's a city-state"],
         sub_en="Five ages, each with one more row of plots"),
    # 12-15 定案用月曆，字沒變
    dict(name="07-番茄架", raw="10-rack-month.png",
         title=["每天做了什麼", "番茄架上看得到"], sub="天、3 天、週、月",
         name_en="07-rack", title_en=["What you did each day", "is on the rack"],
         sub_en="Day, 3-day, week and month views"),
    # 設定捲到「資料」那區：匯出備份露出。iCloud 那列要買了才列，模擬器沒買，拍不到
    dict(name="08-不用帳號", raw="31-settings-data.png",
         title=["不用帳號", "番茄存在手機裡"], sub="可以匯出備份，iCloud 同步預設關",
         name_en="08-no-account", title_en=["No account", "tomatoes stay on your phone"],
         sub_en="Export a backup. iCloud sync is off by default"),
]

# 選做（--all 才出）：深色的城邦、主題頁。22-full 會出現價格，不能用；25-theme 底下的「購買」區被出血切掉，看不到價格
EXTRA = [
    dict(name="09-深色", raw="55-tribe-city-dark.png", phone="fit",
         title=["晚上也不刺眼"], sub="外觀預設跟著手機，也能自己選深色",
         name_en="09-dark", title_en=["Easy on the eyes at night"],
         sub_en="Follows your phone, or pick dark yourself"),
    dict(name="10-完整版", raw="25-theme.png",
         title=["完整版付一次", "一直能用"], sub="iCloud 同步、擋 app、聚焦模式、另外六套主題",
         name_en="10-full", title_en=["Pay once", "keep the full version"],
         sub_en="iCloud sync, app blocking, Focus mode, six more themes"),
]


def font(size, weight=900):
    from PIL import ImageFont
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
    from PIL import Image
    w, h = size
    col = Image.new("RGB", (1, h))
    for y in range(h):
        t = y / (h - 1)
        col.putpixel((0, y), tuple(int(a + (b - a) * t) for a, b in zip(BG_TOP, BG_BOTTOM)))
    return col.resize(size)


def mask(size, radius):
    from PIL import Image, ImageDraw
    ss = 3
    m = Image.new("L", (size[0] * ss, size[1] * ss), 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, size[0] * ss - 1, size[1] * ss - 1], radius * ss, fill=255)
    return m.resize(size, Image.LANCZOS)


def shadow(im, box, radius, blur, alpha=70, dy=18):
    from PIL import Image, ImageDraw, ImageFilter
    sh = Image.new("RGBA", im.size, (0, 0, 0, 0))
    x0, y0, x1, y1 = box
    ImageDraw.Draw(sh).rounded_rectangle([x0, y0 + dy, x1, y1 + dy], radius, fill=(*SHADOW, alpha))
    return Image.alpha_composite(im.convert("RGBA"), sh.filter(ImageFilter.GaussianBlur(blur))).convert("RGB")


def compose(size, raw, title, sub, phone=1000, pops=None):
    from PIL import Image, ImageDraw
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


def render(shots, folder, sheet_path, english=False):
    """合成一組，再拼一張總覽給人看（不用上傳）：縮小並排，一排 4 張。"""
    from PIL import Image
    shutil.rmtree(folder, ignore_errors=True)
    folder.mkdir(parents=True)
    names = []
    for s in shots:
        name = s["name_en"] if english else s["name"]
        title = s["title_en"] if english else s["title"]
        sub = s["sub_en"] if english else s["sub"]
        compose(SIZE, s["raw"], title, sub, phone=s.get("phone", 1000), pops=s.get("pops")) \
            .save(folder / f"{name}.png", optimize=True)
        names.append(name)
    wide = 330
    high = int(wide * SIZE[1] / SIZE[0])
    gap, cols = 16, 4
    rows = (len(names) + cols - 1) // cols
    sheet = Image.new("RGB", (wide * cols + gap * (cols + 1), high * rows + gap * (rows + 1)), (255, 255, 255))
    for i, name in enumerate(names):
        im = Image.open(folder / f"{name}.png").resize((wide, high), Image.LANCZOS)
        sheet.paste(im, (gap + (i % cols) * (wide + gap), gap + (i // cols) * (high + gap)))
    sheet.save(sheet_path, optimize=True)


def main():
    shots = SHOTS + (EXTRA if "--all" in sys.argv else [])
    if not 1 <= len(shots) <= 10:
        raise SystemExit(f"一組要 1～10 張，現在 {len(shots)} 張")
    missing = [s["raw"] for s in shots if not (RAW / s["raw"]).exists()]
    print(f"清單 {len(shots)} 張：", "、".join(s["raw"].removesuffix(".png") for s in shots))
    if missing:
        raise SystemExit("raw/ 還缺：" + "、".join(missing) + "\n等 CI 截圖出來放進 raw/ 再跑。out/ 沒動。")
    if "--check" in sys.argv:
        print("raw/ 都齊了。沒合成。")
        return
    render(shots, OUT / "6.9", OUT / "總覽.png")
    print("完成繁中", len(shots), "張 → out/6.9/")
    if "--en" in sys.argv:
        render(shots, OUT / "en-GB" / "6.9", OUT / "總覽-en.png", english=True)
        print("完成英文", len(shots), "張 → out/en-GB/6.9/")


if __name__ == "__main__":
    main()
