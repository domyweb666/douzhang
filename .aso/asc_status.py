# 唯讀：讀 App Store Connect 上番茄小丸子現在的樣子，寫成 asc-status-report.md（工作流程會貼到摘要、存成附件）。
# 在 GitHub Actions 跑（.github/workflows/asc-status.yml，推 asc-status 分支觸發）。不寫任何東西進後台。
# 聯絡人、email、電話只寫「有／沒有」；豆鍵那邊只讀來當範本（版權寫法、類別、隱私權政策網址）。
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from asc_api import (ASC, ASCError, BUNDLE_ID, CONTACT_KEYS, IAP_PRODUCT_ID, LIVE, SISTER_BUNDLE_ID, find_app,
                     info_state, iap_localizations, short, versions, vstate)

OUT = Path("asc-status-report.md")
lines = []


def say(text=""):
    print(text)
    lines.append(text)


def guarded(title, fn, *args):
    say(f"\n## {title}\n")
    try:
        fn(*args)
    except ASCError as e:
        say(f"- 讀不到：{e.status} {e.codes}")
    except Exception as e:  # 一段壞了不影響其他段
        say(f"- 讀不到：{type(e).__name__} {e}")


def app_record(asc, app):
    a = app["attributes"]
    for label, key in (("名稱", "name"), ("bundle ID", "bundleId"), ("SKU", "sku"), ("主要語系", "primaryLocale"),
                       ("內容版權宣告", "contentRightsDeclaration")):
        say(f"- {label}：{a.get(key) or '（沒填）'}")
    say(f"- App ID：{app['id']}")


def review_line(asc, version_id):
    d = asc.get(f"/v1/appStoreVersions/{version_id}/appStoreReviewDetail")
    if not d:
        return "審查資訊：沒有"
    a = d["attributes"]
    contact = "有" if all(a.get(k) for k in CONTACT_KEYS) else "沒有或不完整"
    notes = a.get("notes") or ""
    att = asc.call("GET", f"/v1/appStoreReviewDetails/{d['id']}/appStoreReviewAttachments")["data"]
    names = [f"{x['attributes'].get('fileName')}（{(x['attributes'].get('assetDeliveryState') or {}).get('state')}）"
             for x in att]
    return (f"審查聯絡人：{contact}｜要示範帳號：{a.get('demoAccountRequired')}｜備註 {len(notes.encode('utf-8'))} bytes"
            f"｜附件 {names or '無'}")


def version_block(asc, app):
    vs = versions(asc, app["id"])
    if not vs:
        say("- 後台沒有任何 App Store 版本")
    for v in vs:
        a = v["attributes"]
        build = asc.get(f"/v1/appStoreVersions/{v['id']}/build")
        bnum = build["attributes"]["version"] if build else "沒選"
        say(f"### {a['versionString']}：{vstate(v)}（建立 {(a.get('createdDate') or '')[:10]}）\n")
        say(f"- build：{bnum}｜版權：{a.get('copyright') or '（沒填）'}｜上架方式：{a.get('releaseType')}")
        say(f"- {review_line(asc, v['id'])}")
        locs = asc.call("GET", f"/v1/appStoreVersions/{v['id']}/appStoreVersionLocalizations")["data"]
        for loc in locs:
            la = loc["attributes"]
            say(f"- 語系 {la['locale']}：描述 {len(la.get('description') or '')} 字｜關鍵字「{la.get('keywords') or ''}」"
                f"｜推廣文字 {len(la.get('promotionalText') or '')} 字｜支援網址 {la.get('supportUrl') or '（沒填）'}"
                f"｜行銷網址 {la.get('marketingUrl') or '（沒填）'}")
            sets = asc.call("GET", f"/v1/appStoreVersionLocalizations/{loc['id']}/appScreenshotSets")["data"]
            for s in sets:
                n = len(asc.call("GET", f"/v1/appScreenshotSets/{s['id']}/appScreenshots")["data"])
                say(f"  - 截圖組 {s['attributes']['screenshotDisplayType']}：{n} 張")
            if not sets:
                say("  - 沒有截圖")


def app_info_block(asc, app):
    infos, _ = asc.get_all(f"/v1/apps/{app['id']}/appInfos")
    for info in infos:
        say(f"### App 資訊 {info['id'][:8]}：{info_state(info)}｜分級 {info['attributes'].get('appStoreAgeRating')}\n")
        cats = []
        for rel in ("primaryCategory", "secondaryCategory"):
            c = asc.get(f"/v1/appInfos/{info['id']}/{rel}")
            cats.append(c["id"] if c else "（沒選）")
        say(f"- 主類別：{cats[0]}｜次類別：{cats[1]}")
        for loc in asc.call("GET", f"/v1/appInfos/{info['id']}/appInfoLocalizations")["data"]:
            la = loc["attributes"]
            say(f"- 語系 {la['locale']}：名稱「{la.get('name')}」｜副標「{la.get('subtitle') or ''}」"
                f"｜隱私權政策 {la.get('privacyPolicyUrl') or '（沒填）'}")
        age = asc.get(f"/v1/appInfos/{info['id']}/ageRatingDeclaration")
        if age:
            attrs = age["attributes"]
            filled = {k: v for k, v in attrs.items() if v is not None}
            empty = sorted(k for k, v in attrs.items() if v is None)
            say(f"- 年齡分級已答：{short(filled, 600)}")
            say(f"- 年齡分級沒答：{', '.join(empty) or '無'}")
        else:
            say("- 年齡分級：讀不到")


def build_block(asc, app):
    res = asc.call("GET", f"/v1/builds?filter[app]={app['id']}&sort=-uploadedDate&limit=20&include=preReleaseVersion"
                          "&fields[builds]=version,processingState,uploadedDate,expired,expirationDate,minOsVersion,"
                          "usesNonExemptEncryption,preReleaseVersion&fields[preReleaseVersions]=version")
    pre = {x["id"]: x["attributes"]["version"] for x in res.get("included", []) if x["type"] == "preReleaseVersions"}
    for b in res["data"]:
        a = b["attributes"]
        rel = ((b.get("relationships") or {}).get("preReleaseVersion") or {}).get("data") or {}
        say(f"- {pre.get(rel.get('id'), '?')} ({a['version']})：{a['processingState']}｜上傳 {(a.get('uploadedDate') or '')[:10]}"
            f"｜過期 {a.get('expired')}（{(a.get('expirationDate') or '')[:10]}）｜加密 {a.get('usesNonExemptEncryption')}")
    found = [b for b in res["data"] if b["attributes"]["version"] == "114"]
    say(f"- 結論：build 114 {'在，狀態 ' + found[0]['attributes']['processingState'] if found else '不在最近 20 筆裡'}")


def iap_block(asc, app):
    iaps, _ = asc.get_all(f"/v1/apps/{app['id']}/inAppPurchasesV2")
    if not iaps:
        say("- 後台沒有任何內購項目")
    for iap in iaps:
        a = iap["attributes"]
        say(f"### {a.get('productId')}（{iap['id']}）\n")
        say(f"- 參考名稱「{a.get('name')}」｜類型 {a.get('inAppPurchaseType')}｜狀態 {a.get('state')}"
            f"｜家人共享 {a.get('familySharable')}｜審查備註 {len(a.get('reviewNote') or '')} 字")
        locs, (way, ver) = iap_localizations(asc, iap["id"])
        if ver:
            say(f"- 內購版本 {ver['attributes'].get('version')}：{ver['attributes'].get('state')}")
        say(f"- 語系（{way}）：" + ("；".join(f"{k}「{v['attributes'].get('name')}」／「{v['attributes'].get('description')}」"
                                         f"（{v['attributes'].get('state')}）" for k, v in locs.items()) or "沒有"))
        shot = asc.get(f"/v2/inAppPurchases/{iap['id']}/appStoreReviewScreenshot")
        say(f"- 審查截圖：{shot['attributes'].get('fileName') if shot else '沒有'}")
        sched = asc.get(f"/v2/inAppPurchases/{iap['id']}/iapPriceSchedule")
        if sched:
            base = asc.get(f"/v1/inAppPurchasePriceSchedules/{sched['id']}/baseTerritory")
            res = asc.call("GET", f"/v1/inAppPurchasePriceSchedules/{sched['id']}/manualPrices"
                                  "?include=inAppPurchasePricePoint,territory&limit=50")
            points = {x["id"]: x["attributes"] for x in res.get("included", [])
                      if x["type"] == "inAppPurchasePricePoints"}
            prices = []
            for p in res["data"]:
                rel = p.get("relationships") or {}
                pp = ((rel.get("inAppPurchasePricePoint") or {}).get("data") or {}).get("id")
                terr = ((rel.get("territory") or {}).get("data") or {}).get("id")
                prices.append(f"{terr} {points.get(pp, {}).get('customerPrice')}")
            say(f"- 價格：基準地區 {base['id'] if base else '?'}｜手動設定 {prices or '無'}")
        else:
            say("- 價格：沒設")
        avail = asc.get(f"/v2/inAppPurchases/{iap['id']}/inAppPurchaseAvailability")
        if avail:
            terr, _ = asc.get_all(f"/v1/inAppPurchaseAvailabilities/{avail['id']}/availableTerritories")
            say(f"- 上架地區：{len(terr)} 個｜新地區自動上架 {avail['attributes'].get('availableInNewTerritories')}")
        else:
            say("- 上架地區：沒設")


def price_block(asc, app):
    sched = asc.get(f"/v1/apps/{app['id']}/appPriceSchedule")
    res = asc.call("GET", f"/v1/appPriceSchedules/{sched['id']}/manualPrices?include=appPricePoint,territory&limit=50",
                   allow=(404,)) if sched else None
    if not res or not res.get("data"):
        say("- App 價格：沒設（送審前要設，免費也要選）")
        return
    base = asc.get(f"/v1/appPriceSchedules/{sched['id']}/baseTerritory")
    points = {x["id"]: x["attributes"] for x in res.get("included", []) if x["type"] == "appPricePoints"}
    prices = []
    for p in res["data"]:
        pp = (((p.get("relationships") or {}).get("appPricePoint") or {}).get("data") or {}).get("id")
        prices.append(points.get(pp, {}).get("customerPrice"))
    say(f"- App 價格：基準地區 {base['id'] if base else '?'}｜{prices}")


def availability_block(asc, app):
    avail = asc.get(f"/v1/apps/{app['id']}/appAvailabilityV2")
    if not avail:
        say("- 上架地區：沒設（送審前要選）")
        return
    terr, _ = asc.get_all(f"/v2/appAvailabilities/{avail['id']}/territoryAvailabilities")
    on = [t for t in terr if t["attributes"].get("available")]
    say(f"- 上架地區：{len(on)}／{len(terr)} 個｜新地區自動上架 {avail['attributes'].get('availableInNewTerritories')}")


def submission_block(asc, app):
    subs, _ = asc.get_all(f"/v1/reviewSubmissions?filter[app]={app['id']}&filter[platform]=IOS", limit=20)
    if not subs:
        say("- 沒有任何提交單")
    for sub in subs:
        a = sub["attributes"]
        items = asc.call("GET", f"/v1/reviewSubmissions/{sub['id']}/items")["data"]
        kinds = [k for x in items for k, v in (x.get("relationships") or {}).items() if (v.get("data") or {}).get("id")]
        say(f"- 提交單 {sub['id'][:8]}：{a.get('state')}｜送出 {(a.get('submittedDate') or '')[:10] or '沒送'}"
            f"｜內容 {kinds or [x['attributes'].get('state') for x in items] or '空的'}")


def sister_block(asc):
    app = find_app(asc, SISTER_BUNDLE_ID)
    say(f"- 豆鍵內容版權宣告：{app['attributes'].get('contentRightsDeclaration')}")
    vs = versions(asc, app["id"])
    latest = vs[0] if vs else None
    live = [v for v in vs if vstate(v) in LIVE]
    for label, v in (("最新一版", latest), ("上架那版", live[0] if live else None)):
        if not v:
            continue
        a = v["attributes"]
        d = asc.get(f"/v1/appStoreVersions/{v['id']}/appStoreReviewDetail")
        contact = "有" if d and all(d["attributes"].get(k) for k in CONTACT_KEYS) else "沒有"
        say(f"- 豆鍵{label} {a['versionString']}（{vstate(v)}）：版權「{a.get('copyright')}」｜上架方式 {a.get('releaseType')}"
            f"｜審查聯絡人 {contact}")
    infos, _ = asc.get_all(f"/v1/apps/{app['id']}/appInfos")
    for info in infos[:1]:
        cats = [(asc.get(f"/v1/appInfos/{info['id']}/{r}") or {}).get("id") for r in ("primaryCategory", "secondaryCategory")]
        locs = asc.call("GET", f"/v1/appInfos/{info['id']}/appInfoLocalizations")["data"]
        urls = {x["attributes"]["locale"]: x["attributes"].get("privacyPolicyUrl") for x in locs}
        say(f"- 豆鍵類別：{cats[0]}／{cats[1]}｜隱私權政策網址：{urls}")


def main():
    asc = ASC()
    app = find_app(asc, BUNDLE_ID)
    say(f"# App Store Connect 現況（{BUNDLE_ID}，內購 {IAP_PRODUCT_ID}）")
    guarded("App 紀錄", app_record, asc, app)
    guarded("版本", version_block, asc, app)
    guarded("App 資訊（名稱、副標、類別、年齡分級）", app_info_block, asc, app)
    guarded("build", build_block, asc, app)
    guarded("內購", iap_block, asc, app)
    guarded("App 價格", price_block, asc, app)
    guarded("上架地區", availability_block, asc, app)
    guarded("提交單", submission_block, asc, app)
    guarded("豆鍵（範本，只讀）", sister_block, asc)
    say("\n## API 讀不到、要在網頁看的\n")
    say("- App 隱私標籤（資料收集問卷）、付費合約與銀行稅務：App Store Connect API 沒有這兩項")
    OUT.write_text("\n".join(lines) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
