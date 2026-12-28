import SwiftUI

/// 鈴響時蓋在場景前面的「今天」那條：底邊貼著最後一排地的腳，營火與村民露在它下面。
/// 位置跟場景用同一組格子算（HomeSkyline.grid）。寫過專注筆記多一行那句；
/// 兩行會蓋超過兩排地就只留一行。部落關掉時後面是紙，位置一樣。
struct HomeBellToday: View {
    var run: FocusRun
    var draft: String
    var frame: Anchor<CGRect>?
    /// 這趟有包：下面有村民舉著籃子
    var hasSack = false
    var onNote: () -> Void
    @Environment(AppModel.self) private var model
    @Environment(TribeDesk.self) private var desk: TribeDesk?
    @Environment(\.displayScale) private var displayScale

    var body: some View {
        if let frame {
            GeometryReader { proxy in
                let grid = HomeSkyline.grid(
                    sky: proxy[frame],
                    size: proxy.size,
                    displayScale: displayScale,
                    shot: desk?.snapshot
                )
                strip(PixelBellSpot(grid: grid, hasSack: hasSack))
            }
            .padding(.horizontal, -Tokens.Layout.screenMargin)
            .ignoresSafeArea(edges: .top)
        }
    }

    private func strip(_ spot: PixelBellSpot) -> some View {
        let today = BellToday(model.state, run: run)
        let note = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        return ViewThatFits(in: .vertical) {
            if !note.isEmpty {
                marked(BellTodayCard(today: today, note: note), showsNote: true)
            }
            marked(BellTodayCard(today: today, note: ""), showsNote: false)
        }
        // 寫過的那句點了開筆記本。讀屏走右上「專注筆記」那顆
        .gesture(TapGesture().onEnded { onNote() }, including: note.isEmpty ? .subviews : .all)
        .frame(maxHeight: spot.most, alignment: .bottom)
        .padding(.horizontal, Tokens.Pixel.deckSide)
        .frame(height: spot.foot, alignment: .bottom)
        .frame(maxWidth: .infinity)
    }

    /// 記下這時候畫的是哪一種、在螢幕哪裡：收下之後照這個樣子往下淡掉（HomeBellGhost）
    private func marked(_ card: BellTodayCard, showsNote: Bool) -> some View {
        card
            .modifier(BellMark(path: \.today))
            .onAppear { FeelCues.shared.bell.showsNote = showsNote }
    }
}

/// 「今天」那條要的東西：開始那天已經收下的，加上這一趟排在最後。看得到累積，不跟昨天比。
struct BellToday {
    struct Dot {
        var tint: TagTint
        var minutes: Double
    }

    /// 太多時只留最後幾塊
    var dots: [Dot]
    var total: Int
    /// 這一趟的起訖
    var range: String

    init(_ state: AppState, run: FocusRun) {
        let kept = state.days[Machine.dayKey(of: run)]?.beans ?? []
        let past = kept.stableSorted { $0.keptAt }.suffix(Params.celebrateTomatoes - 1)
        dots = past.map { Dot(tint: state.tint(typeId: $0.typeId), minutes: $0.len) }
        dots.append(Dot(tint: state.tint(typeId: run.typeId), minutes: run.len))
        total = kept.count + 1
        range = Words.clockRange(run.startedAt, run.endAt)
    }
}

/// 亮階羊皮紙的一條：「今天」、一塊一趟的標籤色塊、起訖；下面那行是寫給自己的那句，太長就「…」。
struct BellTodayCard: View {
    var today: BellToday
    var note: String

    var body: some View {
        VStack(alignment: .leading, spacing: Tokens.Layout.tight) {
            HStack(spacing: Tokens.Layout.group) {
                HStack(spacing: Tokens.Layout.tight) {
                    Text(Words.today)
                    if let total = Words.todayTotal(today.total) {
                        Text(total).monospacedDigit()
                    }
                }
                .font(Tokens.Pixel.fontMid)
                .foregroundStyle(Tokens.Pixel.ink)
                .fixedSize()
                BellDots(dots: today.dots)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(today.range)
                    .font(Tokens.Fonts.sub)
                    .monospacedDigit()
                    .foregroundStyle(Tokens.Pixel.inkSub)
                    .fixedSize()
            }
            // 照最大的色塊留高：今天做了長的還是短的，這條都一樣高
            .frame(minHeight: Tokens.Bell.dotMost)
            if !note.isEmpty {
                Text(note)
                    .font(Tokens.Fonts.sub)
                    .foregroundStyle(Tokens.Pixel.ink)
                    .lineLimit(1)
            }
        }
        .padding(.horizontal, Tokens.Layout.cardPad)
        .padding(.vertical, Tokens.Layout.item)
        .frame(maxWidth: .infinity, alignment: .leading)
        .pixelFrame(fill: Tokens.Pixel.parchHi)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(Words.todayKept(today.total))，\(today.range)")
    }
}

/// 一排色塊，大小照分鐘：50 分那塊比 25 分的大。放不下就只畫最後幾塊。
struct BellDots: View {
    var dots: [BellToday.Dot]

    var body: some View {
        ViewThatFits(in: .horizontal) {
            ForEach(Array((1 ... max(1, dots.count)).reversed()), id: \.self) { count in
                row(Array(dots.suffix(count)))
            }
        }
    }

    private func row(_ shown: [BellToday.Dot]) -> some View {
        let edge = Tokens.Pixel.unitSmall
        return HStack(spacing: Tokens.Layout.tight) {
            ForEach(Array(shown.enumerated()), id: \.offset) { item in
                PixelSwatch(
                    color: Tokens.Tomato.fill(item.element.tint),
                    size: Tokens.Bell.dot(minutes: item.element.minutes) - edge * 2,
                    edge: edge
                )
            }
        }
    }
}
