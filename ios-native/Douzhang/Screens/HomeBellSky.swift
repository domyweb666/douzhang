import SwiftUI

/// 鈴響時天空那一塊，疊在看不見的 HomeFocus 上面（HomeRunPage）：每一排跟計時中同一個位置，
/// 高度也只用它給的那麼多，放不下就縮字，不把地平線往下推。
/// 左上標籤與長度、右上專注筆記；「這趟走完了」、換到幾份的大數字（可以往下拖）、收下之後倉庫有幾份。
/// 今天的物資領完了、部落關掉：沒有 +N，大數字寫這趟的長度，下面那行空著。
struct HomeBellSky: View {
    var run: FocusRun
    var gain: PixelBellGain?
    var draft: String
    var onNote: () -> Void
    @Environment(AppModel.self) private var model

    var body: some View {
        let type = Machine.typeOf(model.state, run.typeId)
        let tint = model.state.tint(of: type)
        VStack(spacing: .zero) {
            plates(type, tint: tint)
            HomeStockSlot(isHidden: true)
            HomeBellTitle(doing: run.doing)
                .padding(.top, Tokens.PixelHome.labelGap)
            number(tint)
                .frame(minHeight: Tokens.Shape.tapMin)
                .padding(.top, Tokens.PixelHome.clockGap)
            BellMinutes(run: run) { late in lines(late: late) }
                .frame(minHeight: Tokens.Shape.tapMin)
                .padding(.top, Tokens.PixelHome.clockGap)
        }
    }

    /// 左邊是這一趟的標籤與長度（延長過多寫「＋15」），右邊是計時中「聚焦」的位置。
    private func plates(_ type: TagType, tint: TagTint) -> some View {
        let label = WordsPixelBell.tripLabel(tag: type.name, len: run.len, flow: run.flowMin)
        let isBlank = draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        return HStack(spacing: Tokens.Layout.group) {
            PixelPlate {
                PixelSwatch(color: Tokens.Tomato.fill(tint))
                Text(label)
            }
            Spacer(minLength: .zero)
            PixelPlate(action: onNote, label: {
                PixelGlyphView(kind: .pencil, size: Tokens.PixelHome.glyphSmall)
                Text(Words.noteTitle)
            })
            .accessibilityLabel(Words.noteTitle)
            .accessibilityValue(isBlank ? "" : draft)
            // 先給它位子：標籤名再長也只截斷自己
            .layoutPriority(1)
        }
    }

    private func number(_ tint: TagTint) -> some View {
        let minutes = run.len + run.flowMin
        let text = gain.map { WordsPixelBell.plus($0.amount) }
            ?? TimeText.mmss(minutes * Params.msPerMinute)
        let spoken = gain.map { WordsPixelBell.yieldSpoken(goods: $0.goods, amount: $0.amount) }
            ?? Words.lenWithFlow(run.len, flow: run.flowMin)
        let token = BellToken(text: text, tint: tint)
        return BellTokenView(token: token)
            .modifier(BellPop())
            .modifier(BellTokenSlot(token: token))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(spoken)
    }

    /// 物資是哪一種、收下之後倉庫有幾份；響了很久才回來，下面多一行。物資的名字上面那顆念過了。
    private func lines(late: Int) -> some View {
        VStack(spacing: Tokens.Layout.tight) {
            if let gain {
                Text(WordsPixelBell.gainLine(gain.goods, stock: gain.stock))
                    .font(Tokens.Pixel.fontMid)
                    .foregroundStyle(Tokens.Pixel.ink)
                    .accessibilityLabel(gain.stock.map { WordsPixelBell.stockAfter($0) } ?? "")
                    .accessibilityHidden(gain.stock == nil)
            }
            if late > 0 {
                Text(Words.rangAgo(late))
                    .font(Tokens.Fonts.sub)
                    .foregroundStyle(Tokens.Pixel.inkSub)
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(Tokens.Bell.shrink)
    }
}

/// 「這趟走完了」；有寫在做什麼就是「寫企劃書，走完了」：那句太長只截那句，「，走完了」一直看得到。
struct HomeBellTitle: View {
    var doing: String

    var body: some View {
        HStack(spacing: .zero) {
            if doing.isEmpty {
                Text(Words.ripeTitle)
            } else {
                Text(doing).truncationMode(.tail)
                Text(WordsPixelBell.doneTail)
                    .fixedSize()
                    .layoutPriority(1)
            }
        }
        .font(Tokens.PixelBell.titleFont)
        .foregroundStyle(Tokens.Pixel.ink)
        .lineLimit(1)
        .padding(.horizontal, Tokens.PixelBell.titleSide)
        .frame(minHeight: Tokens.Shape.tapMin)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(doing.isEmpty ? Words.ripeTitle : doing + WordsPixelBell.doneTail)
        .accessibilityAddTraits(.isHeader)
    }
}

/// 響了幾分鐘才回來（不算久是 0）。只包要用到它的那一小塊，整頁不跟著一分鐘重算一次。
/// 從響的那一刻起每整分鐘重算，不跟著每一拍的時鐘。
struct BellMinutes<Content: View>: View {
    var run: FocusRun
    @ViewBuilder var content: (Int) -> Content
    @Environment(AppModel.self) private var model

    var body: some View {
        let everyMinute = PeriodicTimelineSchedule(
            from: Store.date(run.endAt),
            by: Params.secondsPerMinute
        )
        TimelineView(everyMinute) { context in
            content(late(context.date))
        }
    }

    /// 整分鐘那格可能比那一刻早一點點畫；打字等別的原因重畫時排程時刻是舊的：取晚的那個。
    private func late(_ date: Date) -> Int {
        let shown = date.timeIntervalSince1970 * Params.msPerSecond
        return Machine.lateMinutes(model.state, run: run, now: max(shown, TimeText.nowMillis()))
    }
}

/// 出現的那一瞬間彈出來一下，只這一次，不擋操作。減少動態時只淡入。
struct BellPop: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = false

    func body(content: Content) -> some View {
        content
            .scaleEffect(shown || reduceMotion ? 1 : Tokens.Motion.celebrateFrom)
            .opacity(shown ? 1 : 0)
            .onAppear {
                withAnimation(Tokens.Motion.celebrate) { shown = true }
            }
    }
}
