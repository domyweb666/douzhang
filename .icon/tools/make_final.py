"""專注部落 icon 定稿（A1 營火土棕）：預設、深色、單色三張。

用法（在 worktree 根目錄）：python .icon/tools/make_final.py
輸出 .icon/04-定稿/：三張 SVG（給 icon_lab 量）、三張 1024 PNG（不透明、不切圓角）、app-logo.png。
一格 57 點：先畫成 1026 再四邊各裁 1 點，每一格都一樣大（1024 除以 18 除不盡）。
"""

import sys
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).parent))
import make_drafts as drafts  # noqa: E402

OUT = Path(__file__).resolve().parents[1] / "04-定稿"
SIDE, CELL = 18, 57
ROWS = drafts.ART["營火"]

# 深色：同一個土棕壓到很深；火不變
# 單色：系統會自己上色，只給明暗。火由外到內越來越亮，柴與石頭退到中灰，底是深灰
LOOKS = {
    "預設": ("5B4032", drafts.INK),
    "深色": ("221712", drafts.INK),
    "單色": ("1C1C1E", {**drafts.INK, "r": "A8A8A8", "o": "D2D2D2", "f": "F2F2F2", "w": "FFFFFF", "B": "5A5A5A", "b": "7C7C7C", "g": "8E8E8E", "G": "6A6A6A", "k": "2A2A2C"}),
}


def paint(back, inks):
    left, top = drafts.place(ROWS, SIDE, 0, False)
    small = Image.new("RGB", (SIDE, SIDE), drafts.rgb(back))
    for x, y, run, key in drafts.cells(ROWS, left, top):
        for dx in range(run):
            small.putpixel((x + dx, y), drafts.rgb(inks[key]))
    big = small.resize((SIDE * CELL, SIDE * CELL), Image.NEAREST)
    edge = (SIDE * CELL - 1024) // 2
    return big.crop((edge, edge, edge + 1024, edge + 1024))


def vector(back, inks):
    left, top = drafts.place(ROWS, SIDE, 0, False)
    edge = (SIDE * CELL - 1024) // 2
    out = ['<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" shape-rendering="crispEdges">', f'<rect id="bg" width="1024" height="1024" fill="#{back}"/>', '<g id="layer-fire">']
    for x, y, run, key in drafts.cells(ROWS, left, top):
        out.append(f'<rect x="{x * CELL - edge}" y="{y * CELL - edge}" width="{run * CELL}" height="{CELL}" fill="#{inks[key]}"/>')
    out.append("</g></svg>")
    return "\n".join(out)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, (back, inks) in LOOKS.items():
        image = paint(back, inks)
        image.save(OUT / f"營火-{name}-1024.png")
        (OUT / f"營火-{name}.svg").write_text(vector(back, inks), encoding="utf-8")
    print("定稿三張 →", OUT)


if __name__ == "__main__":
    main()
