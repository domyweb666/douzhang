import SwiftUI

/// 樣本頁「框與面板」：像素框（平的、有凸起、細線）、淡金底、選著的那一圈、面板與分隔線。
struct PixelSampleFrames: View {
    var body: some View {
        PixelSampleBlock(title: WordsPixelSample.frames) {
            HStack(alignment: .top, spacing: Tokens.Layout.group) {
                label(WordsPixelSample.frame)
                    .pixelFrame(fill: Tokens.Pixel.parch)
                label(WordsPixelSample.raised)
                    .pixelFrame(fill: Tokens.Pixel.parch, depth: Tokens.Pixel.depthBig)
                label(WordsPixelSample.thin)
                    .pixelFrame(fill: Tokens.Pixel.parchHi, unit: Tokens.Pixel.unitSmall)
            }
            HStack(spacing: Tokens.Layout.group) {
                label(WordsPixelSample.gold)
                    .pixelFrame(fill: Tokens.Pixel.goldSoft)
                label(WordsPixelSample.picked)
                    .pixelFrame(fill: Tokens.Pixel.parchHi)
                    .padding(Tokens.Pixel.pickGap + Tokens.Pixel.unit)
                    .overlay {
                        Rectangle().strokeBorder(Tokens.Pixel.pick, lineWidth: Tokens.Pixel.unit)
                    }
            }
            PixelPanel {
                row(WordsPixelSample.panelRow)
                PixelDivider()
                row(WordsPixelSample.panelNext)
            }
        }
    }

    private func label(_ text: String) -> some View {
        Text(text)
            .font(Tokens.Pixel.fontMid)
            .foregroundStyle(Tokens.Pixel.ink)
            .padding(.horizontal, Tokens.Layout.group)
            .frame(minHeight: Tokens.Shape.tapMin)
    }

    private func row(_ text: String) -> some View {
        Text(text)
            .font(Tokens.Fonts.body)
            .foregroundStyle(Tokens.Pixel.ink)
            .frame(maxWidth: .infinity, minHeight: Tokens.Shape.row, alignment: .leading)
    }
}

/// 樣本頁「按鈕」：主按鈕（大、中）、紙鈕兩顆並排、按不下去的灰鈕、清單裡的小鈕、字鈕，
/// 最後一排是不用真的按也看得到的「沒按」與「按著」。
struct PixelSampleButtons: View {
    var body: some View {
        PixelSampleBlock(title: WordsPixelSample.buttons) {
            PixelButton(label: WordsPixelSample.keep) {}
            PixelButton(label: WordsPixelSample.learn, size: .mid) {}
            HStack(spacing: Tokens.Layout.group) {
                PixelButton(label: WordsPixelSample.move, look: .paper, size: .mid) {}
                PixelButton(label: WordsPixelSample.remove, look: .paper, size: .mid) {}
            }
            PixelButton(label: WordsPixelSample.short, size: .mid, disabled: true) {}
            HStack(spacing: Tokens.Layout.group) {
                small(WordsPixelSample.build, look: .main)
                small(WordsPixelSample.tree, look: .paper)
                Spacer()
                Button(Words.close) {}.buttonStyle(PixelTextStyle())
            }
            HStack(spacing: Tokens.Layout.group) {
                face(WordsPixelSample.resting, sunk: false)
                face(WordsPixelSample.pressed, sunk: true)
            }
        }
    }

    private func small(_ text: String, look: PixelButtonLook) -> some View {
        Button {} label: {
            Text(text).frame(width: Tokens.Pixel.buttonSmallWide)
        }
        .buttonStyle(PixelButtonStyle(look: look, size: .small))
    }

    /// 主按鈕停在某一個樣子：不是按鈕，只是把框畫出來
    private func face(_ text: String, sunk: Bool) -> some View {
        Text(text)
            .font(Tokens.Pixel.fontMid)
            .foregroundStyle(Tokens.Pixel.onMain)
            .frame(maxWidth: .infinity, minHeight: Tokens.Pixel.buttonMid)
            .pixelFrame(
                fill: Tokens.Pixel.main,
                depth: Tokens.Pixel.depthBig,
                sunk: sunk,
                glint: Tokens.Pixel.mainHi
            )
    }
}

/// 樣本頁的一種物資：色塊的顏色、名字、份數。
struct PixelSampleStock: Identifiable {
    let goods: TribeGoods
    let color: TomatoColor
    let count: String

    var id: String {
        goods.rawValue
    }

    static let all = [
        PixelSampleStock(goods: .grain, color: .red, count: WordsPixelSample.stockGrain),
        PixelSampleStock(goods: .stone, color: .pink, count: WordsPixelSample.stockStone),
        PixelSampleStock(goods: .pigment, color: .orange, count: WordsPixelSample.stockPigment),
        PixelSampleStock(goods: .wood, color: .yellow, count: WordsPixelSample.stockWood),
        PixelSampleStock(goods: .hide, color: .green, count: WordsPixelSample.stockHide),
    ]
}

/// 樣本頁「開關與色塊」：兩顆開關（點一顆另一顆跟著反過來，開與關同時看得到）、兩種大小的色塊。
struct PixelSampleSmalls: View {
    @State private var isOn = true

    var body: some View {
        PixelSampleBlock(title: WordsPixelSample.smalls) {
            HStack(spacing: Tokens.Layout.group) {
                PixelToggle(label: WordsPixelSample.toggle, isOn: isOn) { isOn = $0 }
                PixelToggle(label: WordsPixelSample.toggle, isOn: !isOn) { isOn = !$0 }
            }
            HStack(spacing: Tokens.Layout.group) {
                ForEach(PixelSampleStock.all) { item in
                    PixelSwatch(color: Tokens.Tomato.fill(item.color))
                }
                ForEach(PixelSampleStock.all) { item in
                    PixelSwatch(
                        color: Tokens.Tomato.fill(item.color),
                        size: Tokens.Pixel.swatchBig,
                        edge: Tokens.Pixel.unit
                    )
                }
            }
        }
    }
}

/// 樣本頁「物資條」：一條中階羊皮紙的像素框，五格，每格色塊、名字、點陣數字。
struct PixelSampleStrip: View {
    var body: some View {
        PixelSampleBlock(title: WordsPixelSample.stock) {
            HStack(spacing: .zero) {
                ForEach(PixelSampleStock.all) { item in
                    cell(item)
                }
            }
            .frame(minHeight: Tokens.Pixel.stockTall)
            .pixelFrame(fill: Tokens.Pixel.parch)
        }
    }

    private func cell(_ item: PixelSampleStock) -> some View {
        HStack(spacing: Tokens.Layout.tight) {
            PixelSwatch(color: Tokens.Tomato.fill(item.color))
            VStack(alignment: .leading, spacing: .zero) {
                Text(WordsTribe.goodsName(item.goods))
                    .font(Tokens.Fonts.tab.weight(.bold))
                    .foregroundStyle(Tokens.Pixel.inkSub)
                    .lineLimit(1)
                PixelDigits(text: item.count)
            }
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}

/// 樣本頁「點陣數字」：大時間、十個數字與四個符號（中、小各一排）、幾個會用到的寫法。
struct PixelSampleDigits: View {
    var body: some View {
        PixelSampleBlock(title: WordsPixelSample.digits) {
            PixelDigits(text: WordsPixelSample.clock, cell: Tokens.Pixel.digitBig)
            PixelDigits(text: WordsPixelSample.allDigits, cell: Tokens.Pixel.digitMid)
            HStack(alignment: .bottom, spacing: Tokens.Layout.section) {
                PixelDigits(text: WordsPixelSample.marks, cell: Tokens.Pixel.digitMid)
                PixelDigits(text: WordsPixelSample.gain, cell: Tokens.Pixel.digitMid)
            }
            PixelDigits(text: WordsPixelSample.allDigits)
            HStack(alignment: .bottom, spacing: Tokens.Layout.section) {
                PixelDigits(text: WordsPixelSample.share)
                PixelDigits(text: WordsPixelSample.percent, color: Tokens.Pixel.inkSub)
            }
        }
    }
}
