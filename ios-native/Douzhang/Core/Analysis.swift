import Foundation

/// 第 1 張比的是週還是月。
enum CompareUnit: Equatable {
    case week, month
}

/// 一段時間裡收下的專注時間（原訂長度＋延長）、收下幾顆、作廢幾顆。
struct PeriodSum: Equatable {
    var minutes = 0.0
    var beans = 0
    var voids = 0
}

/// 這一段拿來跟誰比。
enum CompareKind: Equatable {
    /// 這一段沒有收下的番茄
    case empty
    /// 第一段：since 那天開始用
    case first(since: String)
    /// 上一段的同一段沒有番茄，這次先不比
    case noPrevious
    /// 斷了一陣子回來：跟斷之前最後一段有番茄的比，start 是那一段的第一天
    case back(start: String, sum: PeriodSum)
    /// 跟上一段的同一段比
    case compared(PeriodSum)
}

/// 第 1 張「這週跟上週比起來呢？」要的數字（N1）。
struct CompareResult: Equatable {
    var unit: CompareUnit
    /// 這一段還沒過完（含今天）：比的是到現在為止的同一段；過完了就是整段對整段
    var isOpen: Bool
    /// 這一段算到哪一天
    var lastKey: String
    var current: PeriodSum
    var kind: CompareKind
    /// 過去幾段同一段的專注時間，最少到最多（分鐘）；段數不夠是 nil
    var usual: ClosedRange<Double>?
    /// 過去幾段裡有幾段有番茄、算得進平常
    var usualCount = 0

    /// 畫成空心那條的那一段：上一段的同一段，或斷了回來時比的那一段。
    var previous: PeriodSum? {
        switch kind {
        case let .compared(sum), let .back(_, sum): sum
        default: nil
        }
    }
}

extension Bean {
    /// 開始時刻。很舊的資料沒存，用收下時刻代替。
    var began: Millis {
        start ?? keptAt
    }
}

extension VoidEntry {
    /// 開始時刻。舊的沒存，用作廢時刻減停在第幾分鐘推回去。
    var began: Millis {
        start ?? voidedAt - Double(minute) * Params.msPerMinute
    }
}

/// 番茄帳 分析頁重做（.analytics/2026-12-13-分析頁重做.md）的第 1 張：這一段跟上一段的同一段比。
/// 純函式，只讀不寫。只給數字與比的對象，不評好壞；句子在 Words。
enum Analysis {
    static func unit(_ range: StatsRange) -> CompareUnit {
        range == .month ? .month : .week
    }

    /// 這一天所屬那一段的第一天：週一或 1 號。
    static func periodStart(_ unit: CompareUnit, of key: String) -> String {
        unit == .week ? DayKeys.weekStart(key) : DayKeys.shiftMonth(key, months: 0)
    }

    /// 往前或往後幾段的第一天。
    static func shiftPeriod(_ unit: CompareUnit, start: String, by step: Int) -> String {
        unit == .week
            ? DayKeys.shiftWeek(start, weeks: step)
            : DayKeys.shiftMonth(start, months: step)
    }

    /// 這一段的每一天。
    static func periodDays(_ unit: CompareUnit, start: String) -> [String] {
        let next = shiftPeriod(unit, start: start, by: 1)
        var keys: [String] = []
        var key = start
        // 讀不懂的鍵 shift 會原樣回來，不能一直轉
        while key < next, keys.count < Params.Analysis.monthDaysMax {
            keys.append(key)
            key = DayKeys.shift(key, days: 1)
        }
        return keys
    }

    /// 這幾天收下與作廢的加總。cutoff 只管最後一天：那天開始得比 cutoff 晚的不算（跟現在同一個鐘點）。
    static func segmentSum(_ state: AppState, keys: [String], cutoff: Millis?) -> PeriodSum {
        var sum = PeriodSum()
        for key in keys {
            guard let day = state.days[key] else { continue }
            let limit = key == keys.last ? cutoff : nil
            let counted = { (time: Millis) in limit.map { time <= $0 } ?? true }
            for bean in day.beans where counted(bean.began) {
                sum.minutes += bean.len + bean.flow
                sum.beans += 1
            }
            sum.voids += day.voids.filter { counted($0.began) }.count
        }
        return sum
    }

    /// start 那一段的同一段：從第一天算到第 offset 天，最後一天照 clock（那天 0 點起過了多久）截住。
    /// 那一段沒有那麼多天（上個月比較短）就算到月底、不截。offset 是 Int.max 時就是整段。
    static func sameSegment(
        _ state: AppState,
        unit: CompareUnit,
        start: String,
        reach offset: Int,
        clock: Millis?
    ) -> PeriodSum {
        let days = periodDays(unit, start: start)
        guard !days.isEmpty else { return PeriodSum() }
        let reach = min(offset, days.count - 1)
        let keys = Array(days[0 ... reach])
        let cutoff = reach == offset ? clock.map { DayKeys.start(keys[reach]) + $0 } : nil
        return segmentSum(state, keys: keys, cutoff: cutoff)
    }

    /// 整份資料最早有紀錄的那天；沒有紀錄是 nil。
    static func firstRecordKey(_ state: AppState) -> String? {
        state.days.filter { Receipt.hasRecord($0.value) }.keys.min()
    }

    /// 第 1 張：selected 那一段跟上一段的同一段比。這一段還沒過完就比到現在這個鐘點。
    static func compare(
        _ state: AppState,
        range: StatsRange,
        selected: String,
        now: Millis
    ) -> CompareResult {
        let unit = Analysis.unit(range)
        let todayKey = Store.dayKey(now)
        let start = periodStart(unit, of: selected)
        let days = periodDays(unit, start: start)
        let index = days.firstIndex(of: todayKey)
        let clock = index == nil ? nil : now - DayKeys.start(todayKey)
        let segment = { (back: Int) in
            sameSegment(
                state,
                unit: unit,
                start: shiftPeriod(unit, start: start, by: -back),
                reach: index ?? Int.max,
                clock: clock
            )
        }
        let lastKey = index == nil ? (days.last ?? start) : todayKey
        var result = CompareResult(
            unit: unit, isOpen: index != nil, lastKey: lastKey, current: segment(0), kind: .empty
        )
        guard result.current.beans > 0 else { return result }
        if let first = firstRecordKey(state), first >= start {
            result.kind = .first(since: first)
            return result
        }
        let past = (1 ... Params.Analysis.usualPeriods).map(segment).filter { $0.beans > 0 }
        result.usualCount = past.count
        result.usual = usualSpan(past.map(\.minutes))
        let previous = segment(1)
        if previous.beans > 0 {
            result.kind = .compared(previous)
        } else if let back = cameBackTarget(state, unit: unit, start: start, segment: segment) {
            result.kind = back
            result.usual = nil
        } else {
            result.kind = .noPrevious
        }
        return result
    }

    /// 平常的範圍：過去幾段有番茄的同一段，最少到最多；段數不夠是 nil。
    private static func usualSpan(_ minutes: [Double]) -> ClosedRange<Double>? {
        guard minutes.count >= Params.Analysis.usualMin, let low = minutes.min(),
              let high = minutes.max() else { return nil }
        return low ... high
    }

    /// 斷了一陣子回來的那一段（照這一段第一個有紀錄的日子判斷，Insights.cameBack）：
    /// 往前找最後一段同一段有番茄的。不是斷了回來、或找不到，回 nil。
    private static func cameBackTarget(
        _ state: AppState,
        unit: CompareUnit,
        start: String,
        segment: (Int) -> PeriodSum
    ) -> CompareKind? {
        let days = periodDays(unit, start: start)
        guard let firstDay = days.first(where: { Receipt.hasRecord(state.days[$0]) }),
              Insights.cameBack(state, todayKey: firstDay) else { return nil }
        for back in 2 ... Params.Analysis.backLookup {
            let sum = segment(back)
            if sum.beans > 0 {
                return .back(start: shiftPeriod(unit, start: start, by: -back), sum: sum)
            }
        }
        return nil
    }
}
