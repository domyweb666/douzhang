import SwiftUI

/// 花物資的一列：圖、名字、做了會怎樣，右邊一顆寫份數的鈕。不夠就寫還差幾份、按不下去。
/// 只有鈕按得到，整列不行：據點與招待不能退，捲動時碰到一下不能就花掉。
struct SpendRow: View {
    var sprite: PixelSprite
    var name: String
    var line: String
    /// nil＝沒有要花的（乾糧已經帶著），不畫鈕
    var price: String?
    var disabled = false
    var action: () -> Void = {}
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let isTall = typeSize.isAccessibilitySize
        let layout = isTall
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Tokens.Layout.item))
            : AnyLayout(HStackLayout(spacing: Tokens.Layout.group))
        layout {
            HStack(spacing: Tokens.Layout.group) {
                PixelSheetTile {
                    PixelThingIcon(sprite: sprite, size: Tokens.PixelSheet.tile)
                }
                words
            }
            if let price {
                pay(price)
            }
        }
        .padding(.vertical, Tokens.Layout.item)
        .frame(minHeight: Tokens.PixelSheet.rowTall)
        .overlay(alignment: .bottom) { PixelDivider() }
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: Tokens.Layout.tight) {
            Text(name)
                .font(Tokens.PixelSheet.rowFont)
                .foregroundStyle(Tokens.Pixel.ink)
            Text(line)
                .font(Tokens.PixelSheet.noteFont)
                .foregroundStyle(Tokens.Pixel.inkSub)
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    /// 右邊那顆寫份數的小像素鈕：按下往下沉；不夠時是灰鈕（PixelButtonStyle 自己換）。
    private func pay(_ price: String) -> some View {
        Button(action: action) {
            Text(price)
                .monospacedDigit()
                .lineLimit(1)
                .padding(.horizontal, Tokens.Layout.item)
                .frame(minWidth: Tokens.Pixel.buttonSmallWide)
        }
        .buttonStyle(PixelButtonStyle(look: .main, size: .small))
        .disabled(disabled)
        .accessibilityLabel(WordsSpend.spoken(name, price: price))
    }
}

/// 空地選單最上面那一段：村民湊出東西才想到的，蓋在點的那塊地。沒有想到的就整段不畫。
struct TribeCraftMenu: View {
    var offers: [CraftOffer]
    @Environment(AppModel.self) private var model
    @Environment(TribeBook.self) private var book: TribeBook?
    @Environment(TripBook.self) private var trips: TripBook?
    @Environment(TribeDesk.self) private var desk

    var body: some View {
        if !offers.isEmpty {
            VStack(alignment: .leading, spacing: Tokens.Layout.item) {
                Text(WordsSpend.ideas)
                    .font(Tokens.Fonts.bodyStrong)
                    .foregroundStyle(Tokens.Pixel.ink)
                    .accessibilityAddTraits(.isHeader)
                VStack(spacing: .zero) {
                    ForEach(offers) { offer in
                        SpendRow(
                            sprite: PixelArt.craft(offer.kind),
                            name: WordsSpend.name(offer.kind),
                            line: WordsSpend.effect(offer.kind) + WordsSpend.more(offer.kind.folk),
                            price: WordsSpend.price(offer.cost, need: offer.need),
                            disabled: offer.need > 0
                        ) {
                            build(offer.kind)
                        }
                    }
                }
            }
            .padding(.bottom, Tokens.Layout.section)
        }
    }

    private func build(_ kind: CraftKind) {
        guard let book, let trips else { return }
        let now = TimeText.nowMillis()
        desk.build(kind, state: model.state, book: book, trips: trips, now: now)
    }
}

/// 點蓋好的新建築：圖、效果、花了幾份，下面一顆文字鈕拆掉。份數退回原本那幾種標籤。
struct TribeCraftBody: View {
    var kind: CraftKind
    var built: TribeBuilt
    @Environment(AppModel.self) private var model
    @Environment(TribeBook.self) private var book: TribeBook?
    @Environment(TripBook.self) private var trips: TripBook?
    @Environment(TribeDesk.self) private var desk

    var body: some View {
        SheetCard(title: WordsSpend.name(kind)) {
            VStack(alignment: .leading, spacing: Tokens.Layout.group) {
                PixelSheetTile(size: Tokens.PixelSheet.tileLarge, unit: Tokens.Pixel.unit) {
                    PixelCraftIcon(kind: kind, size: Tokens.PixelSheet.tileLarge)
                }
                .frame(maxWidth: .infinity)
                Text(WordsSpend.effect(kind))
                    .font(Tokens.Fonts.body)
                    .foregroundStyle(Tokens.Pixel.ink)
                Text(WordsSpend.paid(built.paid))
                    .font(Tokens.Fonts.sub)
                    .foregroundStyle(Tokens.Pixel.inkSub)
                TextButton(label: WordsTribeUI.tearDown(built), tone: .secondary) { clear() }
                    .frame(maxWidth: .infinity)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func clear() {
        guard let book else { return }
        desk.clear(state: model.state, book: book, trips: trips, now: TimeText.nowMillis())
    }
}
