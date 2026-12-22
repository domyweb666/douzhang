"""出門探險的節奏（規格 11.1：只選地點、隨機帶東西回來）：幾趟看完、最久連續幾趟紮營、人數跟不跟得上。

規則跟 Core/TripPlan.swift、TripWalk.swift 一樣：走到一半的先接著走，不然隨機抽地點、再抽東西；
多走的不留，一趟最多一樣。蓋房子照最省的買法：同一個標籤先蓋第一棟（100 份、多一個人），
之後都放小東西（50 份，兩樣多一個人）。物資一分鐘一份，不算每日上限。提問多的人不算。
"""
import random

USERS = {  # 名稱: (一週幾天, 一天幾趟, 一趟幾分鐘)
    "輕度 4天×2趟×25分": (4, 2, 25),
    "一般 5.5天×5趟×25分": (5.5, 5, 25),
    "重度 6天×12趟×25分": (6, 12, 25),
    "長趟 5天×3趟×50分": (5, 3, 50),
    "短趟 5天×6趟×15分": (5, 6, 15),
}
MINUTES = {"river": 15, "forest": 25, "mountain": 50}
PEOPLE = {"river": 2, "forest": 3, "mountain": 4}
SOLO = 4
ROUNDS = 2000


def people(goods):
    """專注這麼多分鐘最多養到幾個人。"""
    return 1 if goods < 100 else 2 + int((goods - 100) // 50) // 2


def play(length, dice, builds=True):
    """玩到看完（不蓋房子就玩到抽不到）。回傳（趟數, 最久連續紮營, 空手的趟數, 第幾趟看完一半）。"""
    found, walked = set(), {}
    trips = camps = dry = idle = half = 0
    while len(found) < 24:
        crowd = people(trips * length) if builds else 1
        pools = {
            place: [n for n in range(1, 9) if (place, n) not in found and (n <= SOLO or crowd >= PEOPLE[place])]
            for place in MINUTES
        }
        pools = {place: pool for place, pool in pools.items() if pool}
        if not walked and not pools:
            if not builds:
                break
            idle += 1
            trips += 1
            continue
        if walked:
            find = min(walked, key=lambda key: MINUTES[key[0]] - walked[key])
        else:
            place = dice.choice(list(pools))
            find = (place, dice.choice(pools[place]))
        trips += 1
        gone = walked.get(find, 0) + length
        if gone >= MINUTES[find[0]]:
            walked.pop(find, None)
            found.add(find)
            camps = 0
            if len(found) == 12:
                half = trips
        else:
            walked[find] = gone
            camps += 1
            dry = max(dry, camps)
    return trips, dry, idle, half


print("24 樣，每種人各跑", ROUNDS, "次")
for name, (days, per_day, length) in USERS.items():
    runs = [play(length, random.Random(seed)) for seed in range(ROUNDS)]
    total = sum(run[0] for run in runs) / ROUNDS
    dry = max(run[1] for run in runs)
    idle = max(run[2] for run in runs)
    half = sum(run[3] for run in runs) / ROUNDS
    alone = play(length, random.Random(1), builds=False)[0]
    print(
        f"  {name}: 看完 {total:.0f} 趟，約 {total / per_day / days:.1f} 週；看到一半約第 {half:.0f} 趟；"
        f"最久連續紮營 {dry} 趟；等人空手 {idle} 趟；完全不蓋房子第 {alone} 趟起沒有新東西"
    )
print("  5 分鐘短趟最多", play(5, random.Random(1))[0], "筆出門紀錄")
