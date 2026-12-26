import SwiftUI

private typealias Art = Tokens.TribeArt

/// 泡泡的尾巴與左右位置，都是純函式。
enum PixelTalkMath {
    /// 尾巴最寬幾格
    static var tailCells: Int {
        Tokens.PixelTalk.tailSteps * 2 - 1
    }

    /// 尾巴一列一個長方形。第 0 列只有底色，蓋掉泡泡下緣那條線，裡面才接得起來；
    /// 往下每列左右各縮一格，最後一列只剩線。
    static func tail(unit: CGFloat, isFace: Bool) -> [CGRect] {
        (0 ... Tokens.PixelTalk.tailSteps).compactMap { row -> CGRect? in
            let cells = isFace ? tailCells - row * 2 : tailCells - (row - 1) * 2
            guard cells > 0, isFace || row > 0 else { return nil }
            return CGRect(
                x: CGFloat(tailCells - cells) / 2 * unit,
                y: CGFloat(row) * unit,
                width: CGFloat(cells) * unit,
                height: unit
            )
        }
    }

    static func tailSize(unit: CGFloat) -> CGSize {
        CGSize(
            width: CGFloat(tailCells) * unit,
            height: CGFloat(Tokens.PixelTalk.tailSteps + 1) * unit
        )
    }

    /// 尾巴的左邊離泡泡的左邊多遠：尖對著 tipX（從泡泡的左邊算起），不跑到角外面。
    static func tailLeft(tipX: CGFloat, unit: CGFloat) -> CGFloat {
        let left = tipX - tailSize(unit: unit).width / 2
        return max(Tokens.PixelTalk.tailRoom * unit, left.rounded())
    }

    /// 講完話的村民走回去，此刻在橫的幾成：past 是講完過了幾秒，roam 是平常這一刻該在的地方。
    /// 還沒開始走（畫面的時刻比講完那一刻早一點點）站在原地；走完就跟平常一樣。
    static func strolled(to roam: Double, past: Double) -> Double {
        let share = min(1, max(0, past / Art.leaveTime))
        return Art.askShare + (roam - Art.askShare) * share
    }

    /// 講完話的第一個村民走回去，這一刻在第幾格；走完了是 nil。畫的與小拜起跑的位置都問這裡
    static func walker(since hushed: Double, time: Double, cols: Int) -> Double? {
        let past = time - hushed
        guard past < Art.leaveTime else { return nil }
        let room = Double(max(0, cols - Tokens.Kneel.body))
        return strolled(to: PixelStroll.share(0, time: time), past: past) * room
    }

    /// 泡泡最少多寬：尾巴的右邊也要在泡泡裡面。
    static func least(tipX: CGFloat, unit: CGFloat) -> CGFloat {
        tailLeft(tipX: tipX, unit: unit) + tailSize(unit: unit).width
            + Tokens.PixelTalk.tailRoom * unit
    }
}

extension PixelFieldGrid {
    /// 在講話的村民頭頂在哪（點，場景的座標）：泡泡的尾巴指到這裡。
    func talkTip(_ pose: PixelPose, era: TribeEra) -> CGPoint {
        let folk = PixelArt.folk(0, pose: pose, looks: PixelArt.folkLooks(era))
        let body = rect(
            x: askCol(width: folk.width) * unit,
            y: frontFoot - (folk.height + Art.askLift) * unit,
            cols: folk.width,
            rows: folk.height
        )
        return CGPoint(x: body.midX, y: body.minY)
    }
}

/// 尾巴的線或底色。
private struct PixelTalkTail: Shape {
    var unit: CGFloat
    var isFace: Bool

    func path(in rect: CGRect) -> Path {
        var path = Path()
        for bar in PixelTalkMath.tail(unit: unit, isFace: isFace) {
            path.addRect(bar.offsetBy(dx: rect.minX, dy: rect.minY))
        }
        return path
    }
}

/// 村民講的一句話：亮階羊皮紙的像素框加一條往下的尾巴，尖在 tip。佔滿整個場景（size），字多就往上長。
/// 完全不收點擊：蓋到的那幾塊地照樣點得到。讀屏念「村民說：…」。
struct PixelTalk: View {
    var text: String
    var tip: CGPoint
    var size: CGSize

    var body: some View {
        let side = Tokens.PixelTalk.side
        bubble(tipX: tip.x - side)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(WordsTribeGuide.spoken(text))
            .accessibilityAddTraits(.isStaticText)
            // 念在地塊前面，不用先聽完十幾塊地
            .accessibilitySortPriority(1)
            .padding(.horizontal, side)
            .padding(.bottom, max(0, size.height - tip.y))
            .frame(width: size.width, height: size.height, alignment: .bottomLeading)
            .allowsHitTesting(false)
    }

    private func bubble(tipX: CGFloat) -> some View {
        let unit = Tokens.Pixel.unit
        let tail = PixelTalkMath.tailSize(unit: unit)
        return VStack(alignment: .leading, spacing: .zero) {
            Text(text)
                .font(Tokens.PixelTalk.font)
                .foregroundStyle(Tokens.Pixel.ink)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, Tokens.PixelTalk.padWide)
                .padding(.vertical, Tokens.PixelTalk.padTall)
                .frame(minWidth: PixelTalkMath.least(tipX: tipX, unit: unit))
                .pixelFrame(fill: Tokens.Pixel.parchHi)
            ZStack {
                PixelTalkTail(unit: unit, isFace: false).fill(Tokens.Pixel.line)
                PixelTalkTail(unit: unit, isFace: true).fill(Tokens.Pixel.parchHi)
            }
            .frame(width: tail.width, height: tail.height)
            .padding(.leading, PixelTalkMath.tailLeft(tipX: tipX, unit: unit))
            .padding(.top, -unit)
        }
    }
}
