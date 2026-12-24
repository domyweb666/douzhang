import SwiftUI

/// 一張貼紙的詳情（照豆鍵 AchievementDetailView）：日期膠囊、名稱、條件、大貼紙。
/// 大貼紙可以用手指拖著轉（有上限角度，放開彈回），一條斜的反光跟著角度走、只落在貼紙上。
/// 新拿到的打開時貼紙「啪」貼上來。減少動態開著：不轉、不貼、不寫「拖著轉轉看」。
struct AchievementDetail: View {
    let item: VeggieAchievement

    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// 已經貼好了。新拿到的（還沒看過）一開始是 false，打開時貼上來
    @State private var stuck: Bool
    @State private var tilt = StickerTilt.rest
    /// 這次拖動開始時的角度；沒在拖是 nil
    @State private var dragStart: StickerTilt?

    init(item: VeggieAchievement, startsFresh: Bool) {
        self.item = item
        _stuck = State(initialValue: !startsFresh)
    }

    var body: some View {
        let look = AchievementLook(model)
        let date = look.date(item)
        let got = date != nil
        VStack(spacing: .zero) {
            capsule(look, date: date)
            Text(Words.achievementShownTitle(item, got: got))
                .font(Tokens.Fonts.title)
                .foregroundStyle(Tokens.PixelSettings.onSoil)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, Tokens.Space.l)
                .accessibilityAddTraits(.isHeader)
            Text(Words.achievementShownDetail(item, got: got))
                .font(Tokens.Fonts.body)
                .foregroundStyle(Tokens.PixelSettings.onSoilSub)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, Tokens.Space.s)
            stage(got: got, percent: look.percent(item))
            if !reduceMotion {
                Text(got ? Words.achievementHintGot : Words.achievementHintLocked)
                    .font(Tokens.Fonts.caption)
                    .foregroundStyle(Tokens.PixelSettings.onSoilDim)
                    .padding(.bottom, Tokens.Space.m)
                    .accessibilityHidden(true)
            }
            Button(Words.close) { dismiss() }
                .buttonStyle(AchievementButtonStyle())
        }
        .padding(.horizontal, Tokens.Space.section)
        .padding(.top, Tokens.Space.xl)
        .padding(.bottom, Tokens.Space.card)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { backdrop(got: got) }
        .onAppear(perform: appear)
    }

    /// 土色的底，大貼紙後面一圈亮光（拿到的亮一點）
    private func backdrop(got: Bool) -> some View {
        ZStack {
            Tokens.Pixel.soil
            RadialGradient(
                colors: [got ? Tokens.Achieve.glowGot : Tokens.Achieve.glowLocked, .clear],
                center: Tokens.Achieve.glowCenter,
                startRadius: .zero,
                endRadius: Tokens.Achieve.glowRadius
            )
        }
        .ignoresSafeArea()
    }

    /// 「2026/12/13 拿到」「6／10」「還沒拿到」
    private func capsule(_ look: AchievementLook, date: Date?) -> some View {
        let text = if let date {
            Words.achievementGotOn(date)
        } else {
            look.count(item) ?? Words.achievementNotYet
        }
        let color = date != nil ? Tokens.Pixel.gold : Tokens.PixelSettings.onSoilSub
        return AchievementPill(text: text, color: color)
    }

    /// 放大貼紙的地方。整塊都能拖（手指不用剛好按在貼紙上）
    private func stage(got: Bool, percent: Int?) -> some View {
        GeometryReader { geo in
            let side = min(
                min(geo.size.width, geo.size.height) * Tokens.Achieve.detailShare,
                Tokens.Achieve.detailMax
            )
            sticker(side, got: got, percent: percent)
                .frame(width: geo.size.width, height: geo.size.height)
        }
        .frame(minHeight: Tokens.Achieve.stageMin)
        .contentShape(Rectangle())
        .gesture(turn, including: reduceMotion ? .none : .all)
    }

    private func sticker(_ side: CGFloat, got: Bool, percent: Int?) -> some View {
        let lean = Tokens.Achieve.perspective
        return StickerView(item: item, got: got, size: side, percent: percent)
            .overlay { glare(got: got) }
            .rotationEffect(.degrees(Tokens.Achieve.detailTilt))
            .rotation3DEffect(.degrees(tilt.y), axis: (x: 0, y: 1, z: 0), perspective: lean)
            .rotation3DEffect(.degrees(tilt.x), axis: (x: 1, y: 0, z: 0), perspective: lean)
            .scaleEffect(stuck ? 1 : Tokens.Achieve.stickScale)
            .rotationEffect(.degrees(stuck ? 0 : Tokens.Achieve.stickTurn))
            .offset(y: stuck ? 0 : Tokens.Achieve.stickLift)
            .opacity(stuck ? 1 : 0)
    }

    /// 反光：一條斜的亮帶，左右轉時從一邊掃到另一邊；用貼紙圖本身當遮罩，只亮在貼紙形狀上
    private func glare(got: Bool) -> some View {
        let center = Tokens.Achieve.glareCenter(tilt.y)
        let span = Tokens.Achieve.glareSpan
        return LinearGradient(
            stops: Tokens.Achieve.glareStops,
            startPoint: UnitPoint(x: center - span, y: Tokens.Achieve.glareTop),
            endPoint: UnitPoint(x: center + span, y: Tokens.Achieve.glareBottom)
        )
        .mask {
            StickerView.image(item)
                .resizable()
                .scaledToFit()
        }
        .opacity(got ? 1 : Tokens.Achieve.glareLocked)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// 拖著轉：只有一個 DragGesture(minimumDistance: 0)，不疊點擊手勢（疊了拖要走約 45 點才成立）。
    /// 上下拖轉 X 軸、左右拖轉 Y 軸，各自有上限；放開彈回原本的角度
    private var turn: some Gesture {
        DragGesture(minimumDistance: .zero)
            .onChanged { value in
                let start = dragStart ?? tilt
                if dragStart == nil {
                    dragStart = tilt
                }
                let per = Tokens.Achieve.tiltPerPoint
                tilt = StickerTilt(
                    x: StickerTilt.clamp(start.x - value.translation.height * per),
                    y: StickerTilt.clamp(start.y + value.translation.width * per)
                )
            }
            .onEnded { _ in
                dragStart = nil
                withAnimation(Tokens.Achieve.settle) {
                    tilt = .rest
                }
            }
    }

    private func appear() {
        model.achievements.markSeen(item.id)
        guard !stuck else { return }
        if reduceMotion {
            stuck = true
        } else {
            withAnimation(Tokens.Achieve.stick) {
                stuck = true
            }
        }
    }
}

/// 大貼紙的角度（度）。沒人碰時微微斜著放（照原型）
private struct StickerTilt: Equatable {
    static let rest = StickerTilt(x: Tokens.Achieve.restX, y: Tokens.Achieve.restY)

    var x: Double
    var y: Double

    static func clamp(_ degrees: Double) -> Double {
        min(Tokens.Achieve.tiltLimit, max(-Tokens.Achieve.tiltLimit, degrees))
    }
}
