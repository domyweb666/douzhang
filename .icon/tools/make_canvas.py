"""產生「專注部落 app icon 幾版」畫布的檔案（Claude design）。

用法：
  python make_canvas.py <輸出根目錄>                    正式的：寫 <輸出>/project/*.dc.html 與 canvas.json
  python make_canvas.py <輸出根目錄> --preview <圖的資料夾> 多寫 <輸出>/preview/*.html，圖讀本機檔，瀏覽器直接開

圖要先用 upload_asset 傳上去，位址記在 BLOB。草稿改了要重傳、改這裡的位址。
畫布：https://claude.ai/artifact/QYpW1VSgLxqxCgVtDqRnck
"""

import json
import re
import sys
from pathlib import Path

ROOT = Path(sys.argv[1])
LOCAL = sys.argv[3].replace("\\", "/") if len(sys.argv) > 3 and sys.argv[2] == "--preview" else None

BLOB = {
    "a1": "c210bab602fdaea78a699e4976b43cd3", "a2": "65af387314346bc17329f2ca780aa8f9", "a3": "6fdcd00ca783cf69aa32e3fb7567f24f", "a4": "5d1e0480a43dbef4cfb37cb3fa87bace",
    "b1": "a6492a1f064524fd897d5a16e1ceebe7", "b2": "bf048cc1a93e20b72a72598bfdb160c2", "b3": "5d5fcb1889663b3e8f06f517bde2b288",
    "c1": "b24da16709b66d04ad18706db1ffac87", "c2": "962167ae6db3c58ae3838c1d51614791", "c3": "6dbeca3628d468b52f7972deafefb152", "c4": "733814613c580583235b62ae2ccb850e",
    "d1": "af894d8b24962f070eb812ac5ffa8278", "d2": "42324a899e1b0a4e7f6689578104259e", "d3": "76b4eb60a5f4a9a11c5f6d0653c85167", "d4": "b7851ea20e9c59235b435f16e79f0d96",
    "e1": "ab4a8183b088196feca6c3f308653188", "e2": "d77932b44cb21de2b642ce49b54686c6", "e3": "4e75bbbb17d33e7178a9942f0d97b298",
    "f1": "726876b081cd7c545ba64b96e1b5b9f4", "f2": "6902644b71570ed3effeda5ec1aff332", "f3": "7577ad82846b5f3bf6b023667c9ff117",
    "fam-doujian": "540a6ff4a12dd34729cbf24113c2d2d2", "fam-gua": "af3c38b1d32e5b62b62b541dd5f12475", "fam-now": "3d3fd27418afabb4a0509551cfc002c9",
    "fam-qieji": "f695a64641500c15f9f50f537efa259d", "fam-suan": "0827ad9bd1f3c7d48a21a10b27e9866a",
    "sil-face": "4601bdecdd240dc388e30e007a80dcfa", "sil-fire": "64fdec6540191a6102eef70d2e9ec613", "sil-flag": "364d53f24e0f9e307e7aa31a7f039057", "sil-folk": "a478c1509eabd3709e35293f91a4f73c",
    "sil-hut": "ccfa0401d893ea80f2ae8634c456b70b", "sil-rise": "0b5dfe4aae29d6e80f8a1024ac81d41b", "sil-sun": "a6d4b1fdfac7facdc3f006d6f2fce7cc", "sil-totem": "29dd0d463b7b7e6fa6cc507566012b8a",
}

# 方向：(字母, 名詞, 一行說明, [(代號, 底色名, 剪影)])
GROUPS = [
    ("A", "營火", "借喻物。部落圍著的那堆火", [("a1", "土棕", "fire"), ("a2", "羊皮紙", "fire"), ("a3", "梅紫", "fire"), ("a4", "夜藍", "fire")]),
    ("B", "圖騰", "借喻物，帶一張臉", [("b1", "天藍", "totem"), ("b2", "金黃", "totem"), ("b3", "草綠", "totem")]),
    ("C", "村民", "角色。全身舉手，或只放大臉", [("c1", "天藍草地", "folk"), ("c2", "羊皮紙", "folk"), ("c3", "臉・天藍", "face"), ("c4", "臉・草綠", "face")]),
    ("D", "太陽", "功能物。計時的那顆太陽", [("d1", "深藍", "sun"), ("d2", "梅紫", "sun"), ("d3", "日出・天藍", "rise"), ("d4", "日出・深藍", "rise")]),
    ("E", "茅草屋", "功能物。專注換物資蓋的房子", [("e1", "天藍草地", "hut"), ("e2", "羊皮紙", "hut"), ("e3", "土棕", "hut")]),
    ("F", "旗", "借喻物。部落的旗", [("f1", "羊皮紙", "flag"), ("f2", "天藍", "flag"), ("f3", "金黃", "flag")]),
]
ALL = [(code, f"{noun}・{back}" if "・" not in back else back, sil) for _, noun, _, items in GROUPS for code, back, sil in items]

INK, SUB, GROUND, LINE = "#2B2329", "#5E5445", "#F6F2EA", "#D9CFBC"
FONT = "font-family: 'Noto Sans TC', 'PingFang TC', 'Microsoft JhengHei', system-ui, sans-serif"
R = 0.2237  # iOS 圓角佔邊長的比例


def src(key):
    return f"file:///{LOCAL}/{key}.png" if LOCAL else f"/_blob/{BLOB[key]}"


def icon(key, size, alt="", extra=""):
    return f'<img src="{src(key)}" alt="{alt}" style="width: {size}px; height: {size}px; border-radius: {size * R:.1f}px; display: block; flex: none; {extra}">'


def page(title, body, width, height, script=None, interactive_props=""):
    logic = script or "class Component extends DCLogic {\nrenderVals() {\nreturn {};\n}\n}"
    props = '{"$preview":{"width":%d,"height":%d}}' % (width, height)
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
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Noto+Sans+TC:wght@400;500;700&display=swap">
<style>
body{{margin:0}}
button{{font:inherit;color:inherit;cursor:pointer}}
</style>
</helmet>
{body}
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{props}'>
{logic}
</script>
</body>
</html>
"""


# ---- 第一張：總覽 ----
def main_board():
    width, height = 1320, 1460
    rows = []
    for letter, noun, line, items in GROUPS:
        cards = []
        for code, back, _ in items:
            cards.append(
                f'<div style="display: flex; flex-direction: column; gap: 10px; width: 220px">'
                f'<div style="display: flex; align-items: flex-end; gap: 16px">{icon(code, 144, f"{noun} {back}")}'
                f'<div style="display: flex; flex-direction: column; align-items: flex-start; gap: 12px">{icon(code, 60)}{icon(code, 29)}</div></div>'
                f'<div style="font-size: 14px; line-height: 18px; color: {SUB}"><b style="color: {INK}">{code.upper()}</b>　{back}</div>'
                f"</div>"
            )
        rows.append(
            f'<div style="display: flex; gap: 32px; align-items: flex-start">'
            f'<div style="width: 200px; flex: none; display: flex; flex-direction: column; gap: 6px">'
            f'<div style="font-size: 34px; line-height: 44px; font-weight: 700; white-space: nowrap">{letter}　{noun}</div>'
            f'<div style="font-size: 14px; line-height: 20px; color: {SUB}">{line}</div></div>'
            f'<div style="display: flex; gap: 32px">{"".join(cards)}</div></div>'
        )
    body = (
        f'<div style="width: {width}px; height: {height}px; box-sizing: border-box; padding: 56px; display: flex; flex-direction: column; gap: 40px; background: {GROUND}; color: {INK}; {FONT}">'
        f'<div style="display: flex; justify-content: space-between; align-items: flex-start; gap: 40px">'
        f'<div style="display: flex; flex-direction: column; gap: 8px"><h1 style="margin: 0; font-size: 34px; line-height: 42px; font-weight: 700">專注部落 icon 草稿　第一批</h1>'
        f'<div style="font-size: 15px; line-height: 22px; color: {SUB}">六個方向、21 張，圖都是 app 裡的像素圖。每張大的旁邊是主畫面大小（60）與設定清單大小（29）。</div></div>'
        f'<div style="display: flex; align-items: center; gap: 12px; flex: none">{icon("fam-now", 72, "現在的 icon")}<div style="font-size: 14px; line-height: 20px; color: {SUB}">現在的<br>（番茄臉）</div></div>'
        f"</div>"
        f'{"".join(rows)}'
        f"</div>"
    )
    return "Main.dc.html", "icon 草稿總覽", body, width, height, None


# ---- 第二張：縮小、塗黑、灰階 ----
def small_board():
    cell, label = 76, 170
    width = 56 * 2 + label + cell * len(ALL)
    height = 860

    def strip(name, note, size, back, text, make):
        cells = "".join(f'<div style="width: {cell}px; height: 84px; flex: none; display: flex; align-items: center; justify-content: center">{make(code, sil, size)}</div>' for code, _, sil in ALL)
        return (
            f'<div style="display: flex; align-items: center">'
            f'<div style="width: {label}px; flex: none; display: flex; flex-direction: column; gap: 2px"><div style="font-size: 16px; line-height: 22px; font-weight: 700">{name}</div><div style="font-size: 13px; line-height: 18px; color: {SUB}">{note}</div></div>'
            f'<div style="display: flex; background: {back}; color: {text}">{cells}</div></div>'
        )

    codes = "".join(f'<div style="width: {cell}px; flex: none; text-align: center; font-size: 14px; line-height: 20px; font-weight: 700">{code.upper()}</div>' for code, _, _ in ALL)
    strips = [
        strip("主畫面", "60，淺桌布", 60, "#E9EEF2", INK, lambda c, s, z: icon(c, z)),
        strip("主畫面", "60，深桌布", 60, "#1B1D22", "#FFFFFF", lambda c, s, z: icon(c, z)),
        strip("設定清單", "29", 29, "#FFFFFF", INK, lambda c, s, z: icon(c, z)),
        strip("塗黑", "只看外形", 60, "#FFFFFF", INK, lambda c, s, z: f'<img src="{src("sil-" + s)}" alt="" style="width: {z}px; height: {z}px; display: block">'),
        strip("灰階", "主體跟底分不分得開", 60, "#FFFFFF", INK, lambda c, s, z: icon(c, z, "", "filter: grayscale(1)")),
        strip("模糊", "一臂遠、瞄一眼", 60, "#E9EEF2", INK, lambda c, s, z: icon(c, z, "", "filter: blur(2.5px)")),
    ]
    body = (
        f'<div style="width: {width}px; height: {height}px; box-sizing: border-box; padding: 56px; display: flex; flex-direction: column; gap: 16px; background: {GROUND}; color: {INK}; {FONT}">'
        f'<div style="display: flex; flex-direction: column; gap: 8px; margin-bottom: 8px"><h1 style="margin: 0; font-size: 34px; line-height: 42px; font-weight: 700">縮小之後</h1>'
        f'<div style="font-size: 15px; line-height: 22px; color: {SUB}">手機上看到的是這個大小。每一排是同樣 21 張，換一種看法。</div></div>'
        f'<div style="display: flex; align-items: center"><div style="width: {label}px; flex: none"></div><div style="display: flex">{codes}</div></div>'
        f'{"".join(strips)}'
        f"</div>"
    )
    return "Small.dc.html", "縮小、塗黑、灰階", body, width, height, None


# ---- 第三張：放進主畫面（可以點） ----
def home_board():
    width, height = 900, 720

    def app(key, name):
        return f'<div style="display: flex; flex-direction: column; align-items: center; gap: 6px">{icon(key, 60, name)}<span style="font-size: 12px; line-height: 16px; color: {{{{ label }}}}">{name}</span></div>'

    slot = '<div style="display: flex; flex-direction: column; align-items: center; gap: 6px"><div style="width: 60px; height: 60px; border-radius: 13.4px; background: {{ slot }}"></div><span style="font-size: 12px; line-height: 16px">&nbsp;</span></div>'
    picked = (
        '<div style="display: flex; flex-direction: column; align-items: center; gap: 6px">'
        '<img src="{{ pickedSrc }}" alt="放進去的草稿" style="width: 60px; height: 60px; border-radius: 13.4px; display: block">'
        '<span style="font-size: 12px; line-height: 16px; color: {{ label }}">專注部落</span></div>'
    )
    grid = app("fam-qieji", "茄記") + app("fam-doujian", "豆鍵") + picked + app("fam-suan", "蒜日子") + app("fam-gua", "瓜相") + slot * 7
    button = "border: 2px solid #2B2329; border-radius: 10px; padding: 0 18px; min-height: 44px; font-size: 15px; font-weight: 500"
    body = (
        f'<div style="width: {width}px; height: {height}px; box-sizing: border-box; padding: 40px; display: flex; gap: 40px; background: {GROUND}; color: {INK}; {FONT}">'
        f'<div style="width: 360px; height: 640px; flex: none; box-sizing: border-box; padding: 56px 20px; border-radius: 44px; background: {{{{ wall }}}}; display: grid; grid-template-columns: repeat(4, minmax(0, 1fr)); gap: 28px 0; align-content: start">{grid}</div>'
        f'<div style="flex: 1; min-width: 0; display: flex; flex-direction: column; gap: 18px">'
        f'<div style="display: flex; flex-direction: column; gap: 8px"><h1 style="margin: 0; font-size: 30px; line-height: 38px; font-weight: 700">放進主畫面看</h1>'
        f'<div style="font-size: 14px; line-height: 21px; color: {SUB}">點下面任何一張，它就會站到左邊、跟自家四個 app 排在一起。灰色格子是別人的 app，我沒有你的主畫面截圖，先空著。</div></div>'
        f'<div style="display: flex; gap: 12px"><button onClick="{{{{ goLight }}}}" style="{button}; background: {{{{ lightBack }}}}; color: {{{{ lightText }}}}">淺桌布</button>'
        f'<button onClick="{{{{ goDark }}}}" style="{button}; background: {{{{ darkBack }}}}; color: {{{{ darkText }}}}">深桌布</button></div>'
        f'<div style="font-size: 15px; line-height: 22px">現在放的是 <b>{{{{ pickedName }}}}</b></div>'
        f'<div style="display: grid; grid-template-columns: repeat(6, minmax(0, 1fr)); gap: 10px 6px">'
        f'<sc-for list="{{{{ items }}}}" as="item" hint-placeholder-count="21">'
        f'<button onClick="{{{{ item.pick }}}}" aria-label="{{{{ item.name }}}}" style="border: 0; padding: 6px 0 4px; border-radius: 12px; background: {{{{ item.back }}}}; display: flex; flex-direction: column; align-items: center; gap: 4px">'
        f'<img src="{{{{ item.src }}}}" alt="" style="width: 52px; height: 52px; border-radius: 11.6px; display: block">'
        f'<span style="font-size: 13px; line-height: 16px; font-weight: 700">{{{{ item.code }}}}</span></button>'
        f"</sc-for></div>"
        f"</div></div>"
    )
    drafts = json.dumps([{"code": code.upper(), "name": name, "src": src(code)} for code, name, _ in ALL], ensure_ascii=False)
    script = f"""class Component extends DCLogic {{
renderVals() {{
const drafts = {drafts};
const state = this.state || {{}};
const picked = state.picked || 0;
const dark = !!state.dark;
const on = '#2B2329';
const off = 'transparent';
return {{
wall: dark ? '#1B1D22' : '#E9EEF2',
label: dark ? '#FFFFFF' : '#2B2329',
slot: dark ? '#34373E' : '#CDD3DA',
pickedSrc: drafts[picked].src,
pickedName: drafts[picked].code + ' ' + drafts[picked].name,
lightBack: dark ? off : on,
lightText: dark ? on : '#FFFFFF',
darkBack: dark ? on : off,
darkText: dark ? '#FFFFFF' : on,
goLight: () => this.setState({{ dark: false }}),
goDark: () => this.setState({{ dark: true }}),
items: drafts.map((draft, index) => ({{
code: draft.code,
name: draft.name,
src: draft.src,
back: index === picked ? '#E6D6AE' : 'transparent',
pick: () => this.setState({{ picked: index }}),
}})),
}};
}}
}}"""
    return "Home.dc.html", "放進主畫面看", body, width, height, script


def preview(body):
    """本機預覽用：把可以點的那張的洞填成預設值、把 sc-for 展開。"""
    values = {"wall": "#E9EEF2", "label": INK, "slot": "#CDD3DA", "pickedSrc": src(ALL[0][0]), "pickedName": f"{ALL[0][0].upper()} {ALL[0][1]}", "lightBack": INK, "lightText": "#FFFFFF", "darkBack": "transparent", "darkText": INK}

    def loop(match):
        out = []
        for index, (code, name, _) in enumerate(ALL):
            item = {"code": code.upper(), "name": name, "src": src(code), "back": "#E6D6AE" if index == 0 else "transparent", "pick": ""}
            out.append(re.sub(r"\{\{ item\.(\w+) \}\}", lambda m: item[m.group(1)], match.group(1)))
        return "".join(out)

    body = re.sub(r"<sc-for[^>]*>(.*?)</sc-for>", loop, body, flags=re.S)
    return re.sub(r"\{\{ (\w+) \}\}", lambda m: values.get(m.group(1), ""), body)


def main():
    out = ROOT / "project"
    out.mkdir(parents=True, exist_ok=True)
    boards = [main_board(), small_board(), home_board()]
    places = {"Main.dc.html": (0, 0), "Small.dc.html": (1400, 0), "Home.dc.html": (1400, 980)}
    index = {
        "v": 3,
        "createdOnFiles": {"v": 1, "at": "2026-12-24T03:20:00Z"},
        "title": "專注部落 app icon 幾版",
        "launch": {"view": "canvas"},
        "pages": [],
        "boards": {},
        "order": [],
        "notes": {
            "title": {"x": 0, "y": -300, "text": "專注部落 app icon 草稿　第一批", "kind": "title1", "maxW": 3278},
            "measured": {
                "x": 2380, "y": 980, "w": 440, "fill": "blue",
                "text": "量到的（只用來排先看哪幾張，不判好壞）\n\n塗黑後外形最像的：營火 × 茅草屋 0.85、圖騰 × 臉 0.76。0.75 以上要人眼確認。\n\n灰階下主體跟底最接近的：E3 茅草屋土棕 0.13、A1 營火土棕 0.21、A3 營火梅紫 0.22、A4 營火夜藍 0.23。0.25 以下，單色外觀可能糊成一片。\n\n臉（C3、C4）塗黑後是一塊圓角方形，沒有可以認的輪廓。",
            },
            "family": {
                "x": 2860, "y": 980, "w": 440, "fill": "blue",
                "text": "底色跟自家 icon\n\n梅紫離茄記的紫 25°，亮度幾乎一樣，飽和度也低（0.22）。\n夜藍離瓜相的藍 28°，亮度幾乎一樣。\n\n天藍、金黃、羊皮紙、土棕在自家還沒有人用。草綠離蒜日子 21°，但亮很多。\n\n現在的番茄臉是米色底、紅主體。",
            },
            "todo": {
                "x": 2380, "y": 1600, "w": 440, "fill": "orange",
                "text": "還沒做的\n\n1. 沒看鄰居。要你在 iPhone 的 App Store 搜「專注」「番茄鐘」「專注計時」，各截一張結果頁；再截你的主畫面亮、暗各一張。\n2. 我沒有說哪張最好。剩兩三張的時候，請找兩三個沒看過的人，看兩秒問「你看到什麼」。\n3. 這批是草稿，選定方向才精修、做深色與單色版。",
            },
        },
        "designSystems": [],
    }
    for name, title, body, width, height, script in boards:
        (out / name).write_text(page(title, body, width, height, script), encoding="utf-8")
        x, y = places[name]
        index["boards"][name] = {"x": x, "y": y, "w": width, "h": height, "title": title}
        index["order"].append(name)
    index["boards"]["Home.dc.html"]["is_interactive"] = True
    (out / "canvas.json").write_text(json.dumps(index, ensure_ascii=False, indent=1), encoding="utf-8")
    if LOCAL:
        shown = ROOT / "preview"
        shown.mkdir(exist_ok=True)
        for name, title, body, width, height, _ in boards:
            html = f'<!doctype html><html lang="zh-Hant"><head><meta charset="utf-8"><title>{title}</title><style>body{{margin:0}}button{{font:inherit;color:inherit}}</style></head><body>{preview(body)}</body></html>'
            (shown / name.replace(".dc.html", ".html")).write_text(html, encoding="utf-8")
    print("寫好了：", ", ".join(name for name, *_ in boards), "＋ canvas.json", "（含預覽）" if LOCAL else "")


if __name__ == "__main__":
    main()
