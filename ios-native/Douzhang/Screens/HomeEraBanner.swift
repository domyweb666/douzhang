import SwiftUI

/// 換時代的布條掛在哪：首頁四態外面，中線對著大時間。
/// 平常沒有東西；待機與休息都看得到（按「回來了」照演），又開始計時就收掉（PixelEraPlay.showsBanner）。
/// 只是看的：不擋點擊、讀屏略過（那句話由 TribeDesk 念一次）。
struct HomeEraBanner: View {
    var frames: HomeFrames
    /// 「下一樣」那一顆連留白多高
    var goalTall: CGFloat
    @Environment(TribeDesk.self) private var desk: TribeDesk?

    var body: some View {
        if let play = desk?.epoch.play, play.showsBanner, let sky = frames.sky {
            GeometryReader { proxy in
                EraBanner(play: play)
                    .position(
                        x: proxy.size.width / 2,
                        y: HomeSkyline.clockMid(sky: proxy[sky], goal: goalTall)
                    )
            }
            // 字最大到哪跟首頁一樣（HomePage）
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }
}

/// 大時間下面那一行（休息的「換到什麼」、待機的「這趟換什麼」）：布條蓋著的時候先看不到，
/// 開始收的時候再出來。位子留著，地平線不會跳。
struct HomeEraCovered: ViewModifier {
    @Environment(TribeDesk.self) private var desk: TribeDesk?

    private var isCovered: Bool {
        desk?.epoch.play?.coversLine == true
    }

    func body(content: Content) -> some View {
        content
            .opacity(isCovered ? 0 : 1)
            .animation(Tokens.Motion.transition, value: isCovered)
    }
}

/// 出現的那一刻往下展開，開始收的時候捲回去。減少動態直接是全開的，直接不見。
private struct EraBanner: View {
    var play: PixelEraPlay
    @State private var opened = 0.0
    @State private var folded = 0.0

    /// 不會動的：減少動態、截圖定格
    private var fixed: Double? {
        play.isStill ? 1 : play.hold.map { play.plan.banner(at: $0) ?? 0 }
    }

    var body: some View {
        EraBannerRoll(
            era: play.plan.cue.into,
            opened: fixed ?? opened,
            folded: fixed == nil ? folded : 0,
            isFixed: fixed != nil
        )
        .onAppear {
            guard fixed == nil else { return }
            withAnimation(Tokens.Motion.steady(Tokens.Era.flagIn)) { opened = 1 }
        }
        .onChange(of: play.paces.isFolding) { _, folds in
            guard folds, fixed == nil else { return }
            withAnimation(Tokens.Motion.steady(Tokens.Era.flagOut)) { folded = 1 }
        }
    }
}

/// 展開幾成由 SwiftUI 一格一格補（opened、folded 都是照時間走的 0 到 1），快慢跟 PixelEraPlan.banner 同一條。
private struct EraBannerRoll: View, Animatable {
    var era: TribeEra
    var opened: Double
    var folded: Double
    /// 定格的 opened 已經是算好的成數，不再換算
    var isFixed: Bool

    var animatableData: AnimatablePair<Double, Double> {
        get { AnimatablePair(opened, folded) }
        set {
            opened = newValue.first
            folded = newValue.second
        }
    }

    private var share: Double {
        guard !isFixed else { return opened }
        return PixelTurn.slowing(opened) * (1 - PixelTurn.smooth(folded))
    }

    var body: some View {
        let cells: CGFloat = (Tokens.Flag.tall * CGFloat(share) / Tokens.Flag.cell).rounded()
        EraCloth(era: era)
            .frame(height: cells * Tokens.Flag.cell, alignment: .top)
            .clipped()
            .overlay(alignment: .top) {
                EraRod().offset(y: -Tokens.Flag.rodLift)
            }
            .overlay(alignment: .bottom) {
                EraRod().offset(y: Tokens.Flag.rod - Tokens.Flag.rodLift)
            }
            // 上面那根桿子不動，往下展開
            .frame(height: Tokens.Flag.tall, alignment: .top)
    }
}

/// 整塊布與兩行字，全開的樣子。
private struct EraCloth: View {
    var era: TribeEra

    var body: some View {
        VStack(spacing: Tokens.Flag.gap) {
            Text(WordsTribeUI.eraIn(era))
                .font(Tokens.Flag.title)
                .foregroundStyle(Tokens.Flag.titleInk)
            Text(WordsTribeUI.rowOpened)
                .font(Tokens.Flag.sub)
                .foregroundStyle(Tokens.Flag.subInk)
        }
        .lineLimit(1)
        .minimumScaleFactor(Tokens.Flag.shrink)
        .padding(.horizontal, Tokens.Flag.side)
        .frame(width: Tokens.Flag.wide, height: Tokens.Flag.tall)
        .background { Canvas { context, size in paint(&context, size: size) } }
    }

    private func paint(_ context: inout GraphicsContext, size: CGSize) {
        let whole = CGRect(origin: .zero, size: size)
        context.fill(Path(whole), with: .color(Tokens.Pixel.line))
        let cloth = whole.insetBy(dx: Tokens.Flag.edge, dy: 0)
        context.fill(Path(cloth), with: .color(Tokens.Flag.cloth))
        let inner = whole.insetBy(dx: Tokens.Flag.inset, dy: Tokens.Flag.inset)
        context.fill(Path(inner), with: .color(Tokens.Flag.clothHi))
        context.fill(studs(size), with: .color(Tokens.Flag.stud))
    }

    /// 上下兩排金釘，左右對稱
    private func studs(_ size: CGSize) -> Path {
        let cell = Tokens.Flag.cell
        let room: CGFloat = size.width - Tokens.Flag.studSide * 2 - cell
        let step: CGFloat = room / CGFloat(Tokens.Flag.studs - 1)
        let low: CGFloat = size.height - Tokens.Flag.studTop - cell
        var path = Path()
        for index in 0 ..< Tokens.Flag.studs {
            let left: CGFloat = Tokens.Flag.studSide + (CGFloat(index) * step).rounded()
            for top in [Tokens.Flag.studTop, low] {
                path.addRect(CGRect(x: left, y: top, width: cell, height: cell))
            }
        }
        return path
    }
}

/// 桿子：線色包著一條木頭，左右比布寬一點。
private struct EraRod: View {
    var body: some View {
        Rectangle()
            .fill(Tokens.Pixel.line)
            .overlay {
                Rectangle()
                    .fill(Tokens.Flag.timber)
                    .padding((Tokens.Flag.rod - Tokens.Flag.wood) / 2)
            }
            .frame(width: Tokens.Flag.wide + Tokens.Flag.rodOver * 2, height: Tokens.Flag.rod)
    }
}

/// 左上時代牌子換字的那一刻往上跳一下（PixelEraPlan.plateHop）。平常是原樣；減少動態不跳。
struct EraPlateHop: ViewModifier {
    var play: PixelEraPlay?
    @State private var lifts = false

    private var isPosed: Bool {
        guard let play, let hold = play.hold else { return false }
        return play.plan.plateHop(at: hold) > 0
    }

    func body(content: Content) -> some View {
        content
            .offset(y: lifts || isPosed ? -CGFloat(Tokens.Era.plateHop) : 0)
            .onChange(of: play?.paces.isFlagged ?? false) { _, isFlagged in
                guard isFlagged, play?.scenery != nil else { return }
                lifts = true
                Task {
                    try? await Task.sleep(for: .seconds(Tokens.Era.plateTime))
                    lifts = false
                }
            }
    }
}
