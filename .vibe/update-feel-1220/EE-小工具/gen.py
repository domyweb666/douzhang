"""產生「專注部落 小工具版面」畫布的檔案（比較稿，不是程式）。

用法（在 worktree 根目錄）：python .vibe/update-feel-1220/EE-小工具/gen.py <輸出根目錄>
輸出 <輸出根目錄>/project/：每張畫板一個 .dc.html 與 canvas.json；另外寫 <輸出根目錄>/preview/ 不用畫布也打得開的 html。
像素圖與點陣數字直接從 Swift 讀（PixelArt*.swift、PixelDigitArt.swift、LogoFireView.swift），畫成行內 SVG，不上傳圖。
小工具都畫成實際大小的兩倍（小 158→316、中 338→676）。
"""

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
UI = ROOT / "ios-native" / "Douzhang" / "UI"
# 12-25 動工後：營火的格子與點陣數字搬到 Shared（app 與小工具讀同一份）
SHARED = ROOT / "ios-native" / "Shared"
OUT = Path(sys.argv[1])

INK, SUB = "#2B2329", "#4A4048"
PLUM, PARCH, PARCH_HI, PARCH_LO = "#49334F", "#F4E9CF", "#FBF4E2", "#E6D6AE"
SKY, DAWN, GRASS, SOIL, SOIL_HI, GOLD = "#A9D6EA", "#C6DDEC", "#9CC873", "#5B4032", "#7C5A44", "#E0A82E"
WALL = "#6E7F8C"
PAL = {
    "k": "2B2329", "w": "FFFFFF", "c": "E9D8B8", "g": "B9B2A6", "G": "7F786E", "b": "B5824F", "B": "7A5231",
    "y": "E8C96A", "Y": "C39A3E", "l": "8CC25A", "L": "4E8B3A", "r": "E8542E", "o": "F29E38", "f": "FFD95A",
    "s": "F2C9A0", "u": "7CC4E8", "U": "3E7CB1", "n": "4A3A2C", "p": "A98BE0", "P": "6F54A8", "m": "D09A4A",
    "T": "F04438", "t": "A8322B", "i": "9AA7B4", "I": "5C6975", "a": "F1ECE0", "A": "CFC6B4", "e": "C96F4A", "E": "9A4E33",
}
MONO = {**{k: "FFFFFF" for k in PAL}, "r": "9A9AA0", "o": "C8C8CE", "f": "F2F2F4", "w": "FFFFFF", "k": "", "B": "6A6A70", "b": "8A8A90", "g": "8E8E94", "G": "6A6A70"}
TC = "font-family: 'Noto Sans TC', system-ui, sans-serif"


def sprites():
    found = {}
    for path in sorted(UI.glob("PixelArt*.swift")):
        src = path.read_text(encoding="utf-8")
        for m in re.finditer(r"static let (\w+) = PixelSprite\(\[(.*?)\]\)", src, re.S):
            found.setdefault(m.group(1), re.findall(r'"([^"]+)"', m.group(2)))
    fire = (SHARED / "LogoFireGrid.swift").read_text(encoding="utf-8")
    for m in re.finditer(r"static let (\w+) = \[(.*?)\]", fire, re.S):
        found.setdefault(m.group(1), re.findall(r'"([^"]+)"', m.group(2)))
    return found


def glyphs():
    src = (SHARED / "PixelDigitArt.swift").read_text(encoding="utf-8")
    return {m.group(1): re.findall(r'"([#.]+)"', m.group(2)) for m in re.finditer(r'"(.)": \[(.*?)\]', src, re.S)}


ART, GLYPH = sprites(), glyphs()


def runs(row, keep):
    out, x = [], 0
    while x < len(row):
        ch, start = row[x], x
        while x < len(row) and row[x] == ch:
            x += 1
        if keep(ch):
            out.append((start, x - start, ch))
    return out


def sp(name, unit, pal=PAL, extra=""):
    rows = ART[name]
    w, h = max(len(r) for r in rows), len(rows)
    rects = "".join(
        f'<rect x="{x}" y="{y}" width="{n}" height="1" fill="#{pal[ch]}"></rect>'
        for y, row in enumerate(rows)
        for x, n, ch in runs(row, lambda c: bool(pal.get(c)))
    )
    return f'<svg aria-hidden="true" viewBox="0 0 {w} {h}" shape-rendering="crispEdges" style="width: {w * unit}px; height: {h * unit}px; display: block; flex: none; {extra}">{rects}</svg>'


def px(text, cell, color=INK, extra=""):
    x, rects, tall = 0, "", 9
    for ch in text:
        rows = GLYPH[ch]
        tall = len(rows)
        for y, row in enumerate(rows):
            for start, n, _ in runs(row, lambda c: c == "#"):
                rects += f'<rect x="{x + start}" y="{y}" width="{n}" height="1"></rect>'
        x += len(rows[0]) + 2
    w = x - 2
    return f'<svg role="img" aria-label="{text}" viewBox="0 0 {w} {tall}" shape-rendering="crispEdges" fill="{color}" style="width: {w * cell}px; height: {tall * cell}px; display: block; flex: none; {extra}">{rects}</svg>'


def frame(u=4, color=INK):
    return f"box-shadow: 0 -{u}px 0 0 {color}, 0 {u}px 0 0 {color}, -{u}px 0 0 0 {color}, {u}px 0 0 0 {color}"


def t(text, size, color=INK, weight=700, extra=""):
    return f'<span style="font-size: {size}px; font-weight: {weight}; color: {color}; line-height: 1.2; white-space: nowrap; {extra}">{text}</span>'


def row(inner, gap=12, extra=""):
    return f'<div style="display: flex; align-items: center; gap: {gap}px; {extra}">{inner}</div>'


def col(inner, gap=12, extra=""):
    return f'<div style="display: flex; flex-direction: column; gap: {gap}px; {extra}">{inner}</div>'


def at(left, top, inner, extra=""):
    return f'<div style="position: absolute; left: {left}px; top: {top}px; {extra}">{inner}</div>'


def widget(w, bg, inner, h=316):
    return f'<div style="width: {w}px; height: {h}px; flex: none; border-radius: 44px; overflow: hidden; position: relative; background: {bg}; box-sizing: border-box">{inner}</div>'


def button(label, w, fill=PLUM, ink="#FFFFFF", h=60, size=26):
    return f'<div style="width: {w}px; height: {h}px; flex: none; display: flex; align-items: center; justify-content: center; background: {fill}; {frame(4)}">{t(label, size, ink, 900)}</div>'


def bar(w, part, h=18, fill=GOLD, back=PARCH_LO, line=INK):
    return f'<div style="width: {w}px; height: {h}px; flex: none; background: {back}; {frame(4, line)}"><div style="width: {int(w * part)}px; height: {h}px; background: {fill}"></div></div>'


WEEK = [("一", 50), ("二", 110), ("三", 0), ("四", 75), ("五", 80), ("六", 0), ("日", 0)]
TODAY = 4


def week(ink=INK, sub=SUB, tall=150, on=PLUM, off="#B9A98A", title="這一週"):
    top = max(m for _, m in WEEK)
    bars = "".join(
        col(
            f'<div style="width: 26px; height: {max(4, int(tall * m / top)) if m else 4}px; background: {on if i == TODAY else off}"></div>'
            + t(d, 20, ink if i == TODAY else sub, 900 if i == TODAY else 500),
            6, "align-items: center; justify-content: flex-end",
        )
        for i, (d, m) in enumerate(WEEK)
    )
    return col(t(title, 22, sub) + row(bars, 14, f"align-items: flex-end; height: {tall + 34}px"), 10)


# ---- 甲 數字當家：羊皮紙，跟 app 的面板同一種紙 ----
def a_idle(w=316):
    return col(
        row(sp("lit", 3) + t("今天", 26)) + px("1:20", 9) + t("3 趟・換到 80 份", 21, SUB, 500) + button("開始 25 分", w - 64),
        13, "padding: 28px 32px",
    )


def a_focus(w=316):
    return col(
        row(sp("lit", 3) + t("專注中", 26))
        + row(px("24", 11) + t("分", 34, INK, 900), 10, "align-items: flex-end")
        + t("寫作・到 15:40", 21, SUB, 500)
        + bar(w - 64, 0.42),
        14, "padding: 28px 32px",
    )


def a_small(focus=False):
    return widget(316, PARCH, a_focus() if focus else a_idle())


def a_medium(focus=False):
    left = a_focus() if focus else a_idle()
    line = f'<div style="width: 4px; height: 252px; background: {INK}; opacity: 0.25; flex: none"></div>'
    return widget(676, PARCH, row(left + line + f'<div style="padding-left: 30px">{week()}</div>', 0))


# ---- 乙 部落當家：小工具就是一扇看得到部落的窗 ----
def scene(w, focus, wide):
    sky = DAWN if focus else SKY
    out = f'<div style="position: absolute; inset: 0; background: {sky}"></div>'
    out += f'<div style="position: absolute; left: 0; right: 0; top: 170px; bottom: 0; background: {GRASS}"></div>'
    out += f'<div style="position: absolute; left: 0; right: 0; top: 170px; height: 4px; background: {INK}; opacity: 0.35"></div>'
    out += at(w - 96 if not focus else w // 2 + 40, 26 if not focus else 14, sp("sun", 6))
    out += at(34, 30, sp("cloud", 5))
    out += at(18, 82, sp("tree", 6))
    out += at(w // 2 - 28, 150, sp("lit", 4))
    out += at(w - 110, 104, sp("tent", 6))
    out += at(w // 2 - 86, 152, sp("villagerRaise" if focus else "villagerStep", 5))
    out += at(w // 2 + 46, 156, sp("farmerRaise" if focus else "farmerStep", 5))
    if wide:
        out += at(170, 112, sp("totem", 6)) + at(w - 250, 132, sp("woodpile", 6)) + at(w - 370, 76, sp("pine", 6))
        out += at(250, 40, sp("cloud", 4)) + at(262, 152, sp("wheat", 5))
    return out


def b_strip(w, focus):
    if focus:
        inner = col(t("寫作", 20, SUB, 500) + row(px("24", 5) + t("分", 24, INK, 900), 6, "align-items: flex-end"), 2) + bar(w - 190, 0.42, 14)
    else:
        inner = col(t("今天", 20, SUB, 500) + px("1:20", 5), 4) + button("開始", 104 if w < 400 else 190, h=52, size=24)
    return f'<div style="position: absolute; left: 0; right: 0; bottom: 0; height: 92px; box-sizing: border-box; padding: 0 28px; background: {PARCH}; border-top: 4px solid {INK}; display: flex; align-items: center; justify-content: space-between; gap: 16px">{inner}</div>'


def b_small(focus=False):
    return widget(316, SKY, scene(316, focus, False) + b_strip(316, focus))


def b_medium(focus=False):
    return widget(676, SKY, scene(676, focus, True) + b_strip(676, focus))


# ---- 丙 營火當家：logo 的土棕底與那堆火，跟 icon、橫放大時鐘同一家 ----
def c_small(focus=False, bg=SOIL, ink=PARCH, sub="#E6D6AE"):
    if focus:
        inner = sp("lit", 9) + row(px("24", 8, ink) + t("分", 30, ink, 900), 8, "align-items: flex-end") + t("寫作", 21, sub, 500)
    else:
        inner = sp("lit", 9) + px("1:20", 8, ink) + t("今天", 21, sub, 500)
    return widget(316, bg, col(inner, 12, "align-items: center; padding-top: 24px"))


def c_medium(focus=False):
    if focus:
        right = col(
            t("專注中・寫作", 24, "#E6D6AE", 500)
            + row(px("24", 11, PARCH) + t("分", 34, PARCH, 900), 10, "align-items: flex-end")
            + bar(300, 0.42, 18, "#FFD95A", SOIL_HI, INK),
            18,
        )
    else:
        right = col(
            t("今天・3 趟", 24, "#E6D6AE", 500) + px("1:20", 11, PARCH) + button("開始 25 分", 300, PARCH, INK),
            18,
        )
    return widget(676, SOIL, row(sp("lit", 14) + right, 44, "height: 316px; padding: 0 44px; box-sizing: border-box"))


# ---- 畫板 ----
def doc(title, body, w, h):
    return f"""<!doctype html>
<html lang="zh-Hant">
<head>
<meta charset="utf-8">
<title>{title}</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
<link href="https://fonts.googleapis.com/css2?family=Noto+Sans+TC:wght@400;500;700;900&display=swap" rel="stylesheet">
<style>
body{{margin:0}}
h1,p{{margin:0}}
</style>
</helmet>
{body}
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{{"$preview":{{"width":{w},"height":{h}}}}}'>
class Component extends DCLogic {{
renderVals() {{
return {{}};
}}
}}
</script>
</body>
</html>
"""


BW, BH = 1160, 980


def board(head, say, small, medium, bg=WALL):
    def line(label, focus):
        return col(t(label, 24, "#FFFFFF", 700) + row(small(focus) + medium(focus), 48), 16)

    body = (
        f'<h1 style="font-size: 44px; font-weight: 900; color: #FFFFFF; line-height: 1.2">{head}</h1>'
        f'<p style="font-size: 24px; font-weight: 500; color: #FFFFFF; line-height: 1.5; max-width: 1040px">{say}</p>'
        + line("還沒開始（小、中）", False)
        + line("專注中（小、中）", True)
    )
    return f'<div style="width: {BW}px; height: {BH}px; box-sizing: border-box; padding: 56px 60px; background: {bg}; display: flex; flex-direction: column; gap: 24px; {TC}">{body}</div>'


def lock_board():
    glass = "background: rgba(255,255,255,0.16)"
    white, soft = "#FFFFFF", "#D8DEE4"

    def circle(inner):
        return f'<div style="width: 144px; height: 144px; flex: none; border-radius: 50%; {glass}; position: relative; display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 8px">{inner}</div>'

    ring = '<svg aria-hidden="true" viewBox="0 0 144 144" style="position: absolute; inset: 0; width: 144px; height: 144px"><circle cx="72" cy="72" r="64" fill="none" stroke="rgba(255,255,255,0.3)" stroke-width="10"></circle><circle cx="72" cy="72" r="64" fill="none" stroke="#FFFFFF" stroke-width="10" stroke-dasharray="169 402" transform="rotate(-90 72 72)"></circle></svg>'

    def rect(inner):
        return f'<div style="width: 320px; height: 144px; flex: none; border-radius: 28px; {glass}; box-sizing: border-box; padding: 0 24px; display: flex; align-items: center; gap: 18px">{inner}</div>'

    idle = row(
        circle(sp("lit", 4, MONO) + px("1:20", 3, white))
        + rect(sp("lit", 6, MONO) + col(t("今天", 22, soft, 500) + t("1 小時 20 分", 28, white, 900) + t("3 趟", 22, soft, 500), 2)),
        32,
    )
    focus = row(
        circle(ring + px("24", 5, white) + t("分", 20, white, 700))
        + rect(sp("lit", 6, MONO) + col(t("寫作", 22, soft, 500) + t("剩 24 分", 28, white, 900) + bar(170, 0.42, 10, white, "rgba(255,255,255,0.3)", "rgba(255,255,255,0)"), 6)),
        32,
    )
    body = (
        '<h1 style="font-size: 44px; font-weight: 900; color: #FFFFFF; line-height: 1.2">鎖定畫面</h1>'
        '<p style="font-size: 24px; font-weight: 500; color: #FFFFFF; line-height: 1.5">系統只給單色，三種方向在這裡長得一樣：圓的、長的、時間上面那一行字。</p>'
        + col(t("時間上面那一行", 24, soft) + t("專注部落・今天 1 小時 20 分", 30, white, 700), 10)
        + col(t("還沒開始（圓、長）", 24, soft) + idle, 16)
        + col(t("專注中（圓、長）", 24, soft) + focus, 16)
    )
    return f'<div style="width: 640px; height: 820px; box-sizing: border-box; padding: 56px 60px; background: #26323D; display: flex; flex-direction: column; gap: 30px; {TC}">{body}</div>'


def standby_board():
    ours = col(sp("lit", 18) + row(px("24", 14, "#F2F2F4") + t("分", 44, "#F2F2F4", 900), 12, "align-items: flex-end") + t("寫作", 30, "#8E8E93", 500), 20, "align-items: center")
    other = f'<div style="width: 560px; height: 560px; flex: none; border-radius: 60px; border: 4px dashed #48484A; box-sizing: border-box; display: flex; align-items: center; justify-content: center">{t("旁邊是別的小工具（時鐘、日曆）", 26, "#8E8E93", 500)}</div>'
    body = (
        col(
            '<h1 style="font-size: 44px; font-weight: 900; color: #FFFFFF; line-height: 1.2">待機模式（充電時橫放）</h1>'
            '<p style="font-size: 24px; font-weight: 500; color: #C7C7CC; line-height: 1.5">系統把小的那一張放大、拿掉底色，放在黑底上。不用另外做，但只有丙那種「火＋數字」放大後還好看。</p>',
            12,
        )
        + row(f'<div style="width: 560px; height: 560px; flex: none; display: flex; align-items: center; justify-content: center">{ours}</div>' + other, 80, "justify-content: center")
    )
    return f'<div style="width: 1420px; height: 860px; box-sizing: border-box; padding: 56px 60px; background: #000000; display: flex; flex-direction: column; gap: 36px; {TC}">{body}</div>'


FILES = {
    "Main.dc.html": ("甲 數字當家", board("甲 數字當家", "跟 app 裡的面板同一種紙。今天做了多久最大，下面一顆鈕直接開始。中的右邊多一排這一週。", a_small, a_medium), (BW, BH)),
    "B.dc.html": ("乙 部落當家", board("乙 部落當家", "小工具是一扇看得到部落的窗。專注中天色變亮、村民舉手。數字退到下面那條紙上。", b_small, b_medium), (BW, BH)),
    "C.dc.html": ("丙 營火當家", board("丙 營火當家", "logo 的土棕底與那堆火，跟 icon、橫放大時鐘同一家。小的不放鈕，點了開 app；中的才有鈕。", c_small, c_medium), (BW, BH)),
    "Lock.dc.html": ("鎖定畫面", lock_board(), (640, 820)),
    "Standby.dc.html": ("待機模式", standby_board(), (1420, 860)),
}
POS = {"Main.dc.html": (0, 0), "B.dc.html": (BW + 80, 0), "C.dc.html": ((BW + 80) * 2, 0), "Lock.dc.html": (0, BH + 420), "Standby.dc.html": (720, BH + 420)}

project, preview = OUT / "project", OUT / "preview"
project.mkdir(parents=True, exist_ok=True)
preview.mkdir(parents=True, exist_ok=True)
boards = {}
for name, (title, body, (w, h)) in FILES.items():
    (project / name).write_text(doc(title, body, w, h), encoding="utf-8", newline="\n")
    (preview / name.replace(".dc.html", ".html")).write_text(
        f'<!doctype html><html lang="zh-Hant"><head><meta charset="utf-8"><title>{title}</title><link href="https://fonts.googleapis.com/css2?family=Noto+Sans+TC:wght@400;500;700;900&display=swap" rel="stylesheet"><style>body{{margin:0}}h1,p{{margin:0}}</style></head><body>{body}</body></html>',
        encoding="utf-8", newline="\n",
    )
    x, y = POS[name]
    boards[name] = {"x": x, "y": y, "w": w, "h": h, "title": title}
    print(name, w, h, len(body))

index = {
    "v": 3,
    "createdOnFiles": {"v": 1, "at": "2026-12-25T09:20:00Z"},
    "title": "專注部落 小工具版面",
    "launch": {"view": "canvas"},
    "pages": [],
    "boards": boards,
    "order": list(FILES),
    "notes": {
        "t1": {"x": 0, "y": -300, "text": "桌面小工具：三個方向，挑一個", "kind": "title1", "maxW": BW * 3 + 160},
        "t2": {"x": 0, "y": BH + 120, "text": "鎖定畫面與待機模式：跟著來的", "kind": "title1", "maxW": 2140},
        "s1": {
            "x": -520, "y": 0, "w": 420, "fill": "blue",
            "text": "怎麼看\n· 每張都畫成實際的兩倍大。小的是主畫面 2×2 格，中的是 4×2 格。\n· 上排還沒開始，下排專注中。\n· 數字是假資料：今天 1 小時 20 分、3 趟。\n\n挑一個方向就好，也可以說「小的要丙、中的要乙」這種混搭。",
        },
        "s2": {
            "x": -520, "y": 420, "w": 420, "fill": "orange",
            "text": "系統的限制\n· 小工具裡會每秒跳的數字，只能用系統自己的字。所以像素數字只寫「剩幾分」，一分鐘換一次。要看秒，動態島那張卡有。\n· 鈕可以直接按，不用開 app：按「開始」就照上次的標籤與長度開始。\n· 小工具裡的東西不會動：火不晃、村民不走。",
        },
        "s3": {
            "x": -520, "y": BH + 420, "w": 420, "fill": "green",
            "text": "這一排不用挑\n· 鎖定畫面只有單色，三個方向在這裡是同一張。\n· 待機模式是系統把小的那張放大，不用另外做。\n\n都放免費。",
        },
    },
    "designSystems": [],
}
(project / "canvas.json").write_text(json.dumps(index, ensure_ascii=False, indent=1), encoding="utf-8", newline="\n")
print("canvas.json ok")
