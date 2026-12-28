"""造倉庫與日記的假資料（LL 規格 1.2、4.2），給截圖 291、292、298 用。
用法：python3 make_store.py <情境> <輸出資料夾>

  store-short  六種物資都有。釘了工作的第 2 棟（石頭 240、陶土 160）：陶土夠了、石頭還差
  store-ready  同上，釘的是閱讀的第 1 棟（顏料 60、石頭 40），兩種都夠了
  store-off    同上，選了不釘：沒有下一樣

最近四趟寫了 carry：一趟帶回兩種物資；其中一趟沒有寫，照標籤只有一種（更新前的紀錄）。
擺法檔直接寫第 4 版（App/TribeSaved.swift）。開包會再多一點（照開始時刻查表），餘額只會比 LEFT 寫的多。
"""
import json
import pathlib
import sys
import time

MIN = 60 * 1000
HOUR = 60 * MIN
DAY = 24 * HOUR

PINS = {"store-short": "forge:2", "store-ready": "wisdom:1", "store-off": ""}
scenario, out = sys.argv[1], pathlib.Path(sys.argv[2])
if scenario not in PINS:
    sys.exit(f"沒有 {scenario}")
out.mkdir(parents=True, exist_ok=True)
now = int(time.time() * 1000)
midnight = int(time.mktime(time.localtime(now / 1000)[:3] + (0, 0, 0, 0, 0, -1)) * 1000)

GOODS = ["grain", "stone", "pigment", "wood", "hide", "clay"]
# 蓋好的四樣：（標籤、神、第幾棟、付了哪兩種）
BUILT = [
    ("t1", "earth", 1, {"grain": 60, "clay": 40}),
    ("t2", "forge", 1, {"stone": 60, "wood": 40}),
    ("t4", "stars", 1, {"wood": 60, "pigment": 40}),
    ("t1", "earth", 2, {"grain": 240, "wood": 160}),
]
LEFT = {"grain": 80, "stone": 30, "pigment": 90, "wood": 60, "hide": 45, "clay": 180}
# 最近幾趟，由舊到新：分鐘、標籤、在做什麼、先裝什麼（沒有就是更新前的）
LATEST = [
    (25, "t1", "寫第三章", None),
    (50, "t2", "整理讀書筆記", [["clay", 20], ["wood", 10]]),
    (30, "t3", "", [["stone", 18]]),
    (50, "t2", "回客戶的信", [["clay", 32]]),
    (25, "t1", "寫第四章", [["stone", 15]]),
]

need = dict(LEFT)
plots = {}
for where, (type_id, god, tier, parts) in enumerate(BUILT):
    for goods, amount in parts.items():
        need[goods] += amount
    when = now - (len(BUILT) - where) * DAY
    plots[str(where)] = {
        "typeId": type_id, "tier": tier, "paid": sum(parts.values()), "parts": parts,
        "item": f"{god}:{tier}", "startedAt": when, "doneAt": when,
    }

days, carry = {}, {}


def add(start, length, type_id, doing=""):
    key = time.strftime("%Y-%m-%d", time.localtime(start / 1000))
    days.setdefault(key, {"beans": [], "voids": []})["beans"].append({
        "t": start + length * MIN, "start": start, "typeId": type_id, "len": length,
        "clue": "", "notes": [], "pings": [], "flow": 0, "doing": doing,
    })


# 每種物資拆成一小時以內一趟，一天最多五趟（超過六小時會打折），從兩天前往前排
trips = []
for index, goods in enumerate(GOODS):
    left = need[goods]
    while left > 0:
        trips.append((min(60, left), f"t{index + 1}"))
        left -= trips[-1][0]
for index, (length, type_id) in enumerate(reversed(trips)):
    add(midnight - (2 + index // 5) * DAY + (8 + 2 * (index % 5)) * HOUR, length, type_id)

# 最近幾趟排在今天；雲端的今天才剛開始就排在昨天，才不會跨過午夜拆成兩天
latest = now if now - midnight > 7 * HOUR else midnight - 2 * HOUR
for back, (length, type_id, doing, loads) in enumerate(reversed(LATEST)):
    start = latest - (75 * back + 60) * MIN
    add(start, length, type_id, doing)
    if loads:
        # 沒寫編號的趟，app 讀進來用 r＋開始時刻
        carry[f"r{start}"] = loads
for day in days.values():
    day["beans"].sort(key=lambda made: made["t"])

tribe = {
    "v": 4, "plots": plots, "marks": {where: made["doneAt"] for where, made in plots.items()},
    "nodes": {}, "swaps": {}, "carry": carry, "pin": {"item": PINS[scenario], "time": now - MIN},
    "seenCards": [], "seenOracleWeek": "",
}
(out / "tribe.v2.json").write_text(json.dumps(tribe), encoding="utf-8")

TYPES = [("專注", 25, "red"), ("工作", 50, "pink"), ("閱讀", 30, "orange"), ("學習", 45, "yellow"),
         ("運動", 10, "green"), ("畫畫", 25, "blue")]
state = {
    "v": 1,
    "settings": {
        "types": [
            {"id": f"t{index + 1}", "name": name, "len": length, "color": color}
            for index, (name, length, color) in enumerate(TYPES)
        ],
        "typeId": "t1", "restMode": "auto", "sound": False, "demo": False, "tilt": False,
        "restShort": "auto", "restLongEvery": 4, "restLongMinutes": 15, "shield": False,
        "ambience": "off", "ambienceVolume": "mid", "autoNext": False,
    },
    "current": None,
    "days": days,
    "lastLine": 0,
}
(out / "douzhang.v1.json").write_text(json.dumps(state, ensure_ascii=False), encoding="utf-8")
