import SwiftUI

/// 截圖走查定格的那一刻："A-end" 是 A 級的面板（LaunchOptions.sackSample 後面那一段）。
struct SackSampleShot: Equatable {
    enum Moment: String {
        /// 還沒按、最高那一級光、字母剛蓋到、演完
        case bell, tier, hit, end
        /// 只有 S：輪著閃、亮相、都拿過了的演完
        case roll, rare, done
        /// 演完而且有技術給的；再加上後面第一拜額頭貼地
        case tech, kneel
    }

    var grade: SackGrade
    var moment: Moment

    init?(_ name: String) {
        let parts = name.split(separator: "-").map(String.init)
        let marks: [String: SackGrade] = ["C": .c, "B": .b, "A": .a, "S": .s]
        guard parts.count == 2, let grade = marks[parts[0]],
              let moment = Moment(rawValue: parts[1]) else { return nil }
        self.grade = grade
        self.moment = moment
    }

    /// 這次打開要停在哪一刻；平常是 nil
    static var now: SackSampleShot? {
        let page = LaunchOptions.value("DOUZHANG_PAGE")
        guard page.hasPrefix(LaunchOptions.sackSample) else { return nil }
        return SackSampleShot(String(page.dropFirst(LaunchOptions.sackSample.count)))
    }

    /// 第幾秒；還沒按的是 nil
    func past(_ plan: SackPlan) -> Double? {
        let late = Tokens.SackSample.late
        return switch moment {
        case .bell: nil
        case .tier: plan.reveal - Tokens.SackSample.early
        case .hit: plan.hit + late
        case .roll: plan.rare.map { $0.shows - Tokens.SackSample.early }
        case .rare: plan.rare.map { $0.shows + Tokens.SackSample.shown }
        case .end, .done, .tech, .kneel: plan.last
        }
    }
}

/// 開包的樣本頁：真的場景上一級按一次看整段（連後面的祭拜），不動存檔、物資不會真的加。
/// 只有開發版與 TestFlight 版從設定頁開得到。首頁接好之後照樣留著：S 很久才遇到一次。
struct SackSamplePage: View {
    private typealias Art = Tokens.SackSample

    var onClose: () -> Void

    @Environment(TribeDesk.self) private var desk: TribeDesk?
    @Environment(\.displayScale) private var displayScale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var play: SackPlay?
    @State private var kneel: PixelKneelPlay?
    @State private var foot = 0.0
    @State private var porter: Int?
    /// 按了哪一級：場景的大小只有 GeometryReader 裡面知道，記下來讓它開
    @State private var wanted: SackGrade?

    var body: some View {
        VStack(spacing: .zero) {
            GeometryReader { proxy in
                let line = proxy.size.height * Art.horizon
                let stage = measure(proxy, line: line)
                ZStack(alignment: .top) {
                    scene(line: line)
                    if let play {
                        SackLayer(play: play) {
                            let now = Date.now.timeIntervalSinceReferenceDate
                            self.play = play.tapped(at: now)
                            kneel?.sack = nil
                        }
                    }
                    head
                }
                .task { await pose(stage) }
                .onChange(of: wanted) { _, grade in
                    if let grade {
                        wanted = nil
                        start(grade, stage: stage)
                    }
                }
            }
            deck
        }
        .background(Tokens.Pixel.soil)
        .ignoresSafeArea()
        .task(id: play) { await clean() }
    }

    private var head: some View {
        PixelSampleStrip()
            .padding(.horizontal, Tokens.Layout.screenMargin)
            .padding(.top, Art.headTop)
            .onGeometryChange(for: CGFloat.self) { proxy in
                proxy.frame(in: .global).maxY
            } action: { found in
                foot = Double(found)
            }
    }

    private var deck: some View {
        SoilDeck {
            ForEach(SackGrade.allCases, id: \.self) { grade in
                Button(WordsSack.level(grade)) { wanted = grade }
                    .buttonStyle(PixelButtonStyle(look: .deck))
            }
            Button(Words.close, action: onClose).buttonStyle(PixelButtonStyle(look: .deck))
        }
    }

    private func scene(line: CGFloat) -> some View {
        let shot = desk?.snapshot
        let empty = [TribePlotState](repeating: .empty, count: TribeRule.plotCount)
        return PixelField(
            era: shot?.era ?? .stone,
            plots: shot?.plots ?? empty,
            folk: folk,
            hasFire: true,
            spirits: [],
            learned: [],
            horizonY: line,
            label: { _ in "" },
            onTap: { _ in },
            kneel: kneel
        )
        .environment(\.folkCheers, play == nil && kneel == nil)
        .environment(\.folkPorter, porter)
        .accessibilityHidden(true)
    }

    private var folk: Int {
        max(Art.folk, desk?.snapshot?.folk ?? 0)
    }

    private func measure(_ proxy: GeometryProxy, line: CGFloat) -> PixelKneelStage {
        let grid = PixelFieldGrid(size: proxy.size, horizonY: line, displayScale: displayScale)
        let frame = proxy.frame(in: .global)
        return PixelKneelStage(
            unit: grid.unit,
            cols: grid.cols,
            heightPx: grid.heightPx,
            horizonPx: grid.horizonPx,
            scale: grid.scale,
            left: frame.minX,
            top: frame.minY,
            width: proxy.size.width
        )
    }

    // MARK: 演

    /// 一打開：挑好誰舉籃子；截圖走查就直接定格
    private func pose(_ stage: PixelKneelStage) async {
        let now = Date.now.timeIntervalSinceReferenceDate
        porter = SackPlace.porter(folk: folk, time: now, cols: stage.cols)
        guard let shot = SackSampleShot.now else { return }
        // 等上面那一排量好，面板才擺得對
        try? await Task.sleep(for: .milliseconds(Params.tickMs))
        start(shot.grade, stage: stage, shot: shot)
    }

    private func start(_ grade: SackGrade, stage: PixelKneelStage, shot: SackSampleShot? = nil) {
        let now = Date.now.timeIntervalSinceReferenceDate
        let gain = sample(grade, shot: shot)
        let seat = SackPlace.seat(porter: porter ?? 0, time: now, stage: stage)
        guard shot?.moment != .bell, var next = SackPlay(
            gain: gain,
            teases: [.berries, .dog, .blueStone],
            start: now,
            place: SackPlace(stage: stage, top: foot, seat: seat),
            isStill: reduceMotion
        ) else { return }
        next.hold = shot?.past(next.plan)
        play = next
        let usual = stage.cue(start: now, folk: folk, amount: gain.amount, home: nil, thrown: nil)
        let plan = PixelKneelPlan(usual.opened(by: next))
        let isDown = shot?.moment == .kneel
        let hold = isDown ? PixelKneelMoment.down.past(in: plan) : next.hold
        kneel = PixelKneelPlay(plan: plan, goods: gain.goods, isStill: reduceMotion, hold: hold)
        kneel?.sack = next.plan
    }

    /// 45 分那一趟，跟原型同一個數字
    private func sample(_ grade: SackGrade, shot: SackSampleShot?) -> TribeGain {
        let extra = Art.extras[grade.rawValue]
        let bonus = shot?.moment == .tech || shot?.moment == .kneel ? Art.tech : 0
        let isRare = grade == .s && shot?.moment != .done
        var gain = TribeGain(
            key: "",
            time: TimeText.nowMillis(),
            typeId: "",
            goods: .stone,
            tagName: WordsPixelSample.sackTag,
            color: .yellow,
            minutes: Art.minutes,
            amount: Int(Art.minutes) + bonus + extra,
            isFirst: false,
            era: nil
        )
        gain.bonus = bonus
        gain.sack = SackOpen(grade: grade, extra: extra, rare: isRare ? .berries : nil)
        return gain
    }

    /// 演完拿掉：先是開包那一層，祭拜走完再換回平常
    private func clean() async {
        guard let play else {
            await homeward()
            return
        }
        guard play.hold == nil else { return }
        let left = play.gone - Date.now.timeIntervalSinceReferenceDate
        try? await Task.sleep(for: .seconds(max(0, left)))
        guard !Task.isCancelled else { return }
        self.play = nil
        kneel?.sack = nil
    }

    private func homeward() async {
        guard let kneel else { return }
        let ends = kneel.plan.cue.start + kneel.ends
        let left = ends - Date.now.timeIntervalSinceReferenceDate
        try? await Task.sleep(for: .seconds(max(0, left)))
        guard !Task.isCancelled else { return }
        self.kneel = nil
        porter = nil
    }
}
