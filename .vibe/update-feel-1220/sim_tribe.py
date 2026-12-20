# -*- coding: utf-8 -*-
"""神之意志（番茄小丸子遊戲層）一年數值模擬。

用法：python sim_tribe.py > 結果.md
數字來源：docs/handoff/gamified-changes.md 的初版示意參數；建築價格與神蹟價格文件沒給，是這裡提的。
全部是假資料：六種使用者各跑 365 天，固定亂數種子，重跑結果一樣。
"""
import io
import random
import sys

sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding="utf-8", newline="\n")

DAYS = 365
TAGS = ["工作", "閱讀", "學習", "運動", "一般"]
SHARE = [0.50, 0.15, 0.20, 0.05, 0.10]

# 文件給的
FULL_MIN = 6 * 60       # 每天前 6 小時全額
STOP_MIN = 10 * 60      # 10 小時後不再給
FAITH_DAILY = 10        # 每天第一顆
FAITH_BACK = 20         # 隔了幾天回來那顆
BACK_GAP = 3            # 隔幾天算「回來」（文件只說「隔了幾天」，這裡先用 3）
SPIRIT_NEED = {"念頭": 10, "有人找": 10, "卡住": 5}

# 兩組時代門檻（小時）：A 是文件的；B 是拉長的提案
ERAS = {
    "A 文件原數字": [0, 10, 40, 100, 250],
    "B 拉長": [0, 20, 80, 200, 400],
}
ERA_NAMES = ["石器", "農耕", "青銅", "鐵器", "文明"]

# 建築價格（神力，一條線三棟，第 n 棟要到第 n 個時代才能蓋）：文件沒給，兩組提案
COSTS = {
    "甲 便宜": [120, 360, 900],
    "乙 貴一倍多": [300, 900, 2400],
}
MIRACLE = 50            # 一次神蹟要多少信仰（提案）

# 使用者：(名字, 每週來幾天, 來的那天平均幾分鐘, 一顆幾分鐘, 每隔幾天消失幾天)
USERS = [
    ("輕度：一週 4 天、一天 2 顆", 4, 50, 25, None),
    ("一般：一週 5.5 天、一天 2 小時", 5.5, 120, 25, None),
    ("重度：一週 6 天、一天 5 小時", 6, 300, 25, None),
    ("極端：天天 12 小時", 7, 720, 50, None),
    ("斷續：一般用量，做 3 週停 10 天", 5.5, 120, 25, (21, 10)),
    ("刷短顆：天天 60 顆 5 分鐘", 7, 300, 5, None),
]


def power_for(minutes):
    """一天的專注分鐘換成神力：前 6 小時全額，之後減半，10 小時後不給。"""
    full = min(minutes, FULL_MIN)
    half = max(0, min(minutes, STOP_MIN) - FULL_MIN) * 0.5
    return full + half


def simulate(user, rng):
    _, per_week, avg, bean, pause = user
    total_min = 0.0
    power = 0.0
    lost = 0.0
    faith = 0
    by_tag = [0.0] * 5
    hours_by_day = []
    tag_by_day = []
    last_day = None
    jots = {"念頭": 0, "有人找": 0, "卡住": 0}
    jot_day = {}
    active = 0
    for day in range(DAYS):
        off = pause and (day % (pause[0] + pause[1])) >= pause[0]
        comes = (not off) and rng.random() < per_week / 7
        minutes = 0.0
        if comes:
            active += 1
            minutes = max(bean, rng.gauss(avg, avg * 0.3))
            minutes = round(minutes / bean) * bean
            gained = power_for(minutes)
            lost += minutes - gained
            power += gained
            for index in range(5):
                by_tag[index] += gained * SHARE[index]
            back = last_day is not None and day - last_day > BACK_GAP
            faith += FAITH_BACK if back else FAITH_DAILY
            last_day = day
            beans = int(minutes / bean)
            for _ in range(beans):
                if rng.random() < 0.25:
                    jots["念頭"] += 1
                if rng.random() < 0.10:
                    jots["有人找"] += 1
                if rng.random() < 0.02:
                    jots["卡住"] += 1
            for name, need in SPIRIT_NEED.items():
                if name not in jot_day and jots[name] >= need:
                    jot_day[name] = day + 1
        total_min += minutes
        hours_by_day.append(total_min / 60)
        tag_by_day.append(list(by_tag))
    return {
        "hours": total_min / 60,
        "power": power,
        "lost": lost,
        "faith": faith,
        "active": active,
        "hours_by_day": hours_by_day,
        "tag_by_day": tag_by_day,
        "jot_day": jot_day,
    }


def first_day(series, need):
    for index, value in enumerate(series):
        if value >= need:
            return index + 1
    return None


def show(day):
    return "一年內到不了" if day is None else "第 %d 天" % day


def era_days(result, eras):
    return [first_day(result["hours_by_day"], need) for need in eras]


def line_done_day(result, tag, costs, era_day):
    """一條線三棟都蓋完是第幾天：神力夠，而且那一棟的時代到了。"""
    spent = 0
    day_done = 0
    for tier, cost in enumerate(costs):
        spent += cost
        day = first_day([row[tag] for row in result["tag_by_day"]], spent)
        gate = era_day[tier]
        if day is None or gate is None:
            return None
        day_done = max(day_done, day, gate)
    return day_done


def main():
    rng = random.Random(20261220)
    results = [(user, simulate(user, rng)) for user in USERS]

    print("# 神之意志：一年數值模擬（假資料，2026-12-20）\n")
    print("六種使用者各跑 365 天。神力、信仰、時代門檻、精怪次數照交接文件的初版數字；")
    print("建築價格與神蹟價格文件沒給，是這裡提的。標籤分配固定：工作 50%、學習 20%、閱讀 15%、一般 10%、運動 5%。\n")

    print("## 一、一年下來拿到多少\n")
    print("| 使用者 | 來的天數 | 專注時數 | 神力 | 被上限擋掉的分鐘 | 信仰 | 神蹟次數（一次 %d） |" % MIRACLE)
    print("|---|---|---|---|---|---|---|")
    for user, res in results:
        print("| %s | %d | %.0f | %.0f | %.0f | %d | %d |" % (
            user[0], res["active"], res["hours"], res["power"], res["lost"],
            res["faith"], res["faith"] // MIRACLE))

    for label, eras in ERAS.items():
        print("\n## 二、時代什麼時候到：%s（%s 小時）\n" % (label, "／".join(str(x) for x in eras)))
        print("| 使用者 | " + " | ".join(ERA_NAMES[1:]) + " |")
        print("|---|---|---|---|---|")
        for user, res in results:
            days = era_days(res, eras)
            print("| %s | %s |" % (user[0], " | ".join(show(day) for day in days[1:])))

    print("\n## 三、MVP 的東西多久看完（三個時代、五條線各 3 棟）\n")
    print("一棟要神力夠、而且那一棟的時代到了才能蓋。神力照文件是落在那個標籤的神殿上，所以每條線只吃自己標籤的分鐘。\n")
    for era_label, eras in ERAS.items():
        for cost_label, costs in COSTS.items():
            print("### 時代 %s × 建築 %s（%s）\n" % (era_label, cost_label, "／".join(str(x) for x in costs)))
            print("| 使用者 | " + " | ".join(TAGS) + " | 15 棟全蓋完 |")
            print("|---|---|---|---|---|---|---|")
            for user, res in results:
                gates = era_days(res, eras)
                days = [line_done_day(res, tag, costs, gates) for tag in range(5)]
                whole = None if None in days else max(days)
                print("| %s | %s | %s |" % (
                    user[0], " | ".join(show(day) for day in days), show(whole)))
            print()

    print("## 四、精怪：記滿次數是第幾天\n")
    print("假設每顆番茄 25% 會記一個念頭、10% 有人找、2% 因為卡住作廢。\n")
    print("| 使用者 | 嘰喳鳥（念頭 10 次） | 敲門小鬼（有人找 10 次） | 迷霧（卡住作廢 5 次） |")
    print("|---|---|---|---|")
    for user, res in results:
        print("| %s | %s | %s | %s |" % (
            user[0], show(res["jot_day"].get("念頭")), show(res["jot_day"].get("有人找")),
            show(res["jot_day"].get("卡住"))))


main()
