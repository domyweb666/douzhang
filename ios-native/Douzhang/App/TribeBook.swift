import Foundation
import Observation
import os

/// 部落的小本子。物資、時代、精怪、部落史都是從番茄算的（Tribe.snapshot），這裡只記算不出來的：
/// 哪塊地蓋了什麼、投了幾份，與樹上點過哪幾顆、換過幾次物資（2026-12-24；動作在 TribeBook+Tree）。
/// 存成 Application Support 裡一個小 JSON（格式在 TribeSaved.swift），
/// 跟狀態檔是兩個檔。讀不懂就當空的，物資都還在，可以再蓋。
/// 地塊的擺法會跟著備份檔與 iCloud 同步走（2026-12-22；+Share、BackupTribe、CloudLink+Land）；
/// 看過的建議卡、神諭與開關只留在這支手機。
/// folder 傳 nil 就只放在記憶體；defaults 傳 nil 開關就不存（測試用）。
@MainActor
@Observable
final class TribeBook {
    static let fileName = "tribe.v2.json"
    static let oldFileName = "tribe.v1.json"
    static let onKey = "tribe.isOn"
    private static let log = Logger(subsystem: "org.domyweb.douzhang", category: "tribe")

    /// 清理過的地塊。畫面看到它變了就重算 snapshot
    private(set) var plots: [Int: TribePlot] = [:]
    /// 每塊地最後一次動的時刻（整毫秒）。拆掉的也留著：別台才知道是拆了，不是還沒收到
    private(set) var marks: [Int: Millis] = [:]
    /// 樹的狀態：點過的節點與換物資的紀錄。整理過的（TreeJoin.settled）
    private(set) var tree = TreeLog()
    /// 以前地圖多搬回來的物資（Trip.hauled）。小本子自己算不出來，畫面每次重算時放進來：
    /// 動工、送、點亮之前自己驗餘額要用同一個數，不然會比畫面上少
    @ObservationIgnored var hauled: [String: Int] = [:]
    /// 匯入檔帶來、等使用者按「換掉」的擺法（地塊與樹的狀態）；沒有是 nil
    var held: TribeSheet?
    /// 上一次存檔有沒有存進去。沒存進去的不傳到 iCloud
    private(set) var isSaved = true
    /// 每次存檔之後叫：同步的接頭看要不要傳
    @ObservationIgnored var onChange: (() -> Void)?
    /// 看過的建議卡
    private(set) var seenCards: Set<TribeSpiritKind> = []
    /// 看過的那一週神諭（那週週一的日期鍵）；還沒看過任何一週是空字串
    private(set) var seenOracleWeek = ""
    private var storedOn: Bool
    @ObservationIgnored private let folder: URL?
    @ObservationIgnored private let defaults: UserDefaults?

    /// 遊戲層開關，預設開。關掉後畫面上看不到任何遊戲層的東西；蓋過的照樣留著。
    var isOn: Bool {
        get {
            storedOn
        }
        set {
            storedOn = newValue
            defaults?.set(newValue, forKey: TribeBook.onKey)
        }
    }

    init(folder: URL?, defaults: UserDefaults? = .standard) {
        self.folder = folder
        self.defaults = defaults
        storedOn = defaults?.object(forKey: TribeBook.onKey) as? Bool ?? true
        let found = TribeBook.read(folder)
        apply(found.saved)
        // 從第一版升級來的當場存一份新版：之後就不再看舊檔
        if found.isUpgrade {
            save()
        }
    }

    /// 正式用的那一本：跟狀態檔同一個資料夾（截圖走查時是指定的那個資料夾）。
    static func standard() -> TribeBook {
        TribeBook(folder: LaunchOptions.dataFolder ?? URL.applicationSupportDirectory)
    }

    // MARK: 三個動作

    /// 現在這一本算出來的樣子。每個動作都先自己算一次、驗過才動，不信畫面傳進來的數字。
    /// trip 只剩沒掛的地圖在傳；掛著的畫面不傳，餘額照 hauled。
    func shot(_ state: AppState, trip: TripSnapshot? = nil, now: Millis) -> TribeSnapshot {
        Tribe.snapshot(state, plots: plots, trip: trip, tree: tree, hauled: hauled, now: now)
    }

    /// 在空地上動工。成功就存檔。
    @discardableResult
    func start(
        _ offer: TribeOffer,
        at plot: Int,
        state: AppState,
        trip: TripSnapshot? = nil,
        now: Millis
    ) -> Result<TribeDone, TribeFail> {
        let snapshot = shot(state, trip: trip, now: now)
        let result = TribeLand.start(offer, at: plot, plots: plots, snapshot: snapshot, now: now)
        return keep(result, now: now)
    }

    /// 送物資到工地。
    @discardableResult
    func give(
        at plot: Int,
        state: AppState,
        trip: TripSnapshot? = nil,
        now: Millis
    ) -> Result<TribeDone, TribeFail> {
        let snapshot = shot(state, trip: trip, now: now)
        return keep(TribeLand.give(at: plot, plots: plots, snapshot: snapshot, now: now), now: now)
    }

    /// 拆掉蓋好的、放棄在蓋的。蓋好的大房子開出的東西點過了就不能拆（.rooted），只能搬。
    @discardableResult
    func clear(
        at plot: Int,
        state: AppState,
        trip: TripSnapshot? = nil,
        now: Millis
    ) -> Result<TribeDone, TribeFail> {
        let snapshot = shot(state, trip: trip, now: now)
        return keep(TribeLand.clear(at: plot, plots: plots, snapshot: snapshot), now: now)
    }

    /// 成功才換掉地塊、記下動過的那幾塊地的時刻並存檔；失敗什麼都不動。
    /// also 是這次另外動到的地（搬家搬走的那一塊）：別台才知道那裡空了。
    func keep(
        _ result: Result<(plots: [Int: TribePlot], done: TribeDone), TribeFail>,
        also: [Int] = [],
        now: Millis
    ) -> Result<TribeDone, TribeFail> {
        switch result {
        case let .success(moved):
            plots = moved.plots
            for plot in [moved.done.plot] + also {
                marks[plot] = TribeJoin.stamp(now, after: marks[plot])
            }
            save()
            return .success(moved.done)
        case let .failure(fail):
            return .failure(fail)
        }
    }

    /// 樹的狀態換掉並存檔（點亮、換物資成功之後）。
    func keep(tree next: TreeLog) {
        tree = TreeJoin.settled(next)
        save()
    }

    // MARK: 帶出門的擺法

    /// 地塊、每塊地最後一次動的時刻、樹的狀態。
    var sheet: TribeSheet {
        TribeSheet(plots: plots, marks: marks, tree: tree)
    }

    /// 要傳到 iCloud 的那一份；上一次沒存進去就是 nil（不傳）。
    var cloudSheet: TribeSheet? {
        isSaved ? sheet : nil
    }

    /// 整份擺法換掉並存檔：同步合進來的、匯入的（TribeBook+Share）。
    func adopt(_ next: TribeSheet) {
        let tidy = TribeJoin.settled(next)
        plots = tidy.plots
        marks = tidy.marks
        tree = tidy.tree
        save()
    }

    // MARK: 看過的

    func hasSeenCard(_ kind: TribeSpiritKind) -> Bool {
        seenCards.contains(kind)
    }

    /// 建議卡打開看過了。
    func markCardSeen(_ kind: TribeSpiritKind) {
        guard seenCards.insert(kind).inserted else { return }
        save()
    }

    /// 這一週的神諭還沒看過。沒有神諭回 false。
    func isOracleNew(_ oracle: TribeOracle?) -> Bool {
        guard let oracle else { return false }
        return oracle.weekKey != seenOracleWeek
    }

    /// 這一週的神諭看過了。
    func markOracleSeen(_ weekKey: String) {
        guard weekKey != seenOracleWeek else { return }
        seenOracleWeek = weekKey
        save()
    }

    /// 清除所有資料時一起清掉：地塊、動過的時刻、樹上點過的與換過的、等著換上的、看過的都清，
    /// 存一份空的新版。開關不動。
    /// 第一版的檔也刪：留著的話舊資料還在手機上（安全標準 P5）。
    func reset() {
        apply(TribeSaved())
        held = nil
        hauled = [:]
        save()
        removeOldFile()
    }

    // MARK: 讀寫

    /// 加時刻這一欄之前存的檔，地塊沒有時刻：只在記憶體補上，不因此寫檔。
    private func apply(_ saved: TribeSaved) {
        let range = 0 ..< TribeRule.plotCount
        var read = TribeSheet(plots: TribeLand.clean(saved.plots))
        read.marks = saved.marks.filter { range.contains($0.key) }
        plots = read.plots
        marks = TribeJoin.filled(read).marks
        tree = TreeJoin.settled(TreeLog(nodes: saved.nodes, swaps: saved.swaps))
        seenCards = Set(saved.seenCards.compactMap { TribeSpiritKind(rawValue: $0) })
        seenOracleWeek = saved.seenOracleWeek
    }

    private var saved: TribeSaved {
        var made = TribeSaved()
        made.plots = plots
        made.marks = marks
        made.nodes = tree.nodes
        made.swaps = tree.swaps
        made.seenCards = seenCards.map(\.rawValue).sorted()
        made.seenOracleWeek = seenOracleWeek
        return made
    }

    /// 新版的檔在（不管讀不讀得懂）就只看它，讀不懂當空的；不在才看第一版，讀得懂就升級。
    /// 兩個都沒有、不給資料夾：空的。
    private static func read(_ folder: URL?) -> (saved: TribeSaved, isUpgrade: Bool) {
        guard let folder else { return (TribeSaved(), false) }
        let url = folder.appendingPathComponent(fileName)
        if FileManager.default.fileExists(atPath: url.path) {
            return (decode(TribeSaved.self, at: url) ?? TribeSaved(), false)
        }
        let oldURL = folder.appendingPathComponent(oldFileName)
        guard let old = decode(TribeSavedOld.self, at: oldURL) else { return (TribeSaved(), false) }
        var made = TribeSaved()
        made.plots = TribeUpgrade.plots(fromBuiltAt: old.builtAt)
        made.seenCards = old.seenCards
        made.seenOracleWeek = old.seenOracleWeek
        return (made, true)
    }

    /// 沒有檔、讀不到、讀不懂都回 nil。
    private static func decode<Kind: Decodable>(_ kind: Kind.Type, at url: URL) -> Kind? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(kind, from: data)
    }

    /// 寫不進去只記一行：這一次蓋的還在記憶體裡，下次再寫。寫完（不管成不成）告訴同步的接頭。
    private func save() {
        defer { onChange?() }
        guard let folder else { return }
        let url = folder.appendingPathComponent(TribeBook.fileName)
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try JSONEncoder().encode(saved).write(to: url, options: .atomic)
            isSaved = true
        } catch {
            isSaved = false
            let kind = String(describing: type(of: error))
            TribeBook.log.error("tribe book not saved: \(kind, privacy: .public)")
        }
    }

    /// 刪不掉只記一行：新版的檔已經在了，舊檔留著也不會再被讀。
    private func removeOldFile() {
        guard let folder else { return }
        let url = folder.appendingPathComponent(TribeBook.oldFileName)
        guard FileManager.default.fileExists(atPath: url.path) else { return }
        do {
            try FileManager.default.removeItem(at: url)
        } catch {
            let kind = String(describing: type(of: error))
            TribeBook.log.error("old tribe book not removed: \(kind, privacy: .public)")
        }
    }
}
