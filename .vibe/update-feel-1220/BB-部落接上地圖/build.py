"""把 app 裡的像素圖（PixelArt*.swift）、色盤與 logic.js 塞進 src.html，輸出 index.html。用法：python build.py"""
import json
import re
from pathlib import Path

here = Path(__file__).resolve().parent
app = here.parents[2] / "ios-native" / "Douzhang"
sprite = re.compile(r"static let (\w+) = PixelSprite\(\[(.*?)\]\)", re.S)
art = {}
for path in sorted((app / "UI").glob("PixelArt*.swift")):
    for name, body in sprite.findall(path.read_text(encoding="utf-8")):
        key = "place_" + name if path.stem == "PixelArtPlaces" else name
        assert key not in art, key
        art[key] = re.findall(r'"([^"\n]*)"', body)
# 這三張 app 裡還沒有，先畫在原型裡
art["wheel"] = ["....kkkk....", "..kkggggkk..", ".kgggggggGk.", ".kgggkkggGk.", "kgggkBBkggGk", "kggkBbbBkgGk", "kggkBbbBkgGk", "kgggkBBkgGGk", ".kgggkkgGGk.", ".kggggGGGGk.", "..kkGGGGkk..", "....kkkk...."]
art["boat"] = ["........k.......", ".......kak......", ".......kaak.....", ".......kaaak....", ".......kaaaak...", ".......kkkkkk...", ".......kb.......", "kkkkkkkkbkkkkkkk", "kbbbbbbbbbbbbbBk", ".kBBBBBBBBBBBBk.", "..kkkkkkkkkkkk.."]
art["lantern"] = ["...kkkk...", "..k....k..", "..kkkkkk..", ".kwuuuuuk.", ".kuuffuuk.", ".kufuuffk.", ".kuuffuUk.", ".kufuuuUk.", ".kuUUUUUk.", "..kkkkkk.."]
art["jam"] = art["pot"]
logic = (here / "logic.js").read_text(encoding="utf-8")
used = set(re.findall(r"(\w+): \[\"", logic[logic.index("const THING"):logic.index("const START")])) | set(re.findall(r'^  \["\w+", "\w+", "([A-Za-z]+)"', logic, re.M)) | {"tent"}
extra = ["campfireAlt", "tree", "pine", "rock", "place_mountain", "villager", "villagerStep", "farmer", "farmerStep", "smith", "smithStep", "scholar", "scholarStep", "flag", "hut", "stonehouse", "bubble"] + [p + pose for p in ("villager", "farmer", "smith", "scholar") for pose in ("Bow", "Raise")]
extra += re.findall(r'^  \["\w+", "\w+", "[^"]+", "([A-Za-z]+)", \d+', logic, re.M)
guests = logic[logic.index("const GUEST"):logic.index("].map(([name, ask")]
extra += re.findall(r'"([A-Za-z]+)"\],?$', guests, re.M)
assert len(re.findall(r'"([A-Za-z]+)"\],?$', guests, re.M)) == 14
missing = [k for k in [*used, *extra] if k not in art]
assert not missing, missing
art = {k: art[k] for k in sorted({*used, *extra})}
colors = (app / "Design" / "TokensTribeArt.swift").read_text(encoding="utf-8")
pal = {k: "#" + v for k, v in re.findall(r'"(.)": TintPair\(0x([0-9A-Fa-f]{6}),', colors)}
for name, rows in art.items():
    assert len({len(r) for r in rows}) == 1, name
    assert all(c == "." or c in pal for r in rows for c in r), name
page = (here / "src.html").read_text(encoding="utf-8")
data = f"const ART={json.dumps(art, separators=(',', ':'))},PAL={json.dumps(pal, separators=(',', ':'))};\n"
assert page.count("/*DATA*/") == 1
(here / "index.html").write_text(page.replace("/*DATA*/", data + logic), encoding="utf-8")
print(len(art), "張圖，好了")
