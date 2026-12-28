import Foundation
import Observation
import os

/// 部落的小本子。物資、時代、精怪、部落史都是從番茄算的（Tribe.snapshot），這裡只記算不出來的：
/// 哪塊地蓋了什麼、投了幾份，與樹上點過哪幾顆、換過幾次物資（2026-12-24；動作在 TribeBook+Tree）。
/// 存成 Application Support 裡一個小 JSON（格式在 TribeSaved.swift、讀寫在 TribeFile.swift），
/// 跟狀態檔是兩個檔。讀不懂的原檔搬到旁邊留著、先當空的用，另存的還在就不傳（做法照 TripBook）。
/// 地塊的擺法會跟著備份檔與 iCloud 同步走（2026-12-22；+Share、BackupTribe、CloudLink+Land）；
/// 看過的建議卡、神諭與開關只留在這支手機。
/// folder 傳 nil 就只放在記憶體；defaults 傳 nil 開關就不存（測試用）。
@MainActor
@Observable
final class TribeBook {
    static let fileName = TribeFile.name
    static let oldFileName = TribeFile.oldName
    static let onKey = "tribe.isOn"
    private static let log = Logger(subsystem: "org.domyweb.douzhang", category: "tribe")

    /// 清理過的地塊。畫面看到它變了就重算 snapshot
    private(set) var plots: [Int: TribePlot] = [:]
    /// 每塊地最後一次動的時刻（整毫秒）。拆掉的也留著：別台才知道是拆了，不是還沒收到
    private(set) var marks: [Int: Millis] = [:]
    /// 樹的狀態：點過的節點與換物資的紀錄。整理過的（TreeJoin.settled）
    private(set) var tree = TreeLog()
    /// 每一趟先裝什麼、釘的下一樣（TribeSheet 的 carry、pin）。要改就改 sheet 再 adopt
    private(set) var loads: [String: [GroveLoad]] = [:]
    private(set) var pinned: GrovePin?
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
    /// 原檔讀不懂，還沒搬到旁邊：搬成之前不准寫
    @ObservationIgnored private var isUnread = false
    /// 旁邊還有讀不懂的原檔：手上這份不完整
    @ObservationIgnored private var hasCopies = false
    /// 手機上那個檔還是第 3 版以前的：原檔抄好一份之前不准寫
    @ObservationIgnored private var isOld = false
    @ObservationIgnored private let file: TribeFile?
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
        let file = folder.map { TribeFile(folder: $0, defaults: defaults) }
        self.file = file
        self.defaults = defaults
        storedOn = defaults?.object(forKey: TribeBook.onKey) as? Bool ?? true
        file?.finishWipe()
        let found = file?.read() ?? .missing
        switch found {
        case let .saved(read), let .upgraded(read):
            apply(read)
            isOld = read.isOld
            keepOldNow()
        case .unread:
            isUnread = true
        case .missing:
            break
        }
        takeBackCopies()
        // 從第一版升級來的當場存一份新版：之後就不再看舊檔
        if case .upgraded = found {
            save()
        }
    }

    /// 正式用的那一本：跟狀態檔同一個資料夾（截圖走查時是指定的那個資料夾）。
    static func standard() -> TribeBook {
        TribeBook(folder: LaunchOptions.dataFolder ?? URL.applicationSupportDirectory)
    }

    // MARK: 動作（動工、送、拆在 TribeBook+Land，樹的在 TribeBook+Tree）

    /// 現在這一本算出來的樣子。每個動作都先自己算一次、驗過才動，不信畫面傳進來的數字。
    func shot(_ state: AppState, now: Millis) -> TribeSnapshot {
        Tribe.snapshot(
            state,
            plots: plots,
            tree: tree,
            carry: loads,
            pin: pinned,
            hauled: hauled,
            marks: guideMarks,
            now: now
        )
    }

    /// 成功才換掉地塊、記下動過的那幾塊地的時刻並存檔；失敗什麼都不動。
    /// also 是這次另外動到的地（搬家搬走的那一塊）：別台才知道那裡空了。
    /// 動到的幾塊蓋同一個時刻，比每一塊舊的都晚：手機時鐘慢的時候搬家，搬過去的才不會比原地的舊檔舊。
    func keep(
        _ result: Result<(plots: [Int: TribePlot], done: TribeDone), TribeFail>,
        also: [Int] = [],
        now: Millis
    ) -> Result<TribeDone, TribeFail> {
        switch result {
        case let .success(moved):
            plots = moved.plots
            let touched = [moved.done.plot] + also
            let mark = TribeJoin.stamp(now, after: touched.compactMap { marks[$0] }.max())
            for plot in touched {
                marks[plot] = mark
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

    /// 地塊、每塊地最後一次動的時刻、樹的狀態、每一趟先裝什麼、釘的下一樣。
    var sheet: TribeSheet {
        TribeSheet(plots: plots, marks: marks, tree: tree, carry: loads, pin: pinned)
    }

    /// 要傳到 iCloud 的那一份。上一次沒存進去、原檔讀不懂時是 nil（不傳）：
    /// 手上這份少了以前的，傳了會蓋掉自己在雲端完整的那一份。
    /// 第 3 版的原檔還沒抄好也不傳：雲端那份會先變成第 4 版，原來的就只剩手機上這個檔。
    var cloudSheet: TribeSheet? {
        isSaved && !isUnread && !hasCopies && !isOld ? sheet : nil
    }

    /// 新手帶路看的「地上動沒動過」。原檔讀不懂時是 nil：不知道動過沒有，當動過，舊使用者才不會被重教一次。
    var guideMarks: [Int: Millis]? {
        isUnread || hasCopies ? nil : marks
    }

    /// 整份擺法換掉並存檔：同步合進來的、匯入的（TribeBook+Share）。
    func adopt(_ next: TribeSheet) {
        put(TribeJoin.settled(next))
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
    /// 第一版的檔、升版前抄的那一份與另存的原檔也刪：留著的話舊資料還在手機上（安全標準 P5）。
    /// 先刪它們、最後才存空的：中途被關掉的話部落還在，看得出沒清完、可以再清一次。
    /// 有檔沒刪掉、空的沒存進去都回 false，畫面要說沒清乾淨。
    @discardableResult
    func reset() -> Bool {
        let isWiped = file?.wipe() ?? true
        apply(TribeSaved())
        held = nil
        hauled = [:]
        // 使用者要清的就是它，直接蓋掉
        isUnread = false
        hasCopies = false
        isOld = false
        save()
        return isSaved && isWiped
    }
}

// MARK: 讀寫

extension TribeBook {
    private func apply(_ saved: TribeSaved) {
        put(saved.sheet)
        seenCards = Set(saved.seenCards.compactMap { TribeSpiritKind(rawValue: $0) })
        seenOracleWeek = saved.seenOracleWeek
    }

    private func put(_ sheet: TribeSheet) {
        plots = sheet.plots
        marks = sheet.marks
        tree = sheet.tree
        loads = sheet.carry
        pinned = sheet.pin
    }

    private var saved: TribeSaved {
        var made = TribeSaved(sheet)
        made.seenCards = seenCards.map(\.rawValue).sorted()
        made.seenOracleWeek = seenOracleWeek
        return made
    }

    /// 以前讀不懂、現在讀得懂的原檔：合進來，存成了才收掉（TribeFile.retire）。
    /// 還是讀不懂的繼續留著。只合擺法；看過的建議卡與神諭不合，頂多再看一次。
    private func takeBackCopies() {
        let copies = file?.copies ?? []
        hasCopies = !copies.isEmpty
        var sheets: [TribeSheet] = []
        var done: [URL] = []
        for url in copies {
            guard let read = TribeFile.saved(at: url) else { continue }
            sheets.append(read.sheet)
            done.append(url)
        }
        guard !done.isEmpty else { return }
        adopt(TribeJoin.merged(sheet, sheets))
        if isSaved {
            removeCopies(done)
        }
    }

    /// 刪不掉只記一行：下次打開再合一次，結果一樣。
    private func removeCopies(_ urls: [URL]) {
        for url in urls {
            do {
                try file?.retire(url)
            } catch {
                TribeBook.note("unread tribe book not removed", error)
            }
        }
        hasCopies = file?.copies.isEmpty == false
    }

    /// 打開第 3 版以前的檔當場照抄一份，抄好了才傳得出去；抄不成的存檔前再試（save）。
    private func keepOldNow() {
        guard isOld else { return }
        do {
            try file?.keepOld()
            isOld = false
        } catch {
            TribeBook.note("old tribe book not kept", error)
        }
    }

    /// 寫不進去只記一行：這一次蓋的還在記憶體裡，下次再寫。寫完（不管成不成）告訴同步的接頭。
    /// 原檔讀不懂的先搬到旁邊、第 3 版以前的先照抄一份才寫；做不成就不寫也不傳，原檔留著。
    private func save() {
        defer { onChange?() }
        guard let file else { return }
        do {
            if isUnread {
                try file.setAside()
                isUnread = false
                hasCopies = true
            }
            if isOld {
                try file.keepOld()
                isOld = false
            }
            try file.write(saved)
            isSaved = true
        } catch {
            isSaved = false
            TribeBook.note("tribe book not saved", error)
        }
    }

    /// 只印錯誤的型別，不印路徑與內容。
    private static func note(_ what: String, _ error: Error) {
        let kind = String(describing: type(of: error))
        log.error("\(what, privacy: .public): \(kind, privacy: .public)")
    }
}
