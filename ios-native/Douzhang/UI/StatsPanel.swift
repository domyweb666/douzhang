import SwiftUI

/// 紀錄頁的分析（12-13 回到 11-21 版，多米在比較稿上選的那張）：三張面板。
/// 上面一排「專注多久」「收下幾趟」「換到幾份」；中間這一段每天一根依標籤分色的堆疊長條（週＝七根、月＝一天一根細的）；
/// 下面每個標籤一列：色塊、名字、占比的橫條、換到幾份與多久。
/// 換這週、這個月與 ‹ 這一段 › 那排（footer）在最上面（12-13 番茄架改版的頁首）。
/// 最下面加回 11-26 版的「這兩週記了什麼、作廢的原因」（StatsJotCard）：固定看最近兩週，不跟週／月走，
/// 這一段沒有紀錄時照樣顯示；兩週都沒記錄就不放。
/// 只陳述，不跟上一段比：沒有箭頭、百分比、紅字。數字都是 Core/Stats.swift 算的，這裡只畫。
/// 長條、標籤列的色塊都用主頁那組鮮豔的標籤色（12-15 配色第二版，多米指定）。
/// 介面改版 DD7：白卡換羊皮紙的像素框、旗子換色塊、大數字換點陣數字、長條與橫條換成整數點沒有圓角的畫法；
/// 多了「換到」（PixelRackGot：倉庫照這幾趟算進去的份數）。部落關掉、對不上帳、0 份都不寫。
struct StatsPanel<Footer: View>: View {
    var state: AppState
    /// 每一趟換到幾份；nil 就不寫「換到」
    var got: PixelRackGot?
    var range: StatsRange
    /// 這一段裡的任一天
    var selected: String
    /// 這一段叫什麼：「這週」「這個月」，或某一段的名字（這版的卡片上不寫，頁首自己寫）
    var period: String
    /// 換這週、這個月與前後翻的那排
    @ViewBuilder var footer: Footer

    var body: some View {
        let keys = Stats.rangeDays(range, selected: selected)
        let result = Stats.stats(state, keys: keys)
        VStack(spacing: Tokens.Space.m) {
            footer
            if result.beans == 0 {
                // 這一段沒有紀錄就只寫一句（系統的空狀態，字照舊）
                ContentUnavailableView {
                    Text(Words.statsEmpty)
                        .font(Tokens.Fonts.sub)
                        .foregroundStyle(Tokens.Pixel.inkSub)
                }
                .padding(.top, Tokens.Space.xl)
            } else {
                PixelRackStats(stats: numbers(result, keys: keys)).modifier(StatsCard())
                chart(result).modifier(StatsCard())
                VStack(spacing: .zero) {
                    ForEach(result.tags, id: \.type.id) { tag in tagRow(tag, keys: keys) }
                }
                .modifier(StatsCard())
            }
            let tally = Insights.jotTally(state, now: TimeText.nowMillis())
            if !tally.items.isEmpty {
                StatsJotCard(state: state, tally: tally)
            }
        }
        .padding(.top, Tokens.Space.m)
    }

    /// 上面那張：專注多久、收了幾趟；這一段有換到物資再多一格換到幾份。
    private func numbers(_ result: StatsResult, keys: [String]) -> [PixelRackStat] {
        var stats = [
            PixelRackStat(label: Words.statsFocus, value: Words.duration(result.minutes)),
            PixelRackStat(label: Words.statsKept, value: Words.beansCount(result.beans)),
        ]
        if let amount = got?.total(keys), amount > 0 {
            let value = WordsPixelRack.gotCount(amount)
            stats.append(PixelRackStat(label: WordsPixelRack.got, value: value))
        }
        return stats
    }

    @ViewBuilder
    private func chart(_ result: StatsResult) -> some View {
        if range == .day {
            // 那天收下的依時間排一排，顏色跟標籤
            FlowRow(spacing: Tokens.Space.xs) {
                ForEach(Array(result.list.enumerated()), id: \.offset) { item in
                    PixelSwatch(
                        color: Tokens.Tomato.fill(state.tint(of: item.element.type)),
                        size: Tokens.Pixel.swatchBig
                    )
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityHidden(true)
        } else {
            VStack(spacing: Tokens.Space.xs) {
                StatsBars(state: state, days: result.days, thin: range == .month)
                // 長條站在一條線上
                Tokens.Pixel.line.frame(height: Tokens.Pixel.unitSmall)
                barLabels(result.days)
            }
        }
    }

    /// 長條圖下面那排字：週是一二三四五六日；月只寫頭、中、尾三個日期。
    @ViewBuilder
    private func barLabels(_ days: [StatsDay]) -> some View {
        if range == .month {
            HStack {
                barLabel(dayNumber(days.first))
                Spacer()
                barLabel(dayNumber(days.isEmpty ? nil : days[days.count / 2]))
                Spacer()
                barLabel(dayNumber(days.last))
            }
        } else {
            HStack(spacing: Tokens.Space.s) {
                ForEach(Words.weekdayShort, id: \.self) { name in
                    barLabel(name).frame(maxWidth: .infinity)
                }
            }
        }
    }

    private func dayNumber(_ day: StatsDay?) -> String {
        String(Int(day?.key.suffix(2) ?? "") ?? 0)
    }

    private func barLabel(_ text: String) -> some View {
        Text(text)
            .font(Tokens.Fonts.tab.weight(.bold))
            .foregroundStyle(Tokens.Pixel.inkSub)
    }

    /// 一個標籤一列：色塊、名字、占比的橫條，右邊換到幾份（有才寫）與多久。
    private func tagRow(_ tag: StatsTag, keys: [String]) -> some View {
        let fill = Tokens.Tomato.fill(state.tint(of: tag.type))
        let time = Words.duration(tag.minutes)
        let name = tag.removed ? Words.removedName(tag.type.name) : tag.type.name
        let goods = TribeRule.goods(TribeRule.god(tag.type.id))
        let amount = got?.total(keys, typeId: tag.type.id) ?? 0
        let spoken = "\(name)，\(time)，\(Words.beansCount(tag.beans))"
        let tail = amount > 0 ? WordsPixelRack.gotTail(goods: goods, amount: amount) : ""
        return HStack(spacing: Tokens.Space.s) {
            PixelSwatch(color: fill, size: Tokens.PixelRack.tagSwatch)
            Text(name)
                .font(Tokens.Fonts.chip)
                .foregroundStyle(Tokens.Pixel.ink)
                .lineLimit(1)
                .frame(width: Tokens.Rack.statsName, alignment: .leading)
            StatsShareBar(share: tag.share, fill: fill)
            VStack(alignment: .trailing, spacing: .zero) {
                if amount > 0 {
                    Text(WordsPixelRack.tagGot(goods: goods, amount: amount))
                        .font(Tokens.Fonts.chip)
                        .foregroundStyle(Tokens.Pixel.ink)
                }
                Text(time)
                    .font(Tokens.Fonts.caption)
                    .foregroundStyle(Tokens.Pixel.inkSub)
            }
        }
        .frame(minHeight: Tokens.Shape.buttonCompact)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken + tail)
    }
}

/// 分析裡的面板：亮階羊皮紙的像素框（原本是白色圓角卡）。四邊的留白跟原本一樣。
struct StatsCard: ViewModifier {
    func body(content: Content) -> some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Tokens.PixelRack.cardPad)
            .pixelFrame(fill: Tokens.Pixel.parchHi)
    }
}

/// 占比的橫條：暗階羊皮紙的底，標籤色填到占幾成（整數點），外面一圈線。沒有圓角。
struct StatsShareBar: View {
    var share: Double
    var fill: Color

    var body: some View {
        GeometryReader { proxy in
            Tokens.Pixel.parchLo
            fill.frame(width: PixelRackBars.share(share, width: proxy.size.width))
        }
        .frame(height: Tokens.PixelRack.shareTall)
        .padding(Tokens.Pixel.unitSmall)
        .background(Tokens.Pixel.line)
    }
}

/// 一天一根：由下往上疊各標籤的分鐘數，最高那天頂到 statsBars。沒紀錄的日子那一格空著。
/// 比例尺照舊（這天的分鐘占最高那天幾成），只是每一段的邊對到整數點（PixelRackBars.slabs）。
struct StatsBars: View {
    /// 每個標籤畫成什麼色要看整份設定（同色分深淺，AppState.tint）
    var state: AppState
    var days: [StatsDay]
    /// 月檢視：一天一根細的
    var thin: Bool

    var body: some View {
        let tallest = max(1, days.map(\.minutes).max() ?? 1)
        let full = Tokens.Rack.statsBars
        HStack(alignment: .bottom, spacing: thin ? Tokens.Rack.timelineLaneGap : Tokens.Space.s) {
            ForEach(days, id: \.key) { day in
                let minutes = day.parts.map(\.minutes)
                PixelRackBar(
                    slabs: PixelRackBars.slabs(minutes, tallest: tallest, full: full),
                    colors: day.parts.map { Tokens.Tomato.fill(state.tint(of: $0.type)) },
                    line: thin ? Tokens.PixelRack.barLineThin : Tokens.Pixel.unitSmall
                )
                .frame(maxWidth: thin ? .infinity : Tokens.PixelRack.barWide)
                .frame(maxWidth: .infinity)
            }
        }
        .frame(height: full, alignment: .bottom)
        .accessibilityHidden(true)
    }
}
