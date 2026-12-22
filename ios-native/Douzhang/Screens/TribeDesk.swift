import Accessibility
import Foundation
import Observation

/// 最上面那句話。id 每講一句加 1：同一句連講兩次也算新的。
struct TribeToast: Equatable, Identifiable {
    var id: Int
    var text: String
}

/// 哪一種物資的數字要跳一下。seq 每次加 1：同一種連跳兩次也算新的。
struct TribeBump: Equatable {
    var typeId: String
    var seq: Int
}

/// 首頁、休息卡、整頁部落共用的那一份：算好的 snapshot、開著哪塊地、那句話、拜的訊號。
/// HomeScreen 用 @State 拿著，HomeTribe 用 .environment 傳下去（PagerMotion 的做法）。
/// snapshot 要掃整份紀錄：只在紀錄、標籤、地塊變了時算（refresh），不在每次重畫時算。
/// 那句話、跳一下、拜的訊號都自己收掉：畫面換來換去，不會有哪一個晚出現的把舊的再演一遍。
@MainActor
@Observable
final class TribeDesk {
    private(set) var snapshot: TribeSnapshot?
    /// 出門探險那一份：下一趟去哪、帶回什麼、擺出來的那排、開著哪張半頁（TripDesk.swift）
    let trip = TripDesk()
    var trips: TripSnapshot? {
        trip.shot
    }

    /// 半頁開著的那一塊
    var picked: Int?
    /// 開著哪隻精怪的說明半頁
    var met: TribeSpiritKind?
    private(set) var toast: TribeToast?
    private(set) var worship: PixelWorship?
    /// 蓋好幾次了：數字變了輕震一下
    private(set) var finished = 0
    /// 哪一種物資的數字要跳一下；每次換一個新的 TribeBump 才會再跳
    private(set) var bump: TribeBump?

    @ObservationIgnored private var said = 0
    @ObservationIgnored private var rites = 0
    @ObservationIgnored private var bumps = 0
    /// 已經講過「進倉庫了」的那顆
    @ObservationIgnored private var greeted = ""
    @ObservationIgnored private var fading: Task<Void, Never>?
    @ObservationIgnored private var calming: Task<Void, Never>?

    /// 紀錄、標籤、地塊變了才叫；不在每次重畫時算。出門那一份同一個時機算（trips 有給的話），
    /// 只有出門紀錄變了時由 HomeTrip 單獨算那一份。
    func refresh(_ state: AppState, book: TribeBook, trips: TripBook? = nil, now: Millis) {
        if let trips {
            trip.refresh(state, book: trips, plots: book.plots, now: now)
        }
        let next = Tribe.snapshot(state, plots: book.plots, now: now)
        if next != snapshot {
            snapshot = next
        }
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

    func start(_ offer: TribeOffer, state: AppState, book: TribeBook, now: Millis) {
        guard let plot = picked else { return }
        let result = book.start(offer, at: plot, state: state, now: now)
        settle(result, state: state, book: book, now: now)
    }

    func give(state: AppState, book: TribeBook, now: Millis) {
        guard let plot = picked else { return }
        let result = book.give(at: plot, state: state, now: now)
        settle(result, state: state, book: book, now: now)
    }

    /// 拆掉、不蓋了是同一個動作。
    func clear(state: AppState, book: TribeBook, now: Millis) {
        guard let plot = picked else { return }
        let result = book.clear(at: plot, state: state, now: now)
        settle(result, state: state, book: book, now: now)
    }

    /// 剛收下的那顆：收下不到 gainWindowMs 而且這顆還沒講過，就出那句話、那種物資跳一下。不拜。
    /// 那顆有出門就講帶了什麼回來，沒有才講物資。
    func greet(now: Millis) {
        guard let gain = snapshot?.lastGain, gain.key != greeted,
              now - gain.time < Tokens.TribePage.gainWindowMs else { return }
        greeted = gain.key
        nudge(gain.typeId)
        say(trip.welcome(gain) ?? WordsTribeUI.gainFull(gain))
    }

    /// 開始計時、響了、部落關掉：半頁（地塊的、精怪的、出門的）與那句話都收掉。
    func closeAll() {
        picked = nil
        met = nil
        trip.closeAll()
        fading?.cancel()
        fading = nil
        if toast != nil {
            toast = nil
        }
    }

    /// 截圖走查：村民朝第一樣蓋好的東西定格在舉手那一格。
    func pose() {
        let plot = snapshot?.plots.firstIndex { state in
            if case .done = state {
                return true
            }
            return false
        }
        guard let plot else { return }
        rites += 1
        worship = PixelWorship(plot: plot, full: true, seq: rites, hold: true)
    }

    // MARK: 動作之後

    /// 成功與失敗都先重算一次（失敗多半是畫面拿著舊的），成功就收掉半頁。
    private func settle(
        _ result: Result<TribeDone, TribeFail>,
        state: AppState,
        book: TribeBook,
        now: Millis
    ) {
        refresh(state, book: book, now: now)
        switch result {
        case let .success(done):
            picked = nil
            cheer(done)
        case let .failure(fail):
            explain(fail)
        }
    }

    /// 動工、送物資：村民拜一次，蓋好了是全體拜加輕震。拆掉只有那種物資跳一下。
    private func cheer(_ done: TribeDone) {
        switch done.deed {
        case .started, .gave:
            rites += 1
            worship = PixelWorship(plot: done.plot, full: done.finished, seq: rites)
            if done.finished {
                finished += 1
            }
            say(line(done))
            calm()
        case .cleared:
            nudge(done.built.typeId)
            say(WordsTribeUI.refunded(done))
        }
    }

    private func line(_ done: TribeDone) -> String {
        if done.finished {
            return WordsTribeUI.built(done)
        }
        return done.deed == .started ? WordsTribeUI.begun(done) : WordsTribeUI.raised(done)
    }

    /// 三種失敗各一句；其他的畫面本來就不會讓人按到，不出字。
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
        default:
            break
        }
    }

    private func lockedLine(_ era: TribeEra) -> String {
        let need = TribeRule.eraMinutes(era) / TribeRule.minutesPerHour
        let hours = max(0, need - (snapshot?.totalHours ?? 0))
        return WordsTribeUI.rowLocked(era, hours: hours)
    }

    // MARK: 那句話、跳一下、拜的訊號

    /// 出一句話，讀屏也念；過 toastSeconds 自己收掉，跳一下的訊號一起收。
    private func say(_ text: String) {
        said += 1
        let mine = said
        toast = TribeToast(id: mine, text: text)
        AccessibilityNotification.Announcement(text).post()
        fading?.cancel()
        fading = Task {
            try? await Task.sleep(for: .seconds(Tokens.TribePage.toastSeconds))
            if !Task.isCancelled, toast?.id == mine {
                toast = nil
                bump = nil
            }
        }
    }

    private func nudge(_ typeId: String) {
        bumps += 1
        bump = TribeBump(typeId: typeId, seq: bumps)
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
