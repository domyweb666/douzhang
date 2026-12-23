"""把 make_state.py 每個寫了出門紀錄的情境真的造一次，驗 trips.v1.json 合法、最後停的樣子也對。
用法：python3 check_trips.py（全部），或 python3 check_trips.py trip-walk trip-done。有一個不對就回 1。

驗的事：編號對得到番茄；每一步都跟走過的上下左右相鄰、沒開過，走過的只有亮著時才去；順水那格要有小船；
最多七步，步數照分鐘加出發時的本事；霧散光、沒東西拿才是空的一趟；石輪、乾糧、石頭屋旁、份數、隊伍照那一刻的部落；
抽到的還沒帶回來；湊的當下兩樣都在手上；提問一天一題；選的那格還在霧裡。
花物資：買的當下買得到、價錢對、從剩最多的扣、付得起；客人的東西放在走過的空格；地塊不撞、建築付的加起來是價錢。
順便看 screens.sh 用到的情境造不造得出來、頁名 LaunchOptions.swift 認不認得、編號有沒有重複。
"""
import json
import pathlib
import re
import subprocess
import sys
import tempfile

import land_hand
import land_map

HERE = pathlib.Path(__file__).resolve().parent
WITH_TRIPS = [
    "trip-new", "trip-walk", "trip-aim", "trip-focus", "trip-first", "trip-find", "trip-track",
    "trip-base", "trip-pair", "trip-camp", "trip-mix", "trip-done",
    "link-hut", "link-craft", "link-team", "link-guest", "link-goody", "link-clear", "link-full",
]
RESTS = WITH_TRIPS[4:11] + ["link-team", "link-goody", "link-clear"]


def need(fact, text):
    if not fact:
        raise ValueError(text)


def check_order(walk, hand, text):
    """這一趟出發時合不合法，回傳讀出來的那趟"""
    plan = land_map.read_order(text)
    opened, lit = {land_map.HOME, *walk.open}, dict(walk.lit)
    size = len(walk.world)
    is_clear, legs = len(opened) == size, plan.legs
    if is_clear and not lit:
        need(not legs or plan.gift and len(legs) == 1 and set(legs[0]) <= opened, "沒地方走還排了格子")
    else:
        for leg in legs:
            check_leg(walk, hand, leg, opened, lit)
        need(len(legs) == 7 or len(opened) == size and not lit, f"只排了 {len(legs)} 步")
        need(sum(len(leg) == 2 for leg in legs) <= 1, "順水兩次")
    need(plan.gift is None or plan.gift in land_map.LOOSE and plan.gift not in walk.found,
         f"不該抽到 {plan.gift}")
    need(walk.trips or plan.gift in land_map.STARTERS, "第一趟要送野莓或空鳥巢")
    got = (plan.wheel, plan.food, plan.near, plan.haul, plan.team)
    want = (
        hand.gear["wheel"], hand.has_food and len(legs) > 1, hand.is_near(legs), hand.haul,
        hand.team(legs),
    )
    need(got == want, f"本事對不上：寫的是 {got}，那一刻是 {want}")
    if plan.team:
        need(plan.team not in opened and any(
            side in walk.open or side == land_map.HOME for side in land_map.around(plan.team)
        ), f"隊伍走到 {plan.team}")
        need(hand.people >= 5, "不到 5 個人就有隊伍")
    return plan


def check_leg(walk, hand, leg, opened, lit):
    need(1 <= len(leg) <= 2, f"一步 {len(leg)} 格")
    if leg[0] in opened:
        need(len(leg) == 1 and lit.pop(leg[0], None), f"{leg} 開過，又沒有東西可以拿")
        return
    for spot in leg:
        need(spot in walk.world and spot not in opened, f"{spot} 開過或不在地圖上")
        need(any(side in opened for side in land_map.around(spot)), f"{spot} 不相鄰")
        opened.add(spot)
    if len(leg) == 2:
        rivers = all(walk.world[spot]["bio"] == "river" for spot in leg)
        need(hand.gear["boat"] and rivers, f"{leg} 沒有小船或不是河邊")
        need(land_map.gap(*leg) == 1, f"{leg} 兩格不相鄰")


def check_buy(walk, hand, purse, key, buy, plots, sheet):
    """買的那一刻買不買得到、扣得對不對。hand 是買之前的樣子"""
    head = key.split(":")
    if key.startswith("craft-"):
        want = ("craft", key[6:])
    elif head[0] == "camp":
        want = ("camp", land_map.read_spot(head[1]))
    else:
        want = (head[0], *(int(part) for part in head[1:] if head[0] == "guest"))
    found = hand.quote(want)
    need(found and found[0] == key, f"{key} 那時候買不到")
    spot = land_map.read_spot(buy["spot"]) if "spot" in buy else None
    need(spot == found[2], f"{key} 的東西該放 {found[2]}，寫的是 {spot}")
    if spot:
        stop = walk.open.get(spot)
        need(stop and not stop["find"] and stop["kind"] != "base", f"{key} 的格子沒走過或有東西")
    need(sum(buy["parts"].values()) == found[1], f"{key} 要 {found[1]} 份，付了 {buy['parts']}")
    before = buy["at"] - 1
    have, _ = purse.left(before, plots, sheet["buys"], walk.hauls)
    need(buy["parts"] == purse.pay(found[1], have), f"{key} 扣錯了 {buy['parts']}，那時剩 {have}")


def read_plots(folder, state):
    """部落的擺法，順便驗地塊自己的數字"""
    tribe = json.loads((folder / "tribe.v2.json").read_text(encoding="utf-8"))
    need(tribe["v"] == 2, "擺法的版本不是 2")
    minutes = sum(land_map.minutes_of(b) for d in state["days"].values() for b in d["beans"])
    rows = [2, 3, 4, 5, 6][sum(minutes >= hours * 60 for hours in (20, 80, 200, 500))]
    seen = set()
    for index, plot in tribe["plots"].items():
        cost = land_hand.house_cost(plot["typeId"], plot["tier"])
        need(0 <= int(index) < rows * 6, f"第 {index} 塊還沒開")
        need(0 < plot["paid"] <= cost and ("doneAt" in plot) == (plot["paid"] == cost),
             f"第 {index} 塊付了 {plot['paid']}")
        if plot["typeId"].startswith("craft-"):
            need(plot["tier"] == 1 and sum(plot["parts"].values()) == cost, f"第 {index} 塊的明細不對")
        else:
            need("parts" not in plot, f"第 {index} 塊不該有明細")
        need(not plot["tier"] or (plot["typeId"], plot["tier"]) not in seen, f"第 {index} 塊重複了")
        seen.add((plot["typeId"], plot["tier"]))
    return tribe["plots"]


def check(scenario, folder):
    saved = json.loads((folder / "trips.v1.json").read_text(encoding="utf-8"))
    need(set(saved) <= {"v", "sheet", "draft", "target", "tried", "tries", "stayed"}, "多了欄位")
    sheet = saved["sheet"]
    need(set(sheet) <= {"v", "land", "orders", "answers", "mixes", "buys"}, "sheet 多了欄位")
    if scenario == "trip-new":
        need(not (folder / "douzhang.v1.json").exists() and not sheet["orders"], "不是全新的")
        return "還沒出過門"
    state = json.loads((folder / "douzhang.v1.json").read_text(encoding="utf-8"))
    plots = read_plots(folder, state)
    purse = land_hand.Purse(state["days"], [t["id"] for t in state["settings"]["types"]])
    beans = sorted((b for d in state["days"].values() for b in d["beans"]), key=lambda b: b["t"])
    keys = [land_map.key_of(bean["start"]) for bean in beans]
    need(len(set(keys)) == len(keys), "番茄編號撞了")
    need(all(one["t"] <= two["start"] for one, two in zip(beans, beans[1:])), "兩顆番茄疊到了")
    orders, current = dict(sheet["orders"]), state["current"]
    need(sheet["land"]["at"] == min(int(key[1:]) for key in orders), "地圖的時刻不是第一趟")
    walk = land_map.Walk(sheet["land"]["seed"])
    kept = []
    # 花物資的先後：據點、招待、乾糧在 buys，建築在地塊
    buys = [(buy["at"], key, buy) for key, buy in sheet["buys"].items()]
    buys += [
        (plot["startedAt"], plot["typeId"], {"at": plot["startedAt"], "parts": plot["parts"]})
        for plot in plots.values() if "parts" in plot
    ]
    buys.sort(key=lambda row: row[0])
    need(len({row[0] for row in buys}) == len(buys), "同一刻買了兩樣")

    def spend(until):
        while buys and buys[0][0] <= until:
            when, key, buy = buys.pop(0)
            hand = land_hand.Hand(walk, sheet, when - 1, plots)
            check_buy(walk, hand, purse, key, buy, plots, sheet)
            if key.startswith("guest:"):
                walk.news.append(land_hand.guest_news(sheet, walk.seed, when)[-1])

    for bean, key in zip(beans, keys):
        if key not in orders:
            need(not walk.trips, f"{key} 中間漏了一趟")
            continue
        spend(bean["start"])
        hand = land_hand.Hand(walk, sheet, bean["start"], plots)
        plan = check_order(walk, hand, orders.pop(key))
        opened, carry = set(walk.open), walk.carry
        walk.take(bean, plan)
        kept.append((bean, plan))
        count = land_map.steps(carry + land_map.minutes_of(bean))
        gone = plan.legs[:count + plan.more(count)]
        want = {spot for leg in gone for spot in leg} | ({plan.team} if plan.team and count else set())
        need(set(walk.open) == opened | (want - {land_map.HOME}), f"{key} 開的格子不對")
    now = beans[-1]["t"] + 1
    if current and current["phase"] == "focus":
        now = current["startedAt"]
        hand = land_hand.Hand(walk, sheet, now, plots)
        check_order(walk, hand, orders.pop(land_map.key_of(now)))
    need(not orders, f"對不到番茄的 {list(orders)}")
    need(not buys, "最後一趟之後還花了物資")
    check_again(sheet, walk, kept)
    hand = land_hand.Hand(walk, sheet, 4e12, plots)
    check_mixes(sheet, walk, plots)
    check_answers(sheet, beans)
    have, bare = purse.left(4e12, plots, sheet["buys"], walk.hauls)
    over = [type_id for type_id in have if have[type_id] < 0 <= bare[type_id]]
    need(not over, f"花費超過累計 {over}")
    if "target" in saved:
        target = land_map.read_spot(saved["target"])
        need(target in walk.world and walk.usable(target), "目標不在霧裡")
    left = sum(max(0, amount) for amount in have.values())
    return look(scenario, walk, hand, sheet, keys[-1], saved) + f"，剩 {left} 份"


def check_again(sheet, walk, kept):
    """app 每次都從頭算，招待的一開始就全知道：結果要跟一趟一趟走的一樣"""
    again = land_map.Walk(walk.seed, land_hand.guest_news(sheet, walk.seed))
    for bean, plan in kept:
        again.take(bean, plan)
    for name in ("open", "found", "goodies", "news", "hauls", "eaten", "trips", "stand", "dry"):
        need(getattr(again, name) == getattr(walk, name), f"從頭算一次 {name} 不一樣")


def check_mixes(sheet, walk, plots):
    """湊的當下兩樣都要在手上（帶回來的看哪一刻到手）"""
    done = land_hand.Hand(walk, sheet, 4e12, plots)
    need(set(done.made) == set(sheet["mixes"]), "有湊不出來的")
    rows = {row[0]: row for row in land_map.recipes()}
    for made, when in sheet["mixes"].items():
        need(all(done.items[item] <= when for item in rows[made][1:3]), f"{made} 湊得太早")


def check_answers(sheet, beans):
    times = [sheet["answers"][str(ask)]["at"] for ask in range(1, len(sheet["answers"]) + 1)]
    days = [land_hand.day_key(time) for time in times]
    need(days == sorted(set(days)), "一天答了兩題")
    need(all(any(b["t"] <= time for b in beans) for time in times), "還沒出門就回答")


def look(scenario, walk, hand, sheet, last_key, saved):
    """最後停的樣子。跟 make_state.py 挑的條件各寫各的，才驗得到"""
    end = walk.ends.get(last_key) if scenario in RESTS else None
    stops = [] if end == "hauled" else end
    ask = land_hand.next_ask(hand.answers, walk, land_hand.time.time() * 1000)
    seen = " → ".join(
        ("第二隊 " if stop["team"] else "") + (
            "客人的東西" if stop["guest"] else stop["find"] or ("腳印" if stop["way"] else stop["kind"])
        )
        for stop in stops or []
    ) or ("霧散光，搬東西" if end == "hauled" else "")
    waits, levels = [number for number, _ in hand.waits], sorted(hand.camps.values())
    fits = [mate for mate in hand.matches().values() if mate]
    good = {
        "trip-walk": lambda: walk.trips == 10 and ask and hand.hint,
        "trip-aim": lambda: "target" in saved,
        "trip-focus": lambda: walk.trips == 10,
        "trip-first": lambda: walk.trips == 1 and hand.hint and not ask,
        "trip-find": lambda: len(stops) == 1 and stops[0]["find"] in land_map.SIGNS and ask,
        "trip-track": lambda: seen == "腳印",
        "trip-base": lambda: seen == "base",
        "trip-pair": lambda: len(stops) == 2 and not stops[0]["find"] and stops[1]["find"],
        "trip-camp": lambda: stops is None and walk.carry == 5,
        "trip-mix": lambda: hand.hint and not ask
        and hand.hint[0] in [plan[0] for plan in land_hand.crafts().values()],
        "trip-done": lambda: len(walk.open) == 120 and len(walk.found) == 24,
        "link-hut": lambda: walk.trips == 3 and hand.quote(("camp", (0, 0)))[1] == 75,
        "link-craft": lambda: len(hand.offers()) >= 2 and fits and "3" not in hand.plots,
        "link-team": lambda: len(stops) == 2 and stops[1]["team"],
        "link-guest": lambda: len(walk.found) == 24 and waits and len(walk.lit) == 1
        and 1 in levels and 2 in levels,
        "link-goody": lambda: stops[0]["guest"] and hand.haul,
        "link-clear": lambda: end == "hauled" and walk.hauls[last_key] and waits,
        "link-full": lambda: len(hand.crafts) == 9 and len(walk.goodies) == 14
        and waits == [14, 15] and set(levels) == {2},
    }[scenario]
    need(good(), f"停的樣子不對：{seen} 題目 {ask}")
    far = f"，目標 {saved['target']}" if "target" in saved else ""
    return (
        f"{walk.trips} 趟開 {len(walk.open)} 格、帶回 {len(walk.found)} 樣、湊成 {len(hand.made)} 樣"
        f"，題目 {ask}，提示 {hand.hint and hand.hint[0]}{far}{'，這趟 ' + seen if seen else ''}"
        f"；{hand.people} 人、據點 {levels}、想到 {hand.offers()}、蓋了 {len(hand.crafts)} 種"
        f"、等著 {waits}、亮 {len(walk.lit)} 格、拿回 {len(walk.goodies)} 樣、配得上 {fits}"
    )


def check_shots(work):
    """screens.sh 的每一列：編號不重複、頁名認得、情境造得出來"""
    text = (HERE / "screens.sh").read_text(encoding="utf-8")
    rows = [row.split() for row in re.findall(r'^  "(\d+-.+)"\s*$', text, re.M)]
    swift = (HERE.parent / "Douzhang/App/LaunchOptions.swift").read_text(encoding="utf-8")
    cases = re.search(r"enum TripShot.*?var isRest", swift, re.S)[0]
    known = set(re.findall(r'= "([\w-]+)"', cases))
    for line in re.findall(r"case ([\w, ]+)\n", cases):
        known |= set(line.split(", "))
    need(len({row[0].split("-")[0] for row in rows}) == len(rows), "編號重複")
    for row in rows:
        need(len(row) == 5, f"{row} 欄數不對")
        page = row[2]
        if page.startswith("trip-"):
            need(page[5:] in known, f"不認得頁名 {page}")
        elif page not in ("home", "rack"):
            need(f'"{page}"' in swift or page == "tribe-cover" or page.startswith("tribe-plot-"),
                 f"不認得頁名 {page}")
    for scenario in sorted({row[1] for row in rows if not row[1].startswith("user-")}):
        make(scenario, work / "shots" / scenario)
    return len(rows)


def make(scenario, folder):
    subprocess.run([sys.executable, HERE / "make_state.py", scenario, folder], check=True)


def main():
    bad = 0
    with tempfile.TemporaryDirectory() as temp:
        work = pathlib.Path(temp)
        for scenario in sys.argv[1:] or WITH_TRIPS:
            try:
                make(scenario, work / scenario)
                print(f"對 {scenario}：{check(scenario, work / scenario)}")
            except (ValueError, KeyError, subprocess.CalledProcessError) as error:
                bad += 1
                print(f"錯 {scenario}：{error}")
        if not sys.argv[1:]:
            print(f"screens.sh {check_shots(work)} 張都對得上")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
