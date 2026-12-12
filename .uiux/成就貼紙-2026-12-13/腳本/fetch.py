"""用法：python -I fetch.py <code>=<url> ... -> 下載到 原圖/<code>.png、做白邊到 貼紙/<code>.png、拼預覽 prev/grid.png"""
import os, subprocess, sys, urllib.request
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = "E:/豆帳/.claude/worktrees/redesign-ach/.uiux/成就貼紙-2026-12-13/貼紙"
os.makedirs(os.path.join(OUT, "原圖"), exist_ok=True)
os.makedirs(os.path.join(HERE, "prev"), exist_ok=True)
codes = []
for arg in sys.argv[1:]:
    code, url = arg.split("=", 1)
    raw = os.path.join(OUT, "原圖", code + ".png")
    urllib.request.urlretrieve(url, raw)
    subprocess.run([sys.executable, "-I", os.path.join(HERE, "make_sticker.py"), raw, os.path.join(OUT, code + ".png")], check=True)
    codes.append(code)
n = len(codes)
cols = min(n, 4)
rows = (n + cols - 1) // cols
S = 400
grid = Image.new("RGB", (cols * S, rows * S), (15, 74, 54))
for i, c in enumerate(codes):
    im = Image.open(os.path.join(OUT, c + ".png")).convert("RGBA").resize((S, S), Image.LANCZOS)
    grid.paste(im, ((i % cols) * S, (i // cols) * S), im)
grid.save(os.path.join(HERE, "prev", "grid.png"))
print("ok", codes)
