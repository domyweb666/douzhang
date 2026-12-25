import Foundation

/// 日記「這一週」的一格：那天收下幾趟、疊哪幾塊。作廢不算、不畫。
struct DiaryWeekCell: Equatable, Identifiable {
    /// 日期鍵
    var key: String
    /// 星期幾：週一是 0、週日是 6
    var weekday: Int
    /// 疊起來的色塊，一趟一塊，裡面是那一趟的標籤編號；照收下時刻，早的在前（疊在最下面）
    var blocks: [String]
    /// 疊不下的還有幾趟；都疊得下是 0（畫面就不寫）
    var more: Int
    var isToday: Bool

    var id: String {
        key
    }

    /// 那天一共收下幾趟
    var trips: Int {
        blocks.count + more
    }
}

/// 繩上最新的一趟在哪：哪一天、那天的第幾條、是哪一趟。
struct DiaryLatest: Equatable {
    var dayKey: String
    /// DiaryDay.knots 裡的位置
    var index: Int
    var bean: Bean
}

/// 日記畫面要的兩個小算法（GG4）：這一週七格各疊幾塊、最新的一趟是哪一條。
/// 純函式，只讀不寫；畫面只管畫。
enum DiaryWeek {
    /// 一格最多疊幾塊，再多的寫成「+3」（規格代決 10，跟整個月的格子同一個數）
    static let most = 5

    /// 今天所在那一週（週一到週日）的七格。沒有紀錄的日子照樣有一格，只是不疊東西。
    static func cells(_ state: AppState, todayKey: String, most: Int = most) -> [DiaryWeekCell] {
        let room = max(0, most)
        return DayKeys.weekDays(DayKeys.weekStart(todayKey)).map { key -> DiaryWeekCell in
            let beans = (state.days[key]?.beans ?? []).stableSorted { $0.keptAt }
            return DiaryWeekCell(
                key: key,
                weekday: DayKeys.weekdayIndex(key),
                blocks: beans.prefix(room).map(\.typeId),
                more: max(0, beans.count - room),
                isToday: key == todayKey
            )
        }
    }

    /// 這一週疊得最高的那一格有幾塊：七格留一樣高，日期才會排成一列。
    static func tallest(_ cells: [DiaryWeekCell]) -> Int {
        cells.map(\.blocks.count).max() ?? 0
    }

    /// 整條繩上最新的一趟：由上往下第一個有收下的那天、它最下面那一趟。
    /// days 是 DiaryRope.days 排好的（新的那天在上、同一天早的在上）。一趟都沒有回 nil。
    static func latest(_ days: [DiaryDay]) -> DiaryLatest? {
        for day in days {
            let found = day.knots.indices.reversed().compactMap { index -> DiaryLatest? in
                guard case let .trip(bean) = day.knots[index] else { return nil }
                return DiaryLatest(dayKey: day.key, index: index, bean: bean)
            }
            if let last = found.first {
                return last
            }
        }
        return nil
    }
}
