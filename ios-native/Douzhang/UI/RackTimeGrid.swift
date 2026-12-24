import SwiftUI

/// 番茄架的時間軸：週、3 天、天共用，差別只在一次排幾欄（照蒜日子 DayGridView）。
/// 上面日期一列（今天主色實心圓，點了進那天的天檢視），下面 0 到 24 點一小時 56 點、上下捲，
/// 左邊刻度寬 40；今天那欄有一條主色的線是現在。每顆番茄是它標籤色的方塊，作廢是虛線框，
/// 字照番茄帳原本的規則（TimelineBlock 的天／3 天／週三種密度）。
/// 高度照長度：空的鐘頭不收窄（照蒜日子，12-13 代決）；太短的長到放得下一行字，擠到的往下推（Core/RackCalendar.swift）。
/// 換上一段、下一段用標題列的 ‹ ›，這裡不收左右滑（三頁本來就左右滑換頁）。
/// 介面改版 DD7：整點換成小的點陣數字、線換成暗階羊皮紙的 2 點線、今天換成主色的方塊；
/// 天檢視日期下面多一列「這天換到」（有才寫）。格子的大小與捲動的做法沒動。
struct RackTimeGrid: View {
    var state: AppState
    var view: RackView
    var keys: [String]
    var todayKey: String
    /// 每一趟換到幾份；nil 就不寫
    var got: PixelRackGot?
    /// 點了上面的日期（3 天、週）
    var onPickDay: (String) -> Void
    /// 點了某一天的方塊
    var onOpen: (String) -> Void

    private let hour = Tokens.RackTime.hour

    var body: some View {
        let columns = keys.map(blocks)
        VStack(spacing: .zero) {
            if view == .day {
                dayHead
            } else {
                heads
            }
            Tokens.Pixel.line.frame(height: Tokens.Pixel.unitSmall)
            ScrollViewReader { proxy in
                ScrollView {
                    grid(columns)
                        .padding(.top, Tokens.Layout.group)
                }
                .contentMargins(.bottom, Tokens.Layout.bottomClear, for: .scrollContent)
                .scrollIndicators(.hidden)
                .onAppear { proxy.scrollTo(startHour(columns), anchor: .top) }
            }
        }
    }

    /// 一天的方塊。最矮放得下一行字，換成小時給 Core 排；不往下長（高度就是長度，照蒜日子）。
    private func blocks(_ key: String) -> [DayBlock] {
        RackCalendar.dayBlocks(
            state.days[key],
            key: key,
            minHours: Double(Tokens.RackTime.blockMin / hour)
        )
    }

    /// 一打開捲到哪個鐘頭：看得到今天就是現在的前一小時；不然最早那顆的前一小時；都沒有就早上 7 點。
    private func startHour(_ columns: [[DayBlock]]) -> Int {
        if keys.contains(todayKey) {
            let now = (TimeText.nowMillis() - DayKeys.start(todayKey)) / Params.msPerHour
            return min(Params.hoursPerDay - 1, max(0, Int(now) - 1))
        }
        return RackCalendar.axisHours(columns)?.from ?? Params.rackStartHour
    }

    // MARK: 上面的日期

    /// 3 天、週：一欄一天，左邊空出刻度那欄。週檢視一欄太窄，星期只寫「一」。
    private var heads: some View {
        HStack(spacing: .zero) {
            Color.clear.frame(width: Tokens.RackTime.gutter, height: Tokens.Shape.hairline)
            ForEach(keys, id: \.self) { key in
                let isToday = key == todayKey
                Button {
                    onPickDay(key)
                } label: {
                    VStack(spacing: Tokens.RackGrid.rowGap) {
                        Text(weekday(key))
                            .font(Tokens.Fonts.tab)
                            .foregroundStyle(isToday ? Tokens.Pixel.ink : Tokens.Pixel.inkSub)
                        number(key, isToday: isToday).accessibilityHidden(true)
                    }
                    .frame(maxWidth: .infinity, minHeight: Tokens.Shape.tapMin)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressStyle())
                .accessibilityLabel(Words.rackDayA11y(key, beans: beanCount(key)))
            }
        }
        .padding(.vertical, Tokens.Layout.item)
    }

    /// 天：一列，日期、週幾，右邊幾趟多久（沒紀錄不寫）；下面一列這天換到什麼（有才寫）。
    private var dayHead: some View {
        let key = keys.first ?? todayKey
        let shares = got?.shares(key, state: state) ?? []
        return VStack(alignment: .leading, spacing: Tokens.Layout.item) {
            HStack(spacing: Tokens.Layout.item) {
                number(key, isToday: key == todayKey)
                Text(Words.rackWeekday(key))
                    .font(Tokens.Fonts.bodyStrong)
                    .foregroundStyle(Tokens.Pixel.ink)
                Spacer(minLength: .zero)
                if let sum = Receipt.daySum(state.days[key]) {
                    let line = Words.daySumLine(sum.beans, sum.minutes)
                    Text(line)
                        .font(Tokens.Fonts.sub)
                        .foregroundStyle(Tokens.Pixel.inkSub)
                        .modifier(NumberChange(value: line))
                }
            }
            .accessibilityElement(children: .combine)
            if !shares.isEmpty {
                PixelRackDayGot(shares: shares, state: state)
            }
        }
        .padding(.vertical, Tokens.Layout.item)
    }

    private func weekday(_ key: String) -> String {
        view == .week ? Words.weekdayShort[DayKeys.weekdayIndex(key)] : Words.rackWeekday(key)
    }

    private func number(_ key: String, isToday: Bool) -> some View {
        PixelDigits(
            text: String(Int(key.suffix(2)) ?? 0),
            color: isToday ? Tokens.Pixel.onMain : Tokens.Pixel.ink
        )
        .frame(minWidth: Tokens.RackTime.headCircle, minHeight: Tokens.RackTime.headCircle)
        .background(isToday ? Tokens.Pixel.main : .clear)
    }

    private func beanCount(_ key: String) -> Int {
        state.days[key]?.beans.count ?? 0
    }

    // MARK: 時間格線

    private func grid(_ columns: [[DayBlock]]) -> some View {
        // 午夜前擠好幾顆短的會推到 24 點以下，跟著長高才捲得到
        let last = columns.flatMap { $0 }.map(\.bottom).max() ?? 0
        let hours = max(Double(Params.hoursPerDay), last)
        return HStack(alignment: .top, spacing: .zero) {
            labels
            ForEach(Array(keys.enumerated()), id: \.offset) { entry in
                column(entry.element, blocks: columns[entry.offset])
                    .frame(maxWidth: .infinity)
            }
        }
        .frame(height: hour * CGFloat(hours), alignment: .top)
        .background(alignment: .top) { lines }
    }

    /// 左邊的整點「08:00」（點陣數字，一格 1 點），數字的中間對齊那條線；0 點不寫（貼著最上面）。
    private var labels: some View {
        VStack(spacing: .zero) {
            ForEach(0 ..< Params.hoursPerDay, id: \.self) { index in
                PixelDigits(
                    text: Words.rackHour(index),
                    cell: Tokens.PixelRack.digitTiny,
                    color: Tokens.Pixel.inkSub
                )
                .frame(
                    width: Tokens.RackTime.gutter - Tokens.RackTime.labelInset,
                    height: hour,
                    alignment: .topTrailing
                )
                .offset(y: -Tokens.PixelRack.hourLift)
                .opacity(index == 0 ? 0 : 1)
                .id(index)
            }
        }
        .frame(width: Tokens.RackTime.gutter, alignment: .leading)
        .accessibilityHidden(true)
    }

    private var lines: some View {
        VStack(spacing: .zero) {
            ForEach(0 ..< Params.hoursPerDay, id: \.self) { _ in
                VStack(spacing: .zero) {
                    Tokens.Pixel.parchLo.frame(height: Tokens.Pixel.unitSmall)
                    Spacer(minLength: .zero)
                }
                .frame(height: hour)
            }
        }
        .padding(.leading, Tokens.RackTime.gutter)
    }

    private func column(_ key: String, blocks: [DayBlock]) -> some View {
        GeometryReader { proxy in
            ZStack(alignment: .topLeading) {
                Tokens.Pixel.parchLo.frame(width: Tokens.Pixel.unitSmall)
                ForEach(Array(blocks.enumerated()), id: \.offset) { entry in
                    let block = entry.element
                    let width = proxy.size.width / CGFloat(block.lanes)
                    let height = max(0, CGFloat(block.height) * hour - Tokens.RackTime.blockGap)
                    TimelineBlock(
                        block: block,
                        view: view,
                        type: Machine.typeOf(state, block.item.typeId),
                        tint: state.tint(typeId: block.item.typeId),
                        height: Double(height),
                        got: got?.amount(block.item, dayKey: key)
                    ) {
                        onOpen(key)
                    }
                    .frame(width: max(0, width - Tokens.RackTime.blockGap), height: height)
                    .offset(
                        x: width * CGFloat(block.lane) + Tokens.RackTime.blockGap,
                        y: CGFloat(block.top) * hour
                    )
                }
                if key == todayKey {
                    RackNowLine(dayKey: key, width: proxy.size.width)
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
        }
    }
}

/// 今天那欄的現在：一條主色的線，左端一個小方塊，每分鐘往下走一點。
struct RackNowLine: View {
    var dayKey: String
    var width: CGFloat

    var body: some View {
        TimelineView(.everyMinute) { context in
            let millis = context.date.timeIntervalSince1970 * Params.msPerSecond
            let hours = (millis - DayKeys.start(dayKey)) / Params.msPerHour
            let line = Tokens.RackTime.nowLine
            let dot = Tokens.RackTime.nowDot
            ZStack(alignment: .leading) {
                Rectangle().fill(Tokens.Pixel.main).frame(width: width, height: line)
                Rectangle()
                    .fill(Tokens.Pixel.main)
                    .frame(width: dot, height: dot)
                    .offset(x: -dot / 2)
            }
            .offset(y: CGFloat(hours) * Tokens.RackTime.hour - dot / 2)
            // 日期剛換、今天還沒跟上時算出來會在這天外面：不畫
            .opacity((0 ... Double(Params.hoursPerDay)).contains(hours) ? 1 : 0)
            .accessibilityHidden(true)
        }
    }
}
