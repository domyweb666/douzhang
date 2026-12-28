import SwiftUI

/// 倉庫第二張「每一種物資，離下一樣多遠」：一個標籤一列。一種都還沒拿過就整張不出現。
struct StoreStocks: View {
    var rows: [CellarStock]
    /// 標籤畫成什麼色要看整份設定（同色分深淺，AppState.tint）
    var state: AppState
    var span: WordsStore.Span

    var body: some View {
        if !rows.isEmpty {
            StoreCard(title: WordsStore.stockTitle) {
                ForEach(rows) { row in
                    let tint = state.tint(of: Machine.typeOf(state, row.id))
                    StoreStockRow(row: row, fill: Tokens.Tomato.fill(tint), span: span)
                    if row.id != rows.last?.id {
                        PixelDivider()
                    }
                }
            }
        }
    }
}

/// 一種物資：色塊、名字、標籤、現有幾份；這一段進的與一共花掉；下一棟還差幾份。整列念成一句。
struct StoreStockRow: View {
    var row: CellarStock
    var fill: Color
    var span: WordsStore.Span

    var body: some View {
        let flow = WordsStore.flow(
            gained: row.gained, minutes: row.minutes, spent: row.spent, span: span
        )
        VStack(alignment: .leading, spacing: Tokens.Store.lineGap) {
            // 一行放不下（字放大）：現有幾份換到下一行
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Tokens.Store.rowGap) {
                    names
                    Spacer(minLength: .zero)
                    have
                }
                VStack(alignment: .leading, spacing: Tokens.Store.lineGap) {
                    names
                    have
                }
            }
            if let flow {
                Text(flow)
                    .font(Tokens.Store.flowFont)
                    .foregroundStyle(Tokens.Pixel.inkSub)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let goal = row.goal, let share = row.share {
                StoreNextLine(goal: goal, share: share, color: row.color, fill: fill)
            }
        }
        .padding(.vertical, Tokens.Store.rowPad)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(WordsStore.spoken(row, span: span))
    }

    private var names: some View {
        HStack(spacing: Tokens.Store.rowGap) {
            PixelSwatch(color: fill, size: Tokens.PixelRack.tagSwatch)
            Text(WordsTribe.goodsName(row.goods))
                .font(Tokens.Store.goodsFont)
                .foregroundStyle(Tokens.Pixel.ink)
                .fixedSize()
            Text(row.tagName)
                .font(Tokens.Store.smallFont)
                .foregroundStyle(Tokens.Pixel.inkSub)
                .lineLimit(1)
        }
    }

    /// 現有是 0 不畫數字，寫「用完了」（跟首頁物資條同一個詞）
    @ViewBuilder private var have: some View {
        if row.balance > 0 {
            HStack(spacing: Tokens.Store.rowGap) {
                small(WordsStore.have)
                PixelDigits(text: String(row.balance), cell: Tokens.Pixel.digitMid)
            }
        } else {
            small(WordsTribeGuide.usedUp)
        }
    }

    private func small(_ text: String) -> some View {
        Text(text)
            .font(Tokens.Store.smallFont)
            .foregroundStyle(Tokens.Pixel.inkSub)
            .fixedSize()
    }
}

/// 下一樣那一行：那一棟的小圖、名字、進度條、還差幾份。現有夠了就寫「蓋得起水井了」，不寫 0。
struct StoreNextLine: View {
    var goal: TribeGoal
    var share: Double
    var color: TomatoColor
    var fill: Color

    var body: some View {
        // 一行放不下（字放大）：進度條換到下一行
        ViewThatFits(in: .horizontal) {
            HStack(spacing: Tokens.Store.rowGap) {
                house
                bar
                tail
            }
            VStack(alignment: .leading, spacing: Tokens.Store.lineGap) {
                HStack(spacing: Tokens.Store.rowGap) {
                    house
                    tail
                }
                bar
            }
            // 最大字級加上三個字的名字：還差幾份也換行，不然兩段字會疊在一起
            VStack(alignment: .leading, spacing: Tokens.Store.lineGap) {
                HStack(spacing: Tokens.Store.rowGap) { house }
                tail
                bar
            }
        }
    }

    @ViewBuilder private var house: some View {
        PixelIcon(
            god: goal.god,
            tier: goal.tier,
            color: color,
            built: true,
            size: Tokens.Store.houseIcon
        )
        // 蓋得起的時候名字已經在右邊那句裡
        if goal.lack > 0 {
            Text(WordsTribe.buildingName(goal.god, tier: goal.tier))
                .font(Tokens.Store.nextFont)
                .foregroundStyle(Tokens.Pixel.ink)
                .fixedSize()
                .frame(minWidth: Tokens.Store.houseName, alignment: .leading)
        }
    }

    private var bar: some View {
        StatsShareBar(share: share, fill: fill)
            .frame(
                minWidth: Tokens.Store.barLeast,
                idealWidth: Tokens.Store.barLeast,
                maxWidth: .infinity
            )
    }

    private var tail: some View {
        Text(goal.lack > 0 ? WordsStore.short(goal.lack) : WordsStore.next(goal))
            .font(Tokens.Store.smallFont)
            .foregroundStyle(Tokens.Pixel.ink)
            .fixedSize()
    }
}
