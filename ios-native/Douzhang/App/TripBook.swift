import Foundation
import Observation
import os

/// 村民出門的小本子。走開哪些格、帶回什麼都是從番茄算的（Trip.snapshot），這裡只記算不出來的：
/// 地圖的種子、每趟出發時排好的、回答過什麼、湊成什麼。存成 Application Support 裡一個小 JSON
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
    /// 使用者選的那一格，只在這支手機。nil＝讓村民自己挑
    private(set) var target: LandSpot?
    /// 還沒出過門時先拿來畫的地圖，只在這支手機。第一次出門才寫進 sheet.land
    private(set) var draft: UInt32
    /// 湊過沒成的
    private var tried: Set<String>
    private var tries: TripTries
    /// 上一次存檔有沒有存進去。沒存進去的不傳到 iCloud
    private(set) var isSaved = true
    /// 每次存檔之後叫：同步的接頭看要不要傳
    @ObservationIgnored var onChange: (() -> Void)?
    /// 部落關著時開始的那一顆
    @ObservationIgnored private var stayed: String
    /// 匯入檔帶來、等使用者按「換掉」的那一份
    @ObservationIgnored private var held: TripSheet?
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
        target = saved.target
        draft = saved.draft ?? TripBook.newDraft()
        tried = saved.tried
        tries = saved.tries
        stayed = saved.stayed
        if case .unread = found {
            isUnread = true
        }
        takeBackCopies()
        // 先抽好的那張當場存：重開 app 看到的要是同一張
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

    // MARK: 出門

    /// 換下一趟要往哪走；nil＝讓村民自己挑。
    func aim(_ spot: LandSpot?) {
        guard spot != target else { return }
        target = spot
        save()
    }

    /// 這一顆怎麼走、會抽到什麼，出發這一刻就排好記下來。已經記過、地圖走完了的都不動。
    func depart(_ run: FocusRun, state: AppState) {
        var dice = SystemRandomNumberGenerator()
        depart(run, state: state, using: &dice)
    }

    /// 亂數從外面給的那一個：測試用固定種子。
    func depart(
        _ run: FocusRun,
        state: AppState,
        using dice: inout some RandomNumberGenerator
    ) {
        guard isNew(run), let order = Trip.depart(
            state,
            sheet: sheet,
            draft: draft,
            target: target,
            using: &dice
        ) else { return }
        var next = sheet
        next.orders[run.id] = order
        // 別台的地圖先到就用別台的
        if next.land == nil {
            next.land = LandSeed(seed: draft, time: run.startedAt.rounded(.down))
        }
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

    /// 答過的不改；不認得的題號、不是 0 或 1 的不收。
    func answer(_ ask: Int, pick: Int, now: Millis) {
        guard sheet.answers[ask] == nil, (0 ... 1).contains(pick),
              TripAsk.question(ask) != nil else { return }
        sheet.answers[ask] = TripAnswer(pick: pick, time: now.rounded(.down))
        save()
    }

    // MARK: 湊東西

    /// 最後收下、有出門的那顆還能湊幾次；地圖走完了，收下的每一顆都算。還沒出過門是 0。
    func triesLeft(_ shot: TripSnapshot) -> Int {
        // 第一趟就紮營時手上只有營火，沒有東西可以湊
        guard shot.items.count > 1, let key = turn(shot) else { return 0 }
        return tries.key == key ? tries.left : MixRule.tries
    }

    /// 湊過沒成。
    func isTried(_ one: TripItem, _ two: TripItem) -> Bool {
        tried.contains(MixRule.pair(one, two))
    }

    /// 兩樣湊在一起。手上沒有、次數用完、已經湊成過的回 nil，什麼都不動。
    func mix(
        _ one: TripItem,
        _ two: TripItem,
        shot: TripSnapshot,
        now: Millis
    ) -> MixResult? {
        let left = triesLeft(shot)
        guard left > 0, one != two, let key = turn(shot),
              shot.items.contains(one), shot.items.contains(two) else { return nil }
        guard let recipe = MixRule.recipe(one, two) else {
            tried.insert(MixRule.pair(one, two))
            tries = TripTries(key: key, left: left - 1)
            save()
            return .missed(left: left - 1)
        }
        let made = recipe.made
        guard shot.made[made] == nil, sheet.mixes[made.rawValue] == nil else { return nil }
        sheet.mixes[made.rawValue] = now.rounded(.down)
        // 湊成一樣就收工
        tries = TripTries(key: key, left: 0)
        save()
        return .made(recipe, useful: TripBook.isUseful(recipe, shot))
    }

    /// 次數算在哪一顆頭上。最後收下的那顆沒出門就往前找走開過格子的。
    /// 地圖走完就不再記出門，改看收下的那顆，不然剩下的配方永遠湊不出來；
    /// 部落關著時開始的不算，停在上次湊的那顆，不給新的次數。
    private func turn(_ shot: TripSnapshot) -> String? {
        if let last = shot.last, shot.isDone || last.end != nil {
            return last.key == stayed ? tries.key : last.key
        }
        return shot.open.values.max { $0.trip < $1.trip }?.key
    }

    /// 看得到整種地形的動靜，只在那種地形還有固定的發現沒找到時有用。
    private static func isUseful(_ recipe: MixRecipe, _ shot: TripSnapshot) -> Bool {
        guard case let .reveal(place)? = recipe.effect else { return true }
        return shot.map.tiles.contains { spot, tile in
            guard case let .find(find) = tile.kind else { return false }
            return find.place == place && shot.open[spot] == nil
        }
    }
}

// MARK: 同步、匯入、讀寫

extension TripBook {
    /// 要傳到 iCloud 的那一份。上一次沒存進去、原檔讀不懂時是 nil（不傳）：
    /// 手上這份少了以前的，傳了會蓋掉自己在雲端完整的那一份。
    var cloudSheet: TripSheet? {
        isSaved && !isUnread && !hasCopies ? sheet : nil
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

    /// 清除所有資料時一起清掉，連只留在這支手機的與讀不懂的原檔。地圖也換一張。
    func reset() {
        sheet = TripSheet()
        target = nil
        draft = TripBook.newDraft()
        tried = []
        tries = TripTries()
        stayed = ""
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
        var saved = TripSaved(sheet: sheet, draft: draft, target: target)
        saved.tried = tried
        saved.tries = tries
        saved.stayed = stayed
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
