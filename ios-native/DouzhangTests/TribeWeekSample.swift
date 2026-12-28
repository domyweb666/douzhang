@testable import Douzhang
import Foundation

/// 週報測試共用：從 2026 年 11 月 2 日（星期一）那週當第 0 週，照第幾週、星期幾排。
enum WeekSample {
    /// 這台機器自己的時區：時刻是照它造的，時段才對得上
    static let zone = TimeZone.current.identifier

    static func time(_ week: Int, _ weekday: Int, _ hour: Int) -> Millis {
        Moment.local(2026, 11, 2 + week * 7 + weekday, hour)
    }

    static func key(_ week: Int, _ weekday: Int = 0) -> String {
        Store.dayKey(time(week, weekday, 12))
    }

    static func bean(
        _ start: Millis,
        len: Double = 25,
        typeId: String = "t1",
        zone: String? = WeekSample.zone
    ) -> Bean {
        Bean(
            keptAt: start + len * Moment.minute, typeId: typeId, len: len, clue: "",
            notes: [], pings: [], flow: 0, start: start, zone: zone
        )
    }

    static func voided(
        _ start: Millis,
        minute: Int,
        len: Double? = 25,
        typeId: String = "t1"
    ) -> VoidEntry {
        VoidEntry(
            voidedAt: start + Double(minute) * Moment.minute, typeId: typeId, minute: minute,
            reason: "", text: "", start: start, zone: zone, len: len
        )
    }

    /// 那一天收下幾趟（九點起一小時一趟）、作廢幾趟（二十三點，停在第 5 分鐘）。
    static func fill(
        _ state: inout AppState,
        _ week: Int,
        _ weekday: Int,
        kept: Int,
        voided count: Int = 0
    ) {
        let beans = (0 ..< kept).map { bean(time(week, weekday, 9 + $0)) }
        let voids = (0 ..< count).map { index in
            voided(time(week, weekday, 23) + Double(index) * Moment.minute, minute: 5)
        }
        state.days[key(week, weekday)] = DayRecord(beans: beans, voids: voids)
    }

    /// 連續幾週，每週一到週五，每天上午一趟、深夜作廢一趟。
    static func steady(_ weeks: Range<Int>) -> AppState {
        var state = Store.blank()
        for week in weeks {
            for weekday in 0 ..< 5 {
                fill(&state, week, weekday, kept: 1, voided: 1)
            }
        }
        return state
    }

    static func book(
        _ state: AppState,
        today: String,
        tribe: DiaryTribe? = nil,
        isFull: Bool = true
    ) -> WeekBook {
        WeekBook(WeekSource(state: state, tribe: tribe, todayKey: today, isFull: isFull))
    }
}
