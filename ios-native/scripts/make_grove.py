"""造一棵樹（LL 規格）樹頁的假資料，給截圖 270–281 用。用法：python3 make_grove.py <情境> <輸出資料夾>

  grove-new   剛開始：只收過兩趟，什麼都還沒蓋
  grove-mid   玩到一半：第 1 排蓋好三樣、第 2 排蓋好一樣，有一樣蓋得起
  grove-off   同 grove-mid，選了不釘
  grove-own   同 grove-mid，自己釘了第 2 排還差兩種的那一樣
  grove-open  前四排各蓋好三樣：五排都開了
  grove-all   三十樣都蓋好

擺法檔直接寫第 4 版（App/TribeSaved.swift）。每種物資賺「蓋掉的＋要剩的」那麼多分鐘；
開包會再多一點（照開始時刻查表，每天不一樣），所以餘額只會比 LEFT 寫的多。
價錢表跟 Core/GroveItem.swift 的 mains、sides、pairs 一樣。
"""
import json
import pathlib
import sys
import time

MIN = 60 * 1000
HOUR = 60 * MIN
DAY = 24 * HOUR

scenario, out = sys.argv[1], pathlib.Path(sys.argv[2])
out.mkdir(parents=True, exist_ok=True)
now = int(time.time() * 1000)
midnight = int(time.mktime(time.localtime(now / 1000)[:3] + (0, 0, 0, 0, 0, -1)) * 1000)

GODS = ["earth", "forge", "wisdom", "stars", "strength", "nameless"]
GOODS = ["grain", "stone", "pigment", "wood", "hide", "clay"]
MAINS = [60, 240, 600, 1080, 1500]
SIDES = [40, 160, 400, 720, 1000]
PAIRS = {
    "earth": ["clay", "wood", "wood", "stone", "hide"],
    "forge": ["wood", "clay", "hide", "wood", "clay"],
    "wisdom": ["stone", "hide", "clay", "hide", "wood"],
    "stars": ["pigment", "stone", "pigment", "clay", "stone"],
    "strength": ["grain", "grain", "grain", "pigment", "pigment"],
    "nameless": ["hide", "pigment", "stone", "grain", "grain"],
}
MID = [("earth", 1), ("forge", 1), ("stars", 1), ("earth", 2)]
BUILT = {
    "grove-new": [],
    "grove-mid": MID,
    "grove-off": MID,
    "grove-own": MID,
    "grove-open": [(god, tier) for tier in range(1, 5) for god in GODS[:3]],
    "grove-all": [(god, tier) for tier in range(1, 6) for god in GODS],
}
LEFT_MID = {"grain": 80, "stone": 90, "pigment": 70, "wood": 60, "hide": 20, "clay": 10}
LEFT = {"grove-new": {"grain": 25, "stone": 20}}
PIN = {"grove-off": "", "grove-own": "forge:2"}
if scenario not in BUILT:
    sys.exit(f"沒有 {scenario}")

need = dict.fromkeys(GOODS, 0)
need.update(LEFT.get(scenario, LEFT_MID))
plots = {}
for where, (god, tier) in enumerate(BUILT[scenario]):
    own = GOODS[GODS.index(god)]
    parts = {own: MAINS[tier - 1], PAIRS[god][tier - 1]: SIDES[tier - 1]}
    for goods, amount in parts.items():
        need[goods] += amount
    when = now - (len(BUILT[scenario]) - where) * HOUR
    plots[str(where)] = {
        "typeId": f"t{GODS.index(god) + 1}", "tier": tier, "paid": sum(parts.values()),
        "parts": parts, "item": f"{god}:{tier}", "startedAt": when, "doneAt": when,
    }

# 每種物資拆成一小時以內一趟，一天最多五趟（超過六小時會打折），由昨天往前排
trips = []
for index, goods in enumerate(GOODS):
    left = need[goods]
    while left > 0:
        length = min(60, left)
        trips.append((length, f"t{index + 1}"))
        left -= length
days = {}
for index, (length, type_id) in enumerate(reversed(trips)):
    start = midnight - (1 + index // 5) * DAY + (8 + 2 * (index % 5)) * HOUR
    key = time.strftime("%Y-%m-%d", time.localtime(start / 1000))
    days.setdefault(key, {"beans": [], "voids": []})["beans"].append({
        "t": start + length * MIN, "start": start, "typeId": type_id, "len": length,
        "clue": "", "notes": [], "pings": [], "flow": 0, "doing": "",
    })

tribe = {
    "v": 4, "plots": plots, "marks": {where: made["doneAt"] for where, made in plots.items()},
    "nodes": {}, "swaps": {}, "carry": {}, "seenCards": [], "seenOracleWeek": "",
}
if scenario in PIN:
    tribe["pin"] = {"item": PIN[scenario], "time": now - MIN}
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
