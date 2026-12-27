"""用無頭 Chrome 截原型的某幾刻，拼成一張。
用法：python shots.py <index.html> <輸出.png> <規格,規格,...>   規格＝等級:毫秒[:rare][:rm]，例如 S:1200、A:end、C:start
"""
import subprocess, sys, os, pathlib
from PIL import Image, ImageDraw

CHROME = r"C:\Program Files\Google\Chrome\Application\chrome.exe"
page = pathlib.Path(sys.argv[1]).resolve()
out = sys.argv[2]
specs = sys.argv[3].split(",")
W, H = int(os.environ.get("SHOT_W", 440)), int(os.environ.get("SHOT_H", 892))
tmp = pathlib.Path(out).resolve().with_suffix("")
tmp.mkdir(exist_ok=True)
tiles = []
for s in specs:
    parts = s.split(":")
    q = f"grade={parts[0]}&t={parts[1]}"
    for extra in parts[2:]:
        q += "&rm=1" if extra == "rm" else "&auto=1" if extra == "auto" else f"&rare={extra}"
    if "rm" not in parts[2:]:
        q += "&rm=0"
    png = tmp / (s.replace(":", "-") + ".png")
    budget = os.environ.get("SHOT_BUDGET", "1500")
    cmd = [CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--allow-file-access-from-files",
           "--force-device-scale-factor=1", f"--virtual-time-budget={budget}", f"--window-size={W},{H}",
           f"--screenshot={png}", page.as_uri() + "?" + q]
    r = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=120)
    if not png.exists():
        print("沒截到", s, r.stderr[-400:])
        continue
    tiles.append((s, Image.open(png).convert("RGB")))
cols = min(len(tiles), int(os.environ.get("SHOT_COLS", 4)))
rows = (len(tiles) + cols - 1) // cols
sheet = Image.new("RGB", (cols * W, rows * (H + 18)), (20, 20, 20))
d = ImageDraw.Draw(sheet)
for i, (s, im) in enumerate(tiles):
    x, y = (i % cols) * W, (i // cols) * (H + 18)
    d.text((x + 4, y + 3), s, fill=(255, 255, 0))
    sheet.paste(im, (x, y + 18))
sheet.save(out)
print("ok", len(tiles), sheet.size)
