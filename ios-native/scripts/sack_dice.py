"""開包查表那一級的 Python 版：照 Core/SackDice.swift、SackRule.swift，給造假資料的腳本共用。"""


def sack_grade(made):
    """那一趟查表是哪一級。舊檔沒有編號，app 打開時拿開始時刻補（StateUpgrade）"""
    key, h = f"sack1:r{made['start']}", 2166136261
    for byte in key.encode():
        h = ((h ^ byte) * 16777619) & 0xFFFFFFFF
    a = (h + 0x6D2B79F5) & 0xFFFFFFFF
    t = ((a ^ (a >> 15)) * (a | 1)) & 0xFFFFFFFF
    t ^= (t + ((t ^ (t >> 7)) * (t | 61))) & 0xFFFFFFFF
    roll = ((t ^ (t >> 14)) & 0xFFFFFFFF) % 10000
    odds = [(90, 500, 900, 2400), (60, 450, 850, 2350), (45, 400, 800, 2300), (25, 300, 700, 2200),
            (15, 200, 500, 2000), (10, 150, 400, 1800)]
    for minutes, best, good, fair in odds:
        if made["len"] + made["flow"] >= minutes:
            return "S" if roll < best else "A" if roll < best + good else "B" if roll < best + good + fair else "C"
    return None


def sack_as(made, wanted):
    """往前挪幾毫秒，挑到要的那一級"""
    while sack_grade(made) != wanted:
        made["t"] -= 1
        made["start"] -= 1
