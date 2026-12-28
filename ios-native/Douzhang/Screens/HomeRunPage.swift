import SwiftUI

/// 計時中與鈴響共用的那一頁：同一個 HomePage，只換上面的字與土層的鈕。
/// 後面的部落不在這裡：四態共用一個，由 HomeScreen 掛（HomeTribeScene）。
/// 兩態不能拆成兩個分支：打到一半的字、算好的物資都記在這一頁，換一頁就沒了。
/// 鈴響時 HomeFocus 還在原位（看不到、點不到、讀屏略過）：天空那一塊的高度一直由它決定，地平線才不會動。
/// 收下的兩條路（點主按鈕、把 +N 拖下去放開）、延長、存字的規則跟原本的鈴響頁一樣。
struct HomeRunPage: View {
    var run: FocusRun
    var onSheet: (HomeSheet) -> Void
    var onEnd: () -> Void
    @Environment(AppModel.self) private var model
    @Environment(TribeBook.self) private var book: TribeBook?
    @Environment(TribeDesk.self) private var desk: TribeDesk?
    @Environment(TripBook.self) private var trips: TripBook?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var draft: String
    /// 開著筆記本那張半頁
    @State private var noteOpen = false
    /// 打了字、還沒存的那次：停手 draftSaveMs 才存
    @State private var draftWait: Task<Void, Never>?
    /// 這趟收下會換到什麼。計時中就先算好：響的那一刻才算，大數字會先閃一下別的
    @State private var gain: PixelBellGain?
    /// 剛響那一小段：土層的鈕先不收點擊
    @State private var isShut = false

    /// 殺掉再開，打到一半的那句還在：一開始就帶著存的那句，「今天」那條才不會先一行再變兩行。
    init(run: FocusRun, onSheet: @escaping (HomeSheet) -> Void, onEnd: @escaping () -> Void) {
        self.run = run
        self.onSheet = onSheet
        self.onEnd = onEnd
        _draft = State(initialValue: run.draft)
    }

    private var isRinging: Bool {
        model.phase == .bell
    }

    var body: some View {
        page
            .modifier(BellPull(isOn: isRinging, onKeep: keep))
            .sheet(isPresented: $noteOpen) { NotebookSheet(text: $draft, run: run) }
            .onChange(of: gainSource, initial: true) { _, _ in findGain() }
            .onChange(of: bringsSack, initial: true) { _, brings in desk?.bringsSack = brings }
            .onChange(of: isRinging, initial: true) { _, rings in
                if rings {
                    shutBriefly()
                }
            }
            // 切走或殺掉再開，打到一半的字還在：停手就存，切走、離開這頁時等不及的那次當場存
            .onChange(of: draft) { _, next in saveLater(next) }
            .onChange(of: scenePhase) { _, next in
                if next != .active {
                    saveNow()
                }
            }
            .onDisappear(perform: saveNow)
    }

    private var page: some View {
        let ringing = isRinging
        return HomePage {
            HomeFocus(run: run, onDoing: { onSheet(.doing) }, onNote: { onSheet(.note) })
                .opacity(ringing ? 0 : 1)
                .allowsHitTesting(!ringing)
                .accessibilityHidden(ringing)
                .overlay(alignment: .top) {
                    if ringing {
                        HomeBellSky(run: run, gain: gain, draft: draft, onNote: openNote)
                    }
                }
        } front: { frame in
            if ringing {
                HomeBellToday(
                    run: run,
                    draft: draft,
                    frame: frame,
                    hasSack: bringsSack,
                    onNote: openNote
                )
            }
        } deck: {
            if ringing {
                HomeBellDeck(run: run, isShut: isShut, onKeep: keep) { minutes in
                    flow(minutes)
                }
            } else {
                HomeFocusDeck(
                    run: run,
                    onSound: { onSheet(.sound) },
                    onNote: { onSheet(.note) },
                    onEnd: onEnd
                )
            }
        }
    }

    private func openNote() {
        noteOpen = true
    }

    // MARK: 換到什麼

    /// 算換到什麼要看的東西：這幾樣變了才重算，打字重畫時不重掃紀錄。
    private struct GainSource: Equatable {
        var isOn: Bool
        var typeId: String
        var minutes: Double
        var stocks: [TribeStock]
        var loads: [GroveLoad]
        var tree: TreeLog?
    }

    private var gainSource: GainSource {
        GainSource(
            isOn: book?.isOn ?? false,
            typeId: run.typeId,
            minutes: run.len + run.flowMin,
            stocks: desk?.snapshot?.stocks ?? [],
            loads: desk?.snapshot.map(Grove.plan) ?? [],
            tree: book?.tree
        )
    }

    private func findGain() {
        guard let book, book.isOn else {
            gain = nil
            return
        }
        gain = PixelBellGain.find(
            model.state,
            run: run,
            plots: book.plots,
            tree: book.tree,
            stocks: desk?.snapshot?.stocks ?? [],
            loads: desk?.snapshot.map(Grove.plan) ?? []
        )
    }

    /// 這一趟扛得回一包：跟規則層同一個資格（夠長、換得到東西）。幾級要收下才知道
    private var bringsSack: Bool {
        gain != nil && run.len + run.flowMin >= SackRule.minMinutes
    }

    // MARK: 剛響那一小段

    /// 人看著它響：「記一筆」的位置變成「收下」，手指可能正要落下去。早就響了才回來的不擋。
    private func shutBriefly() {
        guard TimeText.nowMillis() - run.endAt < Params.bellBuzzWindowMs else { return }
        isShut = true
        Task {
            try? await Task.sleep(for: .milliseconds(Params.bellShutMs))
            isShut = false
        }
    }

    // MARK: 存字、收下、延長

    private func saveLater(_ text: String) {
        draftWait?.cancel()
        draftWait = nil
        // 跟存著的一樣（刪回原樣）：不用再寫一次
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

    /// 收下帶著字走，收完這趟就沒了：等著的那次不用再存。點收下、把 +N 拖下去放開都走這裡。
    private func keep() {
        draftWait?.cancel()
        draftWait = nil
        // 拖著放開的那顆這裡就拿走：沒有要演（部落關掉）也不留給下一次
        let toss = FeelCues.shared.take()
        let before = model.state
        // 收下後再拿，「今天」那條會多一趟
        let now = TimeText.nowMillis()
        let faces = BellFaces(before, run: run, gain: gain, draft: draft, now: now)
        // 鈴響頁上寫的就是這一份：照它記，帶回來的才跟看到的一樣
        let plan = book.flatMap { desk?.plan($0, sheet: trips?.sheet) }
        model.keep(text: draft, plan: plan)
        if model.state.days != before.days {
            kneel(toss, faces: faces)
        }
    }

    /// 全村跪拜：在同一下裡重算部落、排好這一場，換頁的第一格就是演的樣子。部落關掉不演。
    private func kneel(_ toss: Toss?, faces: BellFaces) {
        guard let desk, let book, book.isOn else { return }
        let now = TimeText.nowMillis()
        let era = desk.snapshot?.era
        desk.refresh(model.state, book: book, trips: trips, now: now)
        desk.keptDays = model.state.days
        desk.beginKneel(TribeKept(
            home: FeelCues.shared.token,
            toss: toss,
            isResting: model.phase == .rest,
            isStill: reduceMotion,
            now: now,
            token: toss?.token ?? FeelCues.shared.face,
            faces: faces,
            era: era
        ))
    }

    /// 再做一下不帶字，用的是存著的那句：先把等著的存進去。
    private func flow(_ minutes: Int) {
        saveNow()
        model.flow(minutes: minutes)
    }
}
