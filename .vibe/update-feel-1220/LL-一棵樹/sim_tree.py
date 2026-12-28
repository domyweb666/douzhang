# -*- coding: utf-8 -*-
"""一棵樹（LL-一棵樹規格.md）的價錢與節奏試算，對照現在（六條線、學蓋法、技術、祭典、合）。

用法（在這個資料夾）：python sim_tree.py > sim_tree.txt
只用標準函式庫。亂數種子固定，重跑數字一樣。改這裡的數字就要改規格第 2 節與 logic.js。

兩邊都算進開包（KK 第一層的機率、保底）；兩邊都不碰每日上限（重度一天約兩小時，碰不到 360 分鐘）。
"""
import random
import statistics
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "JJ-科技樹改法"))
from sim_sack import DICE, extra_of, finals, raw_grade  # noqa: E402

sys.stdout.reconfigure(encoding="utf-8")
RUNS = 60
MOST_WEEKS = 200
GOODS = ["grain", "stone", "pigment", "wood", "hide", "clay"]

# ---------- 新的規則 ----------
MAIN = [int(x) for x in sys.argv[1].split(",")] if len(sys.argv) > 1 else [60, 240, 600, 1080, 1500]
SIDE = [int(x) for x in sys.argv[2].split(",")] if len(sys.argv) > 2 else [40, 160, 400, 720, 1000]
OPEN_AT = 3
# 第二種物資：每一排是一個排列，六種在同一排各出現兩次
PAIR = [
    [5, 3, 1, 2, 0, 4],
    [3, 5, 4, 1, 0, 2],
    [3, 4, 5, 2, 0, 1],
    [1, 3, 4, 5, 2, 0],
    [4, 5, 3, 1, 2, 0],
]
NAMES = [
    ["農田", "石斧", "壁畫", "曆法石", "狩獵場", "小屋"],
    ["水井", "窯", "結繩記事", "算數板", "馬廄", "長屋"],
    ["倉庫", "工坊", "文字石板", "觀星台", "競技場", "石屋"],
    ["水車磨坊", "鐵匠鋪", "抄書房", "渾天儀", "武器庫", "瓦房"],
    ["市集", "大熔爐", "圖書館", "天文塔", "凱旋門", "塔樓"],
]
# 蓋好就有的：每天第一趟 +10、每趟 +3
DAILY = {(2, 0), (2, 2), (2, 3), (2, 5), (1, 3)}
TRIP = {(3, g) for g in range(6)}
CUT_ALL = {(2, 1), (4, 1), (4, 2), (4, 3)}
CUT_OWN = {0: 15, 1: 15, 2: 10, 3: 10, 4: 10, 5: 10}


def grades(rng, count, minutes):
    return [g for g, _ in finals([raw_grade(minutes, rng.randrange(DICE)) for _ in range(count)])]


def day_of(i, per_week):
    return (i // per_week) * 7 + (i % per_week) * 7 // per_week


def turn(mix, i):
    slot, acc = i % sum(mix), 0
    for g, m in enumerate(mix):
        acc += m
        if slot < acc:
            return g
    return 0


class New:
    def __init__(self, pins=True):
        self.have = [0] * 6
        self.built = {}
        self.pins = pins

    def price(self, r, g):
        out = {}
        for good, base in ((g, MAIN[r]), (PAIR[r][g], SIDE[r])):
            rate = (CUT_OWN[good] if (1, good) in self.built else 0) + 5 * len(CUT_ALL & set(self.built))
            out[good] = (base * (100 - min(30, rate)) + 99) // 100
        return out

    def opened(self, r):
        return r == 0 or sum(1 for g in range(6) if (r - 1, g) in self.built) >= OPEN_AT

    def lack(self, item):
        return {k: v - self.have[k] for k, v in self.price(*item).items() if v > self.have[k]}

    def nearest(self):
        todo = [(sum(self.lack((r, g)).values()), r, g) for r in range(5) if self.opened(r)
                for g in range(6) if (r, g) not in self.built]
        return min(todo)[1:] if todo else None

    def trip(self, tag, minutes, grade, first, when):
        amount = minutes + extra_of(minutes, grade) + 3 * len(TRIP & set(self.built))
        if first:
            amount += 10 * len(DAILY & set(self.built))
        pin = self.nearest() if self.pins else None
        if pin:
            for good, need in sorted(self.lack(pin).items(), key=lambda x: (-x[1], x[0])):
                give = min(need, amount)
                self.have[good] += give
                amount -= give
        self.have[tag] += amount
        done = []
        while True:
            pin = self.nearest()
            if not pin or self.lack(pin):
                return done
            for good, cost in self.price(*pin).items():
                self.have[good] -= cost
            self.built[pin] = when
            done.append("house")


# ---------- 現在的規則（CC 1.4、1.5、1.9；玩法照 sim.cjs：便宜的先點，剩下的送工地） ----------
HOUSE = [100, 300, 600, 900, 1200]
LEARN = [0, 50, 80, 120, 150]
TECH = [40, 120, 220, 320, 400]
RITE = [30, 90, 160, 240, 300]
OLD_DAILY = {(0, 2), (2, 2), (3, 2), (5, 2)}


class Old:
    def __init__(self, tags):
        self.tags = tags
        self.have = [0] * 6
        self.rows = [0] * 6
        self.know = {(g, 0) for g in range(6)}
        self.side = set()
        self.site = {}
        self.joins = set()

    def cut(self, g):
        rate = 10 if ("T", g, 1) in self.side else 0
        rate += 5 * (("T", 1, 4) in self.side) + 5 * (("T", 3, 4) in self.side)
        rate += 5 if g in (0, 1) and 0 in self.joins else 0
        return min(30, rate)

    def trip(self, tag, minutes, grade, first, when):
        amount = minutes + extra_of(minutes, grade) + (3 if ("T", tag, 3) in self.side else 0)
        if first:
            amount += 10 * (sum(("T",) + d in self.side for d in OLD_DAILY) + (1 in self.joins))
        self.have[tag] += amount
        done = []
        while True:
            todo = []
            for g in self.tags:
                for r in range(self.rows[g]):
                    for kind, costs in (("T", TECH), ("R", RITE)):
                        if (kind, g, r) not in self.side:
                            todo.append((costs[r], kind, g, r))
                r = self.rows[g]
                if r < 5 and (g, r) not in self.know:
                    half = ("T", 2, 4) in self.side or (g == 1 and ("T", 1, 2) in self.side)
                    todo.append(((LEARN[r] + 1) // 2 if half else LEARN[r], "L", g, r))
            todo = [t for t in sorted(todo) if self.have[t[2]] >= t[0]]
            if not todo:
                break
            cost, kind, g, r = todo[0]
            self.have[g] -= cost
            self.know.add((g, r)) if kind == "L" else self.side.add((kind, g, r))
            done.append("node")
        for k, (a, b) in enumerate(((0, 1), (2, 3), (4, 5))):
            if k not in self.joins and min(self.rows[a], self.rows[b]) >= 2 and min(self.have[a], self.have[b]) >= 100:
                self.have[a] -= 100
                self.have[b] -= 100
                self.joins.add(k)
                done.append("node")
        for g in self.tags:
            r = self.rows[g]
            if r < 5 and (g, r) in self.know and self.have[g] > 0:
                if g not in self.site:
                    self.site[g] = (HOUSE[r] * (100 - self.cut(g)) + 99) // 100
                give = min(self.have[g], self.site[g])
                self.have[g] -= give
                self.site[g] -= give
                if self.site[g] == 0:
                    del self.site[g]
                    self.rows[g] += 1
                    done.append("house")
        return done

    def full(self):
        return all(self.rows[g] == 5 for g in self.tags) and not self.site


def play(make, tags, per_week, minutes, seed, ended):
    rng = random.Random(seed)
    game = make()
    mix = [1 if g in tags else 0 for g in range(6)]
    levels = grades(rng, per_week * MOST_WEEKS, minutes)
    houses, things, last = [], [], -1
    era = {}
    for i in range(per_week * MOST_WEEKS):
        day = day_of(i, per_week)
        for kind in game.trip(turn(mix, i), minutes, levels[i], day != last, day):
            things.append(day)
            if kind == "house":
                houses.append(day)
        last = day
        hours = (i + 1) * minutes / 60
        for h in (20, 80, 200, 500):
            if hours >= h and h not in era:
                era[h] = len(houses)
        if ended(game):
            break
    return houses, things, era, game


def mid(values):
    got = [v for v in values if v is not None]
    return statistics.median(got) if len(got) * 2 > len(values) else None


def week(day):
    return "—" if day is None else f"{(day + 1) / 7:.1f}"


def nth(days, n):
    return days[n - 1] if len(days) >= n else None


PEOPLE = [("輕度 一週 8 趟 25 分", 8, 25), ("中度 一週 17 趟 25 分", 17, 25), ("重度 一週 34 趟 25 分", 34, 25)]
KINDS = [("一個標籤（工作）", [1]), ("兩個（工作、閱讀）", [1, 2]), ("五個預設標籤", [0, 1, 2, 3, 4])]


def main():
    total = 6 * (sum(MAIN) + sum(SIDE))
    print("# 一棵樹的節奏試算（python sim_tree.py）\n")
    print(f"每種人跑 {RUNS} 次取中間那個人。單位是週。新的每排一樣幾份：{[a + b for a, b in zip(MAIN, SIDE)]}，30 樣原價 {total} 份。")
    print(f"現在：一條線全點完 5,420 份，六條線加三顆合 33,120 份。\n")
    print("## 一、多久蓋好第幾棟房子\n")
    print("| 誰 | 標籤 | 版本 | 第 1 棟 | 第 3 棟 | 第 5 棟 | 第 10 棟 | 第 20 棟 | 蓋完（房子） | 蓋完時幾棟 | 全部做完 |")
    print("|---|---|---|---|---|---|---|---|---|---|---|")
    keep = {}
    for who, per_week, minutes in PEOPLE:
        for label, tags in KINDS:
            for version in ("現在", "一棵樹"):
                make = (lambda t=tags: Old(t)) if version == "現在" else New
                runs = []
                for seed in range(RUNS):
                    if version == "現在":
                        nodes = 15 * len(tags) + (0 if len(tags) < 5 else 2)
                        end = lambda g, n=nodes: g.full() and len(g.side) + len(g.joins) + 5 * len(g.tags) >= n
                    else:
                        end = lambda g: len(g.built) == 30
                    runs.append(play(make, tags, per_week, minutes, seed, end))
                keep[(who, label, version)] = runs
                row = [week(mid([nth(h, n) for h, _, _, _ in runs])) for n in (1, 3, 5, 10, 20)]
                last = week(mid([h[-1] for h, _, _, _ in runs]))
                done = week(mid([t[-1] for _, t, _, _ in runs]))
                count = int(mid([len(h) for h, _, _, _ in runs]))
                print(f"| {who} | {label} | {version} | {' | '.join(row)} | {last} | {count} | {done} |")
    print("\n## 二、隔多久有一件事（前 26 週；現在算房子加節點，一棵樹只算房子）\n")
    print("| 誰 | 標籤 | 現在：房子／全部幾件 | 一棵樹：幾棟 | 現在：最長空窗（天） | 一棵樹：最長空窗（天） |")
    print("|---|---|---|---|---|---|")
    span = 26 * 7
    for who, _, _ in PEOPLE:
        for label, _ in KINDS:
            def gap(runs):
                out = []
                for _, things, _, _ in runs:
                    marks = [0] + [d for d in things if d < span] + [span]
                    out.append(max(b - a for a, b in zip(marks, marks[1:])))
                return int(mid(out))
            old, new = keep[(who, label, "現在")], keep[(who, label, "一棵樹")]
            count = lambda runs, k: int(mid([sum(d < span for d in r[k]) for r in runs]))
            print(f"| {who} | {label} | {count(old, 0)}／{count(old, 1)} | {count(new, 0)} | {gap(old)} | {gap(new)} |")
    print("\n## 三、地夠不夠（一棵樹；算到蓋好第幾棟時，地開了幾塊）\n")
    print("只看時代：20、80、200、500 小時各開一排。只看時代會有蓋得起、沒有地的時候；看時代與樹兩個裡大的就不會。\n")
    print("| 誰 | 20 小時時幾棟 | 80 | 200 | 500 | 只看時代：最多缺幾塊地 | 時代與樹取大的：最少還空幾塊 |")
    print("|---|---|---|---|---|---|---|")
    for who, per_week, minutes in PEOPLE:
        runs = keep[(who, KINDS[0][0], "一棵樹")]
        cells = [str(int(mid([r[2].get(h, 30) for r in runs]))) for h in (20, 80, 200, 500)]
        short, spare = 0, 99
        for houses, _, _, game in runs:
            seen = []
            for item in game.built:
                n = len(seen) + 1
                day = game.built[item]
                hours = (day + 1) / 7 * per_week * minutes / 60
                era = 2 + sum(hours >= h for h in (20, 80, 200, 500))
                tree = 2 + sum(1 for r in range(4) if all(sum(1 for x in seen if x[0] == q) >= OPEN_AT for q in range(r + 1)))
                short = max(short, n - era * 6)
                spare = min(spare, max(era, tree) * 6 - n)
                seen.append(item)
        print(f"| {who} | {' | '.join(cells)} | {max(0, short)} | {spare} |")
    print("\n## 四、選了「不釘」的人（物資照標籤原本那種）\n")
    print("| 標籤 | 中度 26 週蓋好幾棟 |")
    print("|---|---|")
    for label, tags in KINDS:
        counts = []
        for seed in range(RUNS):
            houses, _, _, _ = play(lambda: New(False), tags, 17, 25, seed, lambda g: len(g.built) == 30)
            counts.append(sum(d < span for d in houses))
        print(f"| {label} | {int(mid(counts))} |")


if __name__ == "__main__":
    main()
