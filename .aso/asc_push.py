# 把 .aso/asc-fields.json 的定稿寫進 App Store Connect 的 1.0.0 草稿，寫完讀回來逐欄比對，有一欄不對就失敗。
# 在 GitHub Actions 跑（.github/workflows/asc-metadata.yml，推 asc-metadata 分支觸發）。搬自豆鍵 asc_push.py，
# 第一版多寫：隱私權政策網址、主次類別、年齡分級、版權、上架方式、內容版權宣告、內購顯示名稱與說明、
# App 價格（只會設成免費，而且只在還沒設時；已有非免費價格就停）、上架地區（照內購抄，只在還沒設時；已設只比對）。
# 不動截圖、不選 build、不送審、不改內購價格、不刪任何東西。asc-fields.json 沒給（或給空字串）的欄位一律不碰。
# asc-fields.json 的欄位見 README.md；本機只想看會寫什麼：python -I .aso/asc_push.py --dry-run（不連 Apple）
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from asc_api import (ASC, ASCError, IAP_PRODUCT_ID, editable_app_info, editable_version, find_app, find_iap,
                     iap_localizations, load_fields, problems, short)

INFO_KEYS = ("name", "subtitle", "privacyPolicyUrl")
VER_KEYS = ("description", "keywords", "promotionalText", "supportUrl", "marketingUrl")


def show(label, cur, target):
    print(f"\n── {label}")
    for k, v in target.items():
        print(f"  [{'不變' if cur.get(k) == v else '要改'}] {k}\n      現在：{short(cur.get(k))}\n      新的：{short(v)}")


def upsert(asc, kind, rel_key, rel_type, parent_id, existing, locale, attrs, base="/v1"):
    if locale in existing:
        cur = existing[locale]
        diff = {k: v for k, v in attrs.items() if cur["attributes"].get(k) != v}
        if diff:
            asc.call("PATCH", f"{base}/{kind}/{cur['id']}", {"data": {"type": kind, "id": cur["id"], "attributes": diff}})
        return
    if not attrs:
        return
    asc.call("POST", f"{base}/{kind}", {"data": {"type": kind, "attributes": {"locale": locale, **attrs},
                                                 "relationships": {rel_key: {"data": {"type": rel_type, "id": parent_id}}}}})


def write_text(asc, f, ver_id, info_id):
    def read():
        vl = {x["attributes"]["locale"]: x for x in
              asc.call("GET", f"/v1/appStoreVersions/{ver_id}/appStoreVersionLocalizations")["data"]}
        il = {x["attributes"]["locale"]: x for x in asc.call("GET", f"/v1/appInfos/{info_id}/appInfoLocalizations")["data"]}
        return vl, il

    vloc, iloc = read()
    print("  目前的語系：版本", sorted(vloc), "／App 資訊", sorted(iloc))
    for loc, fields in f["locales"].items():
        cur = {**(iloc.get(loc, {}).get("attributes") or {}), **(vloc.get(loc, {}).get("attributes") or {})}
        show(f"{loc}（後台現在 vs 定稿）", cur, {k: fields[k] for k in INFO_KEYS + VER_KEYS if fields.get(k)})
    for loc, fields in f["locales"].items():
        upsert(asc, "appInfoLocalizations", "appInfo", "appInfos", info_id, iloc, loc,
               {k: fields[k] for k in INFO_KEYS if fields.get(k)})
        # 新增 App 資訊的語系時，Apple 會順手建同語系的版本語系：先重讀再決定 PATCH 還是 POST
        vloc, iloc = read()
        upsert(asc, "appStoreVersionLocalizations", "appStoreVersion", "appStoreVersions", ver_id, vloc, loc,
               {k: fields[k] for k in VER_KEYS if fields.get(k)})
    return read


def write_settings(asc, f, app, ver, info_id):
    cats = {r: (asc.get(f"/v1/appInfos/{info_id}/{r}") or {}).get("id") for r in ("primaryCategory", "secondaryCategory")}
    want = {"primaryCategory": f.get("primaryCategory"), "secondaryCategory": f.get("secondaryCategory")}
    if f.get("primaryCategory") and cats != want:
        rel = {r: {"data": {"type": "appCategories", "id": v} if v else None} for r, v in want.items()}
        asc.call("PATCH", f"/v1/appInfos/{info_id}", {"data": {"type": "appInfos", "id": info_id, "relationships": rel}})
        print(f"  類別：{cats} → {want}")
    age = asc.get(f"/v1/appInfos/{info_id}/ageRatingDeclaration")
    diff = {k: v for k, v in (f.get("ageRating") or {}).items() if age and age["attributes"].get(k) != v}
    if age and diff:
        asc.call("PATCH", f"/v1/ageRatingDeclarations/{age['id']}", {"data": {
            "type": "ageRatingDeclarations", "id": age["id"], "attributes": diff}})
        print(f"  年齡分級：改 {len(diff)} 題")
    attrs = {k: f[k] for k in ("copyright", "releaseType") if f.get(k)}
    diff = {k: v for k, v in attrs.items() if ver["attributes"].get(k) != v}
    if diff:
        asc.call("PATCH", f"/v1/appStoreVersions/{ver['id']}", {"data": {
            "type": "appStoreVersions", "id": ver["id"], "attributes": diff}})
        print(f"  版本設定：{diff}")
    rights = f.get("contentRights")
    if rights and app["attributes"].get("contentRightsDeclaration") != rights:
        asc.call("PATCH", f"/v1/apps/{app['id']}", {"data": {"type": "apps", "id": app["id"],
                                                              "attributes": {"contentRightsDeclaration": rights}}})
        print(f"  內容版權宣告：{rights}")


def iap_territories(asc, app_id, product_id):
    iap = find_iap(asc, app_id, product_id)
    avail = asc.get(f"/v2/inAppPurchases/{iap['id']}/inAppPurchaseAvailability") if iap else None
    if not avail:
        raise SystemExit("內購沒有上架地區可以抄。停。")
    terr, _ = asc.get_all(f"/v1/inAppPurchaseAvailabilities/{avail['id']}/availableTerritories")
    return sorted(t["id"] for t in terr), avail["attributes"].get("availableInNewTerritories")


def app_price(asc, app_id):
    """回 (基準地區, [價格])；沒設回 (None, [])"""
    sched = asc.get(f"/v1/apps/{app_id}/appPriceSchedule")
    res = asc.call("GET", f"/v1/appPriceSchedules/{sched['id']}/manualPrices?include=appPricePoint&limit=50",
                   allow=(404,)) if sched else None
    if not res or not res.get("data"):
        return None, []
    base = asc.get(f"/v1/appPriceSchedules/{sched['id']}/baseTerritory")
    points = {x["id"]: x["attributes"].get("customerPrice") for x in res.get("included", [])}
    prices = [points.get((((p.get("relationships") or {}).get("appPricePoint") or {}).get("data") or {}).get("id"))
              for p in res["data"]]
    return (base or {}).get("id"), prices


def write_price(asc, f, app_id):
    """只做「免費」：價格還沒設才設；已經設了別的價格就停（改價格要多米另外點頭）"""
    if f.get("appPrice") != "FREE":
        return
    base, prices = app_price(asc, app_id)
    if prices:
        if all(float(p or 0) == 0 for p in prices):
            print(f"  App 價格：已經是免費（基準 {base}）")
            return
        raise SystemExit(f"App 已經有價格 {prices}，不是免費。停，改價格要多米點頭。")
    territory = f.get("appPriceBaseTerritory") or "TWN"
    points, _ = asc.get_all(f"/v1/apps/{app_id}/appPricePoints?filter[territory]={territory}")
    free = [x for x in points if float(x["attributes"].get("customerPrice") or 1) == 0]
    if not free:
        raise SystemExit(f"{territory} 找不到免費的價格點。停。")
    asc.call("POST", "/v1/appPriceSchedules", {
        "data": {"type": "appPriceSchedules", "relationships": {
            "app": {"data": {"type": "apps", "id": app_id}},
            "baseTerritory": {"data": {"type": "territories", "id": territory}},
            "manualPrices": {"data": [{"type": "appPrices", "id": "${price1}"}]}}},
        "included": [{"type": "appPrices", "id": "${price1}", "attributes": {"startDate": None, "endDate": None},
                      "relationships": {"appPricePoint": {"data": {"type": "appPricePoints", "id": free[0]["id"]}}}}]})
    print(f"  App 價格：設成免費（基準 {territory}）")


def write_availability(asc, f, app_id):
    """「跟內購一樣」：照內購的地區清單抄。App 已經有地區設定就只比對、不改"""
    if f.get("availability") != "SAME_AS_IAP":
        return
    want, new_too = iap_territories(asc, app_id, (f.get("iap") or {}).get("productId") or IAP_PRODUCT_ID)
    if asc.get(f"/v1/apps/{app_id}/appAvailabilityV2"):
        print("  上架地區：已經有設定，只比對不改")
        return
    included = [{"type": "territoryAvailabilities", "id": f"${{{t}}}", "attributes": {"available": True},
                 "relationships": {"territory": {"data": {"type": "territories", "id": t}}}} for t in want]
    asc.call("POST", "/v2/appAvailabilities", {
        "data": {"type": "appAvailabilities", "attributes": {"availableInNewTerritories": bool(new_too)},
                 "relationships": {"app": {"data": {"type": "apps", "id": app_id}},
                                   "territoryAvailabilities": {"data": [{"type": "territoryAvailabilities", "id": x["id"]}
                                                                        for x in included]}}},
        "included": included})
    print(f"  上架地區：照內購設 {len(want)} 個，新地區自動上架 {bool(new_too)}")


def verify_settings(asc, f, app_id, info_id):
    bad = 0

    def check(label, ok, detail=""):
        nonlocal bad
        bad += not ok
        print(f"  {'OK ' if ok else '不符'} {label}{('：' + detail) if detail else ''}")

    app = asc.call("GET", f"/v1/apps/{app_id}")["data"]
    ver = [v for v in asc.get_all(f"/v1/apps/{app_id}/appStoreVersions?filter[platform]=IOS", limit=50)[0]
           if v["attributes"]["versionString"] == f["version"]]
    check(f"版本號 {f['version']}", bool(ver))
    for k in ("copyright", "releaseType"):
        if f.get(k) and ver:
            check(k, ver[0]["attributes"].get(k) == f[k], short(ver[0]["attributes"].get(k)))
    if f.get("contentRights"):
        check("內容版權宣告", app["attributes"].get("contentRightsDeclaration") == f["contentRights"],
              app["attributes"].get("contentRightsDeclaration") or "（沒填）")
    for rel in ("primaryCategory", "secondaryCategory"):
        if f.get(rel):
            have = (asc.get(f"/v1/appInfos/{info_id}/{rel}") or {}).get("id")
            check(rel, have == f[rel], have or "（沒選）")
    age = asc.get(f"/v1/appInfos/{info_id}/ageRatingDeclaration")
    wrong = [k for k, v in (f.get("ageRating") or {}).items() if (age or {}).get("attributes", {}).get(k) != v]
    check(f"年齡分級 {len(f.get('ageRating') or {})} 題", not wrong, f"不符 {wrong}" if wrong else "")
    if f.get("ageRating"):
        info = asc.call("GET", f"/v1/appInfos/{info_id}")["data"]["attributes"]
        rating = info.get("appStoreAgeRating")
        # Apple 算分級可能慢一點才出來：沒值只提醒、不算錯；有值但不是 4+ 就算錯
        if rating:
            check("算出來的分級是 4+", rating == "FOUR_PLUS", rating)
        else:
            print("  （提醒）appStoreAgeRating 還沒算出來，下次 asc-status 再看")
    if f.get("appPrice") == "FREE":
        base, prices = app_price(asc, app_id)
        check("App 價格免費", bool(prices) and all(float(p or 0) == 0 for p in prices), f"基準 {base} {prices}")
    if f.get("availability") == "SAME_AS_IAP":
        want, _ = iap_territories(asc, app_id, (f.get("iap") or {}).get("productId") or IAP_PRODUCT_ID)
        avail = asc.get(f"/v1/apps/{app_id}/appAvailabilityV2")
        terr, _ = asc.get_all(f"/v2/appAvailabilities/{avail['id']}/territoryAvailabilities?include=territory") \
            if avail else ([], [])
        have = sorted((((t.get("relationships") or {}).get("territory") or {}).get("data") or {}).get("id") or t["id"]
                      for t in terr if t["attributes"].get("available"))
        check(f"上架地區跟內購一樣（{len(want)} 個）", have == want, f"App {len(have)} 個")
        _, new_too = iap_territories(asc, app_id, (f.get("iap") or {}).get("productId") or IAP_PRODUCT_ID)
        app_new = (avail or {}).get("attributes", {}).get("availableInNewTerritories")
        check("新地區自動上架跟內購一樣", bool(avail) and app_new == new_too, f"App {app_new}／內購 {new_too}")
    return bad


def write_iap(asc, f, app_id):
    want = f.get("iap") or {}
    if not want:
        return None
    iap = find_iap(asc, app_id, want.get("productId", IAP_PRODUCT_ID))
    if not iap:
        raise SystemExit("後台找不到這個內購項目。停（建內購、定價要多米在網頁做）。")
    attrs = {k: want[k] for k in ("referenceName", "reviewNote") if want.get(k)}
    attrs = {("name" if k == "referenceName" else k): v for k, v in attrs.items()}
    diff = {k: v for k, v in attrs.items() if iap["attributes"].get(k) != v}
    if diff:
        asc.call("PATCH", f"/v2/inAppPurchases/{iap['id']}", {"data": {
            "type": "inAppPurchases", "id": iap["id"], "attributes": diff}})
        print(f"  內購：改 {', '.join(diff)}")
    locs, (way, ver) = iap_localizations(asc, iap["id"])
    for loc, fields in (want.get("localizations") or {}).items():
        show(f"內購 {loc}（{way}）", (locs.get(loc) or {}).get("attributes") or {}, fields)
        if way == "v2":
            upsert(asc, "inAppPurchaseLocalizations", "version", "inAppPurchaseVersions", ver["id"], locs, loc, fields,
                   base="/v2")
        else:
            upsert(asc, "inAppPurchaseLocalizations", "inAppPurchaseV2", "inAppPurchases", iap["id"], locs, loc, fields)
    return iap


def verify(asc, f, read, iap):
    vloc, iloc = read()
    bad = 0
    for loc, fields in f["locales"].items():
        cur = {**(iloc.get(loc, {}).get("attributes") or {}), **(vloc.get(loc, {}).get("attributes") or {})}
        for k in INFO_KEYS + VER_KEYS:
            if fields.get(k):
                ok = cur.get(k) == fields[k]
                bad += not ok
                print(f"  {'OK ' if ok else '不符'} {loc} {k}（{len(fields[k])} 字）")
    if iap:
        locs, _ = iap_localizations(asc, iap["id"])
        for loc, fields in (f["iap"].get("localizations") or {}).items():
            for k, v in fields.items():
                ok = ((locs.get(loc) or {}).get("attributes") or {}).get(k) == v
                bad += not ok
                print(f"  {'OK ' if ok else '不符'} 內購 {loc} {k}")
    return bad


def dry_run(f):
    """不連 Apple：列出每一支會送出去的欄位（跟後台一樣的就不會真的送）。沒列到的欄位不會被碰"""
    print(f"本機試跑（不連 Apple）｜版本 {f['version']}｜partial={bool(f.get('partial'))}")
    for loc, fields in f["locales"].items():
        print(f"\n── {loc}")
        print("  App 資訊語系會送：", {k: fields[k] for k in INFO_KEYS if fields.get(k)})
        print("  版本語系會送：    ", {k: fields[k] for k in VER_KEYS if fields.get(k)})
        print("  不會碰：          ", [k for k in INFO_KEYS + VER_KEYS if not fields.get(k)])
    print("\n── 設定")
    print("  類別：", {k: f.get(k) for k in ("primaryCategory", "secondaryCategory")} if f.get("primaryCategory") else "不碰")
    print("  版本設定：", {k: f[k] for k in ("copyright", "releaseType") if f.get(k)} or "不碰")
    print("  內容版權宣告：", f.get("contentRights") or "不碰")
    print(f"  年齡分級：{len(f.get('ageRating') or {})} 題", f.get("ageRating") or "不碰")
    print("  App 價格：", f"免費（基準 {f.get('appPriceBaseTerritory') or 'TWN'}，只在還沒設時）"
          if f.get("appPrice") == "FREE" else "不碰")
    print("  上架地區：", "照內購（只在還沒設時；已設只比對）" if f.get("availability") == "SAME_AS_IAP" else "不碰")
    print("  內購：", "改名稱／說明" if f.get("iap") else "不碰")


ENUMS = {"releaseType": {"MANUAL", "AFTER_APPROVAL", "SCHEDULED"},
         "contentRights": {"USES_THIRD_PARTY_CONTENT", "DOES_NOT_USE_THIRD_PARTY_CONTENT"},
         "appPrice": {"FREE"}, "availability": {"SAME_AS_IAP"}}


def setting_problems(f):
    bad = [f"{k} 的值 {f[k]} 不在 {sorted(v)}" for k, v in ENUMS.items() if f.get(k) and f[k] not in v]
    if f.get("secondaryCategory") and f.get("secondaryCategory") == f.get("primaryCategory"):
        bad.append("主次類別一樣")
    if "version" not in f:
        bad.append("缺 version")
    return bad


def main():
    f = load_fields()
    bad = problems(f) + setting_problems(f)
    if bad:
        raise SystemExit("定稿有問題，先修：\n  " + "\n  ".join(bad))
    if "--dry-run" in sys.argv:
        dry_run(f)
        return
    asc = ASC()
    app = find_app(asc)
    print(f"App：{app['attributes']['name']}（{app['id']}）主要語系 {app['attributes'].get('primaryLocale')}")
    ver = editable_version(asc, app["id"], f["version"])
    info = editable_app_info(asc, app["id"])
    read = write_text(asc, f, ver["id"], info["id"])
    write_settings(asc, f, app, ver, info["id"])
    write_price(asc, f, app["id"])
    write_availability(asc, f, app["id"])
    iap = write_iap(asc, f, app["id"])
    print("\n寫完，重新讀一次比對：")
    bad = verify(asc, f, read, iap) + verify_settings(asc, f, app["id"], info["id"])
    if bad:
        raise SystemExit(f"{bad} 欄跟定稿對不上")
    print("\n全部欄位跟定稿一字不差。截圖沒動、build 沒選、沒送審。")


if __name__ == "__main__":
    try:
        main()
    except ASCError as e:
        raise SystemExit(f"Apple 回錯誤，停：{e}")
