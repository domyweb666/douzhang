# 名稱、副標、關鍵字三欄的檢查：字數，以及關鍵字有沒有重複名稱、副標已經有的字（重複不加分，浪費字數）。
# 搬自豆鍵 check_metadata.py：原本把候選寫死在檔案裡，這裡改讀 asc-fields.json；中文沒斷詞，用「包含」判斷。
# 用法：python -I .aso/check_metadata.py
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from asc_api import load_fields

for loc, s in load_fields()["locales"].items():
    print(f"\n== {loc}")
    for field, limit in (("name", 30), ("subtitle", 30), ("keywords", 100)):
        text = s.get(field) or ""
        print(f"{field:9} {len(text):3}/{limit} {'OK' if len(text) <= limit else '超過！'}  {text}")
    head = (s.get("name") or "") + " " + (s.get("subtitle") or "")
    kws = [k for k in (s.get("keywords") or "").split(",") if k]
    inside = [k for k in kws if k.lower() in head.lower()]
    print("  關鍵字已經出現在名稱／副標：", inside or "無")
    dup = sorted({k for k in kws if kws.count(k) > 1})
    print("  關鍵字自己重複：", dup or "無")
