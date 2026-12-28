"""造「下一樣」（LL 規格 4.2）首頁、面板、選單的假資料，給截圖 282–290、294、295、299 用。
用法：python3 make_next.py <情境> <輸出資料夾>

  next-short  待機，釘了水井，還差木頭 32、穀子 120
  next-ready  待機，釘了水井，兩種都夠了
  next-off    待機，選了不釘
  next-done   待機，三十樣都蓋好
  next-focus  專注中（25 分走了四成），這一趟會帶回木頭 15、穀子 10
  next-bell   同一趟剛響
  next-two    休息，剛收下的 25 分是 A 級，帶回兩種
  next-three  休息，剛收下的 50 分是 S 級，帶回三種、裡面有房子給的
  next-menu   待機，蓋得起窯與幾種小東西，下一樣是還不夠的水井，第 3 塊是空地
  next-full   待機，兩種都夠了，開著的地都滿了

擺法檔寫第 4 版（App/TribeSaved.swift）。以前的每一趟都不到十分鐘：沒有包、拿不到房子給的，
份數才會剛剛好（next-done 要 34,800 份，用一小時的，會多一點）。價錢照 Core/GroveItem.swift。
"""
import json
import pathlib
import sys
import time

from sack_dice import sack_as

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
SMALL = 50
WELL = "earth:2"

# 第幾塊地（排 × 6 + 欄）、哪位神、第幾棟（0 是小東西）。第 1 排蓋好三樣，第 2 排開著
FIRST = [(0, "earth", 1), (1, "forge", 1), (4, "stars", 1), (8, "forge", 0)]
BUILT = {
    # 算數板（stars:2）每天第一趟多 10 份
    "next-three": FIRST + [(6, "stars", 2)],
    "next-done": [
        (index, god, tier) for index, (tier, god) in
        enumerate((tier, god) for tier in range(1, 6) for god in GODS)
    ],
    # 三排都滿
    "next-full": FIRST + [
        (index, GODS[index % 6], 0) for index in range(18) if index not in (0, 1, 4, 8)
    ],
}
# 剩下幾份。水井要穀子 240、木頭 160
SHORT = {"grain": 120, "stone": 40, "wood": 128}
READY = {"grain": 240, "stone": 40, "wood": 160}
CLOSE = {"grain": 232, "stone": 40, "wood": 145}
LEFT = {
    "next-short": SHORT, "next-ready": READY, "next-off": SHORT, "next-full": READY,
    "next-done": {"grain": 60, "stone": 90, "pigment": 40, "wood": 120, "hide": 30, "clay": 20},
    "next-focus": CLOSE, "next-bell": CLOSE, "next-two": CLOSE,
    "next-three": {"grain": 210, "stone": 40, "wood": 130},
    "next-menu": {"grain": 120, "stone": 240, "wood": 128, "clay": 160},
}
if scenario not in LEFT:
    sys.exit(f"沒有 {scenario}")

need = dict.fromkeys(GOODS, 0)
need.update(LEFT[scenario])
plots = {}
placed = BUILT.get(scenario, FIRST)
# 剛收下的那一趟要拿得到房子給的，所以都在它以前蓋好；以前的趟都在昨天以前
for order, (where, god, tier) in enumerate(placed):
    own = GOODS[GODS.index(god)]
    parts = {own: SMALL}
    if tier:
        parts = {own: MAINS[tier - 1], PAIRS[god][tier - 1]: SIDES[tier - 1]}
    for goods, amount in parts.items():
        need[goods] += amount
    when = now - 2 * HOUR - (len(placed) - order) * MIN
    plots[str(where)] = {
        "typeId": f"t{GODS.index(god) + 1}", "tier": tier, "paid": sum(parts.values()),
        "parts": parts, "item": f"{god}:{tier}", "startedAt": when, "doneAt": when,
    }
assert len(plots) == len(placed), "同一塊地放了兩樣"

days = {}


def add(start, length, type_id, doing=""):
    made = {
        "t": start + length * MIN, "start": start, "typeId": type_id, "len": length,
        "clue": "", "notes": [], "pings": [], "flow": 0, "doing": doing,
    }
    key = time.strftime("%Y-%m-%d", time.localtime(start / 1000))
    days.setdefault(key, {"beans": [], "voids": []})["beans"].append(made)
    return made


# 一天最多 360 分（再多會打折），從前天早上八點往回排
most = 60 if scenario == "next-done" else 9
per_day = 360 // most
trips = []
for index, goods in enumerate(GOODS):
    left = need[goods]
    while left > 0:
        trips.append((min(most, left), f"t{index + 1}"))
        left -= min(most, left)
for index, (length, type_id) in enumerate(trips):
    base = midnight - (2 + index // per_day) * DAY + 8 * HOUR
    add(base + (index % per_day) * (most + 5) * MIN, length, type_id)

current = None
carry = {}
if scenario in ("next-focus", "next-bell"):
    gone = 10 if scenario == "next-focus" else 26
    current = {
        "phase": "focus", "typeId": "t1", "len": 25, "startedAt": now - gone * MIN,
        "endAt": now + (25 - gone) * MIN, "notes": [], "pings": [], "flowed": False,
        "flowMin": 0, "done": False, "draft": "",
    }
if scenario in ("next-two", "next-three"):
    if scenario == "next-two":
        # 25 份是木頭 15、穀子 10；多帶的 13 份是穀子
        made, grade, loads = add(now - 26 * MIN, 25, "t1", "寫第四章"), "A", [["wood", 15], ["grain", 8]]
    else:
        # 50 份加房子給的 10 份，多帶一倍：木頭 30、穀子 40、剩下的是工作的石頭
        made, grade, loads = add(now - 51 * MIN, 50, "t2", "改簡報"), "S", [["wood", 30], ["grain", 40]]
    sack_as(made, grade)
    carry[f"r{made['start']}"] = loads
    current = {
        "phase": "rest", "typeId": made["typeId"], "len": made["len"], "restStart": now - MIN,
        "endAt": now + 4 * MIN, "long": False, "msg": "收下了，這趟是完整的。",
    }

tribe = {
    "v": 4, "plots": plots, "marks": {where: made["doneAt"] for where, made in plots.items()},
    "nodes": {}, "swaps": {}, "carry": carry, "seenCards": [], "seenOracleWeek": "",
    "pin": {"item": "" if scenario == "next-off" else WELL, "time": now - 3 * HOUR},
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
    "current": current,
    "days": days,
    "lastLine": 0,
}
(out / "douzhang.v1.json").write_text(json.dumps(state, ensure_ascii=False), encoding="utf-8")
