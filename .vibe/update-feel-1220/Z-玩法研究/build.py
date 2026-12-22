"""把舊原型的像素圖塞進 src.html，輸出 index.html；縮圖放 img/。用法：python build.py <GamRef 圖所在資料夾>"""
import base64
import re
import sys
from pathlib import Path

from PIL import Image

here = Path(__file__).parent
old = (here.parent / "W-重新規劃" / "play.html").read_text(encoding="utf-8")
start = old.index("const SP=")
end = old.index("\n", old.index("PAL={", start))
sprites = old[start:end]
extra = re.search(r"^SP\.woodpile=.*$", old, re.M).group(0)
page = (here / "src.html").read_text(encoding="utf-8")
assert page.count("/*SPRITES*/") == 1
if len(sys.argv) > 1:
    (here / "img").mkdir(exist_ok=True)
    for name, key in {
        "frog-pack": "1797930576557",
        "frog-photo": "1797930577094",
        "lamb-ritual": "1797930555482",
    }.items():
        source = next(Path(sys.argv[1]).glob(f"*{key}*"))
        image = Image.open(source).convert("RGB")
        image.thumbnail((560, 900))
        image.save(here / "img" / f"{name}.jpg", quality=82)
page = page.replace("/*SPRITES*/", sprites + "\n" + extra)
for path in (here / "img").glob("*.jpg"):
    data = base64.b64encode(path.read_bytes()).decode()
    page = page.replace(f"img/{path.name}", f"data:image/jpeg;base64,{data}")
(here / "index.html").write_text(page, encoding="utf-8")
print("ok")
