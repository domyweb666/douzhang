import SwiftUI

private typealias Art = Tokens.SackPanel

/// 面板這一格要寫的。跟前一格一樣就不重排（SackPanel 是 Equatable）。
struct SackPanelLook: Equatable {
    var title: String
    var minutes: Double
    var color: TomatoColor
    var cue: SackCue
    /// 那兩行數完各是哪幾種、各幾份
    var sure: [GroveShare]
    var more: [GroveShare]
    var counts: SackCounts
    var goal: GroveGoal?
    var baseShown: Double
    var extraShown: Double
    var rareShown: Double
    var goalShown: Double
}

/// 開包的結果：左邊等級的字母（位子，字母自己飛進來），右邊這趟帶回什麼，下面四格等級，
/// 最下面一塊小牌講下一樣（跟首頁那一顆同一句，不收點擊）。
/// 每一行一開始就排好位子、只是看不到：數字出來時不會把下面的推開。
struct SackPanel: View, Equatable {
    let look: SackPanelLook
    @Binding var slot: CGPoint
    @Binding var pocket: CGPoint

    nonisolated static func == (left: SackPanel, right: SackPanel) -> Bool {
        left.look == right.look
    }

    private static let space = "sack-panel"
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(spacing: Art.goalGap) {
            sheet
            if let goal = look.goal, hasRoom {
                GroveGoalPlate(goal: goal, color: look.color)
                    .opacity(look.goalShown)
            }
        }
        .frame(width: Art.wide + Tokens.Pixel.unit * 2)
        .coordinateSpace(.named(Self.space))
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }

    /// 字放很大、又帶回很多種時，小牌會蓋住村民：不放。面板收掉後首頁那一顆就在。
    private var hasRoom: Bool {
        let rows = look.sure.count + look.more.count + (look.cue.rare == nil ? 0 : 1)
        return !typeSize.isAccessibilitySize || rows <= Art.goalRows
    }

    private var sheet: some View {
        VStack(alignment: .leading, spacing: Art.gap) {
            HStack(alignment: .center, spacing: Art.markGap) {
                Color.clear
                    .frame(width: markSide, height: markSide)
                    .modifier(SackSpotMark(space: Self.space, spot: $slot))
                VStack(alignment: .leading, spacing: Art.rowGap) {
                    title
                    rows
                }
            }
            HStack(spacing: Art.gradeGap) {
                ForEach(SackGrade.allCases, id: \.self) { grade in
                    SackGradeTile(grade: grade, isPicked: grade == look.cue.grade)
                }
            }
        }
        .padding(Art.pad)
        .frame(width: Art.wide)
        .pixelFrame(fill: Tokens.Pixel.parchHi)
    }

    private var markSide: CGFloat {
        Art.mark + Tokens.Pixel.unit * 2
    }

    private var title: some View {
        HStack(spacing: Art.inGap) {
            PixelSwatch(color: Tokens.Tomato.fill(look.color), size: Art.titleSwatch)
            Text(look.title)
                .font(Art.titleFont)
                .foregroundStyle(Tokens.Pixel.inkSub)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    @ViewBuilder private var rows: some View {
        let cue = look.cue
        row(
            look.sure,
            count: look.counts.base + look.counts.tech,
            note: WordsSack.base(minutes: look.minutes, given: cue.tech),
            shown: look.baseShown
        )
        if cue.extra > 0 {
            row(
                look.more,
                count: look.counts.extra,
                note: WordsSack.extra(cue.grade),
                shown: look.extraShown
            )
        }
        if let rare = cue.rare {
            SackPanelRow(note: WordsSack.rare) {
                PixelSpritePlate(sprite: PixelArtSack.rare(rare), cell: Art.rareCell)
                    .modifier(SackSpotMark(space: Self.space, spot: $pocket))
                Text(WordsSack.name(rare))
                    .font(Art.rowFont)
                    .foregroundStyle(Tokens.Pixel.ink)
            }
            .opacity(look.rareShown)
        }
    }

    /// 一行可以有兩三種：照先裝的順序一種數滿再數下一種，跟物資條同一個先後
    private func row(
        _ shares: [GroveShare],
        count: Int,
        note: String,
        shown: Double
    ) -> some View {
        let now = GroveShare.filled(shares, count: count)
        return SackPanelRow(note: note) {
            ForEach(shares.indices, id: \.self) { index in
                SackShareMark(share: shares[index], now: now[index].amount)
            }
        }
        .opacity(shown)
        .offset(x: -CGFloat((1 - shown) * Tokens.SackFx.rowSlide))
    }
}

/// 一種物資：它的色塊、名字、數到幾份。寬度照數完的算，數的時候旁邊的不會被推來推去；
/// 還沒數到它的時候看不到（不寫 0）。
private struct SackShareMark: View {
    var share: GroveShare
    var now: Int

    var body: some View {
        HStack(spacing: Art.shareGap) {
            PixelSwatch(color: Tokens.Goods.fill(share.goods), size: Art.rowSwatch)
            Text(WordsTribe.goodsName(share.goods))
                .font(Art.rowFont)
                .foregroundStyle(Tokens.Pixel.ink)
                .lineLimit(1)
            PixelDigits(text: WordsSack.plus(share.amount))
                .hidden()
                .overlay(alignment: .leading) {
                    PixelDigits(text: WordsSack.plus(now))
                }
        }
        .fixedSize()
        .opacity(now > 0 ? 1 : 0)
    }
}

/// 面板的一行：換到什麼，後面小一號寫是哪來的。放不下就把那句換到下一行，再放不下一種一行。
private struct SackPanelRow<Content: View>: View {
    var note: String
    @ViewBuilder var content: Content

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: Art.inGap) {
                content
                small
            }
            VStack(alignment: .leading, spacing: Art.gradeIn) {
                HStack(spacing: Art.inGap) { content }
                small
            }
            VStack(alignment: .leading, spacing: Art.gradeIn) {
                content
                small
            }
        }
    }

    private var small: some View {
        Text(note)
            .font(Art.noteFont)
            .foregroundStyle(Tokens.Pixel.inkSub)
            .lineLimit(1)
    }
}

/// 記下這一塊的中心在面板的哪裡。
private struct SackSpotMark: ViewModifier {
    var space: String
    @Binding var spot: CGPoint

    func body(content: Content) -> some View {
        let space = space
        return content.onGeometryChange(for: CGPoint.self) { proxy in
            let frame = proxy.frame(in: .named(space))
            return CGPoint(x: frame.midX, y: frame.midY)
        } action: { found in
            spot = found
        }
    }
}

/// 四格等級的一格：這一包的那一格亮起來。大小與字固定，不跟系統字級放大。
private struct SackGradeTile: View {
    var grade: SackGrade
    var isPicked: Bool

    var body: some View {
        let ink = isPicked ? Tokens.Sack.ink.color : Tokens.Pixel.dimLabel
        let tile = Tokens.Sack.tones[grade.rawValue].tile.color
        VStack(spacing: Art.gradeIn) {
            PixelSpritePlate(
                sprite: PixelArtSack.letter(grade),
                cell: Art.gradeCell,
                flat: ink
            )
            Text(WordsSack.note(grade))
                .font(Art.gradeFont)
                .foregroundStyle(ink)
                .lineLimit(1)
                .fixedSize()
        }
        .frame(maxWidth: .infinity, minHeight: Art.gradeTall)
        .pixelFrame(
            fill: isPicked ? tile : Tokens.Pixel.parch,
            unit: Tokens.Pixel.unitSmall
        )
        .dynamicTypeSize(.large)
    }
}

/// 蓋在包上、最後停在面板左上角的那一塊：等級的字母，底是那一級的顏色。
struct SackLetterTile: View {
    var grade: SackGrade

    var body: some View {
        PixelSpritePlate(
            sprite: PixelArtSack.letter(grade),
            cell: Art.markCell,
            flat: Tokens.Sack.ink.color
        )
        .frame(width: Art.mark, height: Art.mark)
        .pixelFrame(fill: Tokens.Sack.tones[grade.rawValue].tile.color)
    }
}

/// 稀有的東西輪著閃、亮相的那一塊；亮相一下之後名字出現在下面。
struct SackPrizeTile: View {
    var prize: SackPrize

    var body: some View {
        PixelSpritePlate(sprite: PixelArtSack.rare(prize.rare), cell: Art.prizeCell)
            .frame(width: Art.prize, height: Art.prize)
            .pixelFrame(fill: Tokens.Sack.tones[SackGrade.s.rawValue].tile.color)
            .scaleEffect(CGFloat(prize.grow))
            .overlay {
                if prize.isNamed {
                    name.fixedSize().offset(y: Art.prizeName)
                }
            }
    }

    private var name: some View {
        let edge = Tokens.Sack.ink.color
        return VStack(spacing: .zero) {
            Text(WordsSack.name(prize.rare)).font(Art.nameFont)
            Text(WordsSack.rare).font(Art.titleFont)
        }
        .foregroundStyle(Tokens.Sack.white.color)
        .shadow(color: edge, radius: .zero, x: Art.nameEdge)
        .shadow(color: edge, radius: .zero, x: -Art.nameEdge)
        .shadow(color: edge, radius: .zero, y: Art.nameEdge)
        .shadow(color: edge, radius: .zero, y: -Art.nameEdge)
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }
}
