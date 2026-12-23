"""迷霧地圖的規則，給 make_state.py 造存檔用。直接執行就跟 DouzhangTests/LandAnswers.swift 的九個種子逐字比對。

產生地圖照 .vibe/update-feel-1220/Z-迷霧地圖/logic.js 的 dice32、tryWorld；
怎麼走、帶回什麼、湊得成什麼照 Core/LandWalk、LandRoute、Trip、MixRule、TripAsk。
手上有什麼、部落幾個人、客人、據點與花掉的物資在 land_hand.py。
配方與題目直接從 Swift 檔讀，那邊改了這裡不用跟著抄。
東西的編號用存檔的寫法：fire、river-1、keep-blade、mix-jam。格子是 (x, y)，家是 (0, 0)。
"""
import copy
import dataclasses
import functools
import pathlib
import re
import sys
import time

NATIVE = pathlib.Path(__file__).resolve().parent.parent
MASK = 0xFFFFFFFF
REACH, TURNS, LEGS_MAX, RUSH = 5, 64, 7, 8
HOME = (0, 0)
PLACES = ["river", "forest", "mountain"]
FINDS = [f"{place}-{number}" for place in PLACES for number in range(1, 9)]
# 固定在格子上的十樣與霧裡的動靜（LandMaker.fixed）；其餘十四樣出發時抽
SIGNS = {
    "river-2": "glow", "river-5": "sound", "river-6": "shadow",
    "forest-2": "smoke", "forest-3": "shadow", "forest-6": "glow", "forest-7": "sound",
    "mountain-1": "shadow", "mountain-6": "sound", "mountain-8": "smoke",
}
LOOSE = [find for find in FINDS if find not in SIGNS]
STARTERS = ["river-1", "forest-5"]
TRAVELER = "forest-2"
SPOTS = [(x, y) for y in range(-REACH, REACH + 1) for x in range(-REACH, REACH + 1)]
RIM = [(33, 0), (32, 9), (29, 17), (23, 23), (17, 29), (9, 32)]
FIXED = [
    ("river", ["river-2", "river-5", "river-6"]),
    ("forest", ["forest-3", "forest-6", "forest-7"]),
    ("mountain", ["mountain-1", "mountain-6", "mountain-8"]),
]


def gap(one, two):
    return abs(one[0] - two[0]) + abs(one[1] - two[1])


def around(spot):
    x, y = spot
    return [(x, y - 1), (x + 1, y), (x, y + 1), (x - 1, y)]


def order(spot):
    """由北到南、由西到東"""
    return spot[1], spot[0]


# ---- 產生地圖 ----

def dice32(seed):
    state = seed & MASK

    def bits():
        nonlocal state
        state = (state + 0x6D2B79F5) & MASK
        mixed = state
        mixed = ((mixed ^ (mixed >> 15)) * (mixed | 1)) & MASK
        mixed ^= (mixed + (((mixed ^ (mixed >> 7)) * (mixed | 61)) & MASK)) & MASK
        return (mixed ^ (mixed >> 14)) & MASK

    return bits


def spoke(turn):
    x, y = RIM[turn % 6]
    for _ in range(turn // 6 % 4):
        x, y = -y, x
    return x, y


def try_world(seed, turn):
    """不合格回 None。擲骰子的先後也是規則，不能調動。"""
    bits = dice32(seed * 131 + turn)

    def roll(count):
        return bits() % count

    names = ["river", "forest", "mountain"] if roll(2) else ["river", "mountain", "forest"]
    spin = roll(24)
    hubs = [(name, *spoke((spin + k * 8 + roll(3) + 23) % 24)) for k, name in enumerate(names)]

    def far(spot, hub):
        return (spot[0] * 10 - hub[1]) ** 2 + (spot[1] * 10 - hub[2]) ** 2

    world = {}
    for spot in SPOTS:
        best, bio = 1150, "meadow"
        for hub in hubs:
            score = far(spot, hub) + roll(500)
            if score < best:
                best, bio = score, hub[0]
        world[spot] = {"bio": bio, "kind": "sight", "find": None, "roll": roll(1000)}
    if any(sum(tile["bio"] == name for tile in world.values()) < 12 for name in names):
        return None
    world[HOME] = {"bio": "meadow", "kind": "home", "find": None, "roll": 0}
    forest = next(hub for hub in hubs if hub[0] == "forest")
    put = [min(around(HOME), key=lambda spot: (far(spot, forest), order(spot)))]
    world[put[0]].update(bio="forest", kind="find", find=TRAVELER)
    for bio, finds in FIXED:
        for find in finds:
            pool = [
                spot for spot in SPOTS
                if world[spot]["kind"] == "sight" and world[spot]["bio"] == bio
                and gap(spot, HOME) >= 2 and all(gap(spot, other) >= 2 for other in put)
            ]
            if not pool:
                return None
            _, _, spot = min((gap(s, HOME) * 35 + roll(600), order(s), s) for s in pool)
            put.append(spot)
            world[spot].update(kind="find", find=find)
    free = [s for s in SPOTS if world[s]["kind"] == "sight" and gap(s, HOME) >= 3]
    bases = []
    for _, _, spot in sorted((roll(100_000), order(s), s) for s in free):
        if len(bases) < 4 and all(gap(base, spot) >= 5 for base in bases):
            bases.append(spot)
    if len(bases) < 4:
        return None
    for spot in bases:
        world[spot]["kind"] = "base"
    for spot in SPOTS:
        if world[spot]["kind"] == "sight" and roll(10) < 4:
            world[spot]["kind"] = "track"
    return world


@functools.lru_cache(maxsize=16)
def make_world(seed):
    for turn in range(TURNS):
        world = try_world(seed, turn)
        if world:
            return world
    raise ValueError(f"產生不出地圖 {seed}")


# ---- 配方與題目 ----

def item_id(text):
    """Swift 的寫法換成存檔的編號"""
    found = re.fullmatch(r"\.find\(TripFind\(place: \.(\w+), number: (\d+)\)\)", text)
    if found:
        return f"{found[1]}-{found[2]}"
    found = re.fullmatch(r"\.(keep|made)\(\.(\w+)\)", text)
    if found:
        return ("keep-" if found[1] == "keep" else "mix-") + found[2]
    if text == ".fire":
        return "fire"
    raise ValueError(f"看不懂的東西 {text}")


@functools.lru_cache(maxsize=None)
def recipes():
    """[(湊出什麼, 材料, 材料, 效果)]，順序就是提示的先後。效果是 wheel、boat、sight、folk、reveal 地形、空的"""
    text = (NATIVE / "Douzhang/Core/MixTable.swift").read_text(encoding="utf-8")
    rows = re.findall(
        r"made: \.(\w+),\s+first: (.+),\s+second: (.+),\s+effect: (.+)\n", text
    )
    if len(rows) != 28:
        raise ValueError(f"MixTable.swift 讀到 {len(rows)} 個配方，應該是 28 個")

    def effect(raw):
        return "" if raw == "nil" else re.sub(r"\.reveal\(\.(\w+)\)", r"reveal \1", raw).lstrip(".")

    return [(made, item_id(one), item_id(two), effect(raw)) for made, one, two, raw in rows]


@functools.lru_cache(maxsize=None)
def questions():
    """題號 → 兩個選項，各是 [(種類, 哪個)]"""
    text = (NATIVE / "Douzhang/Core/TripAsk.swift").read_text(encoding="utf-8")
    found = {}
    for number, raw in re.findall(r"TripQuestion\(id: (\d+), options: \[(.+)\]\),", text):
        options = re.findall(r"\[([^\[\]]*)\]", raw)
        found[int(number)] = [
            re.findall(r"\.(folk|tale|keep|hint)(?:\(\.?(\w+)\))?", option) for option in options
        ]
    if sorted(found) != list(range(1, 13)) or any(len(pair) != 2 for pair in found.values()):
        raise ValueError("TripAsk.swift 的 12 題讀不出來")
    return found


def perks(ask, answers):
    got = list(questions()[ask][answers[ask]["pick"]])
    if ask == 2:
        got.insert(0, ("keep", "jar" if answers.get(1, {}).get("pick") == 0 else "blade"))
    return got


def mix_ready(held):
    return [row for row in recipes() if row[1] in held and row[2] in held]


@functools.lru_cache(maxsize=16)
def sign_spots(seed):
    """[(格子, 動靜)]：平地的煙與十樣固定的發現"""
    found = {}
    for spot, tile in make_world(seed).items():
        sign = "smoke" if tile["kind"] == "base" else SIGNS.get(tile["find"])
        if sign:
            found[spot] = sign
    return list(found.items())


# ---- 走 ----

def steps(minutes):
    whole = int(minutes)
    return 0 if whole < 10 else min(4, max(1, (whole + 5) // 25))


def minutes_of(bean):
    return bean["len"] + bean["flow"]


def key_of(start):
    return f"r{int(start)}"


@dataclasses.dataclass
class Order:
    """出發時排好的一趟（TripTypes.swift 的 TripOrder）"""

    legs: list
    gift: str = None
    wheel: bool = False
    food: bool = False
    near: bool = False
    haul: int = 0
    team: tuple = None

    def more(self, count):
        """照分鐘走 count 步的話，本事再多幾步（LandRule.more）"""
        return (self.wheel and count > 1) + self.near + self.food if count else 0

    def eats(self, count):
        """乾糧有沒有真的多走一步（LandRule.eats）"""
        return self.food and len(self.legs) >= count + self.more(count)


class Walk:
    """照收下的先後一趟一趟走（Core/LandWalk.swift）。news 是招待過、東西還沒拿的，先招待的在前。"""

    def __init__(self, seed, news=()):
        self.seed = seed
        self.world = make_world(seed)
        self.open = {}
        self.edge = set(around(HOME))
        self.pointed = set()
        self.stand = HOME
        self.found = {}
        self.trips = self.dry = self.kept = self.eaten = 0
        self.carry = 0
        self.last_kept = None
        self.walked = []
        self.full_at = self.clear_at = None
        self.news = list(news)
        self.goodies = []
        self.hauls = {}
        # 紮營是 None、只搬東西是 "hauled"、走了是那幾格
        self.ends = {}

    def copy(self):
        made = copy.copy(self)
        for name in ("open", "edge", "pointed", "found", "news", "goodies"):
            setattr(made, name, copy.copy(getattr(self, name)))
        return made

    @property
    def last_walked(self):
        return self.walked[-1] if self.walked else None

    @property
    def fog(self):
        return len(self.world) - 1 - len(self.open)

    @property
    def lit(self):
        """亮著的格子 → 哪位客人。同一格有兩位的，先招待的在前"""
        found = {}
        for item in self.news:
            if item["spot"] in self.open:
                found.setdefault(item["spot"], item)
        return found

    def blank(self, spot, kind="sight"):
        return {
            "spot": spot, "kind": kind, "find": None, "way": None, "guest": None, "team": False,
        }

    def enter(self, spot, now=0):
        tile = self.world.get(spot)
        if spot == HOME or tile is None:
            return None
        if spot in self.open:
            return self.fetch(spot, now)
        stop = self.blank(spot, tile["kind"])
        self.open[spot] = stop
        self.edge.discard(spot)
        self.pointed.discard(spot)
        self.edge |= {
            side for side in around(spot)
            if side != HOME and side in self.world and side not in self.open
        }
        self.stand = spot
        if tile["kind"] == "find" and tile["find"] not in self.found:
            stop["find"] = tile["find"]
            self.found[tile["find"]] = now
        elif tile["kind"] == "track":
            left = [s for s in SPOTS if self.world[s]["kind"] == "find" and s not in self.open]
            if left:
                stop["way"] = min(left, key=lambda s: (gap(s, spot), order(s)))
                self.pointed.add(stop["way"])
        return stop

    def fetch(self, spot, now):
        """走過的路，一步就到：拿客人的東西。沒有亮著就略過"""
        item = next((i for i in self.news if i["spot"] == spot and i["time"] <= now), None)
        if item is None:
            return None
        self.news.remove(item)
        self.goodies.append({**item, "got": now})
        self.stand = spot
        return {**self.blank(spot), "guest": item}

    def take(self, bean, plan):
        """收下一顆：照實際分鐘走前面幾步"""
        now, key = bean["t"], key_of(bean["start"])
        minutes = self.carry + minutes_of(bean)
        self.kept += 1
        self.last_kept = now
        count = steps(minutes)
        if not count:
            self.carry = minutes
            self.ends[key] = None
            return
        self.carry = 0
        self.trips += 1
        self.walked.append(now)
        self.hauls[key] = plan.haul
        self.eaten += plan.eats(count)
        self.ends[key] = self.travel(plan, count + plan.more(count), now)
        if self.full_at is None and len(self.found) == len(FINDS):
            self.full_at = self.trips
        if self.clear_at is None and not self.edge:
            self.clear_at = self.trips

    def travel(self, plan, count, now):
        if not plan.legs:
            self.dry += 1
            return "hauled"
        stops = [stop for leg in plan.legs[:count] for spot in leg if (stop := self.enter(spot, now))]
        if plan.gift and plan.gift not in self.found:
            has_find = any(stop["find"] for stop in stops)
            if not has_find or (self.trips == 1 and not mix_ready({"fire", *self.found})):
                self.give(plan, stops, has_find, now)
        if plan.team and plan.team not in self.open:
            back = self.stand
            stop = self.enter(plan.team, now)
            self.stand = back
            if stop:
                stop["team"] = True
                stops.append(stop)
        self.dry = 0 if any(stop["find"] for stop in stops) else self.dry + 1
        return stops

    def give(self, plan, stops, has_find, now):
        free = [stop for stop in stops if not stop["find"] and not stop["guest"]]
        if free:
            next((s for s in free if s["kind"] != "base"), free[0])["find"] = plan.gift
        else:
            spot = None if has_find else self.spare(plan, {stop["spot"] for stop in stops})
            if spot is None:
                return
            stops.append({**self.blank(spot), "find": plan.gift})
        self.found[plan.gift] = now

    def spare(self, plan, taken):
        """走過的一格：先看這趟排的，再看離北邊近的、上面沒有東西的"""
        planned = [s for leg in plan.legs for s in leg if s in self.open and s not in taken]
        others = [
            s for s in sorted(self.open, key=order) if not self.open[s]["find"] and s not in taken
        ]
        return next(iter(planned + others), None)

    def signs(self, gear):
        seen = {}
        reach = 2 + gear["sight"]
        extra = {spot for spot, level in gear["camps"].items() if level >= 1}
        for spot, sign in sign_spots(self.seed):
            if spot in self.open:
                continue
            tile = self.world[spot]
            if (
                gear["wide"] or (tile["find"] and tile["bio"] in gear["reveals"])
                or gap(spot, HOME) <= reach + (HOME in extra)
                or any(
                    gap(spot, here) <= reach + (stop["kind"] == "base") + (here in extra)
                    for here, stop in self.open.items()
                )
            ):
                seen[spot] = sign
        return seen

    def score(self, spot, goals):
        return min((gap(spot, goal) for goal in goals), default=0) * 10 + gap(spot, self.stand)

    def usable(self, target):
        return target is not None and (target not in self.open or target in self.lit)

    def next_to(self, target):
        if target in self.lit:
            return target
        return min(self.edge, key=lambda s: (self.score(s, [target]), order(s)), default=None)

    def step(self, gear, target, rng):
        if self.usable(target):
            return self.next_to(target)
        goals = self.pointed | set(self.signs(gear))
        picks = [
            (self.score(s, goals) * 100 + rng.randrange(300), s)
            for s in sorted(self.edge, key=order)
        ]
        if picks:
            return min(picks, key=lambda pick: pick[0])[1]
        return next((item["spot"] for item in self.news if item["spot"] in self.open), None)

    def is_done(self):
        return not self.edge and all(find in self.found for find in LOOSE)

    def draw(self, bio, luck, rng):
        left = [find for find in LOOSE if find not in self.found]
        rushed = len(left) * RUSH >= self.fog
        lucky = rng.randrange(luck) == 0
        if not left or not (self.trips == 0 or lucky or rushed or self.dry >= 2):
            return None
        if self.trips == 0:
            near = [find for find in left if find in STARTERS]
        else:
            near = [find for find in left if find.split("-")[0] == bio]
        return rng.choice(near or left)

    def depart(self, hand, target, rng):
        """出發那一刻排好（Trip.depart）。hand 是 land_hand.Hand：那一刻的本事、人數、據點"""
        plan = self.path(hand, target, rng)
        plan.wheel = hand.gear["wheel"]
        plan.haul = hand.haul
        plan.food = hand.has_food and len(plan.legs) > 1
        plan.near = hand.is_near(plan.legs)
        plan.team = hand.team(plan.legs)
        return plan

    def path(self, hand, target, rng):
        ahead, gear = self.copy(), hand.gear
        spot = ahead.step(gear, target, rng)
        if spot is None:
            gift = self.draw("meadow", hand.luck, rng)
            return Order([[self.stand]], gift) if gift else Order([])
        gift = self.draw(self.world[spot]["bio"], hand.luck, rng)
        legs, sailed = [], False
        while spot is not None and len(legs) < LEGS_MAX:
            is_fog = spot not in ahead.open
            ahead.enter(spot, float("inf"))
            leg = [spot]
            if gear["boat"] and not sailed and is_fog and self.world[spot]["bio"] == "river":
                down = [
                    s for s in around(spot) if s in ahead.edge and self.world[s]["bio"] == "river"
                ]
                if down:
                    leg.append(rng.choice(down))
                    ahead.enter(leg[1], float("inf"))
                    sailed = True
            legs.append(leg)
            spot = ahead.step(gear, target, rng)
        return Order(legs, gift)


# ---- 存檔的寫法 ----

def spot_text(spot):
    return f"{spot[0]},{spot[1]}"


def read_spot(text):
    x, y = text.split(",")
    return int(x), int(y)


def order_text(plan):
    """走法|抽到|記號|份數|隊伍（TripWire.text）"""
    path = ";".join("+".join(spot_text(spot) for spot in leg) for leg in plan.legs)
    marks = "w" * plan.wheel + "f" * plan.food + "s" * plan.near
    team = spot_text(plan.team) if plan.team else ""
    return f"{path}|{plan.gift or ''}|{marks}|{plan.haul or ''}|{team}"


def read_order(text):
    """只收 app 自己寫得出來的寫法"""
    path, gift, marks, haul, team = text.split("|")
    legs = [[read_spot(spot) for spot in leg.split("+")] for leg in path.split(";") if path]
    plan = Order(
        legs, gift or None, "w" in marks, "f" in marks, "s" in marks, int(haul or 0),
        read_spot(team) if team else None,
    )
    if order_text(plan) != text or gift and gift not in FINDS:
        raise ValueError(f"寫法不對 {text}")
    if len(legs) > LEGS_MAX or not 0 <= plan.haul <= 500 or not legs and (gift or team):
        raise ValueError(f"app 不收 {text}")
    return plan


# ---- 比對 ----

def compare():
    text = (NATIVE / "DouzhangTests/LandAnswers.swift").read_text(encoding="utf-8")
    blocks = re.findall(
        r"seed: ([\d_]+),\s+lands: \[(.*?)\],\s+things: \[(.*?)\],\s+rolls: ([\d_]+)", text, re.S
    )
    bad = 0 if len(blocks) == 9 else 1
    lands = {"meadow": "m", "river": "r", "forest": "f", "mountain": "h"}
    marks = {"home": "#", "base": "^", "track": "*", "sight": "."}
    for seed, land, thing, rolls in blocks:
        world = make_world(int(seed))
        tiles = [world[spot] for spot in SPOTS]
        got = (
            "".join(lands[tile["bio"]] for tile in tiles),
            "".join(
                chr(97 + FINDS.index(t["find"])) if t["find"] else marks[t["kind"]] for t in tiles
            ),
            sum(tile["roll"] * index for index, tile in enumerate(tiles, 1)),
        )
        want = ("".join(re.findall(r'"(.*?)"', land)), "".join(re.findall(r'"(.*?)"', thing)), int(rolls))
        same = got == want
        bad += not same
        print(f"種子 {seed}：{'一樣' if same else '不一樣'}")
    print(f"比了 {len(blocks)} 個種子，{'全部一樣' if not bad else '有不一樣的'}")
    return bad


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(1 if compare() else 0)
