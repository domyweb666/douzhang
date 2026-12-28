import Accessibility
import Foundation
import Observation

/// 首頁、休息卡、整頁部落、樹頁共用的那一份：算好的 snapshot、開著哪塊地、那句話、拜的訊號。
/// StrataView（RootView.swift）用 @State 拿著、用 .environment 傳下去（GG1 從 HomeScreen 搬上去：
/// 地窖與掛在主畫面上的半頁也讀得到）；HomeTribe 照舊再傳一次給它蓋上來的整頁。
/// snapshot 要掃整份紀錄：只在紀錄、標籤、地塊、樹變了時算（refresh），不在每次重畫時算。
/// 那句話、跳一下、拜的訊號都自己收掉：畫面換來換去，不會有哪一個晚出現的把舊的再演一遍。
/// 那句話與跳一下的型別、選地模式、截圖用的定格在 TribeDesk+More.swift；
/// 動工、送、拆在 TribeDeskSpend.swift；之後的疊房子、拜、那句話在 TribeDesk+Raising.swift。
@MainActor
@Observable
final class TribeDesk {
    private(set) var snapshot: TribeSnapshot?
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
    /// 選地模式要蓋的那一樣、樹頁要選著的那一樣（pick、openTree，TribeDesk+Pick.swift）
    var planting: GroveItem?
    var treeItem: GroveItem?
    /// 剛才那一下讓樹開了第幾排；沒有是 nil。房子疊完才講，先記著
    @ObservationIgnored var openedRow: Int?
    /// 地塊的半頁收好之後要開樹頁（seeTree、sheetClosed）
    @ObservationIgnored var treeNext: TreeStop?
    /// 第一樣蓋好之後開始過下一趟了（TribeDesk+Guide.swift）
    var hasMovedOn = false
    /// 村民講完話的那一刻（秒）：從營火旁邊走回去，走完清掉；nil＝沒有在走回去（TribeDesk+Guide.swift）
    var hushed: Double?
    @ObservationIgnored var hushing: Task<Void, Never>?
    /// 正在演的收下祭拜（TribeDesk+Kneel.swift）；地面最多多高（TribeSceneRule.swift）：
    /// 演完也不放開，留到又開始計時（leftHome）而且沒有在演日落日出，或進背景
    var kneel: PixelKneelPlay?
    var floor: TribeFloor?
    /// 場景現在多大、在螢幕哪裡（HomeTribeScene 量的）；收下那一刻照它排
    @ObservationIgnored var stage: PixelKneelStage?
    /// 收下的當下已經照這一份紀錄算過了
    @ObservationIgnored var keptDays: [String: DayRecord]?
    @ObservationIgnored var kneeling = TribeKneeling()
    /// 收下的 +N 正在往下掉、碎成光點（HomeFeel 畫）；碎完清掉
    var token: PixelTokenFall?
    @ObservationIgnored var tokening: Task<Void, Never>?
    /// 收下之後正在開的那一包（TribeDesk+Sack.swift）；淡完、收掉是 nil
    var sack: SackPlay?
    @ObservationIgnored var opening = TribeOpening()
    /// 鈴響這一趟扛得回一包（HomeRunPage 給的）；頭上舉著籃子的是第幾個村民，沒有人舉是 nil
    var bringsSack = false
    var porter: Int?
    /// 收下之後正從鈴響換成休息的那一秒（HomeTurn.swift）；轉完清掉
    var turn: HomeTurn?
    /// 按開始的日落日出（TribeDesk+Sunup.swift）；演完清掉
    var sunup = TribeSunup()
    /// 收下之後正在換時代（TribeDesk+Epoch.swift）；演完清掉
    var epoch = TribeEpoch()
    /// 收下祭拜與換時代的震動、聲音、地窖鈕往下壓（TribeRiteFeel.swift）
    var feel = TribeRitePulse()
    /// 正在一層一層疊上去的那一塊地（TribeDesk+Raising.swift）
    var raising = TribeRaising()

    @ObservationIgnored private var said = 0
    @ObservationIgnored private var rites = 0

    /// 已經講過「進倉庫了」的那趟（greet，TribeDesk+More.swift）
    @ObservationIgnored var greeted = ""
    /// 上次算的時候的地塊、樹、出門紀錄：同一個動作不算兩次
    @ObservationIgnored private var seenPlots: [Int: TribePlot]?
    @ObservationIgnored private var seenTree: TreeLog?
    @ObservationIgnored private var seenLoads: [String: [GroveLoad]] = [:]
    @ObservationIgnored private var seenPin: GrovePin?
    @ObservationIgnored private var seenMarks: [Int: Millis]?
    @ObservationIgnored private var seenSheet: TripSheet?
    /// 最後一次拿到的出門紀錄：沒帶 trips 來重算的（樹頁）照這一份算搬回來的
    @ObservationIgnored private var past: TripSheet?
    @ObservationIgnored private var fading: Task<Void, Never>?
    @ObservationIgnored private var calming: Task<Void, Never>?

    /// 紀錄、標籤、地塊、樹變了才叫；不在每次重畫時算。算完把樹那一份交給 TreeDesk。
    /// trips 是以前的出門紀錄：只拿它算以前搬回來的物資。
    func refresh(_ state: AppState, book: TribeBook, trips: TripBook? = nil, now: Millis) {
        past = trips?.sheet ?? past
        seenPlots = book.plots
        seenTree = book.tree
        seenLoads = book.loads
        seenPin = book.pinned
        seenMarks = book.guideMarks
        seenSheet = trips?.sheet
        let carried = past.map { Trip.hauled(state, sheet: $0) } ?? [:]
        // 小本子動工、送、點亮時自己驗餘額，算不出搬回來的：不給它，驗的會比畫面少
        book.hauled = carried
        let next = Tribe.snapshot(
            state,
            plots: book.plots,
            tree: book.tree,
            carry: book.loads,
            pin: book.pinned,
            hauled: carried,
            marks: seenMarks,
            now: now
        )
        if next != snapshot {
            snapshot = next
            checkRaising()
            checkEpoch()
        }
        tree.refresh(snapshot?.tree)
    }

    /// 現在這兩份已經是照這些算的。
    func isCurrent(plots: [Int: TribePlot], sheet: TripSheet) -> Bool {
        snapshot != nil && seenSheet == sheet && seenPlots == plots
    }

    /// 連樹一起看：在部落裡蓋、在樹上點的當下已經算過，畫面的 onChange 不用再算一次。
    func isFresh(_ book: TribeBook, sheet: TripSheet?) -> Bool {
        snapshot != nil && seenSheet == sheet && seenPlots == book.plots
            && seenTree == book.tree && seenLoads == book.loads
            && seenPin == book.pinned && seenMarks == book.guideMarks
    }

    /// 收下那一趟的包先裝什麼，就是畫面上正寫著的那一份。這一份是舊的（別台剛合進來）回 nil，當場重算。
    func plan(_ book: TribeBook, sheet: TripSheet?) -> [GroveLoad]? {
        guard isFresh(book, sheet: sheet) else { return nil }
        return snapshot.map(Grove.plan)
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

    /// 開始計時、響了、部落關掉：半頁（地塊的、精怪的）、樹頁、選地模式與那句話都收掉。
    /// 有值才清：寫一樣的值也會叫讀它的畫面重算。
    func closeAll() {
        if picked != nil {
            picked = nil
        }
        if met != nil {
            met = nil
        }
        treeNext = nil
        if planting != nil {
            planting = nil
        }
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
        let rows = snapshot?.grove.openRows ?? 1
        refresh(state, book: book, trips: trips, now: now)
        let opened = snapshot?.grove.openRows ?? 1
        openedRow = opened > rows ? opened : nil
        switch result {
        case let .success(done):
            let hadSheet = picked != nil
            picked = nil
            cheer(done, hadSheet: hadSheet)
        case let .failure(fail):
            explain(fail)
        }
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
    /// full 是全部的人，不然是最近的一兩個；shakes 才輕震；hold 是截圖用的定格，不收掉；
    /// cheers 是剛看著房子疊完：先在原地輪流跳。
    func bow(
        at plot: Int?,
        full: Bool,
        shakes: Bool,
        hold: Bool = false,
        cheers: Bool = false
    ) {
        rites += 1
        worship = PixelWorship(plot: plot, full: full, seq: rites, hold: hold, cheers: cheers)
        if shakes {
            finished += 1
        }
        if !hold {
            calm()
        }
    }

    /// 開始計時了：拜的訊號當場收掉，正在拜的走回去（PixelField.begin）。首頁的場景不重建，訊號還留著的話，
    /// 幾秒內開始又停下來會把同一次再拜一遍。
    func stopBowing() {
        calming?.cancel()
        calming = nil
        if worship != nil {
            worship = nil
        }
    }

    /// 拜完之後把訊號收掉。又拜一次就重新算時間。
    private func calm() {
        let mine = rites
        calming?.cancel()
        calming = Task {
            try? await Task.sleep(for: .seconds(Tokens.Visit.keep))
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
