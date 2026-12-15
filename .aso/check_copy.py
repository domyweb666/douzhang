# 寫後台前的本機檢查：讀 asc-fields.json，看字數、注音與聲調符號（上架後會不見）、後台不收的符號、網址、
# 年齡分級的值、審查備註 bytes、內購顯示名稱與說明的字數。搬自豆鍵 check_copy.py（原本讀 05-素材文案.md）。
# 用法：python -I .aso/check_copy.py
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from asc_api import LIMITS, load_fields, problems

f = load_fields()
for loc, fields in f["locales"].items():
    for key, limit in LIMITS.items():
        if key in fields:
            print(f"{loc} {key}: {len(fields[key])}/{limit}")
notes = f.get("reviewNotes") or ""
print(f"審查備註: {len(notes.encode('utf-8'))}/4000 bytes")
bad = problems(f)
print("\n".join(["問題："] + bad) if bad else "沒有問題")
sys.exit(1 if bad else 0)
