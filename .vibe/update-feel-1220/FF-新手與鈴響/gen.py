"""FF 比較頁：題一（新使用者的前兩趟）、題二（鈴響頁）。只畫圖，不是 app 程式。

用法（在哪裡跑都可以）：python gen.py [現有截圖的資料夾]
輸出：同資料夾的 index.html（單檔，圖都內嵌）、題一.png、題二.png。
像素圖、色碼、點陣數字直接從 Swift 讀；版面數字照 TokensPixel*、PixelFieldLayout、HomeSkyline 算。
每一格手機先用 Edge 照 402×874 點、三倍畫成圖，跟真機截圖同一個大小（1206×2622），再放進頁面。
"""

import base64
import io
import json
import math
import re
import sys
from pathlib import Path

from PIL import Image, ImageDraw
from playwright.sync_api import sync_playwright

HERE = Path(__file__).resolve().parent
APP = HERE.parents[2] / "ios-native" / "Douzhang"
SHARED = APP.parent / "Shared"
SHOTS = Path(sys.argv[1]) if len(sys.argv) > 1 else None

read = lambda p: p.read_text(encoding="utf-8")
rgb = lambda h: tuple(int(h[i : i + 2], 16) for i in (0, 2, 4))

# ---------- 從 Swift 讀素材 ----------
ART = {}
for path in sorted((APP / "UI").glob("PixelArt*.swift")):
    for m in re.finditer(r"static let (\w+)(?:: PixelSprite)? = PixelSprite\(\[(.*?)\]\)", read(path), re.S):
        ART.setdefault(m[1], re.findall(r'"([^"]*)"', m[2]))
for m in re.finditer(r"static let (small|large) = PixelSprite\(\[(.*?)\]\)", read(APP / "UI/FlagView.swift"), re.S):
    ART["flag_" + m[1]] = re.findall(r'"([^"]*)"', m[2])
GLYPH = {m[1]: re.findall(r'"([#.]+)"', m[2]) for m in re.finditer(r'"(.)": \[(.*?)\]', read(SHARED / "PixelDigitArt.swift"), re.S)}
INKS = [{}, {}]
for m in re.finditer(r'"(.)": TintPair\(0x(\w{6}), 0x(\w{6})\)', read(APP / "Design/TokensTribeArt.swift")):
    INKS[0][m[1]], INKS[1][m[1]] = rgb(m[2]), rgb(m[3])
LOOK = {}
for m in re.finditer(r"static let (\w+)Look = TribeArtLook\((.*?)\n    \)", read(APP / "Design/TokensTribeLooks.swift"), re.S):
    LOOK[m[1]] = {k: (rgb(a), rgb(b)) for k, a, b in re.findall(r"(\w+): TintPair\(0x(\w{6}), 0x(\w{6})\)", m[2])}
    LOOK[m[1]]["speckWidth"] = int(re.search(r"speckWidth: (\d+)", m[2])[1])
DECOR = {}
for m in re.finditer(r"static let (\w+) = PixelDecor\((.*?)\n    \)", read(APP / "UI/PixelArtDecors.swift"), re.S):
    tile = re.search(r"tile: (\w+)", m[2])[1]
    DECOR[m[1]] = {
        "tile": None if tile == "nil" else tile,
        "far": [(a, float(b)) for a, b in re.findall(r"sprite: (\w+), share: ([\d.]+)", m[2])],
        "clouds": "clouds: []" not in m[2],
    }
tone = dict(re.findall(r"^\s+(red|yellow|orange|green|pink): 0x(\w{6})", read(APP / "Design/TomatoTints.swift"), re.M)[:5])
TAG = {"一般": rgb(tone["red"]), "工作": rgb(tone["pink"]), "閱讀": rgb(tone["orange"]), "學習": rgb(tone["yellow"]), "運動": rgb(tone["green"])}
hexs = lambda c: "#%02X%02X%02X" % c

# 像素介面的顏色（TokensPixel.swift）
UI = {}
src = read(APP / "Design/TokensPixel.swift")
for name, key in [("line", "lineTint"), ("ink", "inkTint"), ("sub", "inkSubTint"), ("soil", "soilTint"), ("soilHi", "soilHi"), ("goldSoft", "goldSoft"), ("gold", "goldTint")]:
    UI[name] = re.search(rf"static let {key} = TintPair\(0x(\w+), 0x(\w+)\)", src).groups()
plum = re.search(r"static let plum = PixelPalette\((.*?)\n    \)", src, re.S)[1]
for key, a, b in re.findall(r"(\w+): TintPair\(0x(\w+), 0x(\w+)\)", plum):
    UI[key] = (a, b)

W, H = 402, 874
DECK = 727  # 土層那條線的上緣：874 − 144 − 3
UNIT = 10  # 場景一格幾個螢幕像素（1206 / 120）
CELL = UNIT / 3


# ---------- 場景 ----------
class Scene:
    """照 PixelFieldPainter 的順序畫。單位都是螢幕像素（三倍）。"""

    def __init__(self, era, dark=False, w=W, h=DECK, horizon=None, rows=4, opened=None, unit=UNIT, haze=None):
        self.era, self.dark, self.unit = era, int(dark), unit
        self.w, self.h = round(w * 3), round(h * 3)
        self.rows = rows
        self.opened = opened if opened is not None else {"stone": 2, "farming": 3}[era]
        natural = (24 + rows * 20) * unit
        self.hz = self.h - natural if horizon is None else round(horizon * 3)
        self.cols = self.w // unit
        self.edge = (self.cols - 114) // 2
        self.im = Image.new("RGB", (self.w, self.h), LOOK[era]["sky"][self.dark])
        self.d = ImageDraw.Draw(self.im, "RGBA")

    def stamp(self, name, col, foot, inks=None, rows=None, alpha=None, unit=None):
        u = unit or self.unit
        art = rows if rows is not None else ART[name]
        ink = inks or INKS[self.dark]
        x0, y0 = round(col * self.unit), foot - len(art) * u
        for y, line in enumerate(art):
            x = 0
            while x < len(line):
                n = 1
                while x + n < len(line) and line[x + n] == line[x]:
                    n += 1
                if line[x] in ink:
                    c = ink[line[x]]
                    fill = c if alpha is None else (*alpha[0], round(255 * alpha[1]))
                    self.d.rectangle([x0 + x * u, y0 + y * u, x0 + (x + n) * u - 1, y0 + (y + 1) * u - 1], fill=fill)
                x += n

    def dyed(self, color):
        k = INKS[self.dark]["k"]
        shade = tuple(round(color[i] * 0.72 + k[i] * 0.28) for i in range(3))
        return {**INKS[self.dark], "T": color, "t": shade}

    def col(self, share, width):
        return round((self.cols - width) * share)

    def foot(self, row):
        return self.h - (19 + (self.rows - 1 - row) * 20) * self.unit

    @property
    def front(self):
        return self.h - 4 * self.unit

    def beside(self, foot_pt):
        """太陽在大時間右邊、雲在左邊。"""
        foot = round(foot_pt * 3)
        self.stamp("sun", self.col(0.96, 10), foot)
        if DECOR[self.era]["clouds"]:
            self.stamp("cloud", self.col(0.04, 16), foot - 2 * self.unit)
        return self

    def arc(self, top, cells, done):
        cell = self.unit / 3
        x0, x1 = 9 * cell, self.w / 3 - 9 * cell
        base = self.hz / 3 - 20 * cell
        at = lambda s: ((x0 + x1) / 2 - (x1 - x0) / 2 * math.cos(math.pi * s), base - (base - top) * math.sin(math.pi * s))
        side = 2 * self.unit
        for i in range(cells):
            x, y = at((i + 0.5) / cells)
            x, y = int(x * 3) - side // 2, int(y * 3) - side // 2
            fill = (0xE8, 0xA2, 0x3A) if i < done else [(0x8F, 0xB3, 0xC8), (0x41, 0x60, 0x7C)][self.dark]
            self.d.rectangle([x, y, x + side - 1, y + side - 1], fill=fill)
        x, y = at(done / cells)
        s = 10 * self.unit
        self.stamp("sun", (int(x * 3) - s // 2) / self.unit, int(y * 3) + s // 2)
        return self

    def earth(self, far=None):
        L, u, k = LOOK[self.era], self.unit, self.dark
        self.d.rectangle([0, self.hz - 3 * u, self.w, self.hz - 1], fill=L["haze"][k])
        self.d.rectangle([0, self.hz, self.w, self.h], fill=L["ground"][k])
        self.d.rectangle([0, self.hz, self.w, self.hz + u - 1], fill=L["ridge"][k])
        sw = L["speckWidth"]
        for row in range(3, (self.h - self.hz) // u, 3):
            for c in range(self.cols - sw):
                if (c * 7 + row * 13) % 29 == 0:
                    self.d.rectangle([c * u, self.hz + row * u, (c + sw) * u - 1, self.hz + (row + 1) * u - 1], fill=L["speck"][k])
        foot = self.hz + 2 * u
        dec = DECOR[self.era]
        if dec["tile"]:
            for c in range(0, self.cols + 1, len(ART[dec["tile"]][0])):
                self.stamp(dec["tile"], c, foot)
        for name, share in far if far is not None else dec["far"]:
            self.stamp(name, self.col(share, len(ART[name][0])), foot)
        return self

    def plots(self, things=None, planting=False, picked=None):
        """things：{(排, 欄): (圖, 標籤色, 蓋到幾成)}"""
        u, k = self.unit, self.dark
        mark = [(0x2B, 0x23, 0x29), (0xF2, 0xE8, 0xDA)][k]
        gold = [(0xE0, 0xA1, 0x00), (0xF2, 0xC1, 0x4E)][k]
        for row in range(self.rows):
            for c in range(6):
                left, foot = self.edge + c * 19, self.foot(row)
                thing = (things or {}).get((row, c))
                if row >= self.opened:
                    self.d.rectangle([(left + 1) * u, foot - 15 * u, (left + 18) * u - 1, foot - 1], fill=(*mark, 20))
                elif thing:
                    name, color, share = thing
                    art = ART[name]
                    at = left + (19 - len(art[0])) // 2
                    if share < 1:
                        self.stamp(name, at, foot, alpha=((0x8E, 0x8E, 0x93), 0.35))
                    keep = max(1, round(len(art) * share))
                    self.stamp(name, at, foot, inks=self.dyed(color), rows=art[-keep:])
                else:
                    fill = (*gold, 230) if planting else (*mark, 71)
                    x, y = (left + 9) * u, foot - 7 * u
                    self.d.rectangle([x - u, y, x + 2 * u - 1, y + u - 1], fill=fill)
                    self.d.rectangle([x, y - u, x + u - 1, y - 1], fill=fill)
                    self.d.rectangle([x, y + u, x + u - 1, y + 2 * u - 1], fill=fill)
        if picked:
            left, foot = (self.edge + picked[1] * 19) * u, self.foot(picked[0])
            self.d.rectangle([left, foot - 20 * u, left + 19 * u - 1, foot - 1], outline=(0xFF, 0xF6, 0xE0, 230), width=u)
        return self

    def fire(self, foot=None):
        self.stamp("campfire", (self.cols - 12) // 2, foot or self.front)
        return self

    def folk(self, *who, foot=None):
        """who：(圖, 第幾格)"""
        for name, c in who:
            self.stamp(name, c, foot or self.front)
        return self

    def spark(self, plot):
        left, foot = self.edge + plot[1] * 19, self.foot(plot[0])
        for i, rise in enumerate([5, 7, 4, 8, 6]):
            self.stamp("spark", left + 16 * i // 4, foot - (8 + (i % 2) * 4 + rise) * self.unit)
        return self

    def roam(self, name, c, row):
        self.stamp(name, c, self.foot(row) + 3 * self.unit)
        return self

    def html(self, x=0, y=0):
        return at(x, y, f'<img src="{data(self.im)}" style="width:{self.w / 3}px;height:{self.h / 3}px;display:block" alt="">')


def data(im):
    buf = io.BytesIO()
    im.save(buf, "PNG", optimize=True)
    return "data:image/png;base64," + base64.b64encode(buf.getvalue()).decode()


# ---------- 介面元件 ----------
DARK = 0
u_ = lambda key: "#" + UI[key][DARK]


def at(x, y, inner, extra=""):
    return f'<div style="position:absolute;left:{x}px;top:{y}px;{extra}">{inner}</div>'


def box(x, y, w, h, inner="", fill="parch", unit=3, depth=0, glint=None, extra=""):
    """像素框：w、h 是連線的大小，不含凸起；四個角各缺一格。"""
    L = u_("line")
    face = f"position:absolute;left:{unit}px;top:{unit}px;width:{w - 2 * unit}px;height:{h - 2 * unit}px;background:{u_(fill)};box-shadow:0 -{unit}px {L},0 {unit}px {L},-{unit}px 0 {L},{unit}px 0 {L}"
    if depth:
        face += f",0 {unit + depth}px {L}"
    if glint:
        face += f",inset 0 {unit}px {u_(glint)}"
    return f'<div style="position:absolute;left:{x}px;top:{y}px;width:{w}px;height:{h}px"><div style="{face};box-sizing:border-box;{extra}">{inner}</div></div>'


def txt(s, size, weight=400, color="ink", lh=None, extra=""):
    c = u_(color) if color in UI else color
    return f'<span class="t" style="font-size:{size}px;font-weight:{weight};color:{c};line-height:{lh or round(size * 1.32)}px;{extra}">{s}</span>'


def row(*inner, gap=8, extra=""):
    return f'<div style="display:flex;align-items:center;gap:{gap}px;{extra}">{"".join(inner)}</div>'


def center(y, h, inner, extra=""):
    return f'<div style="position:absolute;left:0;width:{W}px;top:{y}px;height:{h}px;display:flex;align-items:center;justify-content:center;{extra}">{inner}</div>'


def sq(tag, size=10, unit=2):
    return f'<span style="flex:none;box-sizing:border-box;width:{size + 2 * unit}px;height:{size + 2 * unit}px;background:{hexs(TAG[tag])};border:{unit}px solid {u_("line")}"></span>'


def px(text, cell, color="ink"):
    x, out = 0, ""
    for ch in text:
        for y, line in enumerate(GLYPH[ch]):
            for m in re.finditer("#+", line):
                out += f'<rect x="{x + m.start()}" y="{y}" width="{len(m[0])}" height="1"/>'
        x += len(GLYPH[ch][0]) + 2
    return f'<svg viewBox="0 0 {x - 2} 9" width="{(x - 2) * cell}" height="{9 * cell}" shape-rendering="crispEdges" fill="{u_(color)}" style="display:block;flex:none">{out}</svg>'


PIX = {
    "note": [[3, 1, 4, 1], [3, 1, 1, 5], [6, 1, 1, 4], [1, 5, 3, 2], [4, 4, 3, 2]],
    "pencil": [[5, 1, 2, 1], [4, 2, 3, 1], [3, 3, 3, 1], [2, 4, 3, 1], [1, 5, 3, 1], [1, 6, 2, 1]],
    "tree": [[3, 0, 2, 2], [3, 2, 1, 2], [1, 4, 6, 1], [1, 4, 1, 2], [6, 4, 1, 2], [0, 6, 3, 2], [5, 6, 3, 2]],
    "up": [[3, 2, 2, 1], [2, 3, 4, 1], [1, 4, 6, 1]],
    "down": [[1, 3, 6, 1], [2, 4, 4, 1], [3, 5, 2, 1]],
    "right": [[3, 1, 1, 1], [3, 2, 2, 1], [3, 3, 3, 1], [3, 4, 2, 1], [3, 5, 1, 1]],
}


def pix(name, size=16, color="ink"):
    rects = "".join(f'<rect x="{a}" y="{b}" width="{c}" height="{d}"/>' for a, b, c, d in PIX[name])
    return f'<svg viewBox="0 0 8 8" width="{size}" height="{size}" shape-rendering="crispEdges" fill="{u_(color)}" style="display:block;flex:none">{rects}</svg>'


def sprite(name, cell, tag=None):
    art, inks = ART[name], dict(INKS[DARK])
    if tag:
        k = inks["k"]
        inks["T"], inks["t"] = TAG[tag], tuple(round(TAG[tag][i] * 0.72 + k[i] * 0.28) for i in range(3))
    out = ""
    for y, line in enumerate(art):
        for m in re.finditer(r"(.)\1*", line):
            if m[1] in inks:
                out += f'<rect x="{m.start()}" y="{y}" width="{len(m[0])}" height="1" fill="{hexs(inks[m[1]])}"/>'
    w, h = len(art[0]), len(art)
    return f'<svg viewBox="0 0 {w} {h}" width="{w * cell}" height="{h * cell}" shape-rendering="crispEdges" style="display:block;flex:none">{out}</svg>'


flag = lambda tag, minutes: sprite("flag_small", {25: 2, 50: 3}[minutes], tag)


def status(time):
    """系統時間列。"""
    c = ["#000", "#FFF"][DARK]
    dots = "".join(f'<rect x="{i * 5}" y="7" width="3.4" height="3.4" rx="1" opacity=".3"/>' for i in range(4))
    icons = (
        f'<svg width="80" height="16" viewBox="0 0 80 16" fill="{c}">{dots}'
        '<path d="M34.5 13.8l2.6-3.1a4 4 0 0 0-5.2 0z"/><path d="M29.6 8.3a7.2 7.2 0 0 1 9.8 0" fill="none" stroke="%s" stroke-width="1.9"/><path d="M27 5.2a11 11 0 0 1 15 0" fill="none" stroke="%s" stroke-width="1.9"/>' % (c, c)
        + f'<rect x="50.5" y="2.5" width="23" height="11.5" rx="3.6" fill="none" stroke="{c}" opacity=".4"/><rect x="52" y="4" width="20" height="8.5" rx="2.2"/><rect x="75" y="6.4" width="1.6" height="4" rx=".8" opacity=".5"/></svg>'
    )
    return (
        at(42, 21, f'<div style="width:64px;text-align:center;font-family:\'Segoe UI\',sans-serif;font-size:17px;font-weight:600;line-height:24px;color:{c}">{time}</div>')
        + at(138, 14, '<div style="width:126px;height:37px;border-radius:19px;background:#000"></div>')
        + at(288, 25, icons)
    )


def plate(x, inner, w, right=False):
    left = 386 - w if right else x
    return box(left, 74, w, 44, row(*inner, extra="height:100%;justify-content:center"), "parch")


def plates(era="石器時代"):
    return plate(16, [txt(era, 15, 700), pix("right")], 112) + plate(0, [pix("tree"), txt("科技樹", 15, 700)], 98, True)


def strip(items):
    cells = ""
    for tag, goods, n in items:
        value = px(str(n), 2) if n else txt("用完了", 13, 700, "ink", 18)
        cells += f'<div style="flex:1;display:flex;flex-direction:column;align-items:center;gap:3px">{row(sq(tag, 7), txt(goods, 12, 700, "sub", 16), gap=5)}{value}</div>'
    return box(16, 128, 370, 52, f'<div style="display:flex;height:100%;align-items:center">{cells}</div>', "parch")


def line(y, tag, s, note=None):
    main = row(sq(tag), txt(s, 15, 700))
    if note:
        main = f'<div style="display:flex;flex-direction:column;align-items:center;gap:3px">{main}{txt(note, 14, 400, "sub")}</div>'
    return center(y, 44, main)


def button(x, y, w, h, label, look="main", size=20, tracking=0):
    fill, ink, glint = {"main": ("main", "onMain", "mainHi"), "paper": ("parchHi", "ink", None), "deck": ("parch", "ink", None)}[look]
    inner = f'<div style="height:100%;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:4px">{label if label.startswith("<") else txt(label, size, 800 if size > 16 else 700, ink, None, f"letter-spacing:{tracking}px;margin-right:-{tracking}px")}</div>'
    return box(x, y, w, h, inner, fill, 3, 5 if h > 60 else 4, glint)


def deck(inner):
    return at(0, DECK, f'<div style="width:{W}px;height:{H - DECK}px;background:{u_("soil")};box-shadow:inset 0 3px {u_("line")},inset 0 6px {u_("soilHi")}"></div>') + inner


def idle_deck(tag="一般"):
    return deck(
        button(16, 747, 66, 66, pix("note", 24) + txt("背景音", 12, 700), "deck")
        + button(91, 747, 220, 66, "開始", "main", 20, 6)
        + button(320, 747, 66, 66, sq(tag, 18, 3) + txt(tag, 12, 700), "deck")
    )


rest_deck = lambda: deck(button(16, 747, 370, 66, "回來了"))


def clock(y, time, arrows=False):
    out = center(y, 54, px(time, 6))
    if arrows:
        out += at(315, y + 10, f'<div style="display:flex;flex-direction:column;gap:2px">{pix("up", 16, "sub")}{pix("down", 16, "sub")}</div>')
    return out


def doing(y):
    return center(y, 44, row(txt("在做什麼", 17, 600, "sub"), pix("pencil", 16, "sub"), extra="padding-left:24px"))


def bubble(x, y, w, h, s, tail):
    """村民頭上那句話。tail 是尖角中心在哪（螢幕的 x）。"""
    L, F = u_("line"), u_("parchHi")
    art = ["kwwwwwk", ".kwwwk.", "..kwk..", "...k..."]
    rects = "".join(
        f'<rect x="{x_}" y="{y_}" width="1" height="1" fill="{L if c == "k" else F}"/>' for y_, r in enumerate(art) for x_, c in enumerate(r) if c != "."
    )
    tip = f'<svg width="21" height="12" viewBox="0 0 7 4" shape-rendering="crispEdges" style="display:block">{rects}</svg>'
    body = f'<div style="height:100%;display:flex;align-items:center;justify-content:center;text-align:center">{txt(s, 16, 700, "ink", 23)}</div>'
    return box(x, y, w, h, body, "parchHi") + at(tail - 10.5, y + h - 3, tip)


def goldbar(s, action, y=128):
    inner = f'<div style="height:100%;display:flex;align-items:center;justify-content:space-between;padding:0 14px 0 14px">{txt(s, 17, 800)}{txt(action, 15, 700, "sub")}</div>'
    return box(16, y, 370, 52, inner, "goldSoft")


def half(top, inner):
    """從下面滑上來的半頁，後面暗一階。"""
    h = H - 8 - top
    return (
        at(0, 0, f'<div style="width:{W}px;height:{H}px;background:rgba(0,0,0,.2)"></div>')
        + at(8, top, f'<div style="width:386px;height:{h}px;background:{u_("parch")};box-shadow:inset 0 3px {u_("line")},inset 0 6px {u_("parchHi")}"></div>')
        + at(183, top + 8, '<div style="width:36px;height:5px;border-radius:3px;background:#8E8778"></div>')
        + at(28, top + 28, txt("這塊地要蓋什麼", 20, 800))
        + inner
    )


def build_row(y, art, tag, name, note):
    tile = box(28, y + 6, 48, 48, f'<div style="height:100%;display:flex;align-items:center;justify-content:center">{sprite(art, 2.5, tag)}</div>', "parchHi", 2)
    act = box(310, y + 6, 64, 48, f'<div style="height:100%;display:flex;align-items:center;justify-content:center">{txt("蓋", 15, 700, "onMain")}</div>', "main", 2, 3)
    words = at(88, y + 6, f'<div style="display:flex;flex-direction:column;gap:3px">{txt(name, 17, 600)}{row(sq(tag, 8), txt(note, 15, 400, "sub"), gap=6)}</div>')
    rule = at(28, y + 62, f'<div style="width:346px;height:2px;background:{u_("parchLo")}"></div>')
    return tile + words + act + rule


def phone(*parts, dark=False):
    return f'<div class="phone" style="position:relative;width:{W}px;height:{H}px;overflow:hidden;background:{u_("parch")}">{"".join(parts)}</div>'


# ---------- 題一 ----------
RED = TAG["一般"]
SPOT = (0, 1)  # 使用者點的那塊地：第一排第二塊
HORIZON = 380.33


def home(horizon_foot=280, planting=False, things=None, picked=None, fire=True, folk=(), spark=False, extra=None):
    s = Scene("stone").beside(horizon_foot).earth().plots(things, planting, picked)
    if extra:
        extra(s)
    if fire:
        s.fire()
    s.folk(*folk)
    if spark:
        s.spark(SPOT)
    return s.html()


def rest_sky(time="4:52"):
    return center(188, 44, txt("休息", 17, 600, "sub")) + clock(236, time)


def first_sky():
    return doing(126) + clock(174, "25:00", True) + line(232, "一般", "一般 25 分，換穀子 25 份")


def q1_a():
    under = 3 + SPOT[1] * 19 + 5  # 那塊地正下方
    mid = lambda c: (c + 4) * CELL
    return [
        phone(home(218, fire=False, folk=[("villager", 26)]), status("10:26"), plates(), first_sky(), bubble(16, 602, 244, 64, "按「開始」去專注，<br>我去幫你搬穀子。", mid(26)), idle_deck()),
        phone(home(planting=True, folk=[("villagerRaise", 40)]), status("10:51"), plates(), strip([("一般", "穀子", 25)]), rest_sky(), line(294, "一般", "部落點起了營火。穀子 +25"), bubble(16, 598, 270, 64, "搬回來了！這些夠蓋第一樣，<br>點一塊地。", mid(40)), rest_deck()),
        phone(
            home(planting=True, picked=SPOT, folk=[("villager", 40)]), status("10:52"), plates(), strip([("一般", "穀子", 25)]), rest_sky("4:31"), line(294, "一般", "部落點起了營火。穀子 +25"), rest_deck(),
            half(610, build_row(676, "wheat", "一般", "一般的麥田", "穀子 25 份") + at(28, 754, f'<div style="width:346px">{txt("第一樣東西，這一趟換到幾份就收幾份。之後的麥田一個 50 份。", 15, 400, "sub", 22)}</div>')),
        ),
        phone(home(things={SPOT: ("wheat", RED, 1)}, folk=[("villagerRaise", under)], spark=True), status("10:52"), plates(), strip([("一般", "穀子", 0)]), rest_sky("4:24"), line(294, "一般", "麥田蓋好了"), bubble(16, 598, 200, 64, "下一趟搬回來的，<br>再挑一樣蓋。", mid(under)), rest_deck()),
    ]


def bell_sheet(top, label, note, tag, body, buttons=True, time=None, main="收下，休息一下"):
    """羊皮紙那半頁：上面一條線、一條亮線；最下面固定收下與再做兩顆。"""
    slab = at(0, top, f'<div style="width:{W}px;height:{H - top}px;background:{u_("parch")};box-shadow:inset 0 3px {u_("line")},inset 0 6px {u_("parchHi")}"></div>')
    left = row(sq(tag), txt(label, 15, 700), txt(time, 14, 400, "sub") if time else "")
    head = at(16, top + 14, f'<div style="width:366px;height:44px;display:flex;align-items:center;justify-content:space-between">{left}{row(pix("pencil", 16, "sub"), txt("專注筆記", 15, 700, "sub"), gap=5)}</div>')
    foot = button(16, 693, 370, 62, main) + button(16, 772, 180.5, 52, "再做 15 分", "paper", 15) + button(205.5, 772, 180.5, 52, "再做 30 分", "paper", 15)
    return slab + head + body + (foot if buttons else "")


def got(top, tag, goods, amount, after):
    """這趟走完了、+50、右邊的大旗、倉庫那一句。"""
    return (
        at(16, top + 66, txt("這趟走完了", 28, 800, "ink", 34))
        + at(16, top + 108, row(px(f"+{amount}", 5), sq(tag, 16, 3), txt(goods, 22, 800), gap=12))
        + at(314, top + 73, sprite("flag_large", 3, tag))
        + at(16, top + 161, txt(after, 15, 400, "sub", 20))
    )


def q1_b():
    under = 3 + SPOT[1] * 19 + 5

    def basket(s):
        s.stamp("basket", 53, s.front)

    def opened(s):
        s.stamp("basket", 72, s.front)
        for c, rise in [(71, 14), (77, 18), (83, 13)]:
            s.stamp("spark", c, s.front - rise * s.unit)

    sign = box(134, 634, 134, 34, f'<div style="height:100%;display:flex;align-items:center;justify-content:center">{txt("第一趟收下就打開", 14, 700)}</div>', "parchHi")
    top = 410
    s = Scene("stone", h=top, rows=2, opened=2).beside(150).earth().plots()
    opened(s)
    s.fire().folk(("villagerRaise", 38))
    gift = box(16, top + 193, 370, 62, f'<div style="height:100%;display:flex;align-items:center;gap:12px;padding:0 13px">{sprite("basket", 3)}<div style="display:flex;flex-direction:column">{txt("見面禮：穀子 25 份", 16, 700)}{txt("加起來 50 份，剛好蓋一樣", 14, 400, "sub")}</div></div>', "parchHi")
    return [
        phone(home(218, fire=False, folk=[("villager", 26)], extra=basket), status("10:26"), plates(), first_sky(), sign, idle_deck()),
        phone(s.html(), status("10:51"), bell_sheet(top, "一般・25 分", None, "一般", got(top, "一般", "穀子", 25, "收下之後倉庫有 50 份。") + gift, time="10:26–10:51", main="收下，去蓋第一樣")),
        phone(home(planting=True, folk=[("villager", 40)]), status("10:51"), plates(), goldbar("點一塊空地，蓋麥田", "取消"), rest_sky("4:56"), line(294, "一般", "穀子 50 份，剛好一個麥田"), rest_deck()),
        phone(home(things={SPOT: ("wheat", RED, 1)}, folk=[("villagerRaise", under)], spark=True), status("10:51"), plates(), strip([("一般", "穀子", 0)]), rest_sky("4:49"), line(294, "一般", "麥田蓋好了", "再蓋一個也是穀子 50 份"), rest_deck()),
    ]


def q1_c():
    def pic(y, scene, over=""):
        return box(16, y, 370, 118, "", "parchHi") + at(19, y + 3, f'<div style="position:relative;width:364px;height:112px;overflow:hidden">{scene.html()}{over}</div>')

    a = Scene("stone", w=364, h=112, horizon=72)
    a.stamp("sun", 82, 150)
    a.earth(far=[("rock", 0.02), ("bareTree", 0.98)]).fire(a.h - 30).folk(("villager", 34), foot=a.h - 30)
    b = Scene("stone", w=364, h=112, horizon=46)
    b.earth(far=[])
    for i, (name, tag) in enumerate([("wheat", "一般"), ("rock", "工作"), ("totem", "閱讀"), ("woodpile", "學習"), ("tent", "運動")]):
        b.stamp(name, 4 + i * 21 + (17 - len(ART[name][0])) // 2, 238, inks=b.dyed(TAG[tag]))
    goods = "".join(at(11 + i * 70, 84, f'<div style="width:62px;display:flex;justify-content:center">{row(sq(t, 7), txt(g, 13, 700, "ink", 18), gap=5)}</div>') for i, (t, g) in enumerate([("一般", "穀子"), ("工作", "石頭"), ("閱讀", "顏料"), ("學習", "木頭"), ("運動", "獸皮")]))
    c = Scene("farming", w=364, h=112, horizon=52)
    c.stamp("sun", 97, 100)
    c.earth(far=[("tree", 0.21), ("tree", 0.66)])
    for name, tag, col in [("axe", "工作", 5), ("field", "一般", 26), ("mural", "閱讀", 47), ("wheat", "一般", 86)]:
        c.stamp(name, col, 262, inks=c.dyed(TAG[tag]))
    c.folk(("villagerRaise", 67), ("farmerRaise", 76), foot=318)
    rows = [
        (pic(158, a, at(134, 14, px("25:00", 3.6))), "專注 1 分鐘，換 1 份物資", "時間到了，村民會搬回來。"),
        (pic(340, b, goods), "標籤不同，換到的也不同", "一般換穀子，工作換石頭。"),
        (pic(522, c), "拿物資在空地上蓋房子", "想蓋哪一塊，就點那一塊地。"),
    ]
    page = at(16, 104, txt("這裡是你的部落", 28, 800, "ink", 36)) + f'<div style="position:absolute;right:20px;top:66px">{txt("跳過", 15, 700, "sub", 32)}</div>'
    for (pics, head, sub), y in zip(rows, (158, 340, 522)):
        page += pics + at(18, y + 124, f'<div style="display:flex;flex-direction:column">{txt(head, 17, 700, "ink", 24)}{txt(sub, 14, 400, "sub", 20)}</div>')
    page += button(16, 747, 370, 66, "去看部落")

    ask = lambda: strip([("一般", "穀子", 25)])
    prompt = box(16, 604, 370, 58, f'<div style="height:100%;display:flex;align-items:center;gap:10px;padding:0 13px">{sprite("field", 2.5, "一般")}<div style="flex:1;display:flex;flex-direction:column">{txt("25 份可以先蓋一部分農田", 16, 700, "ink", 21)}{txt("點一塊地就動工", 14, 400, "sub", 19)}</div></div>', "goldSoft")
    site = {SPOT: ("field", RED, 0.25)}
    under = 3 + SPOT[1] * 19 + 5
    return [
        phone(status("10:26"), page),
        phone(home(planting=True, folk=[("villager", 40)]), status("10:51"), plates(), ask(), rest_sky(), line(294, "一般", "部落點起了營火。穀子 +25"), prompt, rest_deck()),
        phone(
            home(picked=SPOT, planting=True, folk=[("villager", 40)]), status("10:52"), plates(), ask(), rest_sky("4:31"), line(294, "一般", "部落點起了營火。穀子 +25"), rest_deck(),
            half(610, build_row(676, "field", "一般", "一般的農田", "穀子 100 份，先送 25 份") + at(28, 754, f'<div style="width:346px">{txt("還有 9 樣要等物資。想要哪種物資，就用那個標籤專注。", 15, 400, "sub", 22)}</div>')),
        ),
        phone(home(things=site, folk=[("villagerRaise", under)], spark=False), status("10:52"), plates(), strip([("一般", "穀子", 0)]), rest_sky("4:24"), line(294, "一般", "農田動工了，先送了 25 份", "蓋到 25／100"), rest_deck()),
    ]


# ---------- 題二 ----------
TODAY = [("一般", 25), ("工作", 50), ("閱讀", 25), ("工作", 50)]
TOWN = {(0, 0): ("axe", TAG["工作"], 1), (0, 1): ("kiln", TAG["工作"], 0.6), (0, 2): ("totem", TAG["閱讀"], 1), (1, 0): ("wheat", TAG["一般"], 1), (1, 1): ("field", TAG["一般"], 1)}
NOTE = "第一節改完了。"
USUAL = "你平常 3 到 4 趟"
CASES = [("stone", False, 165, False), ("farming", False, 945, True), ("farming", True, 945, True)]
flags = lambda: row(*[flag(t, m) for t, m in TODAY], gap=5, extra="align-items:flex-end")
rule = lambda y, w=338: at(13, y, f'<div style="width:{w}px;height:2px;background:{u_("parchLo")}"></div>')


def themed(make):
    """深色那一格整張換深色那組顏色再畫。"""

    def run():
        global DARK
        out = []
        for case in CASES:
            DARK = int(case[1])
            out.append(make(*case))
        DARK = 0
        return out

    return run


@themed
def q2_a(era, dark, after, noted):
    top = 354 if noted else 426
    s = Scene(era, dark, h=top, rows=2, opened=2)
    sky = s.hz / 3
    s.beside(sky - 40 if not noted else 97)
    s.earth().plots(TOWN if era == "farming" else None)
    if era == "farming":
        s.stamp("wheat", s.cols - 19, s.front)
        s.fire().folk(("villagerRaise", 40), ("farmerRaise", 70), ("villagerRaise", 80))
        s.roam("knocker", 84, 0)
    else:
        s.fire().folk(("villagerRaise", 70))
        s.roam("chatter", 20, 0)
    tall = 138 if noted else 66
    inner = at(13, 10, txt("今天", 17, 400, "ink", 40)) + f'<div style="position:absolute;right:13px;top:12px;height:36px;display:flex;align-items:flex-end">{flags()}</div>'
    if noted:
        inner += at(13, 52, txt(USUAL, 13, 400, "sub")) + rule(80) + at(13, 91, txt(NOTE, 17, 400, "ink", 26))
    card = box(16, top + 191, 370, tall, inner, "parchHi")
    return phone(s.html(), status("10:26"), bell_sheet(top, "工作・50 分", None, "工作", got(top, "工作", "石頭", 50, f"收下之後倉庫有 {after} 份。") + card, time="09:36–10:26"))


@themed
def q2_b(era, dark, after, noted):
    top = 556 if noted else 584
    hz = 336
    s = Scene(era, dark, h=top, horizon=hz, unit=15)
    far = [("rock", 0.02), ("bareTree", 0.24), ("rock", 0.76), ("bareTree", 0.98)] if era == "stone" else [("tree", 0.02), ("tree", 0.98)]
    s.stamp("sun", 67, 390)
    if era == "farming":
        s.stamp("cloud", 3, 345)
    s.earth(far=far)
    base = s.h - 45
    if era == "farming":
        for name, tag, c, share in [("axe", "工作", 3, 1), ("kiln", "工作", 21, 1), ("totem", "閱讀", 41, 1)]:
            s.stamp(name, c, s.hz + 22 * 15, inks=s.dyed(TAG[tag]))
        s.folk(("villagerRaise", 5), ("farmerRaise", 18), ("villagerRaise", 43), foot=base)
    else:
        s.folk(("villagerRaise", 16), foot=base)
    s.stamp("campfire", 29, base)
    # 這趟搬回來的石頭堆成一座，旗子插在最上面
    dy = s.dyed(TAG["工作"])
    s.stamp("flag_small", 62, base - 13 * 15, inks=dy)
    s.stamp("rock", 59, base - 6 * 15)
    s.stamp("rock", 52, base)
    s.stamp("rock", 65, base)
    title = center(70, 36, txt("這趟走完了", 24, 800, "ink", 34)) + center(112, 90, px("+50", 10))
    title += center(212, 30, row(sq("工作", 16, 3), txt("石頭", 22, 800), gap=10)) + center(244, 22, txt(f"收下之後倉庫有 {after} 份。", 15, 400, "sub"))
    today = at(16, top + 56, f'<div style="width:370px;height:36px;display:flex;align-items:center;justify-content:space-between">{txt("今天", 17)}<div style="display:flex;align-items:flex-end;height:36px">{flags()}</div></div>')
    if noted:
        today += at(16, top + 96, txt(NOTE, 16, 400, "ink", 24))
    return phone(s.html(), status("10:26"), title, bell_sheet(top, "工作・50 分", None, "工作", today, time="09:36–10:26"))


@themed
def q2_c(era, dark, after, noted):
    s = Scene(era, dark).arc(142, 50, 50).earth().plots(TOWN if era == "farming" else None)
    if era == "farming":
        s.stamp("wheat", s.cols - 19, s.front)
        s.fire().folk(("farmerRaise", 28), ("villagerRaise", 40), ("villagerRaise", 86))
        s.roam("chatter", 88, 0).roam("knocker", 66, 1)
    else:
        s.fire().folk(("villagerRaise", 40))
        s.roam("chatter", 24, 0).roam("knocker", 88, 1)
    s.stamp("flag_small", 68, s.front, inks=s.dyed(TAG["工作"]))
    sky = (
        plate(16, [sq("工作"), txt("工作・50 分", 15, 700)], 130)
        + plate(0, [pix("pencil"), txt("專注筆記", 15, 700)], 112, True)
        + center(188, 44, txt("這趟走完了", 20, 800))
        + clock(236, "+50")
        + line(294, "工作", f"石頭。收下之後倉庫有 {after} 份")
    )
    head = f'<div style="height:46px;display:flex;align-items:center;gap:12px;padding:0 13px">{txt("今天", 16, 600)}{flags()}<div style="flex:1;text-align:right">{txt("09:36–10:26", 14, 400, "sub")}</div></div>'
    if noted:
        head += f'<div style="padding:0 13px">{txt(NOTE, 15, 400, "ink", 20)}</div>'
    tall = 76 if noted else 52
    card = box(16, 668 - tall, 370, tall, head, "parchHi")
    more = lambda n: txt("再做", 14, 700, "ink", 18) + txt(f"{n} 分", 16, 700, "ink", 21)
    ops = deck(button(16, 747, 66, 66, more(15), "deck") + button(91, 747, 220, 66, "收下，休息一下") + button(320, 747, 66, 66, more(30), "deck"))
    return phone(s.html(), status("10:26"), sky, card, ops)


# ---------- 頁面 ----------
PLAN = json.loads(read(HERE / "文字.json"))
MAKE = {"1甲": q1_a, "1乙": q1_b, "1丙": q1_c, "2甲": q2_a, "2乙": q2_b, "2丙": q2_c}
FONT = "'Noto Sans TC','PingFang TC','Microsoft JhengHei',system-ui,sans-serif"
PHONE_CSS = f"*{{margin:0;padding:0}}body{{font-family:{FONT}}}.t{{white-space:nowrap;display:inline-block}}div .t{{white-space:normal}}"


def small(im, wide=804):
    """收成兩倍大小，頁面才不會太重。"""
    im = im.convert("RGB").resize((wide, round(im.height * wide / im.width)), Image.LANCZOS)
    return data(im)


def page(shots, now):
    out = []
    for q in PLAN["題"]:
        plans = ""
        for p in q["方案"]:
            key = q["號"] + p["名"][0]
            cells = "".join(f'<figure><img src="{src}" alt="{cap}"><figcaption>{cap}</figcaption></figure>' for src, cap in zip(shots[key], p["格"]))
            pick = '<b class="pick">我推薦這個</b>' if p.get("推薦") else ""
            why = f'<p class="why">{p["推薦"]}</p>' if p.get("推薦") else ""
            plans += (
                f'<section class="plan{" on" if p.get("推薦") else ""}"><div class="say"><h3>{p["名"]}{pick}</h3>'
                f'{why}<p>{p["說"]}</p><p><strong>好處</strong>{p["好"]}</p><p><strong>代價</strong>{p["代價"]}</p></div>'
                f'<div class="cells n{len(p["格"])}">{cells}</div></section>'
            )
        olds = "".join(f'<figure><img src="{now[k]}" alt="{c}"><figcaption>{c}</figcaption></figure>' for k, c in q["現在"] if k in now)
        before = f'<section class="plan now"><div class="say"><h3>現在的樣子</h3><p>{q["問題"]}</p></div><div class="cells n{len(q["現在"])}">{olds}</div></section>' if olds else ""
        out.append(f'<article id="q{q["號"]}"><h2>{q["標題"]}</h2><p class="lead">{q["前言"]}</p>{before}{plans}</article>')
    css = f"""
*{{box-sizing:border-box;margin:0;padding:0}}
body{{font-family:{FONT};background:#E9DFC8;color:#2B2329;line-height:1.7;font-size:16px}}
main{{max-width:1560px;margin:0 auto;padding:32px 24px 64px}}
h1{{font-size:28px;line-height:1.3;font-weight:800}}
h2{{font-size:24px;line-height:1.35;font-weight:800;margin-top:48px}}
h3{{font-size:20px;line-height:1.4;font-weight:800;margin-bottom:8px}}
article{{padding:1px 12px 12px;margin:0 -12px}}
.lead{{max-width:46em;color:#4A4048;margin:6px 0 18px}}
.plan{{display:grid;grid-template-columns:270px minmax(0,1fr);gap:28px;background:#FBF4E2;border:3px solid #2B2329;padding:22px;margin-top:18px}}
.plan.on{{border-color:#49334F;border-width:6px;padding:19px}}
.plan.now{{background:#E6D6AE}}
.say p{{margin-top:8px;font-size:15px}}
.say strong{{display:block;font-size:13px;color:#6E6352}}
.pick{{display:inline-block;margin-left:10px;padding:1px 9px;background:#49334F;color:#fff;font-size:13px;vertical-align:3px}}
.why{{font-weight:700;color:#49334F}}
.cells{{display:grid;gap:16px;grid-template-columns:repeat(4,minmax(0,1fr));align-items:start}}
figure img{{display:block;width:100%;max-width:402px;height:auto;border-radius:7%/3.4%;border:1px solid #2B232955}}
figcaption{{font-size:14px;line-height:1.5;margin-top:8px;color:#4A4048}}
@media(max-width:1000px){{.plan{{grid-template-columns:minmax(0,1fr);gap:16px}}.cells{{grid-template-columns:repeat(2,minmax(0,1fr))}}}}
@media(max-width:620px){{main{{padding:20px 12px 48px}}.plan,.plan.on{{padding:14px}}.cells{{grid-template-columns:minmax(0,1fr);gap:24px}}figure img{{margin:0 auto}}figcaption{{text-align:center}}h1{{font-size:24px}}h2{{font-size:21px}}}}
"""
    return f'<!doctype html><html lang="zh-Hant"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>{PLAN["頁名"]}</title><style>{css}</style></head><body><main><h1>{PLAN["頁名"]}</h1><p class="lead">{PLAN["開頭"]}</p>{"".join(out)}</main></body></html>'


# 每一格自己查：字有沒有被切、字跟字有沒有疊到、有沒有跑出畫面
CHECK = """() => {
  const bad = [], all = [...document.querySelectorAll('.phone')];
  all.forEach((p, i) => {
    const box = p.getBoundingClientRect();
    const ts = [...p.querySelectorAll('.t')].map(e => {
      const r = document.createRange(); r.selectNodeContents(e);
      return {s: e.textContent, b: r.getBoundingClientRect(), h: e.closest('div')};
    });
    ts.forEach((a, k) => {
      if (a.b.left < box.left + 4 || a.b.right > box.right - 4) bad.push([i, '出界', a.s]);
      ts.slice(k + 1).forEach(c => {
        const w = Math.min(a.b.right, c.b.right) - Math.max(a.b.left, c.b.left);
        const h = Math.min(a.b.bottom, c.b.bottom) - Math.max(a.b.top, c.b.top);
        if (w > 1 && h > 4) bad.push([i, '疊到', a.s, c.s]);
      });
    });
  });
  return bad;
}"""


def main():
    keep = HERE / "圖"
    keep.mkdir(exist_ok=True)
    shots = {}
    with sync_playwright() as p:
        browser = p.chromium.launch(channel="msedge")
        view = browser.new_page(viewport={"width": 2000, "height": 900}, device_scale_factor=3)
        for key, make in MAKE.items():
            view.set_content(f'<meta charset="utf-8"><style>{PHONE_CSS}</style><div style="display:flex;gap:20px">{"".join(make())}</div>')
            view.evaluate("document.fonts.ready")
            for bad in view.evaluate(CHECK):
                print("要看：", key, bad)
            shots[key] = []
            for i, el in enumerate(view.query_selector_all(".phone")):
                im = Image.open(io.BytesIO(el.screenshot()))
                im.convert("RGB").save(keep / f"{key}-{i + 1}.png", optimize=True)
                shots[key].append(small(im))
        old = keep / "現在"
        if SHOTS:
            old.mkdir(exist_ok=True)
            for q in PLAN["題"]:
                for name, _ in q["現在"]:
                    Image.open(SHOTS / f"{name}.png").convert("RGB").save(old / f"{name}.png", optimize=True)
        now = {f.stem: small(Image.open(f)) for f in old.glob("*.png")} if old.exists() else {}
        html = page(shots, now)
        (HERE / "index.html").write_text(html, encoding="utf-8")
        wide = browser.new_page(viewport={"width": 1600, "height": 1000}, device_scale_factor=1.5)
        wide.goto((HERE / "index.html").as_uri())
        for q, name in (("1", "題一"), ("2", "題二")):
            wide.query_selector(f"#q{q}").screenshot(path=str(HERE / f"{name}.png"))
        for width in (1600, 1100, 768, 390, 320):
            wide.set_viewport_size({"width": width, "height": 900})
            over = wide.evaluate("document.documentElement.scrollWidth - innerWidth")
            print(width, "橫向溢出" if over > 0 else "沒有橫向溢出", over)
        browser.close()
    print("index.html", round((HERE / "index.html").stat().st_size / 1e6, 1), "MB")


if __name__ == "__main__":
    main()
