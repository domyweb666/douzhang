import SwiftUI

/// 主畫面現在開著哪張半頁。end 帶著打開那一刻固定的判斷：那時開始不到五分鐘嗎。
enum HomeSheet: Identifiable, Hashable {
    case note, end(early: Bool), voidReason, tag, sound, doing

    var id: Self {
        self
    }
}

/// 主畫面。三態：待機、計時中、休息（鈴響是另一頁 BellScreen）。
/// 待機：整頁後面是部落（12-22 起，番茄堆從首頁拿下來了）；在做什麼、大時間（點了改長度）、
/// 背景音、開始、標籤、物資列浮在天空上，下面是可以點的地。
/// 計時中與休息是「番茄就是時鐘」：左上標籤，中間一圈進度環圍著那顆番茄，時間在環下面。
/// 計時中點畫面空白處就記一筆、點左上膠囊改在做什麼、右上結束；下面一排背景音、記一筆、聚焦。
/// 計時中後面也是部落，只看不能點，天色跟著進度變亮；休息有一張卡講這顆換到什麼，點了開整頁部落。
struct HomeScreen: View {
    @Environment(AppModel.self) private var model
    @Environment(Purchases.self) private var shop
    @State private var sheet: HomeSheet?
    /// 開著改長度的整頁刻度尺
    @State private var dialing = false
    /// 部落的畫面共用的那一份（算好的內容、開著哪塊地、那句話）
    @State private var desk = TribeDesk()
    /// 開著整頁部落（休息畫面那張卡打開的）
    @State private var inTribe = false

    var body: some View {
        content
            // 部落：右上角的時代鈕與日記、最上面那句話、整頁部落；設定裡關掉就都不畫（HomeTribe 自己判斷）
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
    }

    @ViewBuilder private var content: some View {
        let state = model.state
        if let run = state.focusRun {
            VStack(spacing: .zero) {
                focusBar(run)
                FocusRing(run: run) {
                    sheet = .note
                }
                focusActions(run)
            }
            // 計時中後面也是部落：把這一頁的框送給背景算地平線（待機那頁的做法），部落關掉就不畫
            .anchorPreference(key: TribeSkylineKey.self, value: .bounds) { $0 }
            .backgroundPreferenceValue(TribeSkylineKey.self) { frame in
                HomeTribeDawn(run: run, frame: frame)
            }
        } else if let run = state.restRun, model.phase == .rest {
            VStack(spacing: .zero) {
                TagChip(
                    type: Machine.typeOf(state, run.typeId),
                    tint: state.tint(typeId: run.typeId)
                )
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, Tokens.Space.m)
                RestRing(run: run)
                TribeGainCard(run: run) { inTribe = true }
                    .padding(.bottom, Tokens.Layout.group)
                BigButton(label: Words.backFromRestButton) { model.backFromRest() }
                bottomRoom
            }
        } else {
            HomeIdle(
                type: idleType,
                onTag: { sheet = .tag },
                onDoing: { sheet = .doing },
                onTime: { dialing = true },
                onSound: { sheet = .sound }
            )
            // 整頁部落在後面：只在待機掛上。空白處的點擊會穿過前景落到地塊上。
            // 整頁部落蓋在上面時（休息到點回到待機），底下這一個停著、不開半頁
            .backgroundPreferenceValue(TribeSkylineKey.self) { skyline in
                HomeTribeBack(skyline: skyline, covered: inTribe)
            }
        }
    }

    /// 待機選中的標籤：開始鈕開它、刻度尺改它的長度。
    private var idleType: TagType {
        Machine.typeOf(model.state, model.state.settings.typeId)
    }

    /// 計時中最上面那條：左邊膠囊（點了改在做什麼），右邊「結束」。休息時只有膠囊，不能點。
    private func focusBar(_ run: FocusRun) -> some View {
        let state = model.state
        return HStack(spacing: Tokens.Layout.group) {
            TagChip(
                type: Machine.typeOf(state, run.typeId),
                tint: state.tint(typeId: run.typeId),
                doing: run.doing
            ) {
                sheet = .doing
            }
            Spacer(minLength: .zero)
            SoftPill(label: Words.endShort, a11yLabel: Words.endThis, danger: true) {
                openEnd()
            }
            // 先給它位子：那句再長也只截斷自己
            .layoutPriority(1)
        }
        // 字再放大，兩顆膠囊一排就放不下了
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .padding(.top, Tokens.Layout.pageTop)
    }

    private var bottomRoom: some View {
        Spacer().frame(height: Tokens.Layout.bottomClear + Tokens.Space.m)
    }

    /// 計時中拇指下那一排：背景音、記一筆、聚焦（買了完整版才有，沒有就剩兩顆置中）。
    private func focusActions(_ run: FocusRun) -> some View {
        let ambience = model.state.settings.ambience
        let noted = run.notes.count + run.pings.count
        return HStack(spacing: Tokens.Layout.section) {
            RoundIconButton(
                face: .line(.music),
                label: Words.ambienceChip(ambience),
                a11yLabel: Words.ambienceTitle,
                a11yValue: Words.ambienceKind(ambience),
                action: { sheet = .sound }
            )
            .frame(width: Tokens.Home.roundColumn)
            RoundIconButton(
                face: .line(.pencil),
                label: Words.quickNote,
                a11yLabel: Words.quickNote,
                a11yValue: noted > 0 ? Words.jotCount(noted) : "",
                action: { sheet = .note }
            )
            .frame(width: Tokens.Home.roundColumn)
            if shop.allows(.zen) {
                RoundIconButton(
                    face: .line(.focus),
                    label: Words.zenShort,
                    a11yLabel: Words.zenEnter,
                    action: { model.enterZen() }
                )
                .frame(width: Tokens.Home.roundColumn)
            }
        }
        .padding(.bottom, Tokens.Layout.section)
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
