import SwiftUI

/// 換物資的半頁（學了「以物易物」才有，整頁部落物資列旁那顆鈕開的）。
/// 先選要給的，再用加減鈕選份數（10 的倍數，「最多」是手上夠換的量），最後點要拿的那一種就換。
/// 不夠給的那幾列按不下去。換幾份都只記一筆（TreeSwapLot）。
/// 換完半頁先收，那句話在最上面才不會被半頁後面那層暗色壓住。
struct TreeSwapSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(TribeDesk.self) private var desk: TribeDesk?
    @Environment(TribeBook.self) private var book: TribeBook?
    @Environment(TripBook.self) private var trips: TripBook?
    @Environment(\.dismiss) private var dismiss
    /// 選好要給哪一種了（標籤編號）；nil＝還在選
    @State private var giving: String?
    /// 選了要拿幾份；用的時候照現在手上的量夾一次（TreeSwapLot.fitted）
    @State private var wanted = TreeRule.swapLot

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
        .onAppear { poseForShot() }
    }

    private func rows(_ stocks: [TribeStock], rate: Int) -> some View {
        let lot = TreeRule.swapLot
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
                let most = TreeSwapLot.most(balance: from.balance, rate: rate)
                let got = TreeSwapLot.fitted(wanted, most: most)
                VStack(alignment: .leading, spacing: .zero) {
                    picked(from)
                    TreeSwapCounter(got: got, most: most, rate: rate) { wanted = $0 }
                }
                .padding(.leading, Tokens.Layout.cardPad)
                .padding(.vertical, Tokens.Layout.tight)
                .pixelFrame(fill: Tokens.Pixel.parchHi)
                .padding(.bottom, Tokens.Layout.item)
                ForEach(stocks.filter { $0.id != from.id }) { stock in
                    take(stock, from: from, rate: rate, got: got)
                }
            } else {
                ForEach(stocks) { stock in
                    give(stock, amount: rate * lot)
                }
            }
        }
    }

    /// 選好要給的那一種：亮階羊皮紙的像素框，右邊一顆字鈕重選（介面改版 DD3 照稿子，原本重選在最下面）。
    private func picked(_ stock: TribeStock) -> some View {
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
                Text(WordsTree.swapHave(stock.tagName, balance: stock.balance))
                    .font(Tokens.PixelSheet.noteFont)
                    .foregroundStyle(Tokens.Pixel.inkSub)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
            TextButton(label: WordsTree.swapAgain, tone: .secondary) {
                Feel.change { giving = nil }
            }
        }
    }

    private func give(_ stock: TribeStock, amount: Int) -> some View {
        TreeSwapRow(
            stock: stock,
            title: WordsTree.swapGive(stock.goods),
            note: WordsTree.swapGiveNote(stock.tagName, amount: amount),
            isOn: stock.balance >= amount && !isFull
        ) {
            wanted = TreeRule.swapLot
            Feel.change { giving = stock.id }
        }
    }

    private func take(
        _ stock: TribeStock,
        from: TribeStock,
        rate: Int,
        got: Int
    ) -> some View {
        let gave = rate * got
        return TreeSwapRow(
            stock: stock,
            title: WordsTree.swapTake(stock.goods),
            note: WordsTree.swapTakeNote(stock.tagName, gave: gave, from: from.goods, got: got),
            isOn: from.balance >= gave && !isFull
        ) {
            swap(from: from, to: stock, gave: gave, got: got)
        }
    }

    private func swap(from: TribeStock, to target: TribeStock, gave: Int, got: Int) {
        guard let desk, let book else { return }
        let bench = TreeBench(desk: desk, state: model.state, book: book, trips: trips)
        let now = TimeText.nowMillis()
        let result = desk.tree
            .swap(from: from.id, to: target.id, got: got, at: bench, now: now)
        dismiss()
        switch result {
        case .success:
            desk.say(WordsTree.swapped(gave: gave, from: from.goods, got: got, into: target.goods))
        case .failure(.full):
            desk.say(WordsTree.swapFull(TreeRule.swapsMax))
        case .failure:
            break
        }
    }

    /// 開發版截圖走查：選好給第一種，份數停在最少或最多
    private func poseForShot() {
        guard LaunchOptions.swapPicked, giving == nil else { return }
        giving = desk?.tree.shot?.lines.first?.stock.id
        wanted = LaunchOptions.swapMost ? TreeRule.swapGot.upperBound : TreeRule.swapLot
    }
}

/// 選份數那一排：「給 20 份，拿到 10 份」，右邊減、加、最多。一次加減 10 份，按住會一直加。
/// 大字級放不下時鈕換到字的下面。
struct TreeSwapCounter: View {
    /// 現在選了拿幾份、最多拿得到幾份
    var got: Int
    var most: Int
    var rate: Int
    var onPick: (Int) -> Void

    var body: some View {
        let count = WordsTree.swapCount(gave: got * rate, got: got)
        ViewThatFits(in: .horizontal) {
            HStack(spacing: Tokens.Layout.item) {
                line(count).lineLimit(1).fixedSize()
                Spacer(minLength: .zero)
                keys(count)
            }
            VStack(alignment: .leading, spacing: Tokens.Layout.tight) {
                line(count)
                keys(count)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.trailing, Tokens.Layout.item)
        .padding(.vertical, Tokens.Layout.tight)
    }

    private func line(_ count: String) -> some View {
        Text(count)
            .font(Tokens.PixelSheet.rowFont)
            .monospacedDigit()
            .foregroundStyle(Tokens.Pixel.ink)
            .accessibilityHidden(true)
    }

    private func keys(_ count: String) -> some View {
        HStack(spacing: Tokens.Layout.item) {
            key(
                WordsTree.swapMinus,
                spoken: WordsTree.swapLess,
                count: count,
                isOn: got > TreeRule.swapLot
            ) {
                onPick(got - TreeRule.swapLot)
            }
            key(
                WordsTree.swapPlus,
                spoken: WordsTree.swapMore,
                count: count,
                isOn: got < most
            ) {
                onPick(got + TreeRule.swapLot)
            }
            key(
                WordsTree.swapMost,
                spoken: WordsTree.swapMostSpoken,
                count: count,
                isOn: got < most
            ) {
                onPick(most)
            }
        }
    }

    /// 讀屏念做什麼，後面接現在是「給幾份，拿到幾份」：按了聽得到換成多少
    private func key(
        _ label: String,
        spoken: String,
        count: String,
        isOn: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(label)
                .lineLimit(1)
                .padding(.horizontal, Tokens.Layout.item)
                .frame(minWidth: Tokens.Shape.tapMin)
        }
        .buttonStyle(PixelButtonStyle(look: .deck, size: .small))
        .buttonRepeatBehavior(.enabled)
        .disabled(!isOn)
        .accessibilityLabel(spoken)
        .accessibilityValue(count)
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
                    // 最大字級放不下一行就換行，數字不能變成「…」
                    .multilineTextAlignment(.trailing)
                    .fixedSize(horizontal: false, vertical: true)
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
