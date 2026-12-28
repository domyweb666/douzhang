import SwiftUI

/// 紀錄頁後面那一層：整頁鋪中階的羊皮紙（往外撐掉頁面的內距、鋪進上下的安全區）。
struct PixelRackBack: View {
    var body: some View {
        Tokens.Pixel.parch
            .padding(.horizontal, -Tokens.Layout.screenMargin)
            .ignoresSafeArea()
            .accessibilityHidden(true)
    }
}

/// 紀錄頁的小方塊底：標籤色的長方形加一圈線，沒有圓角；作廢是虛線框、不填色（不只靠顏色分）。
/// 月曆一格裡的標籤名、3 天與週的方塊、當天清單作廢那列前面的小方塊都用它。
struct PixelRackTile: View {
    /// 填什麼色；nil 是作廢
    var fill: Color?

    var body: some View {
        if let fill {
            let wide = Tokens.Pixel.unitSmall
            Rectangle()
                .fill(fill)
                .overlay(Rectangle().strokeBorder(Tokens.Pixel.line, lineWidth: wide))
        } else {
            Rectangle().strokeBorder(Tokens.Pixel.inkSub, style: Tokens.PixelRack.voidDash)
        }
    }
}

/// 一個數字加單位：「2 小時 25 分」的數字畫成點陣、單位照舊用系統字，單位坐在數字的底線上。
/// 整串當成一個讀屏元件，念原本那一句。數字不跟系統字級放大，單位的字會。
struct PixelRackFigure: View {
    var text: String
    var cell = Tokens.Pixel.digitMid

    var body: some View {
        let pieces = PixelRackText.pieces(text)
        HStack(alignment: .lastTextBaseline, spacing: Tokens.PixelRack.figureGap) {
            ForEach(Array(pieces.enumerated()), id: \.offset) { entry in
                if entry.element.isDigits {
                    PixelDigits(text: entry.element.text, cell: cell)
                        .padding(.leading, entry.offset > 0 ? Tokens.Layout.tight : .zero)
                } else {
                    Text(entry.element.text)
                        .font(Tokens.PixelRack.unitFont)
                        .foregroundStyle(Tokens.Pixel.ink)
                }
            }
        }
        .fixedSize()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(text)
    }
}

/// 分析最上面那張的一格：小字的名稱、下面的數字。
struct PixelRackStat: Equatable {
    var label: String
    var value: String
}

/// 分析最上面那張：專注、收下、換到，一排平分。放不下（月的數字到四位數、字級放大）就把數字畫小一階，
/// 再放不下就一格一列往下排。「換到」那一格沒有就只有兩格。
struct PixelRackStats: View {
    var stats: [PixelRackStat]

    var body: some View {
        ViewThatFits(in: .horizontal) {
            row(Tokens.Pixel.digitMid)
            row(Tokens.Pixel.digitSmall)
            VStack(alignment: .leading, spacing: Tokens.Layout.item) {
                ForEach(Array(stats.enumerated()), id: \.offset) { entry in
                    cell(entry.element, size: Tokens.Pixel.digitMid)
                }
            }
        }
    }

    private func row(_ size: CGFloat) -> some View {
        HStack(alignment: .top, spacing: Tokens.Layout.group) {
            ForEach(Array(stats.enumerated()), id: \.offset) { entry in
                cell(entry.element, size: size)
            }
        }
    }

    private func cell(_ stat: PixelRackStat, size: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: Tokens.Layout.tight) {
            Text(stat.label)
                .font(Tokens.Fonts.caption.weight(.bold))
                .foregroundStyle(Tokens.Pixel.inkSub)
                .lineLimit(1)
            PixelRackFigure(text: stat.value, cell: size)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

/// 一趟旁邊的「+65」：這一趟換到幾份。點陣數字，讀屏由外面那一列一起念，這裡略過。
struct PixelRackPlus: View {
    var amount: Int
    var color = Tokens.Pixel.ink

    var body: some View {
        PixelDigits(text: WordsPixelRack.plus(amount), color: color)
            .accessibilityHidden(true)
    }
}

/// 一趟帶回什麼：「+15 木頭」，兩種就上下兩行，照裝的先後。讀屏由外面那一列一起念，這裡略過。
struct PixelRackGoods: View {
    var shares: [GroveShare]

    var body: some View {
        VStack(alignment: .trailing, spacing: Tokens.Layout.tight) {
            ForEach(shares, id: \.goods) { share in
                HStack(alignment: .lastTextBaseline, spacing: Tokens.Diary.goodsGap) {
                    PixelRackPlus(amount: share.amount)
                    Text(WordsTribe.goodsName(share.goods))
                        .font(Tokens.Diary.noteFont)
                        .foregroundStyle(Tokens.Pixel.ink)
                }
            }
        }
        .fixedSize()
        .accessibilityHidden(true)
    }
}

/// 「這天換到」那一列：開頭的小字，後面每種物資一個色塊、名字、點陣數字的份數。放不下會換行。
/// 整列當成一個讀屏元件念一句。
struct PixelRackDayGot: View {
    var shares: [GroveShare]

    var body: some View {
        FlowRow(spacing: Tokens.Layout.group) {
            Text(WordsPixelRack.dayGot)
                .font(Tokens.PixelRack.unitFont)
                .foregroundStyle(Tokens.Pixel.inkSub)
            ForEach(shares, id: \.goods) { share in
                HStack(spacing: Tokens.Layout.tight) {
                    PixelSwatch(color: Tokens.Goods.fill(share.goods))
                    Text(WordsTribe.goodsName(share.goods))
                        .font(Tokens.PixelRack.unitFont)
                        .foregroundStyle(Tokens.Pixel.ink)
                    PixelDigits(text: String(share.amount))
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(WordsPixelRack.dayGotSpoken(shares))
    }
}

/// 長條圖的一根：由下往上疊各標籤一段，每段上緣一條線、整根外面一圈線，沒有圓角。
/// slabs 由上往下排（PixelRackBars.slabs），colors 照標籤的順序（slab.id 對過去）。
struct PixelRackBar: View {
    var slabs: [PixelRackSlab]
    var colors: [Color]
    var line: CGFloat

    var body: some View {
        VStack(spacing: .zero) {
            ForEach(slabs) { slab in
                tone(slab.id)
                    .frame(height: slab.tall)
                    .overlay(alignment: .top) { Tokens.Pixel.line.frame(height: line) }
                    .clipped()
            }
        }
        .overlay(Rectangle().strokeBorder(Tokens.Pixel.line, lineWidth: line))
    }

    private func tone(_ index: Int) -> Color {
        colors.indices.contains(index) ? colors[index] : Tokens.Pixel.parchLo
    }
}
