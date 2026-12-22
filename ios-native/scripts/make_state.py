"""造一份番茄帳的狀態檔，給模擬器截圖走查用。用法：python3 make_state.py <情境> <輸出資料夾>

情境：idle 待機、focus 計時中（走了三成多，綠）、focus-late 計時中（走了八成多，橘黃）、rest 休息、rest-first 只收過一顆的休息、bell 響了、
tribe 待機、部落到了青銅時代（多三十八天紀錄，另寫一份舊格式的部落存檔 tribe.v1.json，順便驗升級）、
tribe-v2 待機、部落到了農耕時代（多十天紀錄，另寫一份擺好地塊的 tribe.v2.json）、
tribe-spirits 同 tribe-v2，另外有幾天記過念頭與有人找（兩隻精怪都還在出沒、都還沒學會）、
tribe-dawn 同 tribe-v2 的部落，計時中剛開始（走了一成，太陽剛冒頭）、tribe-noon 同上但快到點（走了九成）、
empty 全新安裝（不寫檔）。
格式跟 app 存的一樣（Core/StateEncoding.swift）。時刻用現在往回推，所以每次造出來的都是「今天」。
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
if scenario == "empty":
    sys.exit(0)

now = int(time.time() * 1000)


def day_key(ms):
    return time.strftime("%Y-%m-%d", time.localtime(ms / 1000))


def bean(start, length, type_id, clue="", flow=0, notes=(), pings=(), doing=""):
    return {
        "t": start + (length + flow) * MIN,
        "start": start,
        "typeId": type_id,
        "len": length,
        "clue": clue,
        "notes": list(notes),
        "pings": list(pings),
        "flow": flow,
        "doing": doing,
    }


days = {}


def add(start, length, type_id, **more):
    days.setdefault(day_key(start), {"beans": [], "voids": []})["beans"].append(
        bean(start, length, type_id, **more)
    )


# 今天：往回推，三顆加一次作廢，都在現在以前。排到午夜以前的就不放（跟 make_users.py 一樣），
# 不然雲端在 UTC 清晨跑時，「今天」那幾筆會掉到昨天，今天的紀錄是空的
midnight = int(time.mktime(time.localtime(now / 1000)[:3] + (0, 0, 0, 0, 0, -1)) * 1000)


def add_today(start, length, type_id, **more):
    if start >= midnight:
        add(start, length, type_id, **more)


add_today(now - 4 * HOUR, 25, "t1", clue="把第二節寫完", doing="寫第三章")
# 記一筆：一筆有寫字的念頭，兩筆沒寫字的有人找（分析第二張會合成「有人找 2 次」）
add_today(
    now - 3 * HOUR, 50, "t2", flow=15, notes=["要回信給出版社"], pings=["", ""],
    doing="整理讀書筆記",
    clue="讀完這一章，整理了三個想試的做法。下次從標記的段落開始，用自己的話重寫一遍，再挑一個今天就做。",
)
add_today(now - 100 * MIN, 30, "t3")
if now - 60 * MIN >= midnight:
    days.setdefault(day_key(now), {"beans": [], "voids": []})["voids"].append(
        {"t": now - 60 * MIN, "typeId": "t1", "minute": 7, "reason": "訊息", "text": "去看留言"}
    )
# 前幾天：有多有少，中間空一天（月檢視那天會掛葉子）
for back, plan in [(1, [(25, "t1"), (25, "t1")]), (3, [(25, "t1"), (50, "t2"), (45, "t4"), (10, "t5")])]:
    base = now - back * DAY - 5 * HOUR
    for index, (length, type_id) in enumerate(plan):
        add(base + index * 70 * MIN, length, type_id)
for back in (8, 9, 12):
    add(now - back * DAY - 6 * HOUR, 25, "t1")
    add(now - back * DAY - 5 * HOUR, 30, "t3")

# 部落頁要拍到蓋好的建築：十三到五十天前每天將近四小時，總共超過 80 小時。
# 工作那條滿 3600、運動那條滿 300 都還沒蓋，拍得到「蓋」的鈕；念頭滿 10 次、有人找還沒滿
if scenario == "tribe":
    for back in range(13, 51):
        base = now - back * DAY - 8 * HOUR
        plan = [(25, "t1"), (50, "t2"), (50, "t2"), (60, "t3"), (45, "t4"), (10, "t5")]
        for index, (length, type_id) in enumerate(plan):
            add(
                base + index * 65 * MIN, length, type_id,
                notes=["要回信"] if index == 0 else (),
                pings=["小美"] if index == 1 and back < 18 else (),
            )
    # 格式照 App/TribeBook.swift 的 TribeSaved：每條線每一棟蓋好的時刻
    built = {"t1": [40], "t2": [45, 30], "t3": [42, 20], "t4": [41, 15]}
    saved = {
        "builtAt": {key: [now - back * DAY for back in ages] for key, ages in built.items()},
        "seenCards": [], "seenOracleWeek": "",
    }
    (out / "tribe.v1.json").write_text(json.dumps(saved), encoding="utf-8")

# 部落擺好幾樣的樣子：十三到二十二天前每天 160 分，加上前面的一共三十幾小時，到農耕時代（開三排）。
# 物資夠付下面擺的，還有剩：工作的石頭還能再送、空地的選單有東西可以蓋
# tribe-spirits、tribe-dawn、tribe-noon 用同一份部落（紀錄與地塊都一樣），只差精怪與計時中
TRIBE_V2 = ("tribe-v2", "tribe-spirits", "tribe-dawn", "tribe-noon")
if scenario in TRIBE_V2:
    # 精怪：一天每種最多算 2 次、滿 10 次就學會（Core/Tribe.swift 的 spirits）。
    # 這裡三天各記一次念頭、一次有人找，加上今天那顆最多各 4 次：兩隻都在出沒、都還沒學會
    haunted = scenario == "tribe-spirits"
    for back in range(13, 23):
        base = now - back * DAY - 8 * HOUR
        for index, (length, type_id) in enumerate([(30, "t1"), (50, "t2"), (50, "t2"), (30, "t3")]):
            add(
                base + index * 65 * MIN, length, type_id,
                notes=["要回信"] if haunted and index == 0 and back < 16 else (),
                pings=["小美"] if haunted and index == 1 and back < 16 else (),
            )

    def plot(type_id, tier, paid, back, done=True):
        made = {"typeId": type_id, "tier": tier, "paid": paid, "startedAt": now - back * DAY}
        if done:
            made["doneAt"] = now - back * DAY
        return made

    # 格式照 App/TribeBook.swift 的 TribeSaved（規格 3.1.1），鍵名一個字都不能不一樣，不然整份被當成空的。
    # 鍵是第幾塊地（一排六塊）：0 工作第 1 棟蓋好、1 工作第 2 棟付了 120、2 閱讀的小東西、
    # 6 與 7（第二排）是 t1 的小東西與第 1 棟。大房子一棟 300、小東西 50（Core/TribeRule.swift）
    saved = {
        "v": 2,
        "plots": {
            "0": plot("t2", 1, 300, 10),
            "1": plot("t2", 2, 120, 2, done=False),
            "2": plot("t3", 0, 50, 6),
            "6": plot("t1", 0, 50, 5),
            "7": plot("t1", 1, 300, 4),
        },
        "seenCards": [], "seenOracleWeek": "",
    }
    (out / "tribe.v2.json").write_text(json.dumps(saved), encoding="utf-8")

if scenario == "rest-first":
    days.clear()
    add(now - 26 * MIN, 25, "t1")

current = None
if scenario == "focus":
    current = {
        "phase": "focus", "typeId": "t1", "len": 25, "startedAt": now - 9 * MIN,
        "endAt": now + 16 * MIN, "notes": ["查一下引用格式"], "pings": [], "flowed": False,
        "flowMin": 0, "done": False, "draft": "",
    }
elif scenario == "focus-late":
    # 計時中的番茄固定綠→黃→紅（12-13 晚上 M）：25 分走了 21 分，截圖時約八成四，在黃和橘中間
    current = {
        "phase": "focus", "typeId": "t1", "len": 25, "startedAt": now - 21 * MIN,
        "endAt": now + 4 * MIN, "notes": [], "pings": [], "flowed": False,
        "flowMin": 0, "done": False, "draft": "",
    }
elif scenario in ("tribe-dawn", "tribe-noon"):
    # 計時中後面的部落：天色照進度走（跟中間那一圈同一個算法）。25 分走了一成（太陽剛冒頭）、九成（快到位）；
    # 截圖是打開後 6 秒拍的，差不到半個百分點
    gone = 2.5 * MIN if scenario == "tribe-dawn" else 22.5 * MIN
    current = {
        "phase": "focus", "typeId": "t1", "len": 25, "startedAt": int(now - gone),
        "endAt": int(now - gone) + 25 * MIN, "notes": [], "pings": [], "flowed": False,
        "flowMin": 0, "done": False, "draft": "",
    }
elif scenario == "bell":
    current = {
        "phase": "focus", "typeId": "t2", "len": 50, "startedAt": now - 51 * MIN,
        "endAt": now - 1 * MIN, "notes": ["查一下引用格式"], "pings": ["小美：下午的會"],
        "flowed": False, "flowMin": 0, "done": False,
        # 多行的專注筆記：收據上只露前三行
        "draft": "第一節改完了。\n開頭那段太長，砍掉一半。\n例子換成上週那個客戶的。\n下次從第二節的圖開始。",
    }
elif scenario in ("rest", "rest-first"):
    current = {
        "phase": "rest", "typeId": "t1", "len": 25, "restStart": now - 1 * MIN,
        "endAt": now + 4 * MIN, "long": False, "msg": "收下了，這顆是完整的。",
    }

names = ["專注", "工作", "閱讀", "學習", "運動"]
lengths = [25, 50, 30, 45, 10]
# 12-15 番茄五色：五個標籤各一色
colors = ["red", "pink", "orange", "yellow", "green"]
state = {
    "v": 1,
    "settings": {
        "types": [
            {"id": f"t{i + 1}", "name": names[i], "len": lengths[i], "color": colors[i]}
            for i in range(5)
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
