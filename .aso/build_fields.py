# 把文案定稿（04、04-英國英文、05、1.1-送審稿）的程式碼區塊整理進 asc-fields.json。
# 只改文案欄位：名稱、副標、關鍵字、描述、推廣文字、內購顯示名稱與說明、審查備註，加上版本號與 build 號；
# 設定、網址、分級照原樣留著。
# 2026-12-22：第一次上架改送部落版 1.1.0，1.0.0 (115) 作廢。審查備註改讀 1.1-送審稿.md。
# 區塊規則：不標語言的 ``` 才算要貼的字（```bash 這種不算），照出現順序編號。
# 用法：python -I .aso/build_fields.py，跑完再跑 check_copy.py、check_metadata.py。
import json
import re
import sys
from pathlib import Path

sys.stdout.reconfigure(encoding="utf-8")
HERE = Path(__file__).parent
FIELDS = HERE / "asc-fields.json"
IAP_PRODUCT_ID = "org.domyweb.douzhang.full"
# 後台那筆草稿（原本 1.0.0）會被 asc_api.editable_version 改名成這個版號
VERSION = "1.1.0"
# 送審用哪個 build：121 是 tfn-20（12-22 上傳成功，Apple 處理成 VALID 了沒，寫後台之前要先看）。之後有新 build 就改這裡再重跑。
# 空的時候 asc_release.py 不選 build、也不送審
BUILD = "121"
NOTES_FILE = "1.1-送審稿.md"


def blocks(name):
    """檔案裡不標語言的程式碼區塊，照順序"""
    out, cur = [], None
    for line in (HERE / name).read_text(encoding="utf-8").splitlines():
        if cur is None:
            if line.strip() == "```":
                cur = []
        elif line.strip() == "```":
            out.append("\n".join(cur))
            cur = None
        else:
            cur.append(line)
    if cur is not None:
        raise SystemExit(f"{name} 有沒關起來的程式碼區塊")
    return out


def table_value(name, label):
    """表格裡第一個 | label | 值 | 的值"""
    for line in (HERE / name).read_text(encoding="utf-8").splitlines():
        m = re.match(rf"\|\s*{re.escape(label)}\s*\|\s*([^|]+?)\s*\|", line)
        if m:
            return m.group(1)
    raise SystemExit(f"{name} 找不到「| {label} |」那一列")


meta = blocks("04-metadata.md")
en = blocks("04-英國英文.md")
copy = blocks("05-素材文案.md")
notes = blocks(NOTES_FILE)
if len(en) < 5 or len(copy) < 4 or not meta or not notes:
    raise SystemExit("程式碼區塊數不對：04 要 1 塊以上、04-英國英文 5 塊、05 4 塊、送審稿 1 塊")

f = json.loads(FIELDS.read_text(encoding="utf-8")) if FIELDS.exists() else {"locales": {}}
f["version"] = VERSION
f["build"] = BUILD
locales = f.setdefault("locales", {})
zh = locales.setdefault("zh-Hant", {})
zh.update({
    "name": table_value("04-metadata.md", "名稱"),
    "subtitle": table_value("04-metadata.md", "副標"),
    "keywords": meta[0].strip(),
    "description": copy[0],
    "promotionalText": copy[1].strip(),
})
gb = locales.setdefault("en-GB", {})
gb.update({"name": en[0].strip(), "subtitle": en[1].strip(), "keywords": en[2].strip(),
           "description": en[3], "promotionalText": en[4].strip()})
for key in ("supportUrl", "privacyPolicyUrl", "marketingUrl"):
    if zh.get(key) and not gb.get(key):
        gb[key] = zh[key]
iap = f.setdefault("iap", {})
iap.setdefault("productId", IAP_PRODUCT_ID)
iap.setdefault("localizations", {})["zh-Hant"] = {"name": copy[2].strip(), "description": copy[3].strip()}
f["reviewNotes"] = notes[0]

need = ("name", "subtitle", "keywords", "description", "promotionalText", "supportUrl", "privacyPolicyUrl")
if all(loc.get(k) for loc in locales.values() for k in need):
    f["partial"] = False
    f["_說明"] = ("設定與網址 12-15 定；文案由 build_fields.py 從 04、04-英國英文、05、1.1-送審稿 產生，"
                 "改文案改那幾份再跑一次。12-22 改送部落版 1.1.0：build 121（tfn-20）；"
                 "審查備註第 1 點講的是要重錄的影片，審查錄影/fanqie-review.mp4 現在還是番茄堆那支，換掉才能寫後台。")
FIELDS.write_text(json.dumps(f, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
print("已更新", FIELDS.name, "：版本", f["version"], "｜build", f["build"] or "（還沒填）", "｜",
      ", ".join(f"{k}（{len(v)} 欄）" for k, v in locales.items()),
      "｜內購 zh-Hant｜審查備註", len(f["reviewNotes"].encode("utf-8")), "bytes")
