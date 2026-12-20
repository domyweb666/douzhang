import Foundation
import Observation
import os

/// 跳出來的「有新版本」提示。
struct UpdateOffer: Equatable, Identifiable {
    var version: String
    var storeURL: URL

    var id: String {
        version
    }
}

/// 更新後第一次打開看到的「新功能」頁。
struct WhatsNewPage: Equatable, Identifiable {
    var version: String
    var lines: [String]

    var id: String {
        version
    }
}

/// 更新提示的總管：啟動時叫一次 launch，之後畫面看 offer 與 whatsNew 兩個值決定要不要顯示。
/// 規矩：每天最多查一次（成功失敗都算）、同一版只提示一次、查不到就安靜、
/// 全新安裝不顯示新功能頁、開關關掉完全不連網。
@MainActor
@Observable
final class UpdateNoticeCenter {
    typealias Lookup = (_ bundleId: String, _ country: String) async -> UpdateFound?

    let config: UpdateNoticeConfig
    var text = UpdateNoticeText()

    /// 外面說「現在不要打擾」（計時中、鈴響）：兩種畫面都先收著，放開了才顯示
    var isHeld = false

    private(set) var isEnabled: Bool
    private var pendingOffer: UpdateOffer?
    private var pendingWhatsNew: WhatsNewPage?
    private var launched = false

    private let store: UpdateNoticeStore
    private let lookup: Lookup
    private let version: String
    private let now: () -> Date

    private static let log = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "UpdateNotice",
        category: "update"
    )

    init(
        config: UpdateNoticeConfig,
        defaults: UserDefaults = .standard,
        version: String = UpdateNoticeConfig.runningVersion,
        now: @escaping () -> Date = { Date() },
        lookup: @escaping Lookup = UpdateLookup.fetch
    ) {
        self.config = config
        self.version = version
        self.now = now
        self.lookup = lookup
        let store = UpdateNoticeStore(defaults: defaults, prefix: config.keyPrefix)
        self.store = store
        isEnabled = store.isEnabled
    }

    /// 現在該顯示的「有新版本」提示；被按住或沒有就是 nil
    var offer: UpdateOffer? {
        isHeld ? nil : pendingOffer
    }

    /// 現在該顯示的「新功能」頁；被按住或沒有就是 nil
    var whatsNew: WhatsNewPage? {
        isHeld ? nil : pendingWhatsNew
    }

    // MARK: 啟動

    /// app 啟動、資料讀好之後叫一次。hasExistingData＝這個人本來就有資料：
    /// 第一次裝到有這個模組的版本時沒有「上次開啟的版本」，靠這個分辨舊使用者與全新安裝。
    func launch(hasExistingData: Bool) async {
        guard !launched else { return }
        launched = true
        checkWhatsNew(hasExistingData: hasExistingData)
        await checkStore()
    }

    /// 比「上次開啟時的版本」和現在這一版：現在比較新、新功能檔又有這一版的字，才顯示一次。
    /// 不管顯示不顯示，都把現在這一版記成「上次開啟時的版本」。
    private func checkWhatsNew(hasExistingData: Bool) {
        let last = store.lastOpenedVersion
        store.lastOpenedVersion = version
        let updated: Bool = if let last {
            VersionCompare.isNewer(version, than: last)
        } else {
            hasExistingData
        }
        guard updated else { return }
        let lines = WhatsNewNotes.lines(for: version)
        guard !lines.isEmpty else { return }
        pendingWhatsNew = WhatsNewPage(version: version, lines: lines)
    }

    /// 查 App Store 最新版本。開關關著、今天查過了，就不連網。
    private func checkStore() async {
        guard isEnabled else {
            Self.log.info("skip lookup: turned off")
            return
        }
        let today = UpdateNoticeStore.day(now())
        guard store.lastCheckDay != today else {
            Self.log.info("skip lookup: already checked today")
            return
        }
        store.lastCheckDay = today
        guard let found = await lookup(config.bundleId, config.country) else {
            Self.log.info("lookup: nothing to show")
            return
        }
        Self.log.info("lookup: store has \(found.version, privacy: .public)")
        guard isEnabled, VersionCompare.isNewer(found.version, than: version) else { return }
        // 這一版提示過了（按了更新或關掉都算）就不再跳；有更新的版本才再跳
        let prompted = store.promptedVersion
        if let prompted, !VersionCompare.isNewer(found.version, than: prompted) {
            return
        }
        pendingOffer = UpdateOffer(version: found.version, storeURL: found.storeURL)
    }

    // MARK: 畫面回報

    /// 提示真的出現在畫面上了：這一版記成提示過
    func offerShown() {
        guard let pendingOffer else { return }
        store.promptedVersion = pendingOffer.version
    }

    /// 按了「前往 App Store」「之後再說」或右上的關閉
    func closeOffer() {
        pendingOffer = nil
    }

    /// 新功能頁看完了
    func closeWhatsNew() {
        pendingWhatsNew = nil
    }

    /// 設定頁「產品更新」開關。關掉：不查詢、不跳「有新版本」；新功能頁不受影響（它不連網）
    func setEnabled(_ isOn: Bool) {
        isEnabled = isOn
        store.isEnabled = isOn
        if !isOn {
            pendingOffer = nil
        }
    }

    // MARK: 測試開關（只在 Debug 與 TestFlight 版的畫面上有鈕）

    /// 模擬有新版本：假裝 App Store 比現在高一版，不管每天一次與同版只提示一次，立刻顯示。
    /// 按鈕要開的頁面先查真的；查不到（還沒上架、沒網路）就開 App Store 的搜尋結果。
    func simulateOffer() async {
        let found = await lookup(config.bundleId, config.country)
        let fallback = UpdateLookup.searchURL(appName: config.appName, country: config.country)
        guard let link = found?.storeURL ?? fallback else { return }
        isHeld = false
        pendingOffer = UpdateOffer(version: VersionCompare.bumped(version), storeURL: link)
    }

    /// 模擬剛更新完：立刻顯示新功能頁；新功能檔沒寫這一版就用示範文字
    func simulateUpdated() {
        let lines = WhatsNewNotes.lines(for: version)
        isHeld = false
        pendingWhatsNew = WhatsNewPage(
            version: version,
            lines: lines.isEmpty ? text.sampleNotes : lines
        )
    }

    /// 清除更新提示紀錄：下次啟動像第一次一樣重新判斷
    func clearRecords() {
        store.clearRecords()
        pendingOffer = nil
        pendingWhatsNew = nil
        launched = false
    }
}
