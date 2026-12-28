import Foundation

/// 部落那週長了什麼的一條。句子由畫面拿（日記的繩上同一句）。
enum WeekDeed: Equatable {
    case built(TribeRaise)
    case learned(TreeKey)
    /// 貼紙的編號
    case sticker(String)
}

/// 每個月第一張多的那一段「上個月」。換到幾份不在這裡算：那個算法住在畫面那一層（PixelRackGot）。
struct WeekMonth: Equatable {
    /// 那個月 1 號的日期鍵
    var key: String
    var sum: DiaryMonthSum
    var grid: [[DiaryMonthCell]]
}

/// 完整版才有的那幾段。
struct WeekExtra: Equatable {
    var note: WeekNote
    /// 最多 Params.Week.deedsMost 條；moreDeeds 是還有幾樣沒列
    var deeds: [WeekDeed]
    var moreDeeds: Int
    var month: WeekMonth?
}

/// 一張週報。
struct WeekReport: Equatable {
    /// 那週週一的日期鍵
    var weekKey: String
    /// 段 1：神諭那幾句，所有人都有
    var facts: TribeOracle
    /// 沒買是 nil：後面幾段連算都不算，畫面拿不到
    var extra: WeekExtra?
}

/// 週報算一次要的東西。變了才整本重來。
struct WeekSource: Equatable {
    var state: AppState
    /// 部落關掉是 nil：跟部落有關的段都不會有
    var tribe: DiaryTribe?
    var todayKey: String
    var isFull: Bool
}

/// 整本週報：有哪幾週、每週的觀察、哪幾張要多一段上個月。
/// 純函式算好放著，翻到哪一週才組那一張（report）。
struct WeekBook {
    /// 有收下至少一趟的週，新的在前；還沒過完的這週不算。沒買的只有上週那一張
    private(set) var weeks: [String] = []
    private var state = Store.blank()
    private var days: [DiaryDay] = []
    private var notes: [String: WeekNote] = [:]
    /// 每個月第一張 → 上個月 1 號的日期鍵
    private var months: [String: String] = [:]
    private var isFull = false

    init(_ source: WeekSource) {
        state = source.state
        let thisWeek = DayKeys.weekStart(source.todayKey)
        let keys = source.state.days
            .filter { !$0.value.beans.isEmpty && DayKeys.dateOf($0.key) != nil }
            .keys
        let found = Set(keys.map { DayKeys.weekStart($0) }).filter { $0 < thisWeek }
        guard source.isFull else {
            let last = DayKeys.shiftWeek(thisWeek, weeks: -1)
            weeks = found.contains(last) ? [last] : []
            return
        }
        weeks = found.sorted(by: >)
        notes = WeekNotes.all(source.state)
        days = DiaryRope.days(source.state, tribe: source.tribe)
        months = Self.firsts(weeks, active: Set(keys.map { DayKeys.shiftMonth($0, months: 0) }))
        isFull = true
    }

    func report(_ weekKey: String) -> WeekReport? {
        guard weeks.contains(weekKey),
              let facts = Tribe.oracle(state, weekKey: weekKey) else { return nil }
        guard isFull else { return WeekReport(weekKey: weekKey, facts: facts) }
        let deeds = deeds(weekKey)
        let extra = WeekExtra(
            note: notes[weekKey] ?? .quiet,
            deeds: Array(deeds.prefix(Params.Week.deedsMost)),
            moreDeeds: max(0, deeds.count - Params.Week.deedsMost),
            month: months[weekKey].map { month($0) }
        )
        return WeekReport(weekKey: weekKey, facts: facts, extra: extra)
    }

    /// 週報是那週過完的隔天（週一）出的，照那一天算哪個月：每個月第一張講上個月。
    /// 上個月一趟都沒有就沒有這一段。
    private static func firsts(_ weeks: [String], active: Set<String>) -> [String: String] {
        var found: [String: String] = [:]
        var before = ""
        for week in weeks.reversed() {
            let issued = DayKeys.shiftWeek(week, weeks: 1)
            let month = DayKeys.shiftMonth(issued, months: 0)
            let last = DayKeys.shiftMonth(issued, months: -1)
            if month != before, active.contains(last) {
                found[week] = last
            }
            before = month
        }
        return found
    }

    /// 那週蓋好的、學會的、拿到的貼紙，各自早的在前。
    private func deeds(_ weekKey: String) -> [WeekDeed] {
        let inside = Set(DayKeys.weekDays(weekKey))
        // 繩是新的那天在上，倒過來才是早的在前
        let knots = days.reversed().filter { inside.contains($0.key) }.flatMap(\.knots)
        var built: [WeekDeed] = []
        var learned: [WeekDeed] = []
        var stickers: [WeekDeed] = []
        for knot in knots {
            switch knot {
            case let .built(raise): built.append(.built(raise))
            case let .learned(key, _): learned.append(.learned(key))
            case let .sticker(names, _): stickers += names.map { WeekDeed.sticker($0) }
            case .trip, .voided, .era, .started: break
            }
        }
        return built + learned + stickers
    }

    /// 那個月的事實與色塊月曆，跟日記「整個月」同一份算法。
    /// 週報上的月曆只看不點，也沒有哪一天是今天。
    private func month(_ key: String) -> WeekMonth {
        let grid = DiaryMonth.weeks(days, month: key, todayKey: "").map { row in
            row.map { cell in
                var still = cell
                still.hasKnots = false
                return still
            }
        }
        return WeekMonth(key: key, sum: DiaryMonth.sum(state, days: days, month: key), grid: grid)
    }
}
