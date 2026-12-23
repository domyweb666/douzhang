"""部落接上地圖的規則，給 make_state.py 造存檔、check_trips.py 驗存檔用。

某一刻手上有什麼、部落幾個人、據點蓋到哪、哪位客人在等（Core/TripNow、CrewRule、GuestList），
倉庫剩幾份、怎麼扣（TribeGain、TribePurse），現在能買什麼（TripShop）。
九種建築的價錢與客人的地形直接從 CraftRule.swift 讀，那邊改了這裡不用跟著抄。
"""
import functools
import re
import time

import land_map
from land_map import HOME, gap, order

COSTS = [50, 100, 900, 2400, 4800, 9600]
CAMP_COSTS, CAMP_FOLKS = [75, 150], [0, 1, 3]
GUESTS, FOOD_COST = 14, 50


@functools.lru_cache(maxsize=None)
def crafts():
    """建築編號 → (湊出什麼, 幾份, 幾個人)，照 CraftKind 的順序"""
    text = (land_map.NATIVE / "Douzhang/Core/CraftRule.swift").read_text(encoding="utf-8")
    rows = re.findall(
        r"case \.(\w+): CraftPlan\(source: \.(\w+), cost: (\d+), folk: (\d+)\)", text
    )
    if len(rows) != 9:
        raise ValueError(f"CraftRule.swift 讀到 {len(rows)} 種建築，應該是 9 種")
    return {kind: (source, int(cost), int(folk)) for kind, source, cost, folk in rows}


@functools.lru_cache(maxsize=None)
def guest_lands():
    """第幾種客人 → 他的東西在哪種地形"""
    text = (land_map.NATIVE / "Douzhang/Core/CraftRule.swift").read_text(encoding="utf-8")
    rows = re.findall(r"\.(meadow|river|forest|mountain): \[([\d, ]+)\]", text)
    found = {int(who): bio for bio, raw in rows for who in raw.split(",")}
    if sorted(found) != list(range(GUESTS)):
        raise ValueError("CraftRule.swift 的客人讀不出來")
    return found


@functools.lru_cache(maxsize=16)
def guest_order(seed):
    bits = land_map.dice32((seed + 77) & land_map.MASK)
    return [who for _, who in sorted((bits(), who) for who in range(GUESTS))]


def house_cost(type_id, tier):
    return crafts()[type_id[6:]][1] if type_id.startswith("craft-") else COSTS[tier]


def day_key(ms):
    return time.strftime("%Y-%m-%d", time.localtime(ms / 1000))


# ---- 倉庫 ----

class Purse:
    """每顆番茄換到幾份（一天前 360 分全額、到 600 分減半），隨時問某一刻各剩幾份。"""

    def __init__(self, days, types):
        self.types = types
        self.gains = []
        power = {}
        for day in sorted(days):
            used = 0
            for bean in sorted(days[day]["beans"], key=lambda b: b["t"]):
                end = used + land_map.minutes_of(bean)
                whole = min(end, 360) - min(used, 360)
                half = max(0, min(end, 600) - max(used, 360))
                used = end
                before = power.get(bean["typeId"], 0)
                power[bean["typeId"]] = after = before + whole + half * 0.5
                self.gains.append(
                    (bean["t"], land_map.key_of(bean["start"]), bean["typeId"], int(after) - int(before))
                )

    def left(self, now, plots, buys, hauls):
        """(標籤 → 賺到的減花掉的, 標籤 → 賺到的減房子)。負的就是花超過了，app 顯示 0"""
        have = dict.fromkeys(self.types, 0)
        for when, key, type_id, gain in self.gains:
            if when <= now:
                have[type_id] = have.get(type_id, 0) + gain + min(gain, hauls.get(key, 0))
        for plot in plots.values():
            if plot["startedAt"] <= now and not plot["typeId"].startswith("craft-"):
                have[plot["typeId"]] -= plot["paid"]
        bare = dict(have)
        parts = [p["parts"] for p in plots.values() if "parts" in p and p["startedAt"] <= now]
        for part in parts + [buy["parts"] for buy in buys.values() if buy["at"] <= now]:
            for type_id, amount in part.items():
                have[type_id] -= amount
        return have, bare

    def pay(self, cost, have):
        """從剩最多的那種開始扣，一樣多照標籤的順序。不夠回 None"""
        parts = {}
        for type_id in sorted(self.types, key=lambda t: -max(0, have[t])):
            part = min(cost, max(0, have[type_id]))
            if part:
                parts[type_id] = part
                cost -= part
        return None if cost else parts


# ---- 某一刻 ----

def guest_news(sheet, seed, now=float("inf")):
    """招待過的，照先後"""
    found = []
    for key, buy in sheet["buys"].items():
        if key.startswith("guest:") and buy["at"] <= now:
            number = int(key[6:])
            who = guest_order(seed)[number % GUESTS]
            spot = land_map.read_spot(buy["spot"])
            found.append({"number": number, "who": who, "spot": spot, "time": buy["at"]})
    return sorted(found, key=lambda item: (item["time"], item["number"]))


class Hand:
    """到某一刻為止手上的東西與本事（TripNow.swift、LandGear）。plots 是全部的地塊，之後才蓋的不算。"""

    def __init__(self, walk, sheet, now, plots):
        self.walk, self.now = walk, now
        self.answers = {int(ask): a for ask, a in sheet["answers"].items() if a["at"] <= now}
        self.buys = {key: buy for key, buy in sheet["buys"].items() if buy["at"] <= now}
        self.hosts = guest_news(sheet, walk.seed, now)
        self.plots = {
            index: plot for index, plot in plots.items()
            if plot["startedAt"] <= now and plot["paid"] >= house_cost(plot["typeId"], plot["tier"])
        }
        built = [plot["typeId"] for plot in self.plots.values()]
        self.crafts = {type_id[6:] for type_id in built if type_id.startswith("craft-")}
        self.read_items(sheet)
        self.read_camps()
        self.gear["camps"], self.gear["wide"] = self.camps, "sun" in self.crafts
        tiers = [p["tier"] for p in self.plots.values() if not p["typeId"].startswith("craft-")]
        self.people = (
            1 + tiers.count(0) // 2 + sum(tiers) + sum(crafts()[kind][2] for kind in self.crafts)
            + self.folk + sum(CAMP_FOLKS[level] for level in self.camps.values())
            + len(walk.goodies)
        )
        self.haul = 5 * ("cart" in self.crafts) + self.people // 10 * 5
        self.luck = 4 if "coop" in self.crafts else 10
        self.has_food = self.last_food >= walk.eaten
        self.ask = next_ask(self.answers, walk, now)
        self.waits = self.read_waits()

    def read_items(self, sheet):
        self.items = {"fire": 0, **self.walk.found}
        self.gear = {"wheel": False, "boat": False, "sight": 0, "reveals": set()}
        self.folk = 0
        for ask in self.answers:
            for kind, what in land_map.perks(ask, self.answers):
                if kind == "keep":
                    self.items[f"keep-{what}"] = self.answers[ask]["at"]
                elif kind == "hint":
                    self.gear["reveals"].add(what)
                elif kind == "folk":
                    self.folk += 1
        mixes = {kind: at for kind, at in sheet["mixes"].items() if at <= self.now}
        self.made = {}
        while ready := [
            row for row in land_map.mix_ready(self.items)
            if row[0] in mixes and row[0] not in self.made
        ]:
            made, _, _, effect = ready[0]
            self.made[made] = self.items[f"mix-{made}"] = mixes[made]
            if effect in ("wheel", "boat"):
                self.gear[effect] = True
            elif effect == "sight":
                self.gear["sight"] += 1
            elif effect == "folk":
                self.folk += 1
            elif effect.startswith("reveal"):
                self.gear["reveals"].add(effect.split()[1])
        since = self.walk.last_walked
        fresh = {i for i, at in self.items.items() if since is not None and at >= since}
        ready = [row for row in land_map.mix_ready(self.items) if row[0] not in self.made]
        self.hint = next((r for r in ready if r[1] in fresh or r[2] in fresh), None) or next(
            iter(ready), None
        )

    def read_camps(self):
        """據點各幾級、最後改建的是哪一個、乾糧買到第幾份"""
        self.camps = {HOME: 0}
        self.camps |= {s: 0 for s, stop in self.walk.open.items() if stop["kind"] == "base"}
        self.last_food, raises = -1, []
        for key, buy in self.buys.items():
            if key.startswith("food:"):
                self.last_food = max(self.last_food, int(key[5:]))
            elif key.startswith("camp:"):
                _, spot, level = key.split(":")
                spot = land_map.read_spot(spot)
                if spot in self.camps:
                    self.camps[spot] = max(self.camps[spot], int(level))
                    raises.append((buy["at"], order(spot), int(level), spot))
        self.last_camp = max(raises)[3] if raises else HOME

    def read_waits(self):
        """在部落裡等的：[(第幾位, 第幾趟到的)]（GuestList.waiting）"""
        walked = self.walk.walked
        bath = [p["doneAt"] for p in self.plots.values() if p["typeId"] == "craft-bath"]
        starts = [self.walk.full_at, self.walk.clear_at]
        starts += [sum(when <= at for when in walked) for at in bath]
        starts = [start for start in starts if start is not None]
        if not starts:
            return []
        anchor, seats = min(starts), 2 if "books" in self.crafts else 1
        space = 2 if "sun" in self.crafts else 3
        here, served, upcoming = [], set(), 0

        def fill(trips):
            nonlocal upcoming
            while trips >= anchor + space and len(here) < seats:
                if upcoming not in served:
                    here.append((upcoming, anchor + space))
                upcoming += 1

        for host in self.hosts:
            trips = sum(when <= host["time"] for when in walked)
            fill(trips)
            here = [wait for wait in here if wait[0] != host["number"]]
            served.add(host["number"])
            anchor = max(anchor, trips)
        fill(len(walked))
        return sorted(wait for wait in here if wait[0] not in served)

    def is_near(self, legs):
        return bool(legs) and any(
            level == 2 and gap(spot, legs[0][0]) <= 3 for spot, level in self.camps.items()
        )

    def team(self, legs):
        """隊伍自己走開哪一格；這趟沒有隊伍是 None"""
        every = 1 if self.people >= 20 else 2 if self.people >= 10 else 3 if self.people >= 5 else 0
        if not every or (self.walk.trips + 1) % every:
            return None
        signs = self.walk.signs(self.gear)
        free = self.walk.edge - {spot for leg in legs for spot in leg}
        return min(
            free, default=None,
            key=lambda s: (gap(s, self.last_camp) * 2 + (s not in signs), order(s)),
        )

    def matches(self):
        """看得到的固定發現 → 配得上手上的什麼；手上沒有是 None。沒人看過的不列"""
        talkers = [spot for spot, level in self.camps.items() if level]
        known = {}
        for spot in self.walk.signs(self.gear):
            find = self.walk.world[spot]["find"]
            is_near = any(gap(spot, camp) <= 4 for camp in talkers)
            if not find or find in self.walk.found or not (is_near or "paint" in self.crafts):
                continue
            pairs = [row[1:3] for row in land_map.recipes() if find in row[1:3]]
            mates = [two if one == find else one for one, two in pairs]
            known[spot] = next((mate for mate in mates if mate in self.items), None)
        return known

    def offers(self):
        """湊出來了、還沒蓋的建築，照價錢"""
        ready = [k for k, plan in crafts().items() if plan[0] in self.made and k not in self.crafts]
        return sorted(ready, key=lambda kind: crafts()[kind][1])

    # ---- 花物資 ----

    def cut(self, cost):
        return (cost * 4 + 4) // 5 if "wood" in self.crafts else cost

    def quote(self, want):
        """(鍵, 幾份, 東西放哪)；現在不能買回 None。want 是 ("camp", 格子)、("guest", 第幾位)、
        ("food",)、("craft", 編號)"""
        kind = want[0]
        if kind == "craft":
            return (f"craft-{want[1]}", crafts()[want[1]][1], None) if want[1] in self.offers() else None
        if kind == "food":
            if "stall" not in self.crafts or self.has_food:
                return None
            return f"food:{self.walk.eaten}", FOOD_COST, None
        if kind == "camp":
            level = self.camps.get(want[1], 2) + 1
            if level > 2:
                return None
            key = f"camp:{land_map.spot_text(want[1])}:{level}"
            return key, self.cut(CAMP_COSTS[level - 1]), None
        spot = self.place(want[1])
        if want[1] not in [number for number, _ in self.waits] or spot is None:
            return None
        return f"guest:{want[1]}", self.cut(min(200, 80 + 10 * len(self.hosts))), spot

    def place(self, number):
        """客人的東西放哪：走開過、什麼都沒有的格子，先挑他那種地形，再挑離家最遠的"""
        bio = guest_lands()[guest_order(self.walk.seed)[number % GUESTS]]
        lit = self.walk.lit
        free = [
            spot for spot, stop in self.walk.open.items()
            if stop["kind"] != "base" and not stop["find"] and spot not in lit
        ]
        return min(
            free, default=None,
            key=lambda s: (self.walk.world[s]["bio"] != bio, -gap(s, HOME), order(s)),
        )


def next_ask(answers, walk, now):
    """現在等著問的題號（TripAsk.next）"""
    ask = next((ask for ask in range(1, 13) if ask not in answers), None)
    if walk.last_kept is None or ask is None:
        return None
    if not answers:
        return ask if walk.kept >= 2 else None
    before = max(answer["at"] for answer in answers.values())
    return ask if day_key(now) > day_key(before) and walk.last_kept > before else None
