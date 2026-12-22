# 第一版送審前的最後一段：審查資訊（聯絡人、備註、示範影片附件）、選 build；加 --submit 才送審。
# 在 GitHub Actions 跑（.github/workflows/asc-release.yml）：推 asc-release 分支＝只準備不送審；推 asc-submit 分支＝送審。
# 讀 .aso/asc-fields.json 的 version、build、reviewNotes、reviewAttachment（相對 .aso/ 的路徑）。
# 審查聯絡人照豆鍵最新一版的四欄搬過來，值絕不印（repo 公開，log 誰都看得到）。
#
# 第一個內購要跟 App 版本一起送。Apple 文件（Managing In-App Purchases，2026-12 查）寫「第一個內購請在
# appstoreconnect.apple.com 跟 App 一起送，review submission API 不適用」；社群工具 asc-cli（2026-09）說 API 4.4.x
# 的 reviewSubmissionItems 可以同時放 App 版本和內購版本，但沒有實際送出的紀錄。所以 --submit 照 4.4.x 的做法試：
# 提交單先放 App 版本、再放內購版本，兩個都放進去才按送出；放內購那步被拒就停、不送，改照最後印出的網頁步驟手動送。
# 送出去收不回，只能撤回。本機只想看會做什麼：python -I .aso/asc_release.py --dry-run（不連 Apple）
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from asc_api import (ASC, ASCError, CONTACT_KEYS, HERE, IAP_PRODUCT_ID, NOTES_MAX_BYTES, SISTER_BUNDLE_ID,
                     editable_version, find_app, find_iap, iap_versions, load_fields, versions)

WEB_STEPS = """網頁手動送（Apple 文件寫的第一個內購送法）：
  1. App Store Connect › 番茄小丸子 › iOS App 1.1.0（草稿原本叫 1.0.0，12-22 起改送 1.1.0）
  2. 往下到「App 內購買項目和訂閱」→ 勾「番茄小丸子完整版」
  3. 右上「新增以供審查」→「提交至 App 審查」"""


def sister_contact(asc):
    """豆鍵最新一個有填聯絡人的版本的四欄。不印值"""
    app = find_app(asc, SISTER_BUNDLE_ID)
    for v in versions(asc, app["id"]):
        d = asc.get(f"/v1/appStoreVersions/{v['id']}/appStoreReviewDetail")
        a = (d or {}).get("attributes") or {}
        if all(a.get(k) for k in CONTACT_KEYS):
            return {k: a[k] for k in CONTACT_KEYS}
    raise SystemExit("豆鍵的每一版都沒有完整的審查聯絡人。停，請多米在網頁填。")


def review_detail(asc, ver_id, notes):
    if len(notes.encode("utf-8")) > NOTES_MAX_BYTES:
        raise SystemExit(f"審查備註 {len(notes.encode('utf-8'))} bytes，超過 {NOTES_MAX_BYTES}。停。")
    d = asc.get(f"/v1/appStoreVersions/{ver_id}/appStoreReviewDetail")
    cur = (d or {}).get("attributes") or {}
    attrs = {} if cur.get("notes") == notes else {"notes": notes}
    if not all(cur.get(k) for k in CONTACT_KEYS):
        attrs.update(sister_contact(asc))
    if cur.get("demoAccountRequired") is not False:
        attrs["demoAccountRequired"] = False
    if d and attrs:
        asc.call("PATCH", f"/v1/appStoreReviewDetails/{d['id']}", {"data": {
            "type": "appStoreReviewDetails", "id": d["id"], "attributes": attrs}}, quiet=True)
    elif not d:
        d = asc.call("POST", "/v1/appStoreReviewDetails", {"data": {
            "type": "appStoreReviewDetails", "attributes": attrs,
            "relationships": {"appStoreVersion": {"data": {"type": "appStoreVersions", "id": ver_id}}}}}, quiet=True)["data"]
    print(f"  審查資訊：{'寫入 ' + '、'.join('聯絡人' if k in CONTACT_KEYS else k for k in attrs) if attrs else '已經一樣'}")
    return d["id"]


def attachment(asc, detail_id, rel_path):
    if not rel_path:
        print("  審查附件：asc-fields.json 沒寫 reviewAttachment，不動")
        return
    path = HERE / rel_path
    if not path.exists():
        raise SystemExit(f"找不到審查附件 {rel_path}。停。")
    have = asc.call("GET", f"/v1/appStoreReviewDetails/{detail_id}/appStoreReviewAttachments")["data"]
    same = [x for x in have if x["attributes"].get("fileName") == path.name]
    if same and same[0]["attributes"].get("fileSize") == path.stat().st_size:
        print(f"  審查附件：已經有 {path.name}")
        return
    for x in same:  # 同名但大小不同＝影片重錄過，換掉舊的那份
        asc.call("DELETE", f"/v1/appStoreReviewAttachments/{x['id']}")
    others = [x["attributes"].get("fileName") for x in have if x not in same]
    rel = {"appStoreReviewDetail": {"data": {"type": "appStoreReviewDetails", "id": detail_id}}}
    new = asc.upload("appStoreReviewAttachments", rel, path)
    if not asc.wait_assets("appStoreReviewAttachments", [new], minutes=15):
        raise SystemExit("審查附件 Apple 沒處理成功。停。")
    print(f"  審查附件：傳好 {path.name}（{path.stat().st_size // 1024} KB）；其他附件沒動：{others or '無'}")


def pick_build(asc, app_id, ver, version, number):
    if not number:
        print("  build：asc-fields.json 沒寫 build，不選")
        return None
    found = asc.call("GET", f"/v1/builds?filter[app]={app_id}&filter[version]={number}"
                            f"&filter[preReleaseVersion.version]={version}&limit=5")["data"]
    if not found:
        raise SystemExit(f"找不到 {version} 的 build {number}。停。")
    b = found[0]
    a = b["attributes"]
    if a.get("processingState") != "VALID" or a.get("expired"):
        raise SystemExit(f"build {number} 是 {a.get('processingState')}、過期 {a.get('expired')}，不能選。停。")
    cur = asc.get(f"/v1/appStoreVersions/{ver['id']}/build")
    if cur and cur["id"] == b["id"]:
        print(f"  build：已經是 {number}")
    else:
        asc.call("PATCH", f"/v1/appStoreVersions/{ver['id']}/relationships/build", {"data": {"type": "builds", "id": b["id"]}})
        print(f"  build：選 {number}")
    return b


def submit(asc, app_id, ver_id, product_id):
    iap = find_iap(asc, app_id, product_id)
    vers = iap_versions(asc, iap["id"]) if iap else None
    ready = [v for v in (vers or []) if v["attributes"].get("state") in ("PREPARE_FOR_SUBMISSION", "READY_TO_SUBMIT", "READY_FOR_REVIEW")]
    if not ready:
        raise SystemExit(f"內購沒有可以送的版本（{[v['attributes'].get('state') for v in vers or []]}）。不送。\n{WEB_STEPS}")
    opened = asc.call("GET", f"/v1/reviewSubmissions?filter[app]={app_id}&filter[platform]=IOS"
                             "&filter[state]=READY_FOR_REVIEW")["data"]
    sid = opened[0]["id"] if opened else asc.call("POST", "/v1/reviewSubmissions", {"data": {
        "type": "reviewSubmissions", "attributes": {"platform": "IOS"},
        "relationships": {"app": {"data": {"type": "apps", "id": app_id}}}}})["data"]["id"]
    items = asc.call("GET", f"/v1/reviewSubmissions/{sid}/items?include=appStoreVersion,inAppPurchaseVersion")["data"]
    kinds = {k for x in items for k, v in (x.get("relationships") or {}).items() if (v.get("data") or {}).get("id")}
    for key, rtype, rid in (("appStoreVersion", "appStoreVersions", ver_id),
                            ("inAppPurchaseVersion", "inAppPurchaseVersions", ready[0]["id"])):
        if key in kinds:
            continue
        try:
            asc.call("POST", "/v1/reviewSubmissionItems", {"data": {"type": "reviewSubmissionItems", "relationships": {
                "reviewSubmission": {"data": {"type": "reviewSubmissions", "id": sid}},
                key: {"data": {"type": rtype, "id": rid}}}}})
        except ASCError:
            raise SystemExit(f"提交單放不進 {key}，沒送出（提交單留著，下次沿用）。\n{WEB_STEPS}")
    asc.call("PATCH", f"/v1/reviewSubmissions/{sid}", {"data": {
        "type": "reviewSubmissions", "id": sid, "attributes": {"submitted": True}}})
    state = asc.call("GET", f"/v1/reviewSubmissions/{sid}")["data"]["attributes"].get("state")
    print(f"\n已提交審查（App 版本＋內購），提交單狀態：{state}")


def main():
    f = load_fields()
    notes = f.get("reviewNotes") or ""
    if "--dry-run" in sys.argv:
        print(f"版本 {f['version']}｜build {f.get('build')}｜附件 {f.get('reviewAttachment')}")
        print(f"審查備註 {len(notes.encode('utf-8'))} bytes：\n{notes}")
        return
    asc = ASC()
    app = find_app(asc)
    ver = editable_version(asc, app["id"], f["version"])
    detail_id = review_detail(asc, ver["id"], notes)
    attachment(asc, detail_id, f.get("reviewAttachment"))
    build = pick_build(asc, app["id"], ver, f["version"], f.get("build"))
    d = asc.get(f"/v1/appStoreVersions/{ver['id']}/appStoreReviewDetail")["attributes"]
    ok = d.get("notes") == notes and all(d.get(k) for k in CONTACT_KEYS)
    print(f"  {'OK ' if ok else '不符'} 讀回：備註一字不差、聯絡人齊全")
    if not ok:
        raise SystemExit("讀回對不上。停。")
    if "--submit" not in sys.argv:
        print(f"\n{f['version']} 送審前的資料準備好了。沒送審。\n{WEB_STEPS}")
        return
    if not build:
        raise SystemExit("沒選 build，不能送。停。")
    submit(asc, app["id"], ver["id"], (f.get("iap") or {}).get("productId") or IAP_PRODUCT_ID)


if __name__ == "__main__":
    try:
        main()
    except ASCError as e:
        raise SystemExit(f"Apple 回錯誤，停：{e}")
