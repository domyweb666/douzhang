import Foundation
import Observation
import os

/// 村民出門的小本子。帶回什麼、有幾個人都是從番茄算的（Trip.snapshot），這裡只記算不出來的：
/// 哪一顆去了哪裡、回答過什麼、擺出來哪幾樣。存成 Application Support 裡一個小 JSON（TripSaved.swift），
/// 跟狀態檔、部落的擺法是不同的檔。讀不懂就當空的；存不進去只留在記憶體，計時不受影響。
/// sheet 會跟著備份檔與 iCloud 同步走（BackupTrips、CloudLink+Trip）；
/// 上次選的、看過的只留在這支手機。folder 傳 nil 就只放在記憶體（測試用）。
@MainActor
@Observable
final class TripBook {
    static let fileName = "trips.v1.json"
    private static let log = Logger(subsystem: "org.domyweb.douzhang", category: "trips")

    /// 要帶出門的那一份。畫面看到它變了就重算 snapshot
    private(set) var sheet: TripSheet
    /// 上次選的地點，只在這支手機。nil＝讓村民自己挑
    private(set) var chosen: TripPlace?
    /// 看過的發現，只在這支手機
    private(set) var seen: Set<TripFind>
    /// 上一次存檔有沒有存進去。沒存進去的不傳到 iCloud
    private(set) var isSaved = true
    /// 每次存檔之後叫：同步的接頭看要不要傳
    @ObservationIgnored var onChange: (() -> Void)?
    /// 部落關著時開始的那一顆
    @ObservationIgnored private var stayed: String
    /// 匯入檔帶來、等使用者按「換掉」的那一份
    @ObservationIgnored private var held: TripSheet?
    @ObservationIgnored private let folder: URL?

    init(folder: URL?) {
        self.folder = folder
        let saved = TripBook.read(folder)
        sheet = TripJoin.settled(saved.sheet)
        chosen = saved.chosen
        seen = saved.seen
        stayed = saved.stayed
    }

    /// 正式用的那一本：跟狀態檔同一個資料夾（截圖走查時是指定的那個資料夾）。
    static func standard() -> TripBook {
        TripBook(folder: LaunchOptions.dataFolder ?? URL.applicationSupportDirectory)
    }

    // MARK: 出門

    /// 換下一趟要去的地點；nil＝讓村民自己挑。
    func choose(_ place: TripPlace?) {
        guard place != chosen else { return }
        chosen = place
        save()
    }

    /// 這一顆會帶什麼回來，出發這一刻就抽好記下來。已經記過、沒有東西可帶的都不動。
    func depart(_ run: FocusRun, state: AppState, plots: [Int: TribePlot]) {
        var dice = SystemRandomNumberGenerator()
        depart(run, state: state, plots: plots, using: &dice)
    }

    /// 亂數從外面給的那一個：測試用固定種子。
    func depart(
        _ run: FocusRun,
        state: AppState,
        plots: [Int: TribePlot],
        using dice: inout some RandomNumberGenerator
    ) {
        guard isNew(run), let find = Trip.draw(
            state,
            sheet: sheet,
            plots: plots,
            chosen: chosen,
            using: &dice
        ) else { return }
        var next = sheet
        next.orders[run.id] = find.id
        sheet = TripJoin.settled(next)
        save()
    }

    /// 部落關著時開始的一顆：村民沒有出門。要記下來：途中打開部落再重開 app，看起來就像剛開始的一顆。
    func stay(_ run: FocusRun) {
        guard isNew(run) else { return }
        stayed = run.id
        save()
    }

    /// 很舊的進行中那顆沒有編號，對不回來；測試顆不算。
    private func isNew(_ run: FocusRun) -> Bool {
        !run.id.isEmpty && run.typeId != Machine.devTypeId
            && sheet.orders[run.id] == nil && stayed != run.id
    }

    // MARK: 回答、擺出來、看過

    /// 答過的不改；不認得的題號、不是 0 或 1 的不收。
    func answer(_ ask: Int, pick: Int, now: Millis) {
        guard sheet.answers[ask] == nil, (0 ... 1).contains(pick),
              TripAsk.question(ask) != nil else { return }
        sheet.answers[ask] = TripAnswer(pick: pick, at: now.rounded(.down))
        save()
    }

    /// 擺出來。已經擺著的回 true、不動；滿了回 false。
    /// shown 是現在真的畫得出來的（Trip.shown）：匯入換掉番茄之後，擺過的可能對不到番茄，
    /// 畫不出來也就收不掉。有給就先把那幾樣清掉再看滿了沒。
    @discardableResult
    func show(_ item: TripItem, now: Millis, shown: [TripItem]? = nil) -> Bool {
        if sheet.shelf.contains(item.id) {
            return true
        }
        let real = shown.map { Set($0.map(\.id)) }
        let kept = sheet.shelf.filter { real?.contains($0) ?? true }
        guard kept.count < TripRule.shelfMax else { return false }
        setShelf(kept + [item.id], now: now)
        return true
    }

    func hide(_ item: TripItem, now: Millis) {
        guard sheet.shelf.contains(item.id) else { return }
        setShelf(sheet.shelf.filter { $0 != item.id }, now: now)
    }

    /// 時刻一定比上一次的大：手機時鐘往回調過，這一次還是算最後動的。
    private func setShelf(_ shelf: [String], now: Millis) {
        var next = sheet
        next.shelf = shelf
        next.shelfAt = TribeJoin.stamp(now, after: sheet.shelfAt)
        sheet = next
        save()
    }

    func markSeen(_ find: TripFind) {
        guard !seen.contains(find) else { return }
        seen.insert(find)
        save()
    }

    // MARK: 同步與匯入

    /// 要傳到 iCloud 的那一份；上一次沒存進去就是 nil（不傳）。
    var cloudSheet: TripSheet? {
        isSaved ? sheet : nil
    }

    /// 別台的合進來。有變才換、才存。
    func take(_ remotes: [TripSheet]) {
        guard !remotes.isEmpty else { return }
        let merged = TripJoin.merged(sheet, remotes)
        guard merged != TripJoin.merged(sheet, []) else { return }
        sheet = merged
        save()
    }

    /// 匯入檔帶的先拿著，等使用者按「換掉」。檔裡沒有、讀不懂是 nil：到時候現有的留著。
    func hold(_ sheet: TripSheet?) {
        held = sheet
    }

    /// 按了「換掉」：走跟同步同一條合併，不是整份換掉。番茄換掉之後，對不到番茄的紀錄自然不算。
    /// 每一筆照檔裡原本的時刻比，所以用不到 now；留著是跟 TribeBook 同一個叫法。
    func adoptHeld(now _: Millis) {
        guard let incoming = held else { return }
        held = nil
        take([incoming])
    }

    func dropHeld() {
        held = nil
    }

    /// 清除所有資料時一起清掉，連只留在這支手機的那幾樣。
    func reset() {
        sheet = TripSheet()
        chosen = nil
        seen = []
        stayed = ""
        held = nil
        save()
    }

    // MARK: 讀寫

    /// 沒有檔、讀不到、讀不懂都當空的。
    private static func read(_ folder: URL?) -> TripSaved {
        guard let url = folder?.appendingPathComponent(fileName),
              let data = try? Data(contentsOf: url) else { return TripSaved() }
        return TripSaved(data) ?? TripSaved()
    }

    /// 寫不進去只記一行：這一次的還在記憶體裡，下次再寫。寫完（不管成不成）告訴同步的接頭。
    private func save() {
        defer { onChange?() }
        guard let folder else { return }
        let saved = TripSaved(sheet: sheet, chosen: chosen, seen: seen, stayed: stayed)
        let url = folder.appendingPathComponent(TripBook.fileName)
        do {
            guard let text = saved.text else { throw CocoaError(.coderInvalidValue) }
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try Data(text.utf8).write(to: url, options: .atomic)
            isSaved = true
        } catch {
            isSaved = false
            let kind = String(describing: type(of: error))
            TripBook.log.error("trip book not saved: \(kind, privacy: .public)")
        }
    }
}
