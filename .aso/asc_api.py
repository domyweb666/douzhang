# App Store Connect API 的共用小工具：金鑰、呼叫、分頁、上傳檔案、讀 asc-fields.json。
# 給 asc_status / asc_push / asc_screenshots / asc_release 用，在 GitHub Actions 跑（金鑰在 repo secrets）。
# 搬自豆鍵（E:\豆鍵\.aso）的四支腳本，改成番茄小丸子第一版要用的。
#
# repo 是公開的，Actions 的 log 誰都看得到：這裡和各腳本都不准印審查聯絡人、email、電話、金鑰、token、
# Apple 給的上傳網址。送出內容含聯絡資料的呼叫一律 quiet=True（出錯只印錯誤代碼，不印 Apple 回的全文）。
import hashlib
import json
import os
import re
import struct
import sys
import textwrap
import time
from pathlib import Path

sys.stdout.reconfigure(encoding="utf-8")
HERE = Path(__file__).parent
API = "https://api.appstoreconnect.apple.com"
BUNDLE_ID = "org.domyweb.douzhang"
IAP_PRODUCT_ID = "org.domyweb.douzhang.full"
# 審查聯絡人、版權寫法照豆鍵 app 後台現在的
SISTER_BUNDLE_ID = "org.domyweb.bigkeyboard"
FIELDS_FILE = HERE / "asc-fields.json"

EDITABLE = {"PREPARE_FOR_SUBMISSION", "DEVELOPER_REJECTED", "REJECTED", "METADATA_REJECTED", "INVALID_BINARY"}
LIVE = {"READY_FOR_SALE", "READY_FOR_DISTRIBUTION", "REPLACED_WITH_NEW_VERSION", "REMOVED_FROM_SALE"}
INFO_LIVE = {"READY_FOR_DISTRIBUTION", "READY_FOR_SALE", "REPLACED_WITH_NEW_INFO"}

# 欄位上限（字元數）。審查備註的上限是 4000 bytes，另外算
LIMITS = {"name": 30, "subtitle": 30, "keywords": 100, "description": 4000, "promotionalText": 170,
          "whatsNew": 4000}
IAP_LIMITS = {"name": 30, "description": 45}
NOTES_MAX_BYTES = 4000
# 上架後會不見或後台不收的字（豆鍵 1.0、1.1 撞過）
BOPOMOFO = re.compile(r"[㄀-ㄯㆠ-ㆿˇˋˊ˙]")
REJECTED_SYMBOLS = ("▌", "⌄")
# 年齡分級問卷：字串欄位只收這三個值（INFREQUENT_OR_MILD、FREQUENT_OR_INTENSE 已停用）
AGE_LEVELS = {"NONE", "INFREQUENT", "FREQUENT"}
AGE_STRING_KEYS = ("alcoholTobaccoOrDrugUseOrReferences", "contests", "gamblingSimulated", "gunsOrOtherWeapons",
                   "medicalOrTreatmentInformation", "profanityOrCrudeHumor", "sexualContentGraphicAndNudity",
                   "sexualContentOrNudity", "horrorOrFearThemes", "matureOrSuggestiveThemes",
                   "violenceCartoonOrFantasy", "violenceRealisticProlongedGraphicOrSadistic", "violenceRealistic")
AGE_BOOL_KEYS = ("advertising", "gambling", "healthOrWellnessTopics", "lootBox", "messagingAndChat",
                 "parentalControls", "ageAssurance", "socialMedia", "socialMediaAgeRestricted", "sharedLocation",
                 "datingAndRelationships", "unrestrictedWebAccess", "userGeneratedContent")
AGE_OTHER_KEYS = ("kidsAgeBand", "ageRatingOverride", "ageRatingOverrideV2", "koreaAgeRatingOverride",
                  "gracRatingClassificationNumber", "developerAgeRatingInfoUrl")
# 截圖組類型 → .aso/截圖/out 底下的資料夾、Apple 收的直式尺寸
SCREENSHOT_TYPES = {
    "APP_IPHONE_67": ("6.9", {(1320, 2868), (1290, 2796)}),
    "APP_IPHONE_65": ("6.5", {(1284, 2778), (1242, 2688)}),
    "APP_IPHONE_61": ("6.3", {(1206, 2622), (1179, 2556)}),
}
# 審查聯絡人：只搬這四欄，值不印
CONTACT_KEYS = ("contactFirstName", "contactLastName", "contactPhone", "contactEmail")


def pem(raw):
    """secret 貼進 GitHub 換行常被吃掉變成一行，重排成標準 PEM（每行 64 字）；本來就多行的照樣能用"""
    raw = raw.replace("\\n", "\n")
    body = re.sub(r"-----(BEGIN|END) PRIVATE KEY-----", "", raw)
    body = re.sub(r"[^A-Za-z0-9+/=]", "", body)
    return "\n".join(["-----BEGIN PRIVATE KEY-----", *textwrap.wrap(body, 64), "-----END PRIVATE KEY-----"]) + "\n"


class ASCError(Exception):
    def __init__(self, status, codes):
        super().__init__(f"{status} {codes}")
        self.status = status
        self.codes = codes


def error_codes(res):
    try:
        return [f"{e.get('code')}: {e.get('title')}" for e in res.json().get("errors", [])]
    except ValueError:
        return []


class ASC:
    def __init__(self):
        import requests
        self.r = requests
        self.key = pem(os.environ["ASC_PRIVATE_KEY"])
        self.minted = 0
        self.token = None

    def headers(self):
        import jwt
        now = int(time.time())
        # token 最多活 20 分鐘；等截圖處理會跑很久，過 15 分鐘就換一張
        if now - self.minted > 900:
            self.token = jwt.encode(
                {"iss": os.environ["ASC_ISSUER_ID"], "iat": now, "exp": now + 1200, "aud": "appstoreconnect-v1"},
                self.key, algorithm="ES256", headers={"kid": os.environ["ASC_KEY_ID"], "typ": "JWT"})
            self.minted = now
        return {"Authorization": f"Bearer {self.token}", "Content-Type": "application/json"}

    def call(self, method, path, body=None, quiet=False, allow=()):
        """path 以 /v1 或 /v2 開頭。出錯丟 ASCError；allow 裡的狀態碼不算錯，回 None。
        quiet=True：出錯只印錯誤代碼（送出的內容有聯絡資料時用）"""
        for attempt in range(3):
            res = self.r.request(method, API + path, headers=self.headers(), json=body, timeout=90)
            # Apple 偶爾回 5xx 或限流，等一下再試；其他錯誤不重試
            if res.status_code in (429, 500, 502, 503, 504) and attempt < 2:
                time.sleep(5 * (attempt + 1))
                continue
            break
        if res.status_code in allow:
            return None
        if res.status_code >= 400:
            codes = error_codes(res)
            print(f"!! {method} {path.split('?')[0]} → {res.status_code} {codes}")
            if not quiet:
                print(res.text[:1500])
            raise ASCError(res.status_code, codes)
        return res.json() if res.text else {}

    def get(self, path, allow=(404,)):
        """讀一筆關聯（例如 /v1/appInfos/{id}/primaryCategory）。沒有就回 None"""
        res = self.call("GET", path, allow=allow)
        return (res or {}).get("data")

    def get_all(self, path, limit=200):
        """跟著 links.next 把每一頁讀完。回 (data, included)"""
        url = path if "limit=" in path else f"{path}{'&' if '?' in path else '?'}limit={limit}"
        out, included = [], []
        while url:
            res = self.call("GET", url)
            out += res.get("data") or []
            included += res.get("included") or []
            nxt = (res.get("links") or {}).get("next")
            url = nxt.replace(API, "") if nxt else None
        return out, included

    def upload(self, kind, rel, path, quiet=False):
        """先跟 Apple 要位置，照它給的分段 PUT 上去，再標成已上傳。回新資源的 id。上傳網址不印"""
        data = path.read_bytes()
        res = self.call("POST", f"/v1/{kind}", {"data": {
            "type": kind, "attributes": {"fileName": path.name, "fileSize": len(data)},
            "relationships": rel}}, quiet=quiet)["data"]
        for op in res["attributes"]["uploadOperations"]:
            chunk = data[op["offset"]:op["offset"] + op["length"]]
            hdr = {h["name"]: h["value"] for h in op.get("requestHeaders", [])}
            up = self.r.request(op["method"], op["url"], headers=hdr, data=chunk, timeout=600)
            if up.status_code >= 400:
                raise ASCError(up.status_code, [f"上傳 {path.name} 第 {op['offset']} byte 起那段失敗"])
        self.call("PATCH", f"/v1/{kind}/{res['id']}", {"data": {
            "type": kind, "id": res["id"],
            "attributes": {"uploaded": True, "sourceFileChecksum": hashlib.md5(data).hexdigest()}}}, quiet=quiet)
        return res["id"]

    def wait_assets(self, kind, ids, minutes=10):
        """等 Apple 處理完上傳的檔（COMPLETE）。有一個 FAILED 就回 False"""
        states = {}
        for _ in range(minutes * 12):
            for i in ids:
                a = self.call("GET", f"/v1/{kind}/{i}")["data"]["attributes"]
                st = a.get("assetDeliveryState") or {}
                states[i] = st.get("state")
                if st.get("state") == "FAILED":
                    print(f"!! Apple 處理失敗：{a.get('fileName')} {st.get('errors')}")
                    return False
            if all(s == "COMPLETE" for s in states.values()):
                return True
            time.sleep(5)
        print(f"!! 等了 {minutes} 分鐘還沒處理完：{sorted(set(states.values()), key=str)}")
        return False


def vstate(v):
    a = v["attributes"]
    return a.get("appVersionState") or a.get("appStoreState")


def info_state(i):
    a = i["attributes"]
    return a.get("state") or a.get("appStoreState")


def find_app(asc, bundle=BUNDLE_ID):
    apps = asc.call("GET", f"/v1/apps?filter[bundleId]={bundle}")["data"]
    exact = [a for a in apps if a["attributes"].get("bundleId") == bundle]
    if not exact:
        raise SystemExit(f"App Store Connect 沒有 {bundle} 這個 app。停。")
    return exact[0]


def versions(asc, app_id):
    vs, _ = asc.get_all(f"/v1/apps/{app_id}/appStoreVersions?filter[platform]=IOS", limit=50)
    return sorted(vs, key=lambda v: v["attributes"].get("createdDate") or "", reverse=True)


def editable_version(asc, app_id, version_string):
    """找可以改的那個版本。第一版：建 app 時 Apple 自動建的草稿版號跟 build 不同（例如 1.0）就改成 version_string"""
    vs = versions(asc, app_id)
    for v in vs:
        print(f"  版本 {v['attributes']['versionString']}：{vstate(v)}")
    mine = [v for v in vs if v["attributes"]["versionString"] == version_string]
    if mine:
        if vstate(mine[0]) not in EDITABLE:
            raise SystemExit(f"{version_string} 現在是 {vstate(mine[0])}，不能改。停。")
        return mine[0]
    editing = [v for v in vs if vstate(v) in EDITABLE]
    live = [v for v in vs if vstate(v) in LIVE]
    if len(editing) == 1 and not live:
        old = editing[0]
        print(f"  還沒上架過，草稿 {old['attributes']['versionString']} 改名成 {version_string}（要跟 build 的版號一樣）")
        return asc.call("PATCH", f"/v1/appStoreVersions/{old['id']}", {"data": {
            "type": "appStoreVersions", "id": old["id"], "attributes": {"versionString": version_string}}})["data"]
    if editing:
        raise SystemExit(f"後台已經有準備中的版本 {editing[0]['attributes']['versionString']}，不是 {version_string}。停，請多米確認。")
    print(f"  後台沒有 {version_string}，建一個草稿")
    return asc.call("POST", "/v1/appStoreVersions", {"data": {
        "type": "appStoreVersions", "attributes": {"platform": "IOS", "versionString": version_string},
        "relationships": {"app": {"data": {"type": "apps", "id": app_id}}}}})["data"]


def editable_app_info(asc, app_id):
    infos, _ = asc.get_all(f"/v1/apps/{app_id}/appInfos")
    cands = [i for i in infos if info_state(i) not in INFO_LIVE]
    if not cands:
        raise SystemExit("找不到可以編輯的 App 資訊（名稱、副標、類別、年齡分級放在這裡）。停。")
    return cands[0]


def find_iap(asc, app_id, product_id=IAP_PRODUCT_ID):
    iaps, _ = asc.get_all(f"/v1/apps/{app_id}/inAppPurchasesV2")
    mine = [x for x in iaps if x["attributes"].get("productId") == product_id]
    return mine[0] if mine else None


def iap_versions(asc, iap_id):
    """App Store Connect API 4.4.1 起，內購的顯示名稱、說明掛在「內購版本」底下。舊帳號讀不到就回 None"""
    res = asc.call("GET", f"/v2/inAppPurchases/{iap_id}/versions", allow=(404, 403))
    if res is None:
        return None
    return res.get("data") or []


def iap_localizations(asc, iap_id):
    """回 (語系表, 寫法)。寫法 'v2'＝掛在可編輯的內購版本底下；'v1'＝舊的直接掛在內購底下"""
    vers = iap_versions(asc, iap_id)
    if vers:
        editable = [v for v in vers if (v["attributes"].get("state") or "") in
                    {"PREPARE_FOR_SUBMISSION", "READY_TO_SUBMIT", "READY_FOR_REVIEW", "DEVELOPER_ACTION_NEEDED",
                     "REJECTED", "MISSING_METADATA"}]
        pick = (editable or vers)[0]
        locs = asc.call("GET", f"/v1/inAppPurchaseVersions/{pick['id']}/localizations")["data"]
        return {x["attributes"]["locale"]: x for x in locs}, ("v2", pick)
    locs = asc.call("GET", f"/v2/inAppPurchases/{iap_id}/inAppPurchaseLocalizations")["data"]
    return {x["attributes"]["locale"]: x for x in locs}, ("v1", None)


def image_size(data):
    """不靠 PIL 讀 PNG、JPEG 的寬高"""
    if data[:8] == b"\x89PNG\r\n\x1a\n":
        return struct.unpack(">II", data[16:24])
    if data[:2] == b"\xff\xd8":
        i = 2
        while i < len(data) - 9:
            if data[i] != 0xFF:
                i += 1
                continue
            marker = data[i + 1]
            if 0xC0 <= marker <= 0xCF and marker not in (0xC4, 0xC8, 0xCC):
                h, w = struct.unpack(">HH", data[i + 5:i + 9])
                return w, h
            i += 2 + struct.unpack(">H", data[i + 2:i + 4])[0]
    return None


def load_fields():
    if not FIELDS_FILE.exists():
        raise SystemExit(f"找不到 {FIELDS_FILE.name}。先從 04、05 定稿整理出這份再跑。")
    return json.loads(FIELDS_FILE.read_text(encoding="utf-8"))


def problems(f):
    """寫進後台前的檢查：字數、會被吃掉的符號、網址、年齡分級的值、審查備註大小。回問題清單"""
    bad = []
    locales = f.get("locales") or {}
    if "zh-Hant" not in locales:
        bad.append("缺 zh-Hant 語系")
    # partial：只放一部分欄位（例如先寫設定、文案之後補），不檢查缺欄位
    for loc, fields in locales.items():
        for key in ("name", "subtitle", "keywords", "description", "promotionalText", "supportUrl",
                    "privacyPolicyUrl"):
            if not f.get("partial") and not (fields.get(key) or "").strip():
                bad.append(f"{loc} 缺 {key}")
        for key, limit in LIMITS.items():
            text = fields.get(key) or ""
            if len(text) > limit:
                bad.append(f"{loc} {key} {len(text)}/{limit} 超過")
        for key in ("description", "promotionalText", "whatsNew", "name", "subtitle", "keywords"):
            text = fields.get(key) or ""
            if BOPOMOFO.search(text):
                bad.append(f"{loc} {key} 有注音或聲調符號（上架後會不見）")
            for sym in REJECTED_SYMBOLS:
                if sym in text:
                    bad.append(f"{loc} {key} 有後台不收的「{sym}」")
        for key in ("supportUrl", "marketingUrl", "privacyPolicyUrl"):
            url = fields.get(key)
            if url and not url.startswith("https://"):
                bad.append(f"{loc} {key} 不是 https 網址")
        words = [w for w in (fields.get("keywords") or "").split(",") if fields.get("keywords")]
        if any(w != w.strip() for w in words):
            bad.append(f"{loc} 關鍵字逗號旁有空格（浪費字數）")
        if len(set(w.strip().lower() for w in words)) != len(words):
            bad.append(f"{loc} 關鍵字有重複的詞")
    age = f.get("ageRating") or {}
    for key, value in age.items():
        if key in AGE_STRING_KEYS and value not in AGE_LEVELS:
            bad.append(f"年齡分級 {key} 的值 {value} 不在 {sorted(AGE_LEVELS)}")
        elif key in AGE_BOOL_KEYS and not isinstance(value, bool):
            bad.append(f"年齡分級 {key} 要是 true／false")
        elif key not in AGE_STRING_KEYS + AGE_BOOL_KEYS + AGE_OTHER_KEYS:
            bad.append(f"年齡分級沒有 {key} 這一題")
    notes = f.get("reviewNotes") or ""
    if len(notes.encode("utf-8")) > NOTES_MAX_BYTES:
        bad.append(f"審查備註 {len(notes.encode('utf-8'))} bytes，超過 {NOTES_MAX_BYTES}")
    for loc, fields in ((f.get("iap") or {}).get("localizations") or {}).items():
        for key, limit in IAP_LIMITS.items():
            text = fields.get(key) or ""
            if not text:
                bad.append(f"內購 {loc} 缺 {key}")
            if len(text) > limit:
                bad.append(f"內購 {loc} {key} {len(text)}/{limit} 超過")
    return bad


def short(v, n=60):
    v = (v if isinstance(v, str) else json.dumps(v, ensure_ascii=False)) if v is not None else ""
    v = v.replace("\n", "⏎")
    return v if len(v) <= n else v[:n - 3] + "⋯"
