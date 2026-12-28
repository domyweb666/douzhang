import Foundation

/// 要寫進系統行事曆的一趟。
struct CalendarEntry: Equatable {
    var id: String
    var title: String
    var start: Millis
    var end: Millis
    var zone: String?
}

enum CalendarAccess {
    /// 還沒問過
    case undetermined
    case granted, denied
}

/// 寫不進去的兩種（Words.calendarLine）。
enum CalendarProblem {
    case noAccess, failed
}

/// 收下的這一趟怎麼辦。
enum CalendarMove {
    case skip
    /// 還不知道買了沒：先拿著，問到買了再寫
    case hold
    case write
}

/// 寫哪一趟、寫什麼。純函式，不碰系統行事曆。
enum CalendarRule {
    /// 剛收下的那一趟。沒有真的收下（作廢、沒在計時）是 nil。
    /// 起訖跟日記的時間格同一個算法，兩邊看到的才一樣。
    static func entry(_ run: FocusRun, in state: AppState) -> CalendarEntry? {
        let kept = state.days[Machine.dayKey(of: run)]?.beans ?? []
        let mine = kept.last { $0.id == run.id && $0.start == run.startedAt }
        guard let bean = mine else { return nil }
        let span = Receipt.span(bean)
        let tag = Machine.typeOf(state, bean.typeId).name
        return CalendarEntry(
            // 很舊的那種沒有編號：照開始時刻算一個，寫法一樣
            id: bean.id.isEmpty ? Store.recordId(run.startedAt) : bean.id,
            title: bean.doing.isEmpty ? tag : bean.doing,
            start: span.start,
            end: span.end,
            zone: bean.zone
        )
    }

    static func move(
        _ id: String,
        isOn: Bool,
        status: FullStatus,
        written: [String]
    ) -> CalendarMove {
        guard isOn, !written.contains(id) else { return .skip }
        if FullRule.allows(.calendar, status: status) {
            return .write
        }
        return status == .unknown ? .hold : .skip
    }
}
