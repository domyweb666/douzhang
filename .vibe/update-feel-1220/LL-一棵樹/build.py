# -*- coding: utf-8 -*-
"""把 logic.js、像素圖、點陣數字、一份舊存檔塞進 src.html，產出一個檔就能開的 index.html（不連網）。用法：python build.py"""
import base64
import io
import json
import subprocess
import sys
from pathlib import Path

from PIL import Image

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "Y-工具"))
import sprite_sheet as sheet  # noqa: E402

WANT = """field axe mural sunstone range hut well kiln knots abacus stable longhouse barn workshop tablet observatory arena
stonehouse mill smithy scriptorium armillary armory tilehouse market foundry library skytower arch tower
wheat rock totem woodpile tent pot campfire""".split()
inks, art = sheet.palette(False), {}
for _, name, rows in sheet.sprites(None):
    if name not in WANT or name in art:
        continue
    image = Image.new("RGBA", (len(rows[0]), len(rows)))
    for y, row in enumerate(rows):
        for x, key in enumerate(row):
            if key in inks:
                image.putpixel((x, y), inks[key] + (255,))
    out = io.BytesIO()
    image.save(out, "PNG", optimize=True)
    art[name] = {"w": image.width, "h": image.height, "src": "data:image/png;base64," + base64.b64encode(out.getvalue()).decode()}
assert not set(WANT) - set(art), set(WANT) - set(art)

digits = (HERE.parent / "DD-介面重新規劃" / "digits.mjs").as_uri()
code = f'import("{digits}").then((m) => console.log(JSON.stringify({{gap: m.DIGITS.two.gap, glyphs: m.DIGITS.two.glyphs}})))'
glyphs = subprocess.run(["node", "-e", code], capture_output=True, text=True, encoding="utf-8", check=True).stdout.strip()

state = json.loads((HERE / "測試存檔" / "tree-mid.douzhang.v1.json").read_text(encoding="utf-8"))
trips = []
for day in sorted(state["days"]):
    for i, b in enumerate(sorted(state["days"][day]["beans"], key=lambda b: b["t"])):
        trips.append({"key": f"r{b['start']}", "time": b["t"], "tag": b["typeId"], "base": b["len"], "extra": 0, "long": True, "first": i == 0})
old = {"file": json.loads((HERE / "測試存檔" / "tree-mid.tribe.v2.json").read_text(encoding="utf-8")), "trips": trips}

page = (HERE / "src.html").read_text(encoding="utf-8")
for mark, text in {"/*__LOGIC__*/": (HERE / "logic.js").read_text(encoding="utf-8"), "/*__SPRITES__*/{}": json.dumps(art),
                   "/*__GLYPHS__*/{}": glyphs, "/*__OLD__*/{}": json.dumps(old, ensure_ascii=False)}.items():
    assert mark in page, mark
    page = page.replace(mark, text)
(HERE / "index.html").write_text(page, encoding="utf-8", newline="\n")
print(len(art), "張圖", len(page) // 1024, "KB")
