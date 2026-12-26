import SwiftUI

private typealias Art = Tokens.Glow

/// 收下那一刻的 +N 要畫的東西：長相、橫的在螢幕哪裡、場景的格子。收下時排好一次，每一格只查。
struct PixelTokenFall: Equatable {
    let token: BellToken
    let stage: PixelKneelStage
    /// 這一顆的中線在螢幕的 x
    let midX: Double
    let marks: [PixelChipMark]
    let wide: Int
    let tall: Int

    init(token: BellToken, stage: PixelKneelStage, midX: Double) {
        let digits = PixelDigitMath.sprite(token.text)
        self.token = token
        self.stage = stage
        self.midX = midX
        wide = digits.width
        tall = digits.height
        marks = digits.runs.flatMap { run in
            (run.col ..< run.col + run.length).map { PixelChipMark(col: $0, row: run.row) }
        }
    }

    /// 碎開時光點的中心：數字的中線（色塊在左邊，所以比整顆的中線偏右）
    var digitX: Double {
        let swatch = Tokens.Pixel.swatchBig + Tokens.Pixel.unit * 2
        return midX + Double(swatch + Tokens.Layout.group) / 2
    }
}

/// 收下之後的 +N：提一下（或從放手的地方）往下掉，到了碎成光點。從第一格就在原位，
/// 原本那一顆同一下跟著鈴響頁拿掉，中間不會空一格也不會有兩顆。物資從碎開的地方出來（畫在場景裡）。
/// 只是畫：不收點擊、讀屏略過（HomeFeel 掛的那一層管）。減少動態、部落關掉不會有這一層。
struct PixelTokenLayer: View {
    var fall: PixelTokenFall
    var play: PixelKneelPlay
    /// 這一層在螢幕上的左上角
    var origin: CGPoint

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        TimelineView(.animation(paused: play.hold != nil)) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate
            // 剛出現的那一格時刻可能比收下早一點點：當成剛收下
            shown(at: play.hold ?? max(0, time - play.plan.cue.start))
        }
    }

    @ViewBuilder
    private func shown(at past: Double) -> some View {
        if let spot = play.plan.drop.token(at: past) {
            BellTokenView(token: fall.token)
                .opacity(spot.fade)
                .position(
                    x: CGFloat(fall.midX) - origin.x,
                    y: CGFloat(fall.stage.y(row: spot.row)) - origin.y
                )
        } else if past < play.plan.drop.tokenEnds {
            burst(at: past)
        }
    }

    /// 光點與十字白光：只鋪碎開的地方附近那一塊，不是整個畫面。對到場景的格子，跟落下來的物資排在一起
    private func burst(at past: Double) -> some View {
        let stage = fall.stage
        let half = Art.chipField / 2
        let mid = Int(stage.cells(fall.digitX - stage.left).rounded())
        let row = play.plan.drop.split.rounded()
        let shown = dabs(at: past, mid: mid)
        let cell = CGFloat(stage.cell)
        return Canvas { context, _ in
            for dab in shown {
                let rect = CGRect(
                    x: CGFloat(dab.col + half) * cell,
                    y: CGFloat(dab.row + half) * cell,
                    width: CGFloat(dab.wide) * cell,
                    height: CGFloat(dab.tall) * cell
                )
                context.fill(Path(rect), with: .color(dab.color))
            }
        }
        .frame(width: CGFloat(half * 2) * cell, height: CGFloat(half * 2) * cell)
        .position(
            x: CGFloat(stage.left + Double(mid) * stage.cell) - origin.x,
            y: CGFloat(stage.y(row: row)) - origin.y
        )
    }

    private func dabs(at past: Double, mid: Int) -> [Dab] {
        let drop = play.plan.drop
        let hot = tone(Art.emberHot)
        let cool = tone(Art.emberCool)
        var found: [Dab] = []
        if let reach = drop.cross(at: past) {
            // 物資從正中間出來，白光也在正中間
            let aside = fall.stage.cols / 2 - mid
            let white = tone(Art.cross)
            found = [
                Dab(col: aside - reach, row: -1, wide: reach * 2, tall: 2, color: white),
                Dab(col: aside - 1, row: -reach, wide: 2, tall: reach * 2, color: white),
            ]
        }
        let size = fall.stage.cells(Double(Tokens.Pixel.digitBig))
        let chips = drop.chips(fall.marks, wide: fall.wide, tall: fall.tall, size: size, at: past)
        return found + chips.map { chip in
            let color = switch chip.tone {
            case .ink: Tokens.Pixel.ink
            case .hot: hot
            case .cool: cool
            }
            return Dab(
                col: chip.col,
                row: chip.row,
                wide: chip.side,
                tall: chip.side,
                color: color
            )
        }
    }

    private func tone(_ pair: TintPair) -> Color {
        pair.rgb(dark: colorScheme == .dark).color
    }

    /// 塗一塊：離碎開的地方幾格、幾格寬幾格高
    private struct Dab {
        var col: Int
        var row: Int
        var wide: Int
        var tall: Int
        var color: Color
    }
}
