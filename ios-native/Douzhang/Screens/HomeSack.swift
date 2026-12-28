import SwiftUI

/// 開包那一層掛在哪：物資條的背後（HomeStockSlot）。蓋得住後面的場景、大時間與字，
/// 蓋不到物資條、最上面那一排牌子與土層的鈕。框跟場景一樣大：照收下那一刻記的場景在螢幕哪裡擺。
/// 沒有在開包時是空的，不留東西、不開時鐘。
struct HomeSackSpot: View {
    @Environment(TribeDesk.self) private var desk: TribeDesk?

    var body: some View {
        if let desk, let play = desk.sack {
            GeometryReader { proxy in
                let row = proxy.frame(in: .global)
                let stage = play.place.stage
                SackLayer(play: play.under(Double(row.maxY))) { desk.skipSack() }
                    .frame(
                        width: CGFloat(stage.width),
                        height: CGFloat(stage.heightPx) / CGFloat(stage.scale)
                    )
                    .offset(
                        x: CGFloat(stage.left) - row.minX,
                        y: CGFloat(stage.top) - row.minY
                    )
            }
        }
    }
}

/// 鈴響時挑好誰舉著籃子，挑一次就不換：每一格重挑，籃子會在人頭上跳來跳去。
struct HomePorterPick: ViewModifier {
    var isRinging: Bool
    @Environment(TribeDesk.self) private var desk: TribeDesk?

    func body(content: Content) -> some View {
        let folk = desk?.snapshot?.folk ?? 0
        let brings = isRinging && desk?.bringsSack == true
        content.onChange(of: brings ? folk : 0, initial: true) { _, folk in
            desk?.pickPorter(folk: folk)
        }
    }
}

extension TribeDesk {
    /// folk 是 0＝這趟沒有包、還沒響、還沒有村民：沒有人舉
    func pickPorter(folk: Int, at time: Double = Date.now.timeIntervalSinceReferenceDate) {
        let found = stage.flatMap { SackPlace.porter(folk: folk, time: time, cols: $0.cols) }
        if porter != found {
            porter = found
        }
    }
}

/// 休息那一行：有包的趟讀屏念整句（等級、換到幾份、技術給幾份、多帶幾份），演的時候也念得到。
struct HomeSackSpoken: ViewModifier {
    var gain: TribeGain?

    func body(content: Content) -> some View {
        if let gain, gain.sack != nil {
            let era = gain.era.map(WordsTribeUI.eraOpened) ?? ""
            content.accessibilityLabel(WordsSack.spoken(gain) + era)
        } else {
            content
        }
    }
}

/// 日記每一趟後面那一小塊：等級的字母，底是那一級的顏色。讀屏由那一列一起念。
struct SackGradeMark: View {
    var grade: SackGrade

    var body: some View {
        PixelSpritePlate(
            sprite: PixelArtSack.letter(grade),
            cell: Tokens.Diary.gradeCell,
            flat: Tokens.Sack.ink.color
        )
        .frame(width: Tokens.Diary.gradeSide, height: Tokens.Diary.gradeSide)
        .pixelFrame(
            fill: Tokens.Sack.tones[grade.rawValue].tile.color,
            unit: Tokens.Pixel.unitSmall
        )
        .accessibilityHidden(true)
    }
}

/// 一樣稀有的東西的小圖：每一樣佔一樣大，排起來才整齊。
struct SackRareIcon: View {
    var rare: SackRare

    var body: some View {
        PixelSpritePlate(sprite: PixelArtSack.rare(rare), cell: Tokens.Store.rareCell)
            .frame(width: Tokens.Store.rareWide, height: Tokens.Store.rareTall)
    }
}

/// 倉庫「村民帶回來的」：拿到的那幾樣照拿到的順序排。不寫幾樣裡的幾樣、不畫還沒有的。
struct StoreRares: View {
    var rares: [SackRare]

    var body: some View {
        StoreCard(title: WordsStore.rares) {
            FlowRow(spacing: Tokens.Store.rareGap) {
                ForEach(rares, id: \.self) { SackRareIcon(rare: $0) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, Tokens.Store.titleGap)
            .accessibilityHidden(true)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(WordsStore.raresSpoken(rares))
    }
}
