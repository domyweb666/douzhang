"""把 app 的像素圖、色盤、數字字形和 HH 畫好的側面姿勢塞進 src.html，產出一個檔就能開的 index.html。
用法（在這個資料夾）：python make.py"""

import json
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "Y-工具"))
sys.path.insert(0, str(HERE.parent / "HH-收下祭拜"))
import poses  # noqa: E402
import sprite_sheet as sheet  # noqa: E402

WANT = """campfire campfireAlt tree bareTree rock fence sun cloud wheat spark villager villagerStep villagerRaise villagerBow
farmer farmerStep farmerRaise farmerBow smith smithStep smithRaise smithBow scholar scholarStep scholarRaise scholarBow
axe kiln workshop field well barn mill market smithy foundry totem woodpile tent pot mural knots library hut longhouse
tilehouse tower stable arena sunstone observatory rampart gatehouse spire cypress fountain fountainAlt chatter chatterAlt
knocker knockerAlt range tablet wall flag standard palisade mountain pine watchtower anvil anvilAlt armory stonehouse scriptorium""".split()

found = {}
for _, name, rows in sheet.sprites(None):
    found.setdefault(name, rows)
art = {name: found[name] for name in WANT}
art.update(poses.every())
inks = {k: "#%02X%02X%02X" % v for k, v in sheet.palette(False).items()}
text = (HERE.parents[2] / "ios-native" / "Shared" / "PixelDigitArt.swift").read_text(encoding="utf-8")
digits = {k: re.findall(r'"([#.]+)"', body) for k, body in re.findall(r'"(.)": \[(.*?)\]', text, re.S)}
data = json.dumps({"art": art, "inks": inks, "digits": digits}, ensure_ascii=False, separators=(",", ":"))
page = (HERE / "src.html").read_text(encoding="utf-8").replace("/*DATA*/null", data)
(HERE / "index.html").write_text(page, encoding="utf-8", newline="\n")
print(len(art), "張圖", len(page) // 1024, "KB")
