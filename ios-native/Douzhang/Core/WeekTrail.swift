import Foundation

/// 收下的一趟或作廢的一筆，只留挑觀察要用的。
struct WeekTrip {
    enum Ending {
        case kept(Bean)
        case voided(minute: Int)
    }

    /// 從第一週的週一數起第幾天
    var day: Int
    var start: Millis
    var typeId: String
    /// 原訂長度；很舊的作廢沒有存
    var len: Double?
    /// 哪個時段開始的；很舊的沒有存開始時刻或時區，是 nil
    var part: DayPart?
    /// 認得出是怎麼結束的（格式 v2 起才有存），跟 Insights.lengthOutcome 同一個認法
    var isLengthKnown: Bool
    var ending: Ending

    var isVoided: Bool {
        if case .voided = ending {
            return true
        }
        return false
    }
}

/// 全部的紀錄照日子排成一條，換算成第幾天、第幾週，之後就不用再碰日期。
/// 哪一天照紀錄本來記的那一格，手機換時區不會挪。
struct WeekTrail {
    private static let daysPerWeek = 7

    /// 第一筆紀錄那週的週一；沒有紀錄是空的
    private(set) var origin = ""
    /// 有收下至少一趟的週，由早到晚
    private(set) var kept: [Int] = []
    /// 斷了一陣子才回來的那幾週
    private(set) var returned: Set<Int> = []
    private var trips: [WeekTrip] = []

    init(_ state: AppState) {
        // 手改壞的日期鍵排不進哪一週，不算
        let keys = state.days
            .filter { Receipt.hasRecord($0.value) && DayKeys.dateOf($0.key) != nil }
            .keys.sorted()
        guard let first = keys.first else { return }
        origin = DayKeys.weekStart(first)
        var marks: [Int] = []
        // 一個時區只做一次日曆：一年幾千筆，每筆都做會慢
        var clocks: [String: Calendar] = [:]
        for key in keys {
            guard let record = state.days[key] else { continue }
            let day = Insights.daysBetween(origin, key)
            let week = day / Self.daysPerWeek
            if !record.beans.isEmpty, kept.last != week {
                kept.append(week)
            }
            if Insights.cameBack(marks[...], today: day) {
                returned.insert(week)
            }
            marks.append(day)
            trips += record.beans.map { Self.trip($0, day: day, clocks: &clocks) }
            trips += record.voids.map { Self.trip($0, day: day, clocks: &clocks) }
        }
    }

    /// 到那一週週日為止的四週。
    func window(until week: Int) -> ArraySlice<WeekTrip> {
        let from = place((week + 1 - Params.Week.window) * Self.daysPerWeek)
        let end = place((week + 1) * Self.daysPerWeek)
        return trips[from ..< end]
    }

    /// 第一筆不早於那一天的在第幾個（trips 照日子排好，對半找）。
    private func place(_ day: Int) -> Int {
        var low = 0
        var high = trips.count
        while low < high {
            let middle = (low + high) / 2
            if trips[middle].day < day {
                low = middle + 1
            } else {
                high = middle
            }
        }
        return low
    }

    private static func trip(
        _ bean: Bean,
        day: Int,
        clocks: inout [String: Calendar]
    ) -> WeekTrip {
        WeekTrip(
            day: day,
            start: bean.start ?? bean.keptAt,
            typeId: bean.typeId,
            len: bean.len,
            part: part(bean.start, zone: bean.zone, clocks: &clocks),
            isLengthKnown: bean.zone != nil,
            ending: .kept(bean)
        )
    }

    private static func trip(
        _ entry: VoidEntry,
        day: Int,
        clocks: inout [String: Calendar]
    ) -> WeekTrip {
        WeekTrip(
            day: day,
            start: entry.start ?? entry.voidedAt,
            typeId: entry.typeId,
            len: entry.len,
            part: part(entry.start, zone: entry.zone, clocks: &clocks),
            isLengthKnown: entry.len != nil,
            ending: .voided(minute: entry.minute)
        )
    }

    /// 照開始那時候的時區。沒存時區的不拿手機現在的來猜：換了時區，以前的句子會跟著變。
    private static func part(
        _ start: Millis?,
        zone: String?,
        clocks: inout [String: Calendar]
    ) -> DayPart? {
        guard let start, let zone else { return nil }
        var calendar = clocks[zone] ?? Store.localCalendar()
        if clocks[zone] == nil {
            guard let place = TimeZone(identifier: zone) else { return nil }
            calendar.timeZone = place
            clocks[zone] = calendar
        }
        return TribeRule.part(hour: calendar.component(.hour, from: Store.date(start)))
    }
}
