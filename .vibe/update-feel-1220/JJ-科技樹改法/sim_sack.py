# -*- coding: utf-8 -*-
"""開包（C／B／A／S）的機率、保底、每日上限試算。KK-開包規格.md 第 3 節的數字都從這裡來。

用法（在這個資料夾）：python sim_sack.py > sim_sack.txt
只用標準函式庫。亂數種子固定，重跑數字一樣。

規則（跟規格同一套，改這裡就要改規格與 Core/SackRule.swift）：
- 一趟的骰子：把那一趟的編號（Tribe.key(of:)，例如 r1798300800000）前面加 "sack1:"，
  UTF-8 逐位元組做 FNV-1a 32 位元，再攪一次（跟 Core/LandDice.swift 同一組整數算式），取 10000 的餘數。
- 等級：照那一趟幾分鐘查表（萬分比），由上往下切：S、A、B，剩下是 C。
- 保底：把有資格的趟照收下時刻排成一串，原本是 C 的那一趟，前面緊接著的「原本是 C」剛好 3、7、11…包，就升成 B。
- 多帶的：那一趟自己換到的份數 × 兩成／五成／一倍，無條件進位。
"""
import random
import sys

# ---------- 規則的數字 ----------
MIN_MINUTES = 10            # 不到這麼長的趟沒有包（跟 TreeRule.bonusMinutes 同一個數）
STEPS = [10, 15, 25, 45, 60, 90]
# 萬分比：S、A、B（剩下是 C）。每一欄往下只會變大，同一顆骰子趟越長等級不會變差
ODDS = {
    10: (150, 400, 1800),
    15: (200, 500, 2000),
    25: (300, 700, 2200),
    45: (400, 800, 2300),
    60: (450, 850, 2350),
    90: (500, 900, 2400),
}
RATE = {"C": 0, "B": 20, "A": 50, "S": 100}   # 多帶百分之幾
PITY_RUN = 3                # 連幾包 C，下一包至少 B
RARES = 24                  # 稀有的東西一共幾樣
DICE = 10000
SALT = "sack1:"
ORDER = "CBAS"

# 每日上限（TribeRule.dailyFullMinutes、dailyCapMinutes、overRate）
DAILY_FULL = 360.0
DAILY_CAP = 600.0
OVER_RATE = 0.5

RUNS = 20000
WEEKS = 26
LINE_COST = 5420            # 一條線全部點完幾份（CC 規格 1.4）


# ---------- 骰子 ----------
def fnv1a32(data):
    h = 2166136261
    for b in data:
        h ^= b
        h = (h * 16777619) & 0xFFFFFFFF
    return h


def mix32(seed):
    """LandDice.next() 的第一下：只用 32 位元整數。"""
    state = (seed + 0x6D2B79F5) & 0xFFFFFFFF
    first = ((state ^ (state >> 15)) * (state | 1)) & 0xFFFFFFFF
    second = ((first ^ (first >> 7)) * (first | 61)) & 0xFFFFFFFF
    mixed = first ^ ((first + second) & 0xFFFFFFFF)
    return (mixed ^ (mixed >> 14)) & 0xFFFFFFFF


def roll_of(key):
    return mix32(fnv1a32((SALT + key).encode("utf-8"))) % DICE


# ---------- 等級 ----------
def step_of(minutes):
    best = None
    for s in STEPS:
        if minutes >= s:
            best = s
    return best


def raw_grade(minutes, roll, odds=None):
    step = step_of(minutes)
    if step is None:
        return None
    s, a, b = (odds or ODDS)[step]
    if roll < s:
        return "S"
    if roll < s + a:
        return "A"
    if roll < s + a + b:
        return "B"
    return "C"


def finals(raws):
    """保底：只看前面緊接著幾包原本是 C。回每一包最後的等級與是不是保底升的。"""
    out = []
    run = 0
    for g in raws:
        if g == "C":
            lifted = run % (PITY_RUN + 1) == PITY_RUN
            out.append(("B", True) if lifted else ("C", False))
            run += 1
        else:
            out.append((g, False))
            run = 0
    return out


def extra_of(base, grade):
    return (base * RATE[grade] + 99) // 100


def pity_share(p):
    """只做同一種長度的人，長期有幾成的包是保底升的。p 是原本 C 的機率。"""
    k = PITY_RUN
    return p * (1 - p) * p ** k / (1 - p ** (k + 1))


def pct(x, digits=1):
    return f"{x * 100:.{digits}f}%"


def quantile(sorted_values, q):
    if not sorted_values:
        return None
    index = min(len(sorted_values) - 1, max(0, int(round(q * (len(sorted_values) - 1)))))
    return sorted_values[index]


# ---------- 一、各種趟長的機率表 ----------
def table_by_length(odds, title):
    print(f"\n### {title}\n")
    print("| 趟長 | S | A | B | C | 保底升的 | 最後 B | 最後 C | 平均多帶 |")
    print("|---|---|---|---|---|---|---|---|---|")
    for m in STEPS:
        s, a, b = odds[m]
        ps, pa, pb = s / DICE, a / DICE, b / DICE
        pc = 1 - ps - pa - pb
        lift = pity_share(pc)
        gain = (ps * extra_of(m, "S") + pa * extra_of(m, "A") + (pb + lift) * extra_of(m, "B")) / m
        print(f"| {m} 分 | {pct(ps)} | {pct(pa)} | {pct(pb)} | {pct(pc)} | {pct(lift)} | "
              f"{pct(pb + lift)} | {pct(pc - lift)} | {pct(gain)} |")


# ---------- 二、幾種人 ----------
PROFILES = [
    # 名字、一週幾趟、[(分鐘, 比重)]
    ("輕度：一週 8 趟、每趟 25 分（CC 試算的前三種人，等級不看標籤）", 8, [(25, 1)]),
    ("重度：一週 34 趟、每趟 25 分", 34, [(25, 1)]),
    ("長趟：一週 6 趟、每趟 50 分", 6, [(50, 1)]),
    ("短趟：一週 12 趟、每趟 15 分", 12, [(15, 1)]),
    ("混著：一週 10 趟，25 分六成、45 分三成、90 分一成", 10, [(25, 6), (45, 3), (90, 1)]),
]


def pick_minutes(rng, mix):
    total = sum(w for _, w in mix)
    r = rng.random() * total
    for minutes, w in mix:
        if r < w:
            return minutes
        r -= w
    return mix[-1][0]


def run_profile(rng, per_week, mix, odds):
    trips = per_week * WEEKS
    minutes = [pick_minutes(rng, mix) for _ in range(trips)]
    raws = [raw_grade(m, rng.randrange(DICE), odds) for m in minutes]
    done = finals(raws)
    base = sum(minutes)
    extra = sum(extra_of(m, g) for m, (g, _) in zip(minutes, done))
    longest_raw = longest = run_raw = run_final = 0
    for raw, (g, _) in zip(raws, done):
        run_raw = run_raw + 1 if raw == "C" else 0
        run_final = run_final + 1 if g == "C" else 0
        longest_raw = max(longest_raw, run_raw)
        longest = max(longest, run_final)
    counts = {k: sum(1 for g, _ in done if g == k) for k in ORDER}
    lifted = sum(1 for _, up in done if up)
    return base, extra, longest_raw, longest, counts, lifted


def first_hit(rng, mix, odds, wanted):
    """收到第幾包才第一次看到 wanted 裡的等級（保底只會給 B，所以 A、S 不用管保底）。"""
    n = 0
    while n < 100000:
        n += 1
        if raw_grade(pick_minutes(rng, mix), rng.randrange(DICE), odds) in wanted:
            return n
    return n


def nth_s(rng, mix, odds, need):
    n = got = 0
    while got < need and n < 10000000:
        n += 1
        if raw_grade(pick_minutes(rng, mix), rng.randrange(DICE), odds) == "S":
            got += 1
    return n


def profiles(odds, title, runs=RUNS):
    rng = random.Random(20261227)
    print(f"\n### {title}（每種人跑 {runs} 次，{WEEKS} 週）\n")
    print("| 誰 | 平均多帶 | 第一個 A 以上：一半的人、最倒楣 5% | 第一個 S：一半的人、最倒楣 5% | "
          f"{WEEKS} 週沒看過 S 的人 | 沒有保底時最長連幾包 C：一半、5%、最長 | 有保底最長連幾包 C | "
          f"保底升的占幾成 | {WEEKS} 週幾個 S | {RARES} 樣收齊要幾週（一半的人） | 一條線 {LINE_COST} 份：現在幾週 → 開包後幾週 |")
    print("|---|---|---|---|---|---|---|---|---|---|---|")
    for name, per_week, mix in PROFILES:
        bases = extras = lifted_all = trips_all = 0
        raw_runs, final_runs, s_counts = [], [], []
        for _ in range(runs):
            base, extra, longest_raw, longest, counts, lifted = run_profile(rng, per_week, mix, odds)
            bases += base
            extras += extra
            lifted_all += lifted
            trips_all += per_week * WEEKS
            raw_runs.append(longest_raw)
            final_runs.append(longest)
            s_counts.append(counts["S"])
        first_a = sorted(first_hit(rng, mix, odds, "AS") for _ in range(runs))
        first_s = sorted(first_hit(rng, mix, odds, "S") for _ in range(runs))
        all_s = sorted(nth_s(rng, mix, odds, RARES) for _ in range(2000))
        raw_runs.sort()
        s_counts.sort()
        none = sum(1 for c in s_counts if c == 0) / runs
        gain = extras / bases
        week_base = sum(m * w for m, w in mix) / sum(w for _, w in mix) * per_week

        def weeks(n):
            return f"{n} 包（{n / per_week:.1f} 週）"

        print(f"| {name} | {pct(gain)} | {weeks(quantile(first_a, 0.5))}、{weeks(quantile(first_a, 0.95))} | "
              f"{weeks(quantile(first_s, 0.5))}、{weeks(quantile(first_s, 0.95))} | {pct(none)} | "
              f"{quantile(raw_runs, 0.5)}、{quantile(raw_runs, 0.95)}、{raw_runs[-1]} | {max(final_runs)} | "
              f"{pct(lifted_all / trips_all)} | 一半的人 {quantile(s_counts, 0.5)} 個 | "
              f"{quantile(all_s, 0.5) / per_week:.0f} 週 | "
              f"{LINE_COST / week_base:.1f} → {LINE_COST / (week_base * (1 + gain)):.1f} |")


# ---------- 三、每日上限 ----------
def day_power(used, add):
    end = used + add
    whole = max(0.0, min(end, DAILY_FULL) - min(used, DAILY_FULL))
    half = max(0.0, min(end, DAILY_CAP) - max(used, DAILY_FULL))
    return whole + half * OVER_RATE


def daily_cap_example():
    print("\n### 每日上限：同一天 14 趟、每趟 50 分（示意，等級都當 A）\n")
    print("| 第幾趟 | 那天已經幾分 | 這趟自己換到 | 有沒有包 | A 級多帶 |")
    print("|---|---|---|---|---|")
    used = power = 0.0
    for n in range(1, 15):
        before = power
        power += day_power(used, 50)
        base = int(power) - int(before)
        has = base > 0
        print(f"| {n} | {used:.0f} | {base} | {'有' if has else '沒有（今天的物資領完了）'} | "
              f"{extra_of(base, 'A') if has else 0} |")
        used += 50


# ---------- 四、骰子均不均 ----------
def dice_check():
    print("\n### 骰子（真的照編號算，不用亂數）\n")
    rng = random.Random(7)
    start = 1798300800000   # 2026-12-27 前後的毫秒
    cases = [
        ("每 30 分鐘整開始一趟（差 1,800,000 毫秒）", [start + i * 1800000 for i in range(200000)]),
        ("一毫秒接一毫秒", [start + i for i in range(200000)]),
        ("隨便的時刻（一年內）", [start + rng.randrange(365 * 86400000) for _ in range(200000)]),
    ]
    print("| 編號怎麼來 | 幾個 | S | A | B | C（25 分那一列：3.0／7.0／22.0／68.0） | 20 等分最少、最多（平均 10000） |")
    print("|---|---|---|---|---|---|---|")
    for name, times in cases:
        counts = {k: 0 for k in ORDER}
        bins = [0] * 20
        for t in times:
            roll = roll_of("r%d" % t)
            counts[raw_grade(25, roll)] += 1
            bins[roll * 20 // DICE] += 1
        n = len(times)
        print(f"| {name} | {n} | {pct(counts['S'] / n, 2)} | {pct(counts['A'] / n, 2)} | "
              f"{pct(counts['B'] / n, 2)} | {pct(counts['C'] / n, 2)} | {min(bins)}、{max(bins)} |")


# ---------- 五、紀錄變了（別台合進來、少一趟），等級會跟著變多少 ----------
def stability():
    rng = random.Random(99)
    print("\n### 紀錄變了，等級跟著變多少（每趟 25 分）\n")
    # 兩台各自離線 4 週、各收 16 趟，再合起來
    changed, diffs = [], []
    for _ in range(5000):
        a = [(rng.random(), raw_grade(25, rng.randrange(DICE))) for _ in range(16)]
        b = [(rng.random(), raw_grade(25, rng.randrange(DICE))) for _ in range(16)]
        a.sort()
        b.sort()
        alone = {}
        for device in (a, b):
            for (t, _), (g, _) in zip(device, finals([g for _, g in device])):
                alone[t] = g
        both = sorted(a + b)
        merged = {t: g for (t, _), (g, _) in zip(both, finals([g for _, g in both]))}
        changed.append(sum(1 for t in merged if merged[t] != alone[t]))
        diffs.append(sum(extra_of(25, merged[t]) - extra_of(25, alone[t]) for t in merged))
    changed.sort()
    diffs.sort()
    print(f"- 兩台各自離線收 16 趟再合起來（5000 次）：32 趟裡等級變了的，一半的情況 {quantile(changed, 0.5)} 趟、"
          f"最多 {changed[-1]} 趟；物資合起來比兩台各算的加起來差 {diffs[0]} 到 {diffs[-1]} 份，"
          f"一半的情況 {quantile(diffs, 0.5)} 份（一趟 B 多帶 {extra_of(25, 'B')} 份）。")
    # 少掉一趟
    changed, diffs = [], []
    for _ in range(5000):
        raws = [raw_grade(25, rng.randrange(DICE)) for _ in range(208)]
        gone = rng.randrange(208)
        before = finals(raws)
        after = finals(raws[:gone] + raws[gone + 1:])
        kept_before = before[:gone] + before[gone + 1:]
        changed.append(sum(1 for x, y in zip(kept_before, after) if x[0] != y[0]))
        diffs.append(sum(extra_of(25, y[0]) - extra_of(25, x[0]) for x, y in zip(kept_before, after)))
    changed.sort()
    diffs.sort()
    print(f"- 208 趟裡少掉任何一趟（5000 次）：其他趟等級變了的，一半的情況 {quantile(changed, 0.5)} 趟、"
          f"最多 {changed[-1]} 趟；其他趟的物資差 {diffs[0]} 到 {diffs[-1]} 份（不含少掉的那一趟自己的）。")


# ---------- 六、給 Swift 測試照抄的答案 ----------
def answers():
    print("\n### 給測試照抄的答案（DouzhangTests/SackAnswers.swift）\n")
    print("| 編號 | 骰子 | 10 分 | 25 分 | 45 分 | 90 分 |")
    print("|---|---|---|---|---|---|")
    keys = ["r1798300800000", "r1798300800001", "r1798302600000", "r1798351171000", "r1767225600000",
            "r1798387200123", "r0", "r1", "", "r1798300800000.5", "t5", "r999999999999999"]
    for key in keys:
        roll = roll_of(key)
        row = " | ".join(raw_grade(m, roll) for m in (10, 25, 45, 90))
        print(f"| `{key or '（空的）'}` | {roll} | {row} |")
    print("\n保底（原本的等級 → 最後的等級）：")
    for text in ("CCCC", "CCCCCCCC", "CCBCCCC", "CCCACCCC", "CCCCS", "SCCC"):
        done = "".join(g for g, _ in finals(list(text)))
        print(f"- `{text}` → `{done}`")
    print("\n多帶的份數（這趟自己換到 → B、A、S）：")
    for base in (1, 5, 10, 12, 25, 45, 50, 90):
        print(f"- {base} → {extra_of(base, 'B')}、{extra_of(base, 'A')}、{extra_of(base, 'S')}")


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    print("# 開包試算（sim_sack.py 的輸出，不要手改）")
    print(f"\n保底：連 {PITY_RUN} 包 C，下一包至少 B。多帶：B 兩成、A 五成、S 一倍，無條件進位。"
          f"不到 {MIN_MINUTES} 分的趟沒有包。")
    print("\n## 一、機率表")
    table_by_length(ODDS, "定案這一組（保底升的、最後 B、最後 C 是只做這一種長度的人長期的比例）")
    flat = {m: (500, 2000, 3500) for m in STEPS}
    table_by_length(flat, "對照：原型示意的 C 40／B 35／A 20／S 5（不分趟長）")
    print("\n## 二、幾種人")
    profiles(ODDS, "定案這一組")
    profiles(flat, "對照：原型示意的 40／35／20／5", runs=4000)
    print("\n## 三、其他")
    daily_cap_example()
    dice_check()
    stability()
    answers()


if __name__ == "__main__":
    main()
