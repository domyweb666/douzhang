import Foundation
import Observation
import os

/// 村民出門的小本子。村民 12-24 起不出門了，這裡不再記新的一趟；以前的照樣讀、照樣帶：
/// 以前多搬回來的物資要從它算（Trip.hauled）。存成 Application Support 裡一個小 JSON
/// （TripSaved、TripFile），跟狀態檔、部落的擺法是不同的檔。存不進去只留在記憶體，計時不受影響。
/// sheet 會跟著備份檔與 iCloud 同步走（BackupTrips、CloudLink+Trip），其他的只留在這支手機。
/// folder 傳 nil 就只放在記憶體（測試用）。
@MainActor
@Observable
final class TripBook {
    static let fileName = TripFile.name
    private static let log = Logger(subsystem: "org.domyweb.douzhang", category: "trips")

    /// 要帶出門的那一份。畫面看到它變了就重算 snapshot
    private(set) var sheet: TripSheet
    /// 只留在這支手機的那幾欄：讀到什麼就照樣寫回去，換回舊版打開才接得上。
    /// 它自己的 sheet 是空的，存檔時才填
    @ObservationIgnored private(set) var phone: TripSaved
    /// 上一次存檔有沒有存進去。沒存進去的不傳到 iCloud
    private(set) var isSaved = true
    /// 每次存檔之後叫：同步的接頭看要不要傳
    @ObservationIgnored var onChange: (() -> Void)?
    /// 匯入檔帶來、等使用者按「換掉」的那一份
    @ObservationIgnored var held: TripSheet?
    /// 原檔讀不懂，還沒搬到旁邊：搬成之前不准寫
    @ObservationIgnored private var isUnread = false
    /// 旁邊還有讀不懂的原檔：手上這份不完整
    @ObservationIgnored private var hasCopies = false
    @ObservationIgnored private let file: TripFile?

    init(folder: URL?) {
        let file = folder.map { TripFile(folder: $0) }
        let found = file?.read() ?? .missing
        var saved = TripSaved()
        if case let .saved(read) = found {
            saved = read
        }
        self.file = file
        sheet = TripJoin.settled(saved.sheet)
        phone = saved
        phone.sheet = TripSheet()
        phone.draft = saved.draft ?? TripBook.newDraft()
        if case .unread = found {
            isUnread = true
        }
        takeBackCopies()
        // 舊版的地圖種子抽好當場存：每次打開都是同一個
        if saved.draft == nil {
            save()
        }
    }

    /// 正式用的那一本：跟狀態檔同一個資料夾（截圖走查時是指定的那個資料夾）。
    static func standard() -> TripBook {
        TripBook(folder: LaunchOptions.dataFolder ?? URL.applicationSupportDirectory)
    }

    private static func newDraft() -> UInt32 {
        UInt32.random(in: UInt32.min ... UInt32.max)
    }

    /// 整份換掉並存檔。
    func adopt(_ next: TripSheet) {
        sheet = next
        save()
    }
}

// MARK: 同步、匯入、讀寫

extension TripBook {
    /// 要傳到 iCloud 的那一份。上一次沒存進去、原檔讀不懂時是 nil（不傳）：
    /// 手上這份少了以前的，傳了會蓋掉自己在雲端完整的那一份。
    var cloudSheet: TripSheet? {
        isSaved && !isUnread && !hasCopies ? sheet : nil
    }

    /// 清除所有資料時一起清掉，連只留在這支手機的與讀不懂的原檔。地圖的種子也換一個。
    func reset() {
        sheet = TripSheet()
        phone = TripSaved()
        phone.draft = TripBook.newDraft()
        held = nil
        removeCopies(file?.copies ?? [])
        // 使用者要清的就是它，直接蓋掉
        isUnread = false
        save()
    }

    // MARK: 讀寫

    /// 以前讀不懂、現在讀得懂的原檔：合進來，存成了才刪。還是讀不懂的繼續留著。
    private func takeBackCopies() {
        let copies = file?.copies ?? []
        hasCopies = !copies.isEmpty
        var sheets: [TripSheet] = []
        var done: [URL] = []
        for url in copies {
            guard let saved = TripFile.saved(at: url) else { continue }
            sheets.append(saved.sheet)
            done.append(url)
        }
        guard !done.isEmpty else { return }
        sheet = TripJoin.merged(sheet, sheets)
        save()
        if isSaved {
            removeCopies(done)
        }
    }

    /// 刪不掉只記一行：下次打開再合一次，結果一樣。
    private func removeCopies(_ urls: [URL]) {
        for url in urls {
            do {
                try FileManager.default.removeItem(at: url)
            } catch {
                TripBook.note("old trip book not removed", error)
            }
        }
        hasCopies = file?.copies.isEmpty == false
    }

    /// 寫不進去只記一行：這一次的還在記憶體裡，下次再寫。寫完（不管成不成）告訴同步的接頭。
    private func save() {
        defer { onChange?() }
        guard let file else { return }
        var saved = phone
        saved.sheet = sheet
        do {
            if isUnread {
                try file.setAside()
                isUnread = false
                hasCopies = true
            }
            try file.write(saved)
            isSaved = true
        } catch {
            isSaved = false
            TripBook.note("trip book not saved", error)
        }
    }

    /// 只印錯誤的型別，不印路徑與內容。
    private static func note(_ what: String, _ error: Error) {
        let kind = String(describing: type(of: error))
        log.error("\(what, privacy: .public): \(kind, privacy: .public)")
    }
}
