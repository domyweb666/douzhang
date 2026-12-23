"""把 app 的像素圖（PixelArt*.swift）、色盤與 logic.js 塞進 src.html，輸出 index.html。用法：python build.py"""
import json
import re
from pathlib import Path

here = Path(__file__).resolve().parent
app = here.parents[2] / "ios-native" / "Douzhang"
sprite = re.compile(r"static let (\w+) = PixelSprite\(\[(.*?)\]\)", re.S)
art = {}
for path in sorted((app / "UI").glob("PixelArt*.swift")):
    if path.stem == "PixelArtPlaces":
        continue
    for name, body in sprite.findall(path.read_text(encoding="utf-8")):
        art.setdefault(name, re.findall(r'"([^"\n]*)"', body))
logic = (here / "logic.js").read_text(encoding="utf-8")
gods = logic[logic.index("const GODS"):logic.index("const JOINS")]
used = set(re.findall(r'\["[^"]+", "([A-Za-z]+)"\]', gods))
used |= {"sun", "cloud", "fence", "wall", "palisade", "rampart", "campfire", "campfireAlt"}
used |= {k + pose for k in ("villager", "farmer", "smith", "scholar") for pose in ("", "Step", "Bow", "Raise")}
missing = sorted(k for k in used if k not in art)
assert not missing, missing
assert len(used) == 30 + 6 + 8 + 16, len(used)
colors = (app / "Design" / "TokensTribeArt.swift").read_text(encoding="utf-8")
pal = {k: "#" + v for k, v in re.findall(r'"(.)": TintPair\(0x([0-9A-Fa-f]{6}),', colors)}
art = {k: art[k] for k in sorted(used)}
for name, rows in art.items():
    assert len({len(r) for r in rows}) == 1, name
    assert all(c == "." or c in pal for r in rows for c in r), name
page = (here / "src.html").read_text(encoding="utf-8")
data = f"const ART={json.dumps(art, separators=(',', ':'))},PAL={json.dumps(pal, separators=(',', ':'))};\n"
assert page.count("/*DATA*/") == 1
(here / "index.html").write_text(page.replace("/*DATA*/", data + logic), encoding="utf-8")
print(len(art), "張圖，好了")
