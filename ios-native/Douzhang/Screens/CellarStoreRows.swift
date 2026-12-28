import SwiftUI

/// 倉庫第二張「每一種物資，離下一樣多遠」：一種物資一列。一種都還沒拿過就整張不出現。
struct StoreStocks: View {
    var rows: [CellarStock]
    /// 下一樣的小圖畫成哪個標籤的顏色，跟首頁那一顆同一個
    var color: TomatoColor
    var span: WordsStore.Span

    var body: some View {
        if !rows.isEmpty {
            let hasNext = rows.contains { $0.goal != nil }
            StoreCard(title: hasNext ? WordsStore.stockTitle : WordsStore.stockPlain) {
                ForEach(rows) { row in
                    StoreStockRow(row: row, color: color, span: span)
                    if row.id != rows.last?.id {
                        PixelDivider()
                    }
                }
            }
        }
    }
}

/// 一種物資：色塊（物資自己的顏色）、名字、現有幾份；這一段進的與一共花掉；下一樣還差幾份。整列念成一句。
struct StoreStockRow: View {
    var row: CellarStock
    var color: TomatoColor
    var span: WordsStore.Span

    private var fill: Color {
        Tokens.Goods.fill(row.goods)
    }

    var body: some View {
        let flow = WordsStore.flow(gained: row.gained, spent: row.spent, span: span)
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
                StoreNextLine(
                    goal: goal,
                    isReady: row.isReady,
                    share: share,
                    color: color,
                    fill: fill
                )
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

/// 下一樣那一行：那一棟的小圖、名字、進度條、這一種還差幾份。不寫 0：這一種夠了寫「這種夠了」，
/// 兩種都夠才寫「蓋得起水井了」。
struct StoreNextLine: View {
    var goal: TribeGoal
    var isReady: Bool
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
        if !isReady {
            Text(WordsStore.name(goal))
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
        Text(isReady ? WordsStore.ready(WordsStore.name(goal)) : WordsStore.short(goal.lack))
            .font(Tokens.Store.smallFont)
            .foregroundStyle(Tokens.Pixel.ink)
            .fixedSize()
    }
}

/// 長條下面那一排：每個標籤的色塊、名字、專注多久，多的在前。長條一段一段是哪個標籤也看這裡。
struct StoreTimes: View {
    var tags: [StatsTag]
    var state: AppState
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        // 字放很大時一項一行，長的標籤名才能換行（跟日記整個月的圖例一樣）
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: Tokens.Store.lineGap) { items }
        } else {
            FlowRow(spacing: Tokens.Diary.legendGap) { items }
        }
    }

    private var items: some View {
        ForEach(tags, id: \.type.id) { tag in
            HStack(spacing: Tokens.Diary.legendInner) {
                PixelSwatch(
                    color: Tokens.Tomato.fill(state.tint(of: tag.type)),
                    size: Tokens.Diary.legendSwatch
                )
                Text(WordsStore.time(tag))
                    .font(Tokens.Store.flowFont)
                    .foregroundStyle(Tokens.Pixel.inkSub)
            }
            .accessibilityElement(children: .combine)
        }
    }
}
