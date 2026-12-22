@testable import Douzhang
import XCTest

/// 更新提示模組：版本號怎麼比、App Store 的回應怎麼看、什麼時候查、什麼時候顯示。
/// 不連網：查詢換成假的，紀錄寫在每條測試自己的 UserDefaults。
@MainActor
final class UpdateNoticeTests: XCTestCase {
    private let config = UpdateNoticeConfig(
        bundleId: "org.example.app",
        country: "tw",
        keyPrefix: "test",
        appName: "測試"
    )
    private var suite = ""
    private var defaults = UserDefaults.standard
    private var lookups = 0
    private var today = Date(timeIntervalSince1970: 1_800_000_000)

    override func setUp() async throws {
        suite = "UpdateNoticeTests.\(UUID().uuidString)"
        defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        lookups = 0
    }

    override func tearDown() async throws {
        defaults.removePersistentDomain(forName: suite)
    }

    /// 現在跑 running 這一版、App Store 上是 storeVersion（nil＝查不到）的總管。
    private func center(running: String, store storeVersion: String?) -> UpdateNoticeCenter {
        UpdateNoticeCenter(
            config: config,
            defaults: defaults,
            version: running,
            now: { self.today },
            lookup: { _, _ in
                self.lookups += 1
                guard let storeVersion, let link = URL(string: "https://apps.apple.com/tw/app/id1")
                else { return nil }
                return UpdateFound(version: storeVersion, storeURL: link)
            }
        )
    }

    // MARK: 版本號

    func test版本號逐段比數字() {
        XCTAssertTrue(VersionCompare.isNewer("1.10", than: "1.9"))
        XCTAssertTrue(VersionCompare.isNewer("1.2.1", than: "1.2"))
        XCTAssertTrue(VersionCompare.isNewer("2.0", than: "1.99"))
        XCTAssertFalse(VersionCompare.isNewer("1.9", than: "1.10"))
        XCTAssertFalse(VersionCompare.isNewer("1.2", than: "1.2.0"))
    }

    func test缺的段當零所以一點二等於一點二點零() {
        XCTAssertEqual(VersionCompare.order("1.2", "1.2.0"), .orderedSame)
        XCTAssertTrue(VersionCompare.isSame("1.2", "1.2.0"))
        XCTAssertFalse(VersionCompare.isSame("1.2", "1.2.1"))
    }

    func test有一段不是數字就比不了也不算新() {
        XCTAssertNil(VersionCompare.order("1.2b", "1.2"))
        XCTAssertNil(VersionCompare.order("", "1.0"))
        XCTAssertNil(VersionCompare.order("1..2", "1.0"))
        XCTAssertFalse(VersionCompare.isNewer("2.0-beta", than: "1.0"))
        XCTAssertFalse(VersionCompare.isNewer("2.0", than: "abc"))
    }

    func test高一版是最後一段加一() {
        XCTAssertEqual(VersionCompare.bumped("1.0.0"), "1.0.1")
        XCTAssertEqual(VersionCompare.bumped("1.9"), "1.10")
    }

    // MARK: App Store 的回應

    func test回應用第一筆的版本與頁面() throws {
        let json = """
        {"resultCount":1,"results":[{"version":"1.3.0","trackId":42,
        "trackViewUrl":"https://apps.apple.com/tw/app/x/id42?uo=4"}]}
        """
        let found = try XCTUnwrap(UpdateLookup.parse(Data(json.utf8), country: "tw"))
        XCTAssertEqual(found.version, "1.3.0")
        XCTAssertEqual(found.storeURL.absoluteString, "https://apps.apple.com/tw/app/x/id42?uo=4")
    }

    func test沒有頁面網址就用編號組一個() throws {
        let json = #"{"resultCount":1,"results":[{"version":"1.3.0","trackId":42}]}"#
        let found = try XCTUnwrap(UpdateLookup.parse(Data(json.utf8), country: "tw"))
        XCTAssertEqual(found.storeURL.absoluteString, "https://apps.apple.com/tw/app/id42")
    }

    func test還沒上架或回應看不懂就當沒有() {
        let empty = #"{"resultCount":0,"results":[]}"#
        XCTAssertNil(UpdateLookup.parse(Data(empty.utf8), country: "tw"))
        XCTAssertNil(UpdateLookup.parse(Data("<html>".utf8), country: "tw"))
        let noVersion = #"{"resultCount":1,"results":[{"trackId":42}]}"#
        XCTAssertNil(UpdateLookup.parse(Data(noVersion.utf8), country: "tw"))
    }

    func test查詢網址帶套件編號與國家() {
        let link = UpdateLookup.url(bundleId: "org.domyweb.douzhang", country: "tw")
        XCTAssertEqual(
            link?.absoluteString,
            "https://itunes.apple.com/lookup?bundleId=org.domyweb.douzhang&country=tw"
        )
    }

    // MARK: 有新版本的提示

    func test商店比較新就提示一樣或比較舊不提示() async {
        let newer = center(running: "1.9", store: "1.10")
        await newer.launch(hasExistingData: false)
        XCTAssertEqual(newer.offer?.version, "1.10")

        defaults.removePersistentDomain(forName: suite)
        let same = center(running: "1.2.0", store: "1.2")
        await same.launch(hasExistingData: false)
        XCTAssertNil(same.offer)
    }

    func test同一天只查一次隔天才再查() async {
        await center(running: "1.0", store: nil).launch(hasExistingData: false)
        await center(running: "1.0", store: nil).launch(hasExistingData: false)
        XCTAssertEqual(lookups, 1)
        today = today.addingTimeInterval(24 * 60 * 60)
        await center(running: "1.0", store: nil).launch(hasExistingData: false)
        XCTAssertEqual(lookups, 2)
    }

    func test同一版看過就不再跳有更新的才再跳() async {
        let first = center(running: "1.0", store: "1.1")
        await first.launch(hasExistingData: false)
        first.offerShown()
        first.closeOffer()
        XCTAssertNil(first.offer)

        today = today.addingTimeInterval(24 * 60 * 60)
        let again = center(running: "1.0", store: "1.1")
        await again.launch(hasExistingData: false)
        XCTAssertNil(again.offer)

        today = today.addingTimeInterval(24 * 60 * 60)
        let later = center(running: "1.0", store: "1.2")
        await later.launch(hasExistingData: false)
        XCTAssertEqual(later.offer?.version, "1.2")
    }

    func test開關關掉就不查也不提示() async {
        let off = center(running: "1.0", store: "2.0")
        off.setEnabled(false)
        await off.launch(hasExistingData: false)
        XCTAssertEqual(lookups, 0)
        XCTAssertNil(off.offer)
        // 開關記在手機上：下次啟動還是關著
        XCTAssertFalse(center(running: "1.0", store: "2.0").isEnabled)
    }

    func test計時中先收著放開才顯示() async {
        let held = center(running: "1.0", store: "1.1")
        held.isHeld = true
        await held.launch(hasExistingData: false)
        XCTAssertNil(held.offer)
        held.isHeld = false
        XCTAssertEqual(held.offer?.version, "1.1")
    }

    func test模擬有新版本不管每天一次與看過沒() async {
        let demo = center(running: "1.0.0", store: nil)
        await demo.launch(hasExistingData: false)
        await demo.simulateOffer()
        XCTAssertEqual(demo.offer?.version, "1.0.1")
        demo.closeOffer()
        await demo.simulateOffer()
        XCTAssertEqual(demo.offer?.version, "1.0.1")
    }

    // MARK: 新功能頁

    func test全新安裝不顯示只記下這一版() async {
        let fresh = center(running: "1.1.0", store: nil)
        await fresh.launch(hasExistingData: false)
        XCTAssertNil(fresh.whatsNew)
        let store = UpdateNoticeStore(defaults: defaults, prefix: "test")
        XCTAssertEqual(store.lastOpenedVersion, "1.1.0")
    }

    func test新功能檔沒寫這一版就不顯示() async {
        let store = UpdateNoticeStore(defaults: defaults, prefix: "test")
        store.lastOpenedVersion = "0.9"
        let updated = center(running: "0.0.1", store: nil)
        await updated.launch(hasExistingData: true)
        XCTAssertNil(updated.whatsNew)
    }

    func test新功能的字依版本號拿空白的不算() {
        let notes = ["1.1.0": ["第一條", "  ", "第二條"], "1.2": []]
        XCTAssertEqual(WhatsNewNotes.lines(for: "1.1", in: notes), ["第一條", "第二條"])
        XCTAssertEqual(WhatsNewNotes.lines(for: "1.2.0", in: notes), [])
        XCTAssertEqual(WhatsNewNotes.lines(for: "1.3", in: notes), [])
    }

    func test模擬剛更新完沒寫就用示範文字清掉紀錄後像第一次() async {
        let demo = center(running: "0.0.1", store: nil)
        await demo.launch(hasExistingData: false)
        demo.simulateUpdated()
        XCTAssertEqual(demo.whatsNew?.lines, demo.text.sampleNotes)
        demo.closeWhatsNew()
        XCTAssertNil(demo.whatsNew)

        demo.clearRecords()
        let store = UpdateNoticeStore(defaults: defaults, prefix: "test")
        XCTAssertNil(store.lastOpenedVersion)
        XCTAssertNil(store.lastCheckDay)
    }
}

/// 「新功能」頁這一版真的會出現的字（WhatsNewNotes.byVersion）。
final class WhatsNewNotesTests: XCTestCase {
    /// 一頁最多幾條
    private let most = 4

    func test部落這一版有寫而且四條以內() {
        let lines = WhatsNewNotes.lines(for: "1.1.0")
        XCTAssertFalse(lines.isEmpty)
        XCTAssertLessThanOrEqual(lines.count, most)
        XCTAssertEqual(Set(lines).count, lines.count)
        XCTAssertEqual(WhatsNewNotes.lines(for: "1.1"), lines)
        XCTAssertEqual(WhatsNewNotes.lines(for: "1.0.0"), [])
    }

    func test字裡沒有催的也沒有不准用的詞() {
        for line in WhatsNewNotes.byVersion.values.joined() {
            for banned in ["解鎖", "開啟", "旅程", "連續", "不是", "——", "遊戲化", "快來"] {
                XCTAssertFalse(line.contains(banned), "\(line) 裡有 \(banned)")
            }
        }
    }
}
