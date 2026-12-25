"""把 app 的像素圖一張一張轉成 png，給 GG 的畫板用（只讀 repo）。

用法：python assets.py <worktree 根目錄> <輸出資料夾> <DD make_assets.py 的輸出資料夾>
輸出：<輸出資料夾>/<名字>.png，加一份 sizes.json（名字 → [寬, 高]，單位是像素格）。
部落整塊的底圖（fieldIdle、fieldCheer）是 DD 那支工具畫的，這裡只是搬過來改名。
"""

import json
import shutil
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(sys.argv[1])
OUT = Path(sys.argv[2])
OLD = Path(sys.argv[3])
OUT.mkdir(parents=True, exist_ok=True)
sys.path.insert(0, str(ROOT / ".vibe" / "update-feel-1220" / "Y-工具"))
import sprite_sheet as sheet  # noqa: E402

INKS = sheet.palette(False)
sizes = {}
seen = set()
for _, name, rows in sheet.sprites(None):
    if name in seen:
        continue
    seen.add(name)
    image = Image.new("RGBA", (len(rows[0]), len(rows)), (0, 0, 0, 0))
    for y, row in enumerate(rows):
        for x, key in enumerate(row):
            if key in INKS:
                image.putpixel((x, y), INKS[key] + (255,))
    image.save(OUT / f"{name}.png")
    sizes[name] = [image.width, image.height]

for new, old in {"fieldIdle": "field-idle.png", "fieldCheer": "field-cheer.png"}.items():
    shutil.copyfile(OLD / old, OUT / f"{new}.png")
    with Image.open(OUT / f"{new}.png") as image:
        sizes[new] = [image.width, image.height]

(OUT / "sizes.json").write_text(json.dumps(sizes, ensure_ascii=False), encoding="utf8")
print(len(sizes), "張")
