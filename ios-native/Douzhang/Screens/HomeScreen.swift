import SwiftUI

/// 主畫面現在開著哪張半頁。end 帶著打開那一刻固定的判斷：那時開始不到五分鐘嗎。
enum HomeSheet: Identifiable, Hashable {
    case note, end(early: Bool), voidReason, tag, sound, doing

    var id: Self {
        self
    }
}

/// 主畫面。三態：待機、計時中、休息（鈴響是另一頁 BellScreen）。12-24 介面改版 DD2 起三態是同一個版面
/// （HomePage）：上面天空、後面部落的場景、最下面土層操作列。
/// 待機：物資條、在做什麼、大時間（點了改長度）、這趟換什麼在天空上，下面是可以點的地；
/// 土層是背景音、開始、標籤。左上時代牌子開日記，右上開科技樹（HomeTribe 疊的）。
/// 計時中：左上標籤、右上聚焦模式，大時間點一下記一筆，太陽沿弧線走（畫在場景裡）；
/// 土層是背景音、記一筆、結束。後面的部落只看不能點，天色跟著進度變亮。
/// 休息：跟待機同一個場景，這趟換到什麼寫成一行；點那一行或點部落都開整頁部落。土層是「回來了」。
struct HomeScreen: View {
    @Environment(AppModel.self) private var model
    @State private var sheet: HomeSheet?
    /// 開著改長度的整頁刻度尺
    @State private var dialing = false
    /// 部落的畫面共用的那一份（算好的內容、開著哪塊地、那句話）
    /// 首頁這一份不算地圖（12-24 退場），以前多搬回來的物資單獨算
    @State private var desk = TribeDesk(mapped: false)
    /// 開著整頁部落（休息畫面那張卡打開的；從休息開樹選了要蓋的，樹收好之後也開它）
    @State private var inTribe = false

    var body: some View {
        content
            // 部落：時代鈕與日記、科技樹、最上面那句話、整頁部落；設定裡關掉就都不畫（HomeTribe 自己判斷）
            .modifier(HomeTribe(desk: desk, cover: $inTribe))
            // 手感層：作廢的番茄變回種子、記下的紙條飛進口袋、拖著放開的那顆接著掉。只是畫，不擋操作
            .modifier(HomeFeel(sheetOpen: sheet != nil))
            .sheet(item: $sheet) { which in sheetBody(which) }
            .fullScreenCover(isPresented: $dialing) {
                TimeDialScreen(type: idleType, len: model.idleLen(idleType))
            }
            // 換態（響了、作廢、休息到點）時，開著的半頁與刻度尺跟著收掉
            .onChange(of: model.phase) { _, _ in
                sheet = nil
                dialing = false
            }
            // 從聚焦模式按「記一筆」「結束這顆」回來：直接開那張，開了就清掉，下一顆不會自己跳出來
            .onChange(of: model.homeSheetRequest, initial: true) { _, request in
                guard let request else { return }
                sheet = request
                model.homeSheetRequest = nil
            }
            .task { await openForShot() }
    }

    /// 開發版截圖走查：排版好了再開，跟用手點同一條路。
    private func openForShot() async {
        guard let shot = LaunchOptions.homeShot else { return }
        try? await Task.sleep(for: .milliseconds(Params.tickMs * 2))
        switch shot {
        case .sound: sheet = .sound
        case .doing: sheet = .doing
        case .tag: sheet = .tag
        case .dial: dialing = true
        case .note: sheet = .note
        case .end: openEnd()
        case .voidReason: sheet = .voidReason
        }
    }

    @ViewBuilder private var content: some View {
        let state = model.state
        if let run = state.focusRun {
            HomePage {
                HomeFocus(run: run, onDoing: { sheet = .doing }, onNote: { sheet = .note })
            } back: { frame in
                // 計時中後面也是部落，只看不能點；部落關掉就只鋪紙
                HomeTribeDawn(run: run, frame: frame)
            } deck: {
                HomeFocusDeck(
                    run: run,
                    onSound: { sheet = .sound },
                    onNote: { sheet = .note },
                    onEnd: { openEnd() }
                )
            }
        } else if let run = state.restRun, model.phase == .rest {
            HomePage {
                HomeRest(run: run) { inTribe = true }
            } back: { skyline in
                // 休息後面的部落只看；點它跟點那一行一樣，開整頁部落
                HomeTribeBack(skyline: skyline, covered: inTribe || desk.tree.isOpen) {
                    inTribe = true
                }
            } deck: {
                HomeDeckMain(label: Words.backFromRestButton) { model.backFromRest() }
            }
        } else {
            HomePage {
                HomeIdle(type: idleType, onDoing: { sheet = .doing }, onTime: { dialing = true })
            } back: { skyline in
                // 空白處的點擊會穿過天空那一塊落到地塊上。
                // 整頁部落或樹頁蓋在上面時，底下這一個停著、不開半頁
                HomeTribeBack(skyline: skyline, covered: inTribe || desk.tree.isOpen)
            } deck: {
                HomeIdleDeck(type: idleType, onSound: { sheet = .sound }, onTag: { sheet = .tag })
            }
        }
    }

    /// 待機選中的標籤：開始鈕開它、刻度尺改它的長度。
    private var idleType: TagType {
        Machine.typeOf(model.state, model.state.settings.typeId)
    }

    @ViewBuilder
    private func sheetBody(_ which: HomeSheet) -> some View {
        switch which {
        case .note: noteSheet
        case let .end(early): endSheet(early: early)
        case .voidReason: VoidSheet { reason, text in model.voidBean(reason: reason, text: text) }
        case .tag: TagPickSheet()
        case .sound: SoundSheet()
        case .doing: DoingSheet()
        }
    }

    private var noteSheet: some View {
        NoteSheet(
            onJot: { model.jot($0) },
            onAmend: { from, into, text in model.amendJot(from: from, into: into, text: text) }
        )
    }

    /// 打開「結束這顆」那一刻固定判斷：4:59 看到「停下來」，按下去就照停下來辦，不會變成記一筆作廢。
    private func openEnd() {
        guard let run = model.state.focusRun else { return }
        sheet = .end(early: Machine.stoppedEarly(run, now: TimeText.nowMillis()))
    }

    private func endSheet(early: Bool) -> some View {
        EndSheet(
            isDone: model.state.focusRun?.done ?? false,
            early: early,
            onDoneEarly: { model.markDone() },
            onVoid: {
                if early {
                    sheet = nil
                    model.stopEarly()
                } else {
                    sheet = .voidReason
                }
            }
        )
    }
}
