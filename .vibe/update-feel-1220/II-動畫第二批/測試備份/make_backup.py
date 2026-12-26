"""做換時代的測試備份：差 1 分鐘就換時代，專注一趟設成 1 分鐘。給手機「行囊 → 匯入」用。
資料借 ios-native/scripts/make_state.py 的 era-bronze、era-city。用法：python make_backup.py"""

import json
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
MAKER = HERE.parents[3] / "ios-native" / "scripts" / "make_state.py"
NEED = {"era-bronze": 80 * 60, "era-city": 500 * 60}
NAMES = {"era-bronze": "測試-農耕到青銅.json", "era-city": "測試-鐵器到城邦.json"}


def minutes(state):
    return sum(b["len"] + b["flow"] for day in state["days"].values() for b in day["beans"])


for scenario, name in NAMES.items():
    with tempfile.TemporaryDirectory() as folder:
        subprocess.run([sys.executable, str(MAKER), scenario, folder], check=True)
        state = json.loads((Path(folder) / "douzhang.v1.json").read_text(encoding="utf-8"))
        tribe = json.loads((Path(folder) / "tribe.v2.json").read_text(encoding="utf-8"))
    beans = [(b["start"], day, b) for day in state["days"].values() for b in day["beans"]]
    _, day, last = max(beans, key=lambda it: it[0])
    # 原本那一趟 25 分剛好跨過去：縮成 14 分，剛好差 1 分
    assert last["len"] == 25
    last["len"], last["t"] = 14, last["start"] + 14 * 60 * 1000
    assert NEED[scenario] - minutes(state) == 1, minutes(state)
    state["current"] = None
    focus = next(kind for kind in state["settings"]["types"] if kind["id"] == state["settings"]["typeId"])
    focus["len"] = 1
    state["settings"]["restShort"] = 5
    state["settings"]["sound"] = True
    state["tribe"] = {"v": tribe["v"], "plots": tribe["plots"]}
    (HERE / name).write_text(json.dumps(state, ensure_ascii=False), encoding="utf-8")
    print(name, len(beans), "趟", len(tribe["plots"]), "塊地", (HERE / name).stat().st_size // 1024, "KB")
