import SwiftUI

/// 換物資的半頁（學了「以物易物」才有，整頁部落物資列旁那顆鈕開的）。
/// 先選要給的，再選要拿的，一次拿 TreeFind.swapLot 份；不夠給的那幾列按不下去。
/// 換完半頁先收，那句話在最上面才不會被半頁後面那層暗色壓住。
struct TreeSwapSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(TribeDesk.self) private var desk: TribeDesk?
    @Environment(TribeBook.self) private var book: TribeBook?
    @Environment(TripBook.self) private var trips: TripBook?
    @Environment(\.dismiss) private var dismiss
    /// 選好要給哪一種了（標籤編號）；nil＝還在選
    @State private var giving: String?

    /// 換的紀錄滿了（規格 1.7）：不能再換
    private var isFull: Bool {
        (book?.tree.swaps.count ?? 0) >= TreeRule.swapsMax
    }

    var body: some View {
        SheetCard(title: WordsTree.swapTitle) {
            if let shot = desk?.tree.shot, let rate = shot.swapRate {
                rows(shot.lines.map(\.stock), rate: rate)
            }
        }
    }

    private func rows(_ stocks: [TribeStock], rate: Int) -> some View {
        let lot = TreeFind.swapLot
        let from = stocks.first { $0.id == giving }
        let most = TreeRule.swapsMax
        let note = isFull ? WordsTree.swapFull(most) : WordsTree.swapNote(rate: rate, lot: lot)
        return VStack(alignment: .leading, spacing: .zero) {
            Text(note)
                .font(Tokens.Fonts.sub)
                .foregroundStyle(Tokens.Pixel.inkSub)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.bottom, Tokens.Layout.group)
            if let from {
                picked(from, amount: rate * lot)
                ForEach(stocks.filter { $0.id != from.id }) { stock in
                    take(stock, from: from, rate: rate)
                }
            } else {
                ForEach(stocks) { stock in
                    give(stock, amount: rate * lot)
                }
            }
        }
    }

    /// 選好要給的那一種：亮階羊皮紙的像素框，右邊一顆字鈕重選（介面改版 DD3 照稿子，原本重選在最下面）。
    private func picked(_ stock: TribeStock, amount: Int) -> some View {
        HStack(spacing: Tokens.Layout.group) {
            PixelSwatch(
                color: Tokens.Tomato.fill(stock.color),
                size: Tokens.PixelSheet.swatchMid,
                edge: Tokens.Pixel.unit
            )
            VStack(alignment: .leading, spacing: Tokens.Layout.tight) {
                Text(WordsTree.swapGive(stock.goods))
                    .font(Tokens.PixelSheet.rowFont)
                    .foregroundStyle(Tokens.Pixel.ink)
                Text(WordsTree.swapGiveNote(stock.tagName, amount: amount))
                    .font(Tokens.PixelSheet.noteFont)
                    .foregroundStyle(Tokens.Pixel.inkSub)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
            TextButton(label: WordsTree.swapAgain, tone: .secondary) {
                Feel.change { giving = nil }
            }
        }
        .padding(.leading, Tokens.Layout.cardPad)
        .padding(.vertical, Tokens.Layout.tight)
        .pixelFrame(fill: Tokens.Pixel.parchHi)
        .padding(.bottom, Tokens.Layout.item)
    }

    private func give(_ stock: TribeStock, amount: Int) -> some View {
        TreeSwapRow(
            stock: stock,
            title: WordsTree.swapGive(stock.goods),
            note: WordsTree.swapGiveNote(stock.tagName, amount: amount),
            isOn: stock.balance >= amount && !isFull
        ) {
            Feel.change { giving = stock.id }
        }
    }

    private func take(_ stock: TribeStock, from: TribeStock, rate: Int) -> some View {
        let lot = TreeFind.swapLot
        let gave = rate * lot
        return TreeSwapRow(
            stock: stock,
            title: WordsTree.swapTake(stock.goods),
            note: WordsTree.swapTakeNote(stock.tagName, gave: gave, from: from.goods, got: lot),
            isOn: from.balance >= gave && !isFull
        ) {
            swap(from: from, to: stock, rate: rate)
        }
    }

    private func swap(from: TribeStock, to target: TribeStock, rate: Int) {
        guard let desk, let book else { return }
        let bench = TreeBench(desk: desk, state: model.state, book: book, trips: trips)
        let now = TimeText.nowMillis()
        let result = desk.tree.swap(from: from.id, to: target.id, at: bench, now: now)
        dismiss()
        switch result {
        case .success:
            let lot = TreeFind.swapLot
            let gave = rate * lot
            desk.say(WordsTree.swapped(gave: gave, from: from.goods, got: lot, into: target.goods))
        case .failure(.full):
            desk.say(WordsTree.swapFull(TreeRule.swapsMax))
        case .failure:
            break
        }
    }
}

/// 換物資半頁的一列：標籤色方塊、給或拿哪一種、一行小字，右邊是現在有多少。
struct TreeSwapRow: View {
    var stock: TribeStock
    var title: String
    var note: String
    /// 按得下去
    var isOn: Bool
    var action: () -> Void

    private var ink: Color {
        isOn ? Tokens.Pixel.ink : Tokens.Pixel.dimLabel
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: Tokens.Layout.group) {
                PixelSwatch(
                    color: Tokens.Tomato.fill(stock.color),
                    size: Tokens.PixelSheet.swatchMid,
                    edge: Tokens.Pixel.unit
                )
                VStack(alignment: .leading, spacing: Tokens.Layout.tight) {
                    Text(title)
                        .font(Tokens.PixelSheet.rowFont)
                        .foregroundStyle(ink)
                    Text(note)
                        .font(Tokens.PixelSheet.noteFont)
                        .foregroundStyle(isOn ? Tokens.Pixel.inkSub : Tokens.Pixel.dimLabel)
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                Text(WordsTribeUI.have(stock.balance))
                    .font(Tokens.PixelSheet.tailFont)
                    .monospacedDigit()
                    .foregroundStyle(Tokens.Pixel.inkSub)
                    .lineLimit(1)
            }
            .padding(.vertical, Tokens.Layout.tight)
            .frame(minHeight: Tokens.PixelSheet.swapRowTall)
            .contentShape(Rectangle())
            .overlay(alignment: .bottom) { PixelDivider() }
        }
        .buttonStyle(FadeStyle())
        .disabled(!isOn)
        .accessibilityLabel(WordsTree.swapSpoken(title, note: note, balance: stock.balance))
    }
}
