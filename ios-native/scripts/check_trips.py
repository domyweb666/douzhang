"""把 make_state.py 每個寫了出門紀錄的情境真的造一次，驗 trips.v1.json 合法、最後停的樣子也對。
用法：python3 check_trips.py（全部），或 python3 check_trips.py trip-walk trip-done。有一個不對就回 1。

驗的事：編號對得到番茄；五步都跟走過的上下左右相鄰、沒開過；順水那格要有小船；步數照分鐘；
抽到的還沒帶回來；湊的當下兩樣都在手上；提問一天一題；選的那格還在霧裡。
順便看 screens.sh 用到的情境造不造得出來、頁名 LaunchOptions.swift 認不認得、編號有沒有重複。
"""
import json
import pathlib
import re
import subprocess
import sys
import tempfile

import land_map

HERE = pathlib.Path(__file__).resolve().parent
WITH_TRIPS = [
    "trip-new", "trip-walk", "trip-aim", "trip-focus", "trip-first", "trip-find", "trip-track",
    "trip-base", "trip-pair", "trip-camp", "trip-mix", "trip-done",
]


def need(fact, text):
    if not fact:
        raise ValueError(text)


def check_order(walk, hand, text):
    """這一趟出發時合不合法，回傳讀出來的那趟"""
    legs, gift, wheel = land_map.read_order(text)
    opened = {land_map.HOME, *walk.open}
    left = len(walk.world) - len(opened)
    if left:
        for leg in legs:
            need(1 <= len(leg) <= 2, f"一步 {len(leg)} 格")
            for spot in leg:
                need(spot in walk.world and spot not in opened, f"{spot} 開過或不在地圖上")
                need(any(side in opened for side in land_map.around(spot)), f"{spot} 不相鄰")
                opened.add(spot)
            if len(leg) == 2:
                rivers = all(walk.world[spot]["bio"] == "river" for spot in leg)
                need(hand.gear["boat"] and rivers, f"{leg} 沒有小船或不是河邊")
                need(land_map.gap(*leg) == 1, f"{leg} 兩格不相鄰")
        need(len(legs) == 5 or len(opened) == len(walk.world), f"只排了 {len(legs)} 步")
        need(sum(len(leg) == 2 for leg in legs) <= 1, "順水兩次")
    need(wheel == hand.gear["wheel"], "石輪對不上")
    need(gift is None or gift in land_map.LOOSE and gift not in walk.found, f"不該抽到 {gift}")
    need(walk.trips or gift in land_map.STARTERS, "第一趟要送野莓或空鳥巢")
    return legs, gift, wheel


def check(scenario, folder):
    saved = json.loads((folder / "trips.v1.json").read_text(encoding="utf-8"))
    need(set(saved) <= {"v", "sheet", "draft", "target", "tried", "tries", "stayed"}, "多了欄位")
    sheet = saved["sheet"]
    need(set(sheet) <= {"v", "land", "orders", "answers", "mixes"}, "sheet 多了欄位")
    if scenario == "trip-new":
        need(not (folder / "douzhang.v1.json").exists() and not sheet["orders"], "不是全新的")
        return "還沒出過門"
    state = json.loads((folder / "douzhang.v1.json").read_text(encoding="utf-8"))
    beans = sorted((b for d in state["days"].values() for b in d["beans"]), key=lambda b: b["t"])
    keys = [land_map.key_of(bean["start"]) for bean in beans]
    need(len(set(keys)) == len(keys), "番茄編號撞了")
    orders, current = dict(sheet["orders"]), state["current"]
    walk = land_map.Walk(sheet["land"]["seed"])
    need(sheet["land"]["at"] == min(int(key[1:]) for key in orders), "地圖的時刻不是第一趟")
    for bean, key in zip(beans, keys):
        if key not in orders:
            need(not walk.trips or walk.is_done(), f"{key} 中間漏了一趟")
            continue
        hand = land_map.Hand(walk, sheet, bean["start"])
        plan = check_order(walk, hand, orders.pop(key))
        before, carry = len(walk.open), walk.carry
        walk.take(bean, *plan)
        count = land_map.steps(carry + land_map.minutes_of(bean))
        want = sum(len(leg) for leg in plan[0][:count + (plan[2] and count > 1)])
        need(len(walk.open) - before == want or walk.is_done(), f"{key} 該開 {want} 格")
    now = beans[-1]["t"] + 1
    if current and current["phase"] == "focus":
        now = current["startedAt"]
        check_order(walk, land_map.Hand(walk, sheet, now), orders.pop(land_map.key_of(now)))
    need(not orders, f"對不到番茄的 {list(orders)}")
    hand = land_map.Hand(walk, sheet, 4e12)
    check_mixes(sheet, walk)
    check_answers(sheet, beans)
    if "target" in saved:
        target = tuple(int(part) for part in saved["target"].split(","))
        need(target in walk.world and target not in walk.open, "目標不在霧裡")
    return look(scenario, walk, hand, sheet, keys[-1], saved)


def check_mixes(sheet, walk):
    """湊的當下兩樣都要在手上（帶回來的看哪一刻到手）"""
    done = land_map.Hand(walk, sheet, 4e12)
    need(set(done.made) == set(sheet["mixes"]), "有湊不出來的")
    rows = {row[0]: row for row in land_map.recipes()}
    for made, when in sheet["mixes"].items():
        need(all(done.items[item] <= when for item in rows[made][1:3]), f"{made} 湊得太早")


def check_answers(sheet, beans):
    times = [sheet["answers"][str(ask)]["at"] for ask in range(1, len(sheet["answers"]) + 1)]
    days = [land_map.day_key(time) for time in times]
    need(days == sorted(set(days)), "一天答了兩題")
    need(all(any(b["t"] <= time for b in beans) for time in times), "還沒出門就回答")


def look(scenario, walk, hand, sheet, last_key, saved):
    """最後停的樣子。跟 make_state.py 挑的條件各寫各的，才驗得到"""
    rest = scenario in WITH_TRIPS[4:11]
    stops = walk.ends.get(last_key) if rest else None
    ask = land_map.next_ask(hand.answers, walk, land_map.time.time() * 1000)
    seen = " → ".join(
        stop["find"] or ("腳印" if stop["way"] else stop["kind"]) for stop in stops or []
    )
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
        "trip-mix": lambda: hand.hint and not ask,
        "trip-done": lambda: len(walk.open) == 120 and len(walk.found) == 24,
    }[scenario]
    need(good(), f"停的樣子不對：{seen} 題目 {ask}")
    far = f"，目標 {saved['target']}" if "target" in saved else ""
    return (
        f"{walk.trips} 趟開 {len(walk.open)} 格、帶回 {len(walk.found)} 樣、湊成 {len(hand.made)} 樣"
        f"，題目 {ask}，提示 {hand.hint and hand.hint[0]}{far}{'，這趟 ' + seen if seen else ''}"
    )


def check_shots(work):
    """screens.sh 的每一列：編號不重複、頁名認得、情境造得出來"""
    text = (HERE / "screens.sh").read_text(encoding="utf-8")
    rows = [row.split() for row in re.findall(r'^  "(\d\d-.+)"\s*$', text, re.M)]
    swift = (HERE.parent / "Douzhang/App/LaunchOptions.swift").read_text(encoding="utf-8")
    cases = re.search(r"enum TripShot.*?var isRest", swift, re.S)[0]
    known = set(re.findall(r'= "([\w-]+)"', cases))
    for line in re.findall(r"case ([\w, ]+)\n", cases):
        known |= set(line.split(", "))
    need(len({row[0][:2] for row in rows}) == len(rows), "編號重複")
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
