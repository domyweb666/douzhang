# 從 asc-fields.json 產生「上架貼上清單.md」：照 App Store Connect 的欄位順序排好，一欄一塊，API 寫不進去時手動貼。
# 搬自豆鍵 make_paste_sheet.py。用法：python -I .aso/make_paste_sheet.py
# 改文案改 asc-fields.json（或它的來源 04、05），再跑一次這支；不要直接改產出的清單。
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from asc_api import HERE, load_fields

f = load_fields()
names = {"zh-Hant": "繁體中文", "en-GB": "英文（英國）"}


def field(title, limit, text):
    return f"### {title}（{len(text or '')}／{limit}）\n\n```\n{text or ''}\n```\n"


out = [f"# 上架貼上清單（{f['version']}）\n", "> `make_paste_sheet.py` 從 asc-fields.json 產生，不要直接改。\n"]
for loc, s in f["locales"].items():
    out += [f"## {names.get(loc, loc)}\n", field("名稱", 30, s.get("name")), field("副標", 30, s.get("subtitle")),
            field("推廣文字", 170, s.get("promotionalText")), field("描述", 4000, s.get("description")),
            field("關鍵字", 100, s.get("keywords")), field("支援網址", 255, s.get("supportUrl")),
            field("行銷網址", 255, s.get("marketingUrl")), field("隱私權政策網址", 255, s.get("privacyPolicyUrl"))]
for loc, s in ((f.get("iap") or {}).get("localizations") or {}).items():
    out += [f"## 內購 {names.get(loc, loc)}\n", field("顯示名稱", 30, s.get("name")), field("說明", 45, s.get("description"))]
out += ["## 審查備註\n", field("備註", 4000, f.get("reviewNotes"))]
(HERE / "上架貼上清單.md").write_text("\n".join(out), encoding="utf-8")
print("已產生 .aso/上架貼上清單.md")
