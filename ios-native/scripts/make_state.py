"""造一份番茄帳的狀態檔，給模擬器截圖走查用。用法：python3 make_state.py <情境> <輸出資料夾>

情境：idle 待機、focus 計時中（走了三成多，綠）、focus-late 計時中（走了八成多，橘黃）、rest 休息、rest-first 只收過一顆的休息、bell 響了、
bell-flow 響過一次、再做了 15 分又響（部落同 tribe-v2，鈴響頁上面那一窗看得到蓋好的東西）、
bell-farm 剛響、還沒延長過（部落同 tribe-v2，有專注筆記），bell-city 同上、部落同 tribe-city，bell-late 響了四十分鐘才回來、
rest-built 同 rest-first，第一樣（25 份的麥田）剛蓋好、
tribe 待機、部落到了青銅時代（多三十八天紀錄，另寫一份舊格式的部落存檔 tribe.v1.json，順便驗升級）、
tribe-v2 待機、部落到了農耕時代（多十天紀錄，另寫一份擺好地塊的 tribe.v2.json）、
tribe-spirits 同 tribe-v2，另外有幾天記過念頭與有人找（兩隻精怪都還在出沒、都還沒學會）、
tribe-dawn 同 tribe-v2 的部落，計時中剛開始（走了一成，太陽剛冒頭）、tribe-noon 同上但快到點（走了九成）、
tribe-iron 待機、部落到了鐵器時代（約 230 小時，開五排，五排都有蓋、兩棟第 4 棟）、
tribe-city 待機、部落到了城邦時代（約 520 小時，開六排，蓋了八成、三棟第 5 棟、多一個自訂標籤）、
tribe-city-focus 同 tribe-city 的部落，計時中走了一半、
era-bronze 休息，剛收下的那一趟剛好滿 80 小時、農耕換青銅，era-city 同上滿 500 小時、鐵器換城邦（換時代的定格）、
trip-* 迷霧地圖，部落同 tribe-v2（trip-done 同 tribe-city），另寫一份 trips.v1.json：
  trip-new 第一次打開（沒有紀錄，只固定地圖的種子），trip-walk 走了 10 趟、有題目等著問，
  trip-aim 同上、選了遠的目標，trip-focus 計時中走了一半，
  休息：trip-first 第一趟，trip-find 走到固定的發現、有題目，trip-track 腳印，trip-base 平地，
  trip-pair 一趟兩格、第二格有發現，trip-camp 不到 10 分在門口紮營，trip-mix 沒有題目、有東西可以湊，
  trip-done 地圖走完，
link-* 部落接上地圖（BB 規格），也寫 trips.v1.json：
  link-hut 收了三顆、剛好 75 份，夠把家的帳篷改成草屋，
  link-craft 部落同 tribe-v2，湊出兩種以上能蓋的建築還沒蓋、第 3 塊是空地、家是草屋、
    地圖上有一格動靜配得上手上的東西，
  link-team 同上在休息，剛收下的那趟第二格是第二隊走開的，
  以下用擺了二十幾樣的城邦：link-guest 24 樣到齊、還有霧、一位客人在等、地圖亮一格、有草屋與石頭屋，
  link-goody 休息，剛拿到客人的東西，link-clear 休息，霧散光的一趟（有多搬、這趟剛到一位客人），
  link-full 九棟建築、14 樣客人的東西、又來了兩位客人在等、據點全是石頭屋，
tree-* 科技樹（CC 規格 7.4），不出門；擺法檔寫第 3 版（多 nodes、swaps、marks、地塊的 cost），價錢照 12-24 的新表：
  tree-first 第一天、第一棟剛蓋好：同一排的技術與祭典點得起，下一棟的蓋法還差 5 份，
  tree-mid 選著的那條線到第 3 排（工地記著打折後的價錢）、有一顆還差幾十份；另一條線第 2 棟還沒學、
    再一條線第 2 棟學會了還沒蓋；第 3 塊是空地，tree-rest 同上在休息，
  tree-join 犁要的兩棟都蓋好、兩邊都付得起；曆書還差一棟、慶典沒有自訂標籤，
  tree-all 六條線五棟都蓋好、節點全部點過（多一個自訂標籤）、換過一次物資，
empty 全新安裝（不寫檔）。
格式跟 app 存的一樣（Core/StateEncoding.swift）。時刻用現在往回推，所以每次造出來的都是「今天」。
"""
import json
import pathlib
import random
import sys
import time

import land_hand
import land_map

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
# trip-*（除了走完的 trip-done）也用同一份；bell-flow（延長過的鈴響頁）也是，上面那一窗才有房子可以看
REST_MINUTES = {"trip-pair": 50, "trip-camp": 5}
TRIP_REST = (
    "trip-first", "trip-find", "trip-track", "trip-base", "trip-pair", "trip-camp", "trip-mix",
)
TRIP_V2 = ("trip-walk", "trip-aim", "trip-focus", "link-craft", "link-team") + TRIP_REST
# 部落接上地圖：LINK_REST 停在休息，LINK_CITY 用城邦的番茄與 FULL_PLOTS
LINK_REST = ("link-team", "link-goody", "link-clear")
LINK_CITY = ("link-guest", "link-goody", "link-clear", "link-full")
RESTS = TRIP_REST + LINK_REST
TRIPS = TRIP_V2 + ("trip-done", "link-hut") + LINK_CITY
TRIBE_V2 = ("tribe-v2", "tribe-spirits", "tribe-dawn", "tribe-noon", "bell-flow", "bell-farm", "bell-late") + TRIP_V2
# 每塊地上有什麼（字串的編號 → 地塊）。None 是這個情境不寫 tribe.v2.json
plots = None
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
    plots = {
        "0": plot("t2", 1, 100, 10),
        "1": plot("t2", 2, 120, 2, done=False),
        "2": plot("t3", 0, 50, 6),
        "6": plot("t1", 0, 50, 5),
        "7": plot("t1", 1, 100, 4),
    }
    if scenario == "trip-first":
        # 只收過一顆，還沒有物資蓋東西
        plots = {}

# 部落第三批：鐵器（200 小時起）、城邦（500 小時起）。時代看的是總專注分鐘（Core/TribeRule.swift 的 eraHours），
# 物資一天前 360 分全額，所以每天剛好排 360 分，從當地早上八點排起（整天落在同一個日期鍵裡）。
# 前面那幾天的紀錄至少還有 345 分（今天那幾顆在午夜前就不放），加起來鐵器約 234 小時、城邦約 522 小時。
# 一樣東西幾份：小東西 50、第 1 到第 5 棟 100／900／2400／4800／9600（TribeRule.smallCost、houseCosts）
COSTS = land_hand.COSTS
DOINGS = ["寫企劃", "回客戶的信", "改簡報", "對帳"]
CITY = ("tribe-city", "tribe-city-focus", "bell-city", "trip-done") + LINK_CITY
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
# 部落接上地圖的城邦：每樣都付得起，剩下的物資夠蓋九棟建築、招待 14 位、每個據點都改成石頭屋。
# 房子與小東西 23 樣，九棟建築走的時候才蓋（位子在 CRAFT_PLOTS），蓋完空著的是 22、29、34、35
FULL_PLOTS = [
    (0, "t2", 1), (1, "t5", 1), (3, "t4", 1), (4, "t1", 1), (10, "t6", 1), (7, "t2", 2),
    (12, "t5", 2), (14, "t4", 2), (5, "t2", 0), (8, "t5", 0), (11, "t6", 0), (19, "t2", 3),
    (17, "t3", 0), (15, "t2", 0), (18, "t5", 0), (21, "t5", 3), (23, "t1", 0), (31, "t6", 0),
    (27, "t2", 0), (33, "t5", 0), (30, "t2", 4), (26, "t4", 3), (25, "t4", 0),
]
CRAFT_PLOTS = {
    "coop": 2, "cart": 6, "wood": 9, "drums": 13, "paint": 16, "stall": 20, "bath": 24,
    "books": 28, "sun": 32,
}
if scenario == "tribe-iron" or scenario in CITY:
    is_city = scenario in CITY
    day_plan, placed = (CITY_DAY, CITY_PLOTS) if is_city else (IRON_DAY, IRON_PLOTS)
    if scenario in LINK_CITY:
        placed = FULL_PLOTS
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

# 換時代的定格（II 丙）：到剛收下那一趟之前差 15 分，收下 25 分剛好跨過去。紀錄重排，不管今天幾點跑都一樣。
# 每天照鐵器那份 360 分，最後補一天 105 分；擺的是換之前開得到的地
ERAS = {"era-bronze": (80, 3), "era-city": (500, 5)}
if scenario in ERAS:
    hours, opened = ERAS[scenario]
    whole, rest = divmod(hours * 60 - 15, 360)
    assert rest == 105, "差的分鐘數變了，補的那一天要重排"
    days.clear()
    for back, day_plan in [(2, [(60, "t3"), (45, "t4")])] + [(3 + turn, IRON_DAY) for turn in range(whole)]:
        for index, (length, type_id) in enumerate(day_plan):
            add(midnight - back * DAY + 8 * HOUR + index * 70 * MIN, length, type_id)
    add(now - 26 * MIN, 25, "t1")
    # 青銅只有十幾天的紀錄：大的那幾棟還蓋不起
    placed = [it for it in IRON_PLOTS if it[0] < opened * 6 and (opened > 3 or it[2] <= 2)]
    plots = {}
    for order, (where, type_id, tier) in enumerate(placed):
        when = now - (len(placed) - order + 2) * DAY
        plots[str(where)] = {
            "typeId": type_id, "tier": tier, "paid": COSTS[tier], "startedAt": when, "doneAt": when,
        }

if scenario in ("rest-first", "rest-built"):
    days.clear()
    add(now - 26 * MIN, 25, "t1")

if scenario == "link-hut":
    # 三顆 25 分一共 75 份，剛好一間草屋；地上還沒蓋東西
    days.clear()
    for hours in (4, 3, 2):
        add(now - hours * HOUR, 25, "t1")
    plots = {}

# 科技樹（CC 規格 7.4 的截圖情境）。擺法檔寫第 3 版，鍵名照 App/TribeSaved.swift、Core/TreeTypes.swift：
# nodes 的鍵是 TreeKey.text（「learn／tech／rite:第幾排（0 起）:標籤」與「join:plow／almanac／feast」），
# 值是 parts（哪個標籤付幾份）與 time；swaps 的鍵是換的那一刻的整毫秒，值是 from、to、gave、got（gave 要是 got 的兩倍）。
# 價錢是 12-24 的新表（TribeRule.smallCost 與 houseCosts、TreeRule 的三張表），不是上面 COSTS 那一組舊的
TREES = ("tree-first", "tree-mid", "tree-rest", "tree-join", "tree-all")
HOUSE_COSTS = [50, 100, 300, 600, 900, 1200]
NODE_COSTS = {
    "learn": [0, 50, 80, 120, 150], "tech": [40, 120, 220, 320, 400], "rite": [30, 90, 160, 240, 300],
}
JOIN_SIDE = 100
# 樹的狀態。None 是這個情境的擺法檔照舊寫第 2 版（舊存檔升級上來的樣子）
tree = {"nodes": {}, "swaps": {}} if scenario in TREES else None


def ago(back):
    return now - back * DAY


def feed(backs, plan):
    """backs 那幾天每天照 plan 收幾趟（分鐘、標籤），從當地早上八點排起（整天落在同一個日期鍵裡）"""
    for back in backs:
        base = midnight - back * DAY + 8 * HOUR
        for index, (length, type_id) in enumerate(plan):
            add(base + index * 70 * MIN, length, type_id)


def house(type_id, tier, when, paid=None, cost=None):
    """一塊地。paid 不給就是付滿蓋好的。cost 是動工時學到折扣之後的價錢，沒打折就不寫這一欄（TribeLand.tidy）"""
    price = cost or HOUSE_COSTS[tier]
    made = {"typeId": type_id, "tier": tier, "paid": price if paid is None else paid, "startedAt": when}
    if cost:
        made["cost"] = cost
    if made["paid"] >= price:
        made["doneAt"] = when
    return made


if scenario == "rest-built":
    # 新手第一樣收倉庫有的份數（TribeGuide）：付 25、記下 25
    plots = {"1": house("t1", 0, now - 20 * 1000, cost=25)}


def light(branch, row, type_id, when):
    """點亮一顆，照原價付"""
    tree["nodes"][f"{branch}:{row}:{type_id}"] = {"parts": {type_id: NODE_COSTS[branch][row]}, "time": when}


if scenario == "tree-first":
    # 第一天收了六趟一共 145 份，第一棟（100）兩分鐘前蓋好，剩 45 份：
    # 同一排的技術（40）與祭典（30）點得起，下一棟的蓋法（50）還差 5 份
    days.clear()
    for index, length in enumerate([25, 25, 25, 25, 25, 20]):
        add(now - (6 - index) * 40 * MIN, length, "t1")
    plots = {"0": house("t1", 1, now - 2 * MIN)}

if scenario in ("tree-mid", "tree-rest"):
    # 選著的標籤（t1）那條線到第 3 排：第 1、2 棟蓋好，第 3 棟是工地（先學了「便宜一成」才動工，記 540），
    # 第 2 排的祭典（90）開了、還差幾十份。t2 第 1 棟蓋好、第 2 棟還沒學（空地清單的「要先學會」）；
    # t3 第 2 棟學會了還沒蓋（選地模式挑的是它）。第 3 塊是空地。點過的幾顆都不多給物資，餘額才好算：
    # t1 賺 950（今天那顆有放就 975）花 920
    for back in range(14, 30):
        feed([back], [(50, "t1"), (25, "t2") if back % 2 else (30, "t3")])
    plots = {
        "0": house("t1", 1, ago(12)),
        "1": house("t1", 2, ago(8)),
        "2": house("t2", 1, ago(10)),
        "6": house("t3", 1, ago(9)),
        "7": house("t1", 3, ago(2), paid=200, cost=540),
    }
    light("tech", 0, "t1", ago(11))
    light("rite", 0, "t1", ago(11) + HOUR)
    light("learn", 1, "t1", ago(9))
    light("tech", 1, "t1", ago(7))
    light("learn", 2, "t1", ago(3))
    light("learn", 1, "t3", ago(1))
    if scenario == "tree-rest":
        # 剛收下、正在休息的那一趟：一分鐘前收的
        add(now - 26 * MIN, 25, "t1")

if scenario == "tree-join":
    # 「合」那一頁：犁要的兩棟（t1、t2 的第 2 棟）都蓋好、兩邊各剩 100 份以上，開著等人點；
    # 曆書還差 t4 的第 2 棟；慶典要自訂標籤，這裡沒有
    feed(range(14, 26), [(50, "t1"), (50, "t2"), (45, "t3"), (25, "t4")])
    plots = {
        "0": house("t1", 1, ago(11)), "1": house("t1", 2, ago(6)),
        "2": house("t2", 1, ago(10)), "4": house("t2", 2, ago(5)),
        "6": house("t3", 1, ago(9)), "7": house("t3", 2, ago(4)),
        "8": house("t4", 1, ago(8)),
    }
    for type_id, back in (("t1", 7), ("t2", 6), ("t3", 5)):
        light("learn", 1, type_id, ago(back))

# 全部點過的城邦：CITY_PLOTS 的 29 樣，再把運動、學習、自訂標籤缺的六棟補在空著的地上（剩第 35 塊空著）
ALL_PLOTS = CITY_PLOTS + [
    (5, "t6", 3), (9, "t4", 4), (16, "t5", 5), (19, "t6", 4), (26, "t4", 5), (30, "t6", 5),
]
if scenario == "tree-all":
    # 六條線五棟都蓋好，84 顆節點加三顆「合」全部點過：22 種祭典的畫面都開著，也學了以物易物（換物資半頁）。
    # 100 天每天六個標籤各 60 分，一個標籤 6000 份；一條線全點完 5420 份，加「合」的一邊 100 份。
    # 房子照原價蓋（當成先蓋完才點技術）；只有第 34 塊的小東西記著學過技術的價錢（30 份）。
    # 每一排：蓋法在動工前一小時學的，技術與祭典在蓋好後一、兩小時點的
    feed(range(14, 114), [(60, f"t{number}") for number in range(1, 7)])
    plots = {}
    for order, (where, type_id, tier) in enumerate(ALL_PLOTS):
        when = now - (3 * (len(ALL_PLOTS) - 1 - order) + 2) * DAY
        plots[str(where)] = house(type_id, tier, when, cost=30 if where == 34 else None)
        if tier > 1:
            light("learn", tier - 1, type_id, when - HOUR)
        if tier:
            light("tech", tier - 1, type_id, when + HOUR)
            light("rite", tier - 1, type_id, when + 2 * HOUR)
    assert len(plots) == len(ALL_PLOTS), "同一塊地放了兩樣"
    for kind, sides in (("plow", ("t1", "t2")), ("almanac", ("t3", "t4")), ("feast", ("t5", "t6"))):
        tree["nodes"][f"join:{kind}"] = {"parts": dict.fromkeys(sides, JOIN_SIDE), "time": ago(1)}
    # 換過一次：工作的石頭 20 份換自訂標籤的陶土 10 份
    tree["swaps"][str(now - 20 * HOUR)] = {"from": "t2", "to": "t6", "gave": 20, "got": 10}

# 有幾個標籤（下面的 names 照這個取）。城邦與全部點過的多一個自訂標籤
SIX = CITY + ("tree-all",)
TYPE_IDS = [f"t{number}" for number in range(1, 7 if scenario in SIX else 6)]

if tree is not None:
    # 自己先對一次帳：鍵名寫錯、算錯份數時 app 不會報錯，只會拍到不對的畫面。
    # 技術多給的沒算進來，所以這裡的餘額只會比 app 算的少
    left, _ = land_hand.Purse(days, TYPE_IDS).left(now, plots, {}, {})
    for paid in tree["nodes"].values():
        for type_id, amount in paid["parts"].items():
            left[type_id] -= amount
    for swap in tree["swaps"].values():
        left[swap["from"]] -= swap["gave"]
        left[swap["to"]] += swap["got"]
    assert min(left.values()) >= 0, f"{scenario} 有標籤花得比賺的多：{left}"
    wanted = {
        "tree-first": 40 <= left["t1"] < 50,
        "tree-mid": left["t1"] < 90 and left["t2"] >= 50 and left["t3"] > 0,
        "tree-rest": left["t1"] < 90 and left["t3"] > 0,
        "tree-join": min(left["t1"], left["t2"]) >= JOIN_SIDE,
        "tree-all": left["t2"] >= 20,
    }
    assert wanted[scenario], f"{scenario} 的餘額不是這個情境要的：{left}"

# 迷霧地圖：把收下的番茄照先後走一遍，寫一份 trips.v1.json（App/TripSaved.swift）。
# 番茄沒寫編號，app 讀進來會用 r＋開始時刻當編號，出門紀錄的鍵照它寫。
# 怎麼走照 app 的規則（land_map.py）；要停在哪一種樣子，就換亂數一直走到剛好是那樣為止。
# 造完用 check_trips.py 驗：每一步相鄰、沒開過、步數對得上分鐘，最後停的樣子也對
LAND_SEED = 7


def save_trips(sheet, target=None):
    trips = {
        "v": 1, "sheet": {"v": 1, **sheet}, "draft": LAND_SEED, "tried": [],
        "tries": {"key": "", "left": 0}, "stayed": "",
    }
    if target:
        trips["target"] = land_map.spot_text(target)
    (out / "trips.v1.json").write_text(json.dumps(trips), encoding="utf-8")


def shop(walk, sheet, when, purse, policy):
    """這次休息照 policy 想要的先後花物資，買得起就買；每一樣隔一秒。買到想要的都買不起為止"""
    while True:
        hand = land_hand.Hand(walk, sheet, when, plots)
        have, _ = purse.left(when, plots, sheet["buys"], walk.hauls)
        for want in policy(hand):
            found = hand.quote(want)
            parts = found and purse.pay(found[1], have)
            if parts:
                break
        else:
            return
        key, cost, spot = found
        if want[0] == "craft":
            plots[str(CRAFT_PLOTS[want[1]])] = {
                "typeId": key, "tier": 1, "paid": cost, "startedAt": when, "doneAt": when,
                "parts": parts,
            }
        else:
            sheet["buys"][key] = {"parts": parts, "at": when}
            if spot:
                sheet["buys"][key]["spot"] = land_map.spot_text(spot)
                walk.news.append(land_hand.guest_news(sheet, LAND_SEED)[-1])
        when += 1000


def play(beans, rng, asks, settles, mixes=0.6, policy=None, fetches=()):
    """一顆一顆出門、收下。中間六成的休息照提示湊一樣，答到第 asks 題為止；最後那顆收下之後什麼都不做。
    settles：最後那次的題目也答掉，休息那頁才輪得到湊東西。policy：每次休息想花物資買什麼。
    fetches：哪幾趟（負的從後面數）出發前先點了亮著的那格。"""
    walk = land_map.Walk(LAND_SEED)
    sheet = {"orders": {}, "answers": {}, "mixes": {}, "buys": {}}
    purse = land_hand.Purse(days, TYPE_IDS) if policy else None
    for index, kept in enumerate(beans):
        target = None
        if walk.news and index - len(beans) in fetches:
            target = walk.news[0]["spot"]
        plan = walk.depart(land_hand.Hand(walk, sheet, kept["start"], plots), target, rng)
        sheet.setdefault("land", {"seed": LAND_SEED, "at": kept["start"]})
        sheet["orders"][land_map.key_of(kept["start"])] = land_map.order_text(plan)
        walk.take(kept, plan)
        is_last = index == len(beans) - 1
        ask = land_hand.Hand(walk, sheet, kept["t"] + MIN, plots).ask
        if ask and (settles if is_last else ask <= asks):
            when = kept["t"] + (MIN // 2 if is_last else MIN)
            sheet["answers"][str(ask)] = {"pick": rng.randrange(2), "at": when}
        if is_last:
            break
        hint = land_hand.Hand(walk, sheet, kept["t"] + 2 * MIN, plots).hint
        if hint and rng.random() < mixes:
            sheet["mixes"][hint[0]] = kept["t"] + 2 * MIN
        if policy:
            shop(walk, sheet, kept["t"] + 3 * MIN, purse, policy)
    return walk, sheet


def wants_few(hand):
    """家改成草屋，別的先不買"""
    return [("camp", land_map.HOME)] if not hand.camps[land_map.HOME] else []


def wants_guest(hand):
    """家改到石頭屋、第一塊平地改成草屋；第一位客人招待了，後面的還在等。link-clear 每一位都招待"""
    others = sorted(spot for spot in hand.camps if spot != land_map.HOME)
    camps = [("camp", land_map.HOME)]
    if not any(hand.camps[spot] for spot in others):
        camps += [("camp", spot) for spot in others]
    most = land_hand.GUESTS if scenario == "link-clear" else 1
    return camps + [("guest", number) for number, _ in hand.waits if number < most]


def wants_all(hand):
    """想得到的建築都蓋、據點都改、客人招待到第 14 位"""
    guests = [("guest", number) for number, _ in hand.waits if number < land_hand.GUESTS]
    camps = [("camp", spot) for spot in sorted(hand.camps)]
    return [("craft", kind) for kind in hand.offers()] + guests + camps + [("food",)]


# 湊出這幾樣才想得到新建築
SOURCES = {plan[0] for plan in land_hand.crafts().values()}


def is_paid(walk, sheet):
    """沒有哪個標籤花得比賺的多（光是擺樣子的房子就超過的不算）"""
    purse = land_hand.Purse(days, TYPE_IDS)
    have, bare = purse.left(now, plots, sheet["buys"], walk.hauls)
    return all(have[type_id] >= 0 or bare[type_id] < 0 for type_id in have)


def far_target(walk, sheet):
    """首頁看得到的範圍裡最遠的一格，優先挑看得到動靜的。不到 4 格就當沒有"""
    signs = walk.signs(land_hand.Hand(walk, sheet, now, plots).gear)
    picks = [
        (land_map.gap(walk.next_to(spot), spot) + 1, spot in signs, spot)
        for spot in walk.world
        if spot != land_map.HOME and spot not in walk.open
        and abs(spot[0] - walk.stand[0]) <= 3 and abs(spot[1] - walk.stand[1]) <= 3
    ]
    picks = [pick for pick in picks if pick[0] >= 4]
    return max(picks, key=lambda pick: (pick[1], pick[0]))[2] if picks else None


def links_right(walk, hand, stops):
    """部落接上地圖的那幾個情境"""
    waits = [number for number, _ in hand.waits]
    if scenario == "link-hut":
        return walk.trips == 3 and hand.quote(("camp", land_map.HOME))
    if scenario == "link-craft":
        return len(hand.offers()) >= 2 and any(hand.matches().values()) and hand.camps[land_map.HOME]
    if scenario == "link-team":
        # 只走一步，第二格就是第二隊那格
        return len(stops) == 2 and stops[1]["team"] and not stops[0]["find"]
    levels = set(hand.camps.values())
    if scenario == "link-guest":
        return (
            len(walk.found) == 24 and walk.fog and waits == [1] and len(walk.lit) == 1
            and {1, 2} <= levels
        )
    if scenario == "link-goody":
        return stops != "hauled" and stops[0]["guest"] and hand.haul
    if scenario == "link-clear":
        return stops == "hauled" and hand.waits and hand.waits[0][1] == walk.trips
    return (
        len(hand.crafts) == 9 and len(walk.goodies) == 14 and waits == [14, 15]
        and not walk.news and levels == {2}
    )


def ends_right(walk, sheet):
    """最後停的樣子是不是這個情境要的"""
    stops = walk.ends[land_map.key_of(kept_beans[-1]["start"])] if scenario in RESTS else []
    hand = land_hand.Hand(walk, sheet, now, plots)
    if scenario.startswith("link-"):
        return is_paid(walk, sheet) and links_right(walk, hand, stops)
    fixed = [stop["find"] in land_map.SIGNS for stop in stops or []]
    if scenario == "trip-find":
        return fixed == [True] and hand.ask is not None
    if scenario == "trip-track":
        return len(stops) == 1 and stops[0]["way"] is not None and not stops[0]["find"]
    if scenario == "trip-base":
        return len(stops) == 1 and stops[0]["kind"] == "base" and not stops[0]["find"]
    if scenario == "trip-pair":
        return fixed == [False, True] and not stops[0]["find"]
    if scenario == "trip-camp":
        return stops is None
    if scenario == "trip-mix" and hand.hint and hand.hint[0] not in SOURCES:
        # 照提示湊成的要能蓋新建築，湊成卡上才有「村民想到新的蓋法」
        return False
    if scenario in ("trip-first", "trip-mix"):
        # 這趟有帶東西回來，提示才會是剛到手的那樣
        return any(stop["find"] for stop in stops or []) and hand.ask is None and hand.hint is not None
    if scenario == "trip-aim":
        return far_target(walk, sheet) is not None
    if scenario == "trip-done":
        return walk.is_done()
    # 待機、計時中：有題目等著問、有東西可以湊、湊成過兩樣以上
    return hand.ask is not None and hand.hint is not None and len(hand.made) >= 2


if scenario == "trip-new":
    # 全新安裝：只有地圖的種子，沒有狀態檔
    save_trips({"orders": {}, "answers": {}, "mixes": {}, "buys": {}})
    sys.exit(0)
if scenario in TRIPS:
    if scenario == "trip-first":
        days.clear()
    if scenario in RESTS:
        # 剛收下、正在休息的那一顆：一分鐘前收的
        length = REST_MINUTES.get(scenario, 25)
        add(now - (length + 1) * MIN, length, "t1")
    kept_beans = sorted((b for d in days.values() for b in d["beans"]), key=lambda b: b["t"])
    # 每個情境走幾趟：東西到齊要三十趟上下，其他的走十趟（休息的是第十一趟）。
    # 有範圍的每次試不同的趟數，才湊得到「剛好是這一趟」
    trips = {
        "trip-done": (90, 90), "link-hut": (3, 3), "link-craft": (14, 20), "link-team": (9, 15),
        "link-guest": (33, 38), "link-goody": (30, 70), "link-clear": (30, 70),
        "link-full": (130, 130),
    }.get(scenario, (11, 11) if scenario in TRIP_REST else (10, 10))
    policy = {
        "link-craft": wants_few, "link-team": wants_few, "link-guest": wants_guest,
        "link-goody": wants_guest, "link-clear": wants_guest, "link-full": wants_all,
    }.get(scenario)
    all_beans, houses = kept_beans, plots
    for turn in range(2000):
        rng = random.Random(turn)
        plots = dict(houses)
        kept_beans = all_beans[-rng.randint(*trips):]
        walk, sheet = play(
            kept_beans, rng, asks=2 if scenario in TRIP_V2 else 12,
            settles=scenario == "trip-mix", mixes=0.9 if scenario in LINK_CITY else 0.6,
            policy=policy,
            fetches=range(-200, 0) if scenario == "link-full" else (
                (-1,) if scenario == "link-goody" else ()
            ),
        )
        if ends_right(walk, sheet):
            break
    else:
        sys.exit(f"{scenario} 走不出要的樣子")
    if scenario == "trip-focus":
        # 計時中的那一顆出發時就排好了；開始時刻跟下面 current 的對上
        start = int(now - 12.5 * MIN)
        plan = walk.depart(land_hand.Hand(walk, sheet, start, plots), None, rng)
        sheet["orders"][land_map.key_of(start)] = land_map.order_text(plan)
    save_trips(sheet, far_target(walk, sheet) if scenario == "trip-aim" else None)
elif scenario in TRIBE_V2 + CITY + TREES + tuple(ERAS) + ("idle", "tribe", "tribe-iron"):
    # 還沒出過門：待機後面那張地圖每次都要一樣，種子先寫好
    save_trips({"orders": {}, "answers": {}, "mixes": {}, "buys": {}})

if plots is not None:
    # 走的時候蓋的建築也在裡面，所以走完才寫
    tribe = {"v": 2, "plots": plots, "seenCards": [], "seenOracleWeek": ""}
    if tree is not None:
        # 第 3 版：樹的兩欄，加每塊地最後一次動的時刻（app 自己存的檔也有；這裡就是動工或蓋好那一刻）
        marks = {where: made.get("doneAt", made["startedAt"]) for where, made in plots.items()}
        tribe.update({"v": 3, "marks": marks, **tree})
    (out / "tribe.v2.json").write_text(json.dumps(tribe), encoding="utf-8")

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
elif scenario in ("bell", "bell-flow", "bell-farm", "bell-city", "bell-late"):
    # bell-flow：到點響了、按「再做 15 分」、又到點。一趟只能延長一次（Machine.flow），
    # 所以這一頁沒有再做一下那一排，標題那一行多寫延長的 15 分
    more = 15 if scenario == "bell-flow" else 0
    # bell-late：超過這趟的休息長度，畫面多「響了 40 分鐘前」、主按鈕是「收下這趟」
    late = 40 if scenario == "bell-late" else 1
    current = {
        "phase": "focus", "typeId": "t2", "len": 50, "startedAt": now - (50 + more + late) * MIN,
        "endAt": now - late * MIN, "notes": ["查一下引用格式"], "pings": ["小美：下午的會"],
        "flowed": more > 0, "flowMin": more, "done": False,
        # 多行的專注筆記：「今天」那條只露第一行
        "draft": "第一節改完了。\n開頭那段太長，砍掉一半。\n例子換成上週那個客戶的。\n下次從第二節的圖開始。",
    }
elif scenario in ("rest", "rest-first", "rest-built", "tree-rest") + tuple(ERAS) + RESTS:
    current = {
        "phase": "rest", "typeId": "t1", "len": REST_MINUTES.get(scenario, 25), "restStart": now - 1 * MIN,
        "endAt": now + 4 * MIN, "long": False, "msg": "收下了，這趟是完整的。",
    }

names = ["專注", "工作", "閱讀", "學習", "運動"]
lengths = [25, 50, 30, 45, 10]
# 12-15 番茄五色：五個標籤各一色
colors = ["red", "pink", "orange", "yellow", "green"]
if scenario in SIX:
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
