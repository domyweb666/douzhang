# 把 .aso/截圖/out 的上架圖換進 App Store Connect 的 1.0.0 草稿，內購審查截圖也一起放。
# 在 GitHub Actions 跑（.github/workflows/asc-screenshots.yml，推 asc-screenshots 分支觸發）。搬自豆鍵 asc_screenshots.py。
# 圖放哪裡：.aso/截圖/out/6.9/*.png|jpg（必要，1320×2868 或 1290×2796）；6.5、6.3 有資料夾才傳。
#   英國英文要自己一組才放 .aso/截圖/out/en-GB/6.9/，沒有就沿用繁中。內購審查截圖：.aso/截圖/out/iap-review.png
# 順序：先檢查尺寸 → 清空那一組（一組最多 10 張）→ 傳 → 等 Apple 處理完 → 排順序 → 讀回比對。重跑是安全的。
# 不動文字、不選 build、不送審。
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from asc_api import (ASC, ASCError, HERE, SCREENSHOT_TYPES, editable_version, find_app, find_iap, image_size,
                     load_fields)

OUT = HERE / "截圖" / "out"
PRIMARY = "zh-Hant"


def files_for(locale, folder):
    base = OUT if locale == PRIMARY else OUT / locale
    return sorted(p for p in (base / folder).glob("*") if p.suffix.lower() in (".png", ".jpg", ".jpeg"))


def check_sizes(plan):
    bad = []
    for (_, stype), files in plan.items():
        sizes = SCREENSHOT_TYPES[stype][1]
        if not 1 <= len(files) <= 10:
            bad.append(f"{stype} 要 1～10 張，現在 {len(files)} 張")
        for p in files:
            size = image_size(p.read_bytes())
            if size not in sizes:
                bad.append(f"{p.relative_to(HERE)} 是 {size}，{stype} 只收 {sorted(sizes)}")
    if bad:
        raise SystemExit("截圖尺寸不對，先修：\n  " + "\n  ".join(bad))


def replace_set(asc, set_id, stype, files):
    old = [x["id"] for x in asc.call("GET", f"/v1/appScreenshotSets/{set_id}/appScreenshots")["data"]]
    print(f"  {stype}：清掉舊的 {len(old)} 張，傳新的 {len(files)} 張")
    for i in old:
        asc.call("DELETE", f"/v1/appScreenshots/{i}")
    rel = {"appScreenshotSet": {"data": {"type": "appScreenshotSets", "id": set_id}}}
    new = [asc.upload("appScreenshots", rel, p) for p in files]
    if not asc.wait_assets("appScreenshots", new):
        raise SystemExit("新截圖沒處理成功。這組現在不完整，修好後重跑一次就會清掉重傳。停。")
    asc.call("PATCH", f"/v1/appScreenshotSets/{set_id}/relationships/appScreenshots",
             {"data": [{"type": "appScreenshots", "id": i} for i in new]})


def app_shots(asc, ver_id):
    locs = asc.call("GET", f"/v1/appStoreVersions/{ver_id}/appStoreVersionLocalizations")["data"]
    plan = {}
    for loc in locs:
        code = loc["attributes"]["locale"]
        for stype, (folder, _) in SCREENSHOT_TYPES.items():
            files = files_for(code, folder)
            if files:
                plan[(loc["id"], stype)] = files
    if not any(stype == "APP_IPHONE_67" for (_, stype) in plan):
        raise SystemExit("沒有 6.9 吋那組（.aso/截圖/out/6.9/）。第一版一定要有。停。")
    check_sizes(plan)
    for (loc_id, stype), files in plan.items():
        sets = asc.call("GET", f"/v1/appStoreVersionLocalizations/{loc_id}/appScreenshotSets")["data"]
        mine = [s for s in sets if s["attributes"]["screenshotDisplayType"] == stype]
        if mine:
            set_id = mine[0]["id"]
        else:
            set_id = asc.call("POST", "/v1/appScreenshotSets", {"data": {
                "type": "appScreenshotSets", "attributes": {"screenshotDisplayType": stype},
                "relationships": {"appStoreVersionLocalization": {"data": {
                    "type": "appStoreVersionLocalizations", "id": loc_id}}}}})["data"]["id"]
        replace_set(asc, set_id, stype, files)
    bad = 0
    for (loc_id, stype), files in plan.items():
        sets = asc.call("GET", f"/v1/appStoreVersionLocalizations/{loc_id}/appScreenshotSets")["data"]
        set_id = [s for s in sets if s["attributes"]["screenshotDisplayType"] == stype][0]["id"]
        names = [x["attributes"]["fileName"] for x in asc.call("GET", f"/v1/appScreenshotSets/{set_id}/appScreenshots")["data"]]
        ok = names == [p.name for p in files]
        bad += not ok
        print(f"  {'OK ' if ok else '不符'} {stype}：{names}")
    return bad


def iap_shot(asc, app_id, product_id):
    path = next((p for p in (OUT / "iap-review.png", OUT / "iap-review.jpg") if p.exists()), None)
    if not path:
        print("  沒有 .aso/截圖/out/iap-review.png，內購審查截圖不動")
        return 0
    iap = find_iap(asc, app_id, product_id)
    if not iap:
        raise SystemExit("後台找不到這個內購項目。停。")
    cur = asc.get(f"/v2/inAppPurchases/{iap['id']}/appStoreReviewScreenshot")
    size = path.stat().st_size
    if cur and cur["attributes"].get("fileName") == path.name and cur["attributes"].get("fileSize") == size:
        print(f"  內購審查截圖：已經是 {path.name}")
        return 0
    if cur:
        asc.call("DELETE", f"/v1/inAppPurchaseAppStoreReviewScreenshots/{cur['id']}")
    rel = {"inAppPurchaseV2": {"data": {"type": "inAppPurchases", "id": iap["id"]}}}
    new = asc.upload("inAppPurchaseAppStoreReviewScreenshots", rel, path)
    ok = asc.wait_assets("inAppPurchaseAppStoreReviewScreenshots", [new])
    print(f"  {'OK ' if ok else '不符'} 內購審查截圖：{path.name}")
    return 0 if ok else 1


def main():
    f = load_fields()
    asc = ASC()
    app = find_app(asc)
    ver = editable_version(asc, app["id"], f["version"])
    bad = app_shots(asc, ver["id"])
    bad += iap_shot(asc, app["id"], (f.get("iap") or {}).get("productId") or "org.domyweb.douzhang.full")
    if bad:
        raise SystemExit(f"{bad} 組順序、張數或處理狀態不對")
    print("\n截圖全部換好，順序對。還沒送審。")


if __name__ == "__main__":
    try:
        main()
    except ASCError as e:
        raise SystemExit(f"Apple 回錯誤，停：{e}")
