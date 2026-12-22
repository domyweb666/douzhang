"""出門探險的節奏：幾天看完、多久沒有新東西。一顆最多一個發現；走不到就紮營，下一顆接著走。"""
import math

USERS = {  # 名稱: (一週幾天, 一天幾顆, 一顆幾分鐘)
    "輕度 4天×2顆×25分": (4, 2, 25),
    "一般 5.5天×5顆×25分": (5.5, 5, 25),
    "重度 6天×12顆×25分": (6, 12, 25),
    "長顆 5天×3顆×50分": (5, 3, 50),
    "短顆 5天×6顆×15分": (5, 6, 15),
}
FIRST = [15, 25, 50]
ALL = [15, 25, 50, 75, 100, 150]


def run(places, tools, length):
    """回傳（看完要幾顆, 連續幾顆沒有新東西的最大值）。"""
    legs = [math.ceil(d * depth / length) for d in places for depth in (1, 2) for _ in range(tools)]
    return sum(legs), max(legs) - 1


for title, places, tools in (("第一批 24 樣", FIRST, 4), ("全部 72 樣", ALL, 6)):
    print(title, len(places) * tools * 2)
    for name, (days, per_day, length) in USERS.items():
        total, dry = run(places, tools, length)
        weeks = total / per_day / days
        print(f"  {name}: {total} 顆, 約 {weeks:.1f} 週, 最長連續 {dry} 顆紮營")
    print("  5 分鐘短顆最多", run(places, tools, 5)[0], "筆出門紀錄")
