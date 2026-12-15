# 把 .aso/asc-fields.json 的定稿寫進 App Store Connect 的 1.0.0 草稿，寫完讀回來逐欄比對，有一欄不對就失敗。
# 在 GitHub Actions 跑（.github/workflows/asc-metadata.yml，推 asc-metadata 分支觸發）。搬自豆鍵 asc_push.py，
# 第一版多寫：隱私權政策網址、主次類別、年齡分級、版權、上架方式、內容版權宣告、內購顯示名稱與說明。
# 不動截圖、不選 build、不送審；不改價格、不改上架地區、不刪任何東西。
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


def main():
    f = load_fields()
    bad = problems(f)
    if bad:
        raise SystemExit("定稿有問題，先修：\n  " + "\n  ".join(bad))
    if "--dry-run" in sys.argv:
        for loc, fields in f["locales"].items():
            show(f"{loc}（本機，不連 Apple）", {}, fields)
        return
    asc = ASC()
    app = find_app(asc)
    print(f"App：{app['attributes']['name']}（{app['id']}）主要語系 {app['attributes'].get('primaryLocale')}")
    ver = editable_version(asc, app["id"], f["version"])
    info = editable_app_info(asc, app["id"])
    read = write_text(asc, f, ver["id"], info["id"])
    write_settings(asc, f, app, ver, info["id"])
    iap = write_iap(asc, f, app["id"])
    print("\n寫完，重新讀一次比對：")
    bad = verify(asc, f, read, iap)
    if bad:
        raise SystemExit(f"{bad} 欄跟定稿對不上")
    print("\n全部欄位跟定稿一字不差。截圖沒動、build 沒選、沒送審。")


if __name__ == "__main__":
    try:
        main()
    except ASCError as e:
        raise SystemExit(f"Apple 回錯誤，停：{e}")
