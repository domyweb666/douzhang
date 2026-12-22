"""造一份番茄帳的狀態檔，給模擬器截圖走查用。用法：python3 make_state.py <情境> <輸出資料夾>

情境：idle 待機、focus 計時中（走了三成多，綠）、focus-late 計時中（走了八成多，橘黃）、rest 休息、rest-first 只收過一顆的休息、bell 響了、
tribe 待機、部落到了青銅時代（多三十八天紀錄，另寫一份舊格式的部落存檔 tribe.v1.json，順便驗升級）、
tribe-v2 待機、部落到了農耕時代（多十天紀錄，另寫一份擺好地塊的 tribe.v2.json）、
tribe-spirits 同 tribe-v2，另外有幾天記過念頭與有人找（兩隻精怪都還在出沒、都還沒學會）、
tribe-dawn 同 tribe-v2 的部落，計時中剛開始（走了一成，太陽剛冒頭）、tribe-noon 同上但快到點（走了九成）、
tribe-iron 待機、部落到了鐵器時代（約 230 小時，開五排，五排都有蓋、兩棟第 4 棟）、
tribe-city 待機、部落到了城邦時代（約 520 小時，開六排，蓋了八成、三棟第 5 棟、多一個自訂標籤）、
tribe-city-focus 同 tribe-city 的部落，計時中走了一半、
trip-* 出門探險，部落同 tribe-v2（trip-city、trip-book-full 同 tribe-city），另寫一份 trips.v1.json：
  trip-half 選的那條走到一半（膠囊帶還要走多久）、有第 1 題等著問，
  trip-short 選了山上、人不夠多，trip-auto 讓他們自己挑，
  trip-focus 計時中走了一半，trip-found／trip-camp／trip-known 休息：帶回新東西／紮營／走熟了，
  trip-reply 休息、帶回新東西、輪到第 4 題，trip-book-half 見聞錄看了一半、trip-book-full 全滿，
  trip-city 城邦擺滿 6 樣，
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
# 工作那條滿 3400（第 1 到第 3 棟）、運動那條滿 100 都還沒蓋，拍得到「蓋」的鈕；念頭滿 10 次、有人找還沒滿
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
# trip-*（除了城邦那兩個）也用同一份
TRIP_CITY = ("trip-city", "trip-book-full")
TRIP_V2 = (
    "trip-half", "trip-short", "trip-auto", "trip-focus", "trip-found", "trip-camp", "trip-known",
    "trip-reply", "trip-book-half",
)
TRIBE_V2 = ("tribe-v2", "tribe-spirits", "tribe-dawn", "tribe-noon") + TRIP_V2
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
    # 6 與 7（第二排）是 t1 的小東西與第 1 棟。第 1 棟 100、第 2 棟 900、小東西 50（Core/TribeRule.swift）
    saved = {
        "v": 2,
        "plots": {
            "0": plot("t2", 1, 100, 10),
            "1": plot("t2", 2, 120, 2, done=False),
            "2": plot("t3", 0, 50, 6),
            "6": plot("t1", 0, 50, 5),
            "7": plot("t1", 1, 100, 4),
        },
        "seenCards": [], "seenOracleWeek": "",
    }
    if scenario == "trip-short":
        # 只留兩樣小東西：部落兩個人，山上後四樣要四個人
        saved["plots"] = {key: saved["plots"][key] for key in ("2", "6")}
    (out / "tribe.v2.json").write_text(json.dumps(saved), encoding="utf-8")

# 部落第三批：鐵器（200 小時起）、城邦（500 小時起）。時代看的是總專注分鐘（Core/TribeRule.swift 的 eraHours），
# 物資一天前 360 分全額，所以每天剛好排 360 分，從當地早上八點排起（整天落在同一個日期鍵裡）。
# 前面那幾天的紀錄至少還有 345 分（今天那幾顆在午夜前就不放），加起來鐵器約 234 小時、城邦約 522 小時。
# 一樣東西幾份：小東西 50、第 1 到第 5 棟 100／900／2400／4800／9600（TribeRule.smallCost、houseCosts）
COSTS = [50, 100, 900, 2400, 4800, 9600]
DOINGS = ["寫企劃", "回客戶的信", "改簡報", "對帳"]
CITY = ("tribe-city", "tribe-city-focus") + TRIP_CITY
# 一天的番茄（分鐘、標籤），加起來 360 分。
# 鐵器 38 天：工作 8550 份付得起整條到第 4 棟（8200）加一樣小東西；學習、運動、專注的也都付得起。
# 閱讀那條到第 4 棟是擺樣子的（只有兩千多份，倉庫顯示 0）：兩條都付得起要 280 小時，就不是「剛進鐵器」了
IRON_DAY = [(50, "t2"), (50, "t2"), (50, "t2"), (50, "t2"), (25, "t2"), (60, "t3"), (45, "t4"), (30, "t5")]
# 城邦 86 天：工作 18060 份付得起整條到第 5 棟（17800），點那棟看得到是哪幾顆蓋的；
# 運動 8600 份（蓋到第 4 棟加一樣小東西花 8250）、學習約 3900 份（蓋到第 3 棟加兩樣小東西花 3500）都還有剩，
# 空地的選單才會列出第 5 棟（凱旋門）與第 4 棟（渾天儀）。專注、閱讀那兩條到第 5 棟與自訂標籤的是擺樣子的
CITY_DAY = [(50, "t2"), (50, "t2"), (50, "t2"), (60, "t2"), (50, "t5"), (50, "t5"), (50, "t4")]
# 地塊照動工的先後列（先蓋的在前）：第幾塊地（排 × 6 + 欄）、標籤、第幾棟（0 是小東西）。
# 同一個標籤的大房子每一階一棟、照順序蓋。鐵器開五排（0...29），第 6 排不放
IRON_PLOTS = [
    (0, "t2", 1), (2, "t3", 1), (4, "t1", 0), (1, "t2", 2), (6, "t3", 2), (10, "t4", 1),
    (11, "t4", 0), (8, "t2", 3), (13, "t3", 3), (15, "t5", 1), (16, "t2", 0), (18, "t4", 2),
    (22, "t1", 0), (20, "t2", 4), (27, "t5", 0), (25, "t3", 4), (28, "t4", 0),
]
# 城邦六排 36 塊放 29 樣：工作、專注、閱讀各五棟，運動四棟，學習三棟，自訂標籤（t6）兩棟，小東西五樣。
# 第 5 棟放在第 2、4、6 排（8、21、32），看高房子蓋到後面那排的樣子。空著的是 5、9、16、19、26、30、35
CITY_PLOTS = [
    (0, "t2", 1), (1, "t1", 1), (2, "t3", 1), (3, "t4", 1), (4, "t5", 1), (6, "t6", 1),
    (7, "t2", 2), (10, "t1", 2), (12, "t3", 2), (13, "t5", 2), (15, "t4", 2), (11, "t4", 0),
    (17, "t6", 0), (18, "t2", 3), (31, "t1", 3), (20, "t3", 3), (22, "t5", 3), (24, "t6", 2),
    (23, "t3", 0), (25, "t2", 4), (14, "t1", 4), (28, "t3", 4), (27, "t4", 3), (29, "t5", 0),
    (33, "t5", 4), (34, "t4", 0), (8, "t2", 5), (21, "t1", 5), (32, "t3", 5),
]
if scenario == "tribe-iron" or scenario in CITY:
    is_city = scenario in CITY
    day_plan, placed = (CITY_DAY, CITY_PLOTS) if is_city else (IRON_DAY, IRON_PLOTS)
    for back in range(13, 13 + (86 if is_city else 38)):
        base = midnight - back * DAY + 8 * HOUR
        for index, (length, type_id) in enumerate(day_plan):
            # 城邦每十天有一天把學習那顆換成自訂標籤，自訂標籤的物資列才有數字
            if is_city and type_id == "t4" and back % 10 == 0:
                type_id = "t6"
            doing = DOINGS[(back + index) % len(DOINGS)] if type_id == "t2" else ""
            add(base + index * 70 * MIN, length, type_id, doing=doing)
    # 先蓋的時刻早：一樣隔三天，最後一樣是兩天前
    plots = {}
    for order, (where, type_id, tier) in enumerate(placed):
        when = now - (3 * (len(placed) - 1 - order) + 2) * DAY
        plots[str(where)] = {
            "typeId": type_id, "tier": tier, "paid": COSTS[tier], "startedAt": when, "doneAt": when,
        }
    assert len(plots) == len(placed), "同一塊地放了兩樣"
    saved = {"v": 2, "plots": plots, "seenCards": [], "seenOracleWeek": ""}
    (out / "tribe.v2.json").write_text(json.dumps(saved), encoding="utf-8")

if scenario == "rest-first":
    days.clear()
    add(now - 26 * MIN, 25, "t1")

# 出門探險：把收下的番茄照先後對上去處，走夠路程就換下一樣（Core/TripWalk.swift 同一個算法），
# 另寫一份 trips.v1.json（App/TripSaved.swift）。番茄沒寫編號，app 讀進來會用 r＋開始時刻當編號
# 每個地點八樣（river-1 到 river-8），路程只看地點；後四樣要部落人夠多才抽得到
MINUTES = {"river": 15, "forest": 25, "mountain": 50}
NEAR_ALL = [f"{place}-{number}" for place in MINUTES for number in range(1, 5)]
FAR_ALL = [f"{place}-{number}" for place in MINUTES for number in range(5, 9)]


def walk_minutes(find):
    return MINUTES[find.split("-")[0]]


def answers(count, picks):
    """前幾題答過了：一天一題，最後一題是三天前。"""
    return {
        str(ask): {"pick": picks.get(ask, 0), "at": now - (count - ask + 3) * DAY}
        for ask in range(1, count + 1)
    }


if scenario in TRIP_V2 + TRIP_CITY:
    is_rest = scenario in ("trip-found", "trip-camp", "trip-known", "trip-reply")
    if is_rest:
        # 剛收下、正在休息的那一顆
        add(now - 26 * MIN, 25, "t1")
    kept = sorted((b for d in days.values() for b in d["beans"]), key=lambda b: b["t"])
    keys = {b["start"]: f"r{b['start']}" for b in kept}
    plan = {
        "trip-reply": ["river-1", "forest-1"],
        # 前四樣全部，河邊與森林的後四樣各一樣
        "trip-book-half": NEAR_ALL + ["river-5", "forest-5"],
        "trip-city": NEAR_ALL + FAR_ALL,
        "trip-book-full": NEAR_ALL + FAR_ALL,
    }.get(scenario, ["river-1"])
    orders, line = {}, list(kept[:-1] if is_rest else kept)
    for find in plan:
        gone = 0
        while gone < walk_minutes(find):
            step = line.pop(0)
            orders[keys[step["start"]]] = find
            gone += step["len"] + step["flow"]
    # 最後一顆去哪：森林 25 分剛好走到、山上 50 分走了一半、已經帶回來的那樣
    ending = {
        "trip-found": "forest-2", "trip-reply": "forest-2",
        "trip-camp": "mountain-2", "trip-known": "river-1", "trip-half": "mountain-2",
    }.get(scenario)
    if ending:
        last = kept[-1] if is_rest else next(b for b in line if b["len"] < walk_minutes(ending))
        orders[keys[last["start"]]] = ending
    if scenario == "trip-focus":
        # 計時中的那一顆出發時就抽好了；編號照 app 讀進來的寫法，跟下面 current 的開始時刻對上
        orders[f"r{int(now - 12.5 * MIN)}"] = "forest-2"
    # 上次選的地點；沒寫就是讓他們自己挑
    chosen = {
        "trip-half": "mountain", "trip-short": "mountain", "trip-camp": "mountain",
        "trip-focus": "forest",
    }.get(scenario, "")
    # 第 4 題選「做一面鼓」：六樣裡要有紀念物
    answered = {
        "trip-reply": answers(3, {}),
        "trip-book-half": answers(5, {3: 1, 4: 1}),
        "trip-city": answers(12, {4: 1}),
        "trip-book-full": answers(12, {2: 1, 4: 1, 6: 1, 8: 1, 9: 1}),
    }.get(scenario, {})
    shelf = {
        "trip-short": ["river-1"],
        "trip-focus": ["river-1"],
        "trip-city": [
            "forest-3", "river-6", "keep-drum", "mountain-5", "forest-1", "keep-riverFlag",
        ],
    }.get(scenario, [])
    seen = [] if scenario.startswith("trip-book") else plan
    if scenario == "trip-book-half":
        seen = plan[:-2]
    trips = {
        "v": 1,
        "sheet": {
            "v": 1, "orders": orders, "answers": answered,
            "shelf": shelf, "shelfAt": now - DAY if shelf else 0,
        },
        "seen": seen,
    }
    if chosen:
        trips["chosen"] = chosen
    (out / "trips.v1.json").write_text(json.dumps(trips), encoding="utf-8")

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
elif scenario in ("tribe-city-focus", "trip-focus"):
    # 城邦的清晨色、出門的人影走到中間：25 分走了一半
    current = {
        "phase": "focus", "typeId": "t1", "len": 25, "startedAt": int(now - 12.5 * MIN),
        "endAt": int(now + 12.5 * MIN), "notes": [], "pings": [], "flowed": False,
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
elif scenario in ("rest", "rest-first", "trip-found", "trip-camp", "trip-known", "trip-reply"):
    current = {
        "phase": "rest", "typeId": "t1", "len": 25, "restStart": now - 1 * MIN,
        "endAt": now + 4 * MIN, "long": False, "msg": "收下了，這趟是完整的。",
    }

names = ["專注", "工作", "閱讀", "學習", "運動"]
lengths = [25, 50, 30, 45, 10]
# 12-15 番茄五色：五個標籤各一色
colors = ["red", "pink", "orange", "yellow", "green"]
if scenario in CITY:
    # 城邦多一個自訂標籤：預設五個以外的都歸無名之神（TribeRule.presetGods），六位神才都有房子
    names.append("畫畫")
    lengths.append(25)
    colors.append("blue")
state = {
    "v": 1,
    "settings": {
        "types": [
            {"id": f"t{i + 1}", "name": names[i], "len": lengths[i], "color": colors[i]}
            for i in range(len(names))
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
