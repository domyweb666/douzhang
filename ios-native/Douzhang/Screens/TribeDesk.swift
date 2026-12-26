import Accessibility
import Foundation
import Observation

/// 首頁、休息卡、整頁部落、樹頁共用的那一份：算好的 snapshot、開著哪塊地、那句話、拜的訊號。
/// StrataView（RootView.swift）用 @State 拿著、用 .environment 傳下去（GG1 從 HomeScreen 搬上去：
/// 地窖與掛在主畫面上的半頁也讀得到）；HomeTribe 照舊再傳一次給它蓋上來的整頁。
/// snapshot 要掃整份紀錄：只在紀錄、標籤、地塊、樹變了時算（refresh），不在每次重畫時算。
/// 那句話、跳一下、拜的訊號都自己收掉：畫面換來換去，不會有哪一個晚出現的把舊的再演一遍。
/// 那句話與跳一下的型別、選地模式、截圖用的定格在 TribeDesk+More.swift；
/// 動工、送、拆在 TribeDeskSpend.swift。
@MainActor
@Observable
final class TribeDesk {
    private(set) var snapshot: TribeSnapshot?
    /// 出門那一份（TripDesk.swift）。地圖 12-24 退場：首頁那一個不再算，shot 永遠是 nil；
    /// 型別留給還沒刪的地圖檔
    let trip = TripDesk()
    var trips: TripSnapshot? {
        trip.shot
    }

    /// 科技樹那一份：開著沒、停在哪一頁、選地模式（TreeDesk.swift）
    let tree = TreeDesk()

    /// 半頁開著的那一塊
    var picked: Int?
    /// 開著哪隻精怪的說明半頁
    var met: TribeSpiritKind?
    private(set) var toast: TribeToast?
    private(set) var worship: PixelWorship?
    /// 蓋好幾次了：數字變了輕震一下
    private(set) var finished = 0
    /// 哪一種物資的數字要跳一下；每次換一個新的 TribeBump 才會再跳（nudge，TribeDesk+More.swift）
    var bump: TribeBump?
    @ObservationIgnored var bumps = 0
    @ObservationIgnored var bumping: Task<Void, Never>?
    /// 收下的物資還有幾份沒落地：物資條先不算進去。落完是 nil，數字一定是真的
    var owing: TribeOwing?
    /// 地塊的半頁收好之後要開樹頁、停在這一顆（seeTree、sheetClosed）
    @ObservationIgnored var treeNext: TreeKey?
    /// 第一樣蓋好之後開始過下一趟了（TribeDesk+Guide.swift）
    var hasMovedOn = false
    /// 村民講完話的那一刻（秒）：從營火旁邊走回去，走完清掉；nil＝沒有在走回去（TribeDesk+Guide.swift）
    var hushed: Double?
    @ObservationIgnored var hushing: Task<Void, Never>?
    /// 正在演的收下祭拜、演出期間地平線的底（TribeDesk+Kneel.swift）
    var kneel: PixelKneelPlay?
    var floor: TribeFloor?
    /// 場景現在多大、在螢幕哪裡（HomeTribeScene 量的）；收下那一刻照它排
    @ObservationIgnored var stage: PixelKneelStage?
    /// 收下的當下已經照這一份紀錄算過了
    @ObservationIgnored var keptDays: [String: DayRecord]?
    @ObservationIgnored var kneeling: Task<Void, Never>?
    /// 收下的 +N 正在往下掉、碎成光點（HomeFeel 畫）；碎完清掉
    var token: PixelTokenFall?
    @ObservationIgnored var tokening: Task<Void, Never>?
    /// 收下之後正從鈴響換成休息的那一秒（HomeTurn.swift）；轉完清掉
    var turn: HomeTurn?
    /// 第幾包落地了、最後一拜幾次了：變了就響、就震（TribeRiteFeel）
    var struck: TribeStrike?
    var bowed = 0
    /// 一包物資正跳進地窖：土層的地窖鈕往下壓一點
    var cellarDips = false

    /// 還算不算出門那一份。首頁給 false：不算，以前多搬回來的物資單獨算（Trip.hauled）。
    /// 預設 true 留給還沒刪的地圖檔與它們的測試，下一批跟地圖一起拿掉
    private let mapped: Bool
    @ObservationIgnored private var said = 0
    @ObservationIgnored private var rites = 0

    /// 已經講過「進倉庫了」的那趟
    @ObservationIgnored private var greeted = ""
    /// 上次算的時候的地塊、樹、出門紀錄：同一個動作不算兩次
    @ObservationIgnored private var seenPlots: [Int: TribePlot]?
    @ObservationIgnored private var seenTree: TreeLog?
    @ObservationIgnored private var seenMarks: [Int: Millis]?
    @ObservationIgnored private var seenSheet: TripSheet?
    /// 最後一次拿到的出門紀錄：沒帶 trips 來重算的（樹頁）照這一份算搬回來的
    @ObservationIgnored private var past: TripSheet?
    @ObservationIgnored private var fading: Task<Void, Never>?
    @ObservationIgnored private var calming: Task<Void, Never>?

    init(mapped: Bool = true) {
        self.mapped = mapped
    }

    /// 紀錄、標籤、地塊、樹變了才叫；不在每次重畫時算。算完把樹那一份交給 TreeDesk。
    /// trips 有給：首頁那一個只拿它算以前搬回來的；還在算地圖的那一種先算出門再算部落。
    func refresh(_ state: AppState, book: TribeBook, trips: TripBook? = nil, now: Millis) {
        if mapped, let trips {
            trip.refresh(state, book: trips, plots: book.plots, now: now)
        }
        past = trips?.sheet ?? past
        seenPlots = book.plots
        seenTree = book.tree
        seenMarks = book.guideMarks
        seenSheet = trips?.sheet
        let carried = hauled(state, plots: book.plots)
        if !mapped {
            // 小本子動工、送、點亮時自己驗餘額，算不出搬回來的：不給它，驗的會比畫面少
            book.hauled = carried
        }
        let next = Tribe.snapshot(
            state,
            plots: book.plots,
            trip: trip.shot,
            tree: book.tree,
            hauled: carried,
            marks: seenMarks,
            now: now
        )
        if next != snapshot {
            snapshot = next
        }
        tree.refresh(snapshot?.tree)
    }

    /// 以前地圖多搬回來的物資。還在算地圖的那一種已經含在出門那一份裡，不重複給。
    private func hauled(_ state: AppState, plots: [Int: TribePlot]) -> [String: Int] {
        guard !mapped, let past else { return [:] }
        return Trip.hauled(state, sheet: past, plots: plots)
    }

    /// 現在這兩份已經是照這些算的。
    func isCurrent(plots: [Int: TribePlot], sheet: TripSheet) -> Bool {
        snapshot != nil && seenSheet == sheet && seenPlots == plots
    }

    /// 連樹一起看：在部落裡蓋、在樹上點的當下已經算過，畫面的 onChange 不用再算一次。
    func isFresh(_ book: TribeBook, sheet: TripSheet?) -> Bool {
        snapshot != nil && seenSheet == sheet && seenPlots == book.plots
            && seenTree == book.tree && seenMarks == book.guideMarks
    }

    /// 點了一塊地：沒有火、還沒開 → 只出那句話；其他 → 開那塊地的半頁。
    func tap(_ plot: Int) {
        guard let snapshot, snapshot.plots.indices.contains(plot) else { return }
        guard snapshot.hasFire else {
            say(WordsTribeUI.needFire)
            return
        }
        if case let .locked(era) = snapshot.plots[plot] {
            say(lockedLine(era))
            return
        }
        picked = plot
    }

    /// 剛收下的那趟：收下不到 gainWindowMs 而且這趟還沒講過，就出那句話、那種物資跳一下。不拜。
    /// 還在算地圖的那一種，那趟有出門就講帶了什麼回來。
    func greet(now: Millis) {
        guard let gain = snapshot?.lastGain, gain.key != greeted,
              now - gain.time < Tokens.TribePage.gainWindowMs else { return }
        greeted = gain.key
        nudge(gain.typeId)
        say(trip.welcome(gain) ?? WordsTribeUI.gainFull(gain))
    }

    /// 開始計時、響了、部落關掉：半頁（地塊的、精怪的、出門的）、樹頁、選地模式與那句話都收掉。
    func closeAll() {
        picked = nil
        met = nil
        treeNext = nil
        trip.closeAll()
        tree.closeAll()
        fading?.cancel()
        fading = nil
        if toast != nil {
            toast = nil
        }
    }

    // MARK: 動作之後

    /// 成功與失敗都先重算一次（失敗多半是畫面拿著舊的），成功就收掉半頁。
    func settle(
        _ result: Result<TribeDone, TribeFail>,
        state: AppState,
        book: TribeBook,
        trips: TripBook?,
        now: Millis
    ) {
        refresh(state, book: book, trips: trips, now: now)
        switch result {
        case let .success(done):
            picked = nil
            cheer(done)
        case let .failure(fail):
            explain(fail)
        }
    }

    /// 動工、送物資：村民拜一次，蓋好了是全體拜加輕震。拆掉只有那種物資跳一下。搬家只講一句。
    private func cheer(_ done: TribeDone) {
        switch done.deed {
        case .started, .gave:
            bow(at: done.plot, full: done.finished, shakes: done.finished)
            say(line(done))
        case .cleared:
            nudge(done.built.typeId)
            say(WordsTribeUI.refunded(done))
        case .moved:
            say(WordsTribeUI.moved(done))
        }
    }

    private func line(_ done: TribeDone) -> String {
        if done.finished {
            return WordsTribeUI.built(done)
        }
        return done.deed == .started ? WordsTribeUI.begun(done) : WordsTribeUI.raised(done)
    }

    /// 四種失敗各一句；其他的畫面本來就不會讓人按到，不出字。
    private func explain(_ fail: TribeFail) {
        switch fail {
        case .noFire:
            say(WordsTribeUI.needFire)
        case let .locked(era):
            say(lockedLine(era))
        case .laterFirst:
            // 半頁先收：那句話在最上面，才不會被半頁後面那層暗色壓住
            picked = nil
            say(WordsTribeUI.laterFirst)
        case .rooted:
            picked = nil
            say(WordsTribeUI.rooted)
        default:
            break
        }
    }

    // MARK: 那句話、跳一下、拜的訊號

    /// 出一句話，讀屏也念；過 seconds 秒自己收掉，跳一下的訊號一起收。
    func say(_ text: String, seconds: Double = Tokens.TribePage.toastSeconds) {
        said += 1
        let mine = said
        toast = TribeToast(id: mine, text: text)
        AccessibilityNotification.Announcement(text).post()
        fading?.cancel()
        fading = Task {
            try? await Task.sleep(for: .seconds(seconds))
            if !Task.isCancelled, toast?.id == mine {
                toast = nil
                bump = nil
            }
        }
    }

    /// 村民拜一次。plot 是 nil＝不是蓋在地上的事（樹上點亮一顆），在營火旁邊朝天空拜；
    /// full 是全部的人，不然是最近的一兩個；shakes 才輕震；hold 是截圖用的定格，不收掉。
    func bow(at plot: Int?, full: Bool, shakes: Bool, hold: Bool = false) {
        rites += 1
        worship = PixelWorship(plot: plot, full: full, seq: rites, hold: hold)
        if shakes {
            finished += 1
        }
        if !hold {
            calm()
        }
    }

    /// 開始計時了：拜的訊號當場收掉。首頁的場景不重建，訊號還留著的話，
    /// 幾秒內開始又停下來會把同一次再拜一遍。
    func stopBowing() {
        calming?.cancel()
        calming = nil
        worship = nil
    }


    /// 拜完之後把訊號收掉。又拜一次就重新算時間。
    private func calm() {
        let mine = rites
        calming?.cancel()
        calming = Task {
            try? await Task.sleep(for: .seconds(Tokens.TribePage.worshipKeep))
            if !Task.isCancelled, worship?.seq == mine {
                worship = nil
            }
        }
    }
}

private extension TribeDesk {
    /// 還沒開的地：再幾小時才開
    func lockedLine(_ era: TribeEra) -> String {
        let need = TribeRule.eraMinutes(era) / TribeRule.minutesPerHour
        let hours = max(0, need - (snapshot?.totalHours ?? 0))
        return WordsTribeUI.rowLocked(era, hours: hours)
    }
}
