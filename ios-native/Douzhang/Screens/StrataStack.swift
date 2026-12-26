import SwiftUI

/// 地面與地窖現在在哪：這一趟怎麼走、一共要走幾點。StrataView 拿著往下傳，
/// 出發與停好才換，不是每格換：每格要動的那幾塊自己掛 StrataClock。
struct StrataPlace: Equatable {
    var glide = StrataGlide(isBelow: false)
    /// 主畫面土層的上緣到地窖草地的下緣
    var deep = 0.0
}

private struct StrataPlaceKey: EnvironmentKey {
    static let defaultValue = StrataPlace()
}

extension EnvironmentValues {
    var strata: StrataPlace {
        get { self[StrataPlaceKey.self] }
        set { self[StrataPlaceKey.self] = newValue }
    }
}

/// 地窖草地的框（下緣就是那條線）往上送，跟土層的上緣一起算要走幾點。
struct CellarTurfKey: PreferenceKey {
    static let defaultValue: Anchor<CGRect>? = nil

    static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) {
        value = value ?? nextValue()
    }
}

/// 只在畫的時候往下挪（負的往上）。一定要配 ignoredByLayout：用 offset 的話每一格都當成換了位置，
/// 鋪到安全區外面的底會縮回來、量框的那幾塊（場景的地平線）會跟著重算。
/// 按得到的地方也留在停好的位置：剛出發就點得到新的那一邊。
struct StrataShift: GeometryEffect {
    var down: CGFloat

    func effectValue(size _: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: .zero, y: down))
    }
}

/// 走的時候每一格叫一次，給出發幾秒；停好了就不再動。裡面只准換位移與透明度。
struct StrataClock<Content: View>: View {
    var glide: StrataGlide
    @ViewBuilder var content: (Double) -> Content

    var body: some View {
        TimelineView(.animation(paused: !glide.isMoving)) { timeline in
            content(glide.past(at: timeline.date.timeIntervalSinceReferenceDate))
        }
    }
}

/// 兩層疊在一起、一起往上移。主畫面一直都在同一個位置（不能包進 if，包了會重建）；
/// 地窖只有移動中與停在下面時才在。兩層是外面先建好的，每一格不重建。
struct StrataStack<Ground: View, Cellar: View>: View {
    var place: StrataPlace
    var ground: Ground
    var cellar: Cellar
    @Environment(\.displayScale) private var displayScale

    var body: some View {
        let glide = place.glide
        let scale = Double(displayScale)
        StrataClock(glide: glide) { past in
            let rise = glide.rise(at: past, deep: place.deep, scale: scale)
            let drop = glide.drop(at: past, deep: place.deep, scale: scale)
            ZStack {
                // 土層往上移之後下面露出來的那一塊
                if glide.showsCellar, !glide.isStill {
                    Tokens.Pixel.soil.ignoresSafeArea()
                }
                ground
                    .modifier(StrataShift(down: -CGFloat(rise)).ignoredByLayout())
                if glide.showsCellar {
                    cellar
                        .opacity(glide.veil(at: past))
                        .modifier(StrataShift(down: CGFloat(drop)).ignoredByLayout())
                }
            }
        }
    }
}

/// 主畫面土層的鈕：走到一半時淡掉。掛在整排上，不要一顆一顆掛。
struct StrataDeckFade: ViewModifier {
    @Environment(\.strata) private var place

    func body(content: Content) -> some View {
        StrataClock(glide: place.glide) { past in
            content.opacity(place.glide.deckFade(at: past))
        }
    }
}

/// 地窖那排牌子，與每一頁最上面那一列：跟主畫面土層的鈕疊在同一個位置，同一段淡入。
/// 再下面的面板不淡，不然走到一半是半透明的。
struct StrataRoomFade: ViewModifier {
    @Environment(\.strata) private var place

    func body(content: Content) -> some View {
        StrataClock(glide: place.glide) { past in
            content.opacity(place.glide.roomFade(at: past))
        }
    }
}

/// 行囊那一整張紙：上緣會蓋到主畫面土層的鈕，離地面最近的那一小段才淡，其他時候是實的。
struct StrataPaperFade: ViewModifier {
    @Environment(\.strata) private var place

    func body(content: Content) -> some View {
        StrataClock(glide: place.glide) { past in
            content.opacity(place.glide.paperFade(at: past))
        }
    }
}

/// 地窖裡第幾張面板：下去時一張比一張晚一點停好。
struct StrataLate: ViewModifier {
    var row: Int
    @Environment(\.strata) private var place

    func body(content: Content) -> some View {
        StrataClock(glide: place.glide) { past in
            let lag = place.glide.lag(at: past, row: row, deep: place.deep)
            content.modifier(StrataShift(down: CGFloat(lag)).ignoredByLayout())
        }
    }
}

/// 停下來時從草地下緣掉的那十來粒土。只是畫：不收點擊、讀屏略過。
struct StrataCrumbs: View {
    @Environment(\.strata) private var place

    var body: some View {
        let glide = place.glide
        ZStack {
            if glide.isBelow, glide.isMoving || glide.held != nil {
                StrataClock(glide: glide) { past in
                    let crumbs = StrataCrumb.all(glide, at: past)
                    Canvas { context, size in
                        for crumb in crumbs {
                            draw(crumb, in: &context, wide: size.width)
                        }
                    }
                }
            }
        }
        .frame(height: CGFloat(Tokens.Strata.crumbTall))
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func draw(_ crumb: StrataCrumb, in context: inout GraphicsContext, wide: CGFloat) {
        let cell = CGFloat(Tokens.Strata.crumbCell)
        let share = CGFloat(crumb.col) / CGFloat(Tokens.Strata.crumbCols)
        let left: CGFloat = (share * wide / cell).rounded() * cell
        let spot = CGRect(
            x: left,
            y: CGFloat(crumb.drop),
            width: cell * CGFloat(crumb.wide),
            height: cell
        )
        let tone = crumb.isPale ? Tokens.Pixel.soilHi : Tokens.Strata.crumbDark.color
        context.fill(Path(spot), with: .color(tone.opacity(crumb.fade)))
    }
}

/// 量一條線在這一層的第幾點：給它的框的下緣。沒有框（那一塊還沒出現）就不報。
struct StrataRuler: View {
    var anchor: Anchor<CGRect>?
    var onRead: (Double) -> Void

    var body: some View {
        GeometryReader { proxy in
            let line = anchor.map { Double(proxy[$0].maxY) }
            Color.clear
                .onChange(of: line, initial: true) { _, line in
                    if let line {
                        onRead(line)
                    }
                }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
