"""畫布上「定稿」那張畫板。用法：python make_final_board.py <輸出根目錄>，寫 <輸出>/project/Final.dc.html。

canvas.json 不在這裡產生：加這張畫板時，先讀線上那份，在 boards 加
  "Final.dc.html": {"x": 0, "y": 1580, "w": 1320, "h": 600, "title": "定稿：A1 營火土棕"}
並把檔名加進 order。
"""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
sys.argv = [sys.argv[0], sys.argv[1]]
import make_canvas as canvas  # noqa: E402

BLOB = {"預設": "5f9bcc064e3f946061bdf3bd188bbb2e", "深色": "9f8a338d54fbda38c69d7ce3a6b56e2d", "單色": "4027bd615fb33f030d8e2049b0708a2d"}
NOTES = {
    "預設": ("已經換進 app 的分支", "灰階亮度差 0.21、對比 2.9"),
    "深色": ("畫好了，還沒接進 app", "灰階亮度差 0.26、對比 5.3"),
    "單色": ("畫好了，還沒接進 app", "灰階亮度差 0.36、對比 6.8"),
}


def shot(name, size):
    return f'<img src="/_blob/{BLOB[name]}" alt="{name}" style="width: {size}px; height: {size}px; border-radius: {size * canvas.R:.1f}px; display: block; flex: none">'


def main():
    width, height = 1320, 600
    cards = "".join(
        f'<div style="display: flex; flex-direction: column; gap: 12px; width: 340px">'
        f'<div style="display: flex; align-items: flex-end; gap: 20px">{shot(name, 220)}<div style="display: flex; flex-direction: column; gap: 14px">{shot(name, 60)}{shot(name, 29)}</div></div>'
        f'<div style="font-size: 20px; line-height: 26px; font-weight: 700">{name}</div>'
        f'<div style="font-size: 14px; line-height: 20px; color: {canvas.SUB}">{state}<br>{numbers}</div></div>'
        for name, (state, numbers) in NOTES.items()
    )
    body = (
        f'<div style="width: {width}px; height: {height}px; box-sizing: border-box; padding: 56px; display: flex; flex-direction: column; gap: 36px; background: {canvas.GROUND}; color: {canvas.INK}; {canvas.FONT}">'
        f'<div style="display: flex; flex-direction: column; gap: 8px"><h1 style="margin: 0; font-size: 34px; line-height: 42px; font-weight: 700">定稿：A1 營火土棕</h1>'
        f'<div style="font-size: 15px; line-height: 22px; color: {canvas.SUB}">多米 12-24 選的。一格 57 點，18 格見方。深色只把底壓深，單色只留明暗、顏色交給系統。</div></div>'
        f'<div style="display: flex; gap: 60px">{cards}</div></div>'
    )
    out = Path(sys.argv[1]) / "project"
    out.mkdir(parents=True, exist_ok=True)
    (out / "Final.dc.html").write_text(canvas.page("定稿：A1 營火土棕", body, width, height), encoding="utf-8")
    print("寫好了：Final.dc.html")


if __name__ == "__main__":
    main()
