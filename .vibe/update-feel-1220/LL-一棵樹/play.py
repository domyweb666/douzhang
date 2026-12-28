# -*- coding: utf-8 -*-
"""用瀏覽器把原型點過一輪並截圖（390 寬）。用法：python play.py <截圖資料夾>"""
import sys
from pathlib import Path

from playwright.sync_api import sync_playwright

OUT = Path(sys.argv[1])
OUT.mkdir(parents=True, exist_ok=True)
URL = (Path(__file__).resolve().parent / "index.html").as_uri()
with sync_playwright() as play:
    page = play.chromium.launch().new_page(viewport={"width": 390, "height": 844}, device_scale_factor=2)
    errors, asked = [], []
    page.on("pageerror", lambda e: errors.append(str(e)))
    page.on("request", lambda r: asked.append(r.url) if r.url.startswith("http") else None)
    page.goto(URL)
    shot = lambda name: page.screenshot(path=str(OUT / f"{name}.png"))
    tap = lambda q: page.click(q)
    note = lambda: page.inner_text("#log")
    shot("01-home")

    def trip(name=None):
        tap('[data-a="start"]')
        page.wait_for_selector('[data-a="keep"]', timeout=9000)
        if name:
            shot(name + "-bell")
        tap('[data-a="keep"]')
        page.wait_for_timeout(400)
        if name:
            shot(name + "-sack")
        tap('[data-a="shut"]')

    trip("02")
    shot("03-after")
    tap('[data-a="tree"]'); shot("04-tree")
    tap('.cell[data-item="nameless:1"]'); shot("05-card")
    tap('[data-a="pin"]'); shot("06-pinned"); tap('[data-a="home"]')
    for _ in range(4):
        if page.query_selector("#chip.hot"):
            break
        trip()
    shot("07-ready")
    tap("#chip"); shot("08-plant")
    tap('.plot.free[data-plot="2"]'); page.wait_for_timeout(500); shot("09-built")
    print("蓋第一樣：", note())
    spot, seen = 3, set()
    for _ in range(140):
        if page.query_selector("#chip.hot"):
            tap("#chip"); tap(f'.plot.free[data-plot="{spot}"]'); spot += 1
            toast = page.inner_text("#toast") if page.query_selector("#toast") else ""
            if "排開了" in toast and toast not in seen:
                seen.add(toast); print(toast, "｜", note()); shot(f"1{len(seen)}-open")
            continue
        if page.query_selector('#chip') and "都蓋好" in page.inner_text("#chip"):
            break
        tap('[data-x="ten"]')
    print("最後：", note()); shot("20-done")
    tap('[data-a="tree"]'); shot("21-tree-done"); tap('[data-a="home"]')
    tap('[data-a="store"]'); shot("22-store"); tap('[data-swap="stone"]') if page.query_selector('[data-swap="stone"]:not([disabled])') else None
    tap('[data-a="home"]')
    tap('[data-x="old"]'); shot("30-old"); tap('[data-a="tree"]'); shot("31-old-tree")
    tap('[data-x="big"]'); shot("32-big-tree"); tap('.cell[data-item="earth:3"]'); shot("33-big-card"); tap('[data-a="give"]'); print("舊工地：", page.inner_text("#toast")); tap('[data-a="home"]'); shot("34-big-home")
    tap('[data-x="big"]'); tap('[data-a="tree"]'); tap('[data-a="off"]'); shot("35-off"); tap('[data-a="home"]'); shot("36-off-home")
    wide = page.evaluate("document.documentElement.scrollWidth")
    print("頁面寬", wide, "｜錯誤", errors, "｜連網", asked)
