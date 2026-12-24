import SwiftUI

/// 響了之後那一頁（介面改版 DD4）：部落的場景往上推，下面一張羊皮紙的半頁上來（PixelBellSheet）。
/// 半頁寫這趟走完了、換到什麼、收下之後倉庫有幾份，下面是收據那一塊；
/// 收下、再做 15／30 分固定在底部。寫一句是選填，不寫可以直接收下。
/// 收下的兩條路（點主按鈕、把旗子拖下去放開）、延長、存字的規則都沒動，只換長相。
struct BellScreen: View {
    @Environment(AppModel.self) private var model
    @Environment(TribeBook.self) private var book: TribeBook?
    @Environment(TripBook.self) private var trips: TripBook?
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.displayScale) private var displayScale
    @State private var draft = ""
    /// 開著筆記本那張半頁
    @State private var noteOpen = false
    /// 打了字、還沒存的那次：停手 draftSaveMs 才存
    @State private var draftWait: Task<Void, Never>?
    /// 後面的場景要的那一份部落（只看不能點）。首頁那一份這時不在畫面上，這一頁自己拿一份
    @State private var desk = TribeDesk(mapped: false)
    /// 這趟收下會換到什麼：出現時算一次，打字重畫時不重掃紀錄
    @State private var gain: PixelBellGain?
    /// 半頁上來了沒（一出現就上來；減少動態時不補間）
    @State private var raised = false

    var body: some View {
        if let run = model.state.focusRun {
            // 「響了 N 分鐘前」一分鐘才變一次：從響的那一刻起每整分鐘重算，不跟著每一拍的時鐘
            let everyMinute = PeriodicTimelineSchedule(
                from: Store.date(run.endAt),
                by: Params.secondsPerMinute
            )
            TimelineView(everyMinute) { context in
                // 整分鐘那格可能比那一刻早一點點畫；打字等別的原因重畫時排程時刻是舊的：取晚的那個
                let shown = context.date.timeIntervalSince1970 * Params.msPerSecond
                let late = Machine.lateMinutes(
                    model.state,
                    run: run,
                    now: max(shown, TimeText.nowMillis())
                )
                page(run, late: late)
            }
            .sheet(isPresented: $noteOpen) { NotebookSheet(text: $draft) }
            .onAppear { arrive(run) }
            // 切走或殺掉再開，打到一半的字還在：停手就存，切走、離開這頁時等不及的那次當場存
            .onChange(of: draft) { _, next in saveLater(next) }
            .onChange(of: scenePhase) { _, next in
                if next != .active {
                    saveNow()
                }
            }
            .onDisappear(perform: saveNow)
        }
    }

    /// 上面是場景的窗、下面是半頁（PixelBellStack 分）。場景整塊固定這一頁加狀態列那麼高，
    /// 半頁上來時只往上推。RootView 給這一頁左右留了頁面的內距：往外推回去，兩塊才貼到螢幕邊。
    private func page(_ run: FocusRun, late: Int) -> some View {
        GeometryReader { proxy in
            PixelBellStack(raised: raised, displayScale: displayScale) {
                PixelBellScene(tall: proxy.size.height + proxy.safeAreaInsets.top)
                PixelBellSheet(
                    run: run,
                    late: late,
                    draft: draft,
                    gain: gain,
                    onNote: { noteOpen = true },
                    onKeep: keep,
                    onFlow: { minutes in flow(minutes) }
                )
            }
        }
        .environment(desk)
        .padding(.horizontal, -Tokens.Space.screen)
    }

    /// 這一頁出現：帶回存著的那句、算一次部落與這趟換到什麼，半頁上來。
    private func arrive(_ run: FocusRun) {
        draft = run.draft
        if let book, book.isOn {
            desk.refresh(model.state, book: book, trips: trips, now: TimeText.nowMillis())
            gain = PixelBellGain.find(
                model.state,
                run: run,
                tree: book.tree,
                stocks: desk.snapshot?.stocks ?? []
            )
        }
        withAnimation(reduceMotion ? nil : Tokens.Motion.transition) { raised = true }
    }

    private func saveLater(_ text: String) {
        draftWait?.cancel()
        draftWait = nil
        // 跟存著的一樣（剛打開帶回舊的那句、刪回原樣）：不用再寫一次
        guard text != model.state.focusRun?.draft else { return }
        draftWait = Task {
            try? await Task.sleep(for: .milliseconds(Params.draftSaveMs))
            guard !Task.isCancelled else { return }
            draftWait = nil
            model.setDraft(text)
        }
    }

    /// 還在等的那次當場存；沒有在等就什麼都不寫。
    private func saveNow() {
        guard let waiting = draftWait else { return }
        waiting.cancel()
        draftWait = nil
        model.setDraft(draft)
    }

    /// 收下帶著字走，收完這趟就沒了：等著的那次不用再存。點收下、把旗子拖下去放開都走這裡。
    private func keep() {
        draftWait?.cancel()
        draftWait = nil
        model.keep(text: draft)
    }

    /// 再做一下不帶字，用的是存著的那句：先把等著的存進去。
    private func flow(_ minutes: Int) {
        saveNow()
        model.flow(minutes: minutes)
    }
}
