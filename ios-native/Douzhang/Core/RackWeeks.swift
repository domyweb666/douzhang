import Foundation

/// 月檢視的一天：那天的番茄與作廢，照開始時刻排。格子上的方塊、色點與當天面板都畫這一份。
struct RackDay: Equatable {
    var key: String
    var items: [TimelineItem]

    /// 收下的有幾顆（作廢不算）
    var beans: Int {
        items.filter { $0.kind == .bean }.count
    }
}

/// 月檢視的一週（週一開頭）。isOpen＝攤成一張卡：這週有番茄就攤開，不管多舊；
/// 沒番茄的週收成一行（多米 12-13 代決）。
struct RackWeek: Equatable, Identifiable {
    /// 這週的週一
    var id: String
    var days: [RackDay]
    var isOpen: Bool
}

/// 今天在畫面上的哪裡（照蒜日子 TodayOnScreen）：月曆是上面、下面，時間軸是前面、後面。
enum TodayPlace: Equatable {
    case shown, earlier, later
}

/// 番茄帳 番茄架月檢視（12-13 照抄蒜日子）：週一路往下排、標題寫哪個月、今天在不在畫面上。
/// 純函式，只讀不寫。
enum RackWeeks {
    private static let monthPrefix = 7

    /// 從第一筆紀錄那週排到今天那週之後 rackWeeksAhead 週。
    /// 還沒有紀錄、或第一筆比這個月 1 號晚，就從這個月 1 號那週開始，整個月都看得到；
    /// 太舊的（壞檔）最多往回 rackWeeksBack 週，不會排出幾萬週。
    static func weeks(_ state: AppState, todayKey: String) -> [RackWeek] {
        guard DayKeys.dateOf(todayKey) != nil else { return [] }
        let todayWeek = DayKeys.weekStart(todayKey)
        let monthFirst = DayKeys.shiftMonth(todayKey, months: 0)
        let oldest = DayKeys.shiftWeek(todayWeek, weeks: -Params.rackWeeksBack)
        let first = max(oldest, min(firstRecord(state) ?? monthFirst, monthFirst))
        let last = DayKeys.shiftWeek(todayWeek, weeks: Params.rackWeeksAhead)
        var weeks: [RackWeek] = []
        var weekStart = DayKeys.weekStart(first)
        while weekStart <= last, weeks.count <= Params.rackWeeksBack + Params.rackWeeksAhead {
            weeks.append(week(state, weekStart: weekStart))
            weekStart = DayKeys.shiftWeek(weekStart, weeks: 1)
        }
        return weeks
    }

    /// 一週七天。有任何一顆收下的番茄就攤開；只有作廢的週照樣收成一行（色點畫空心圈）。
    static func week(_ state: AppState, weekStart: String) -> RackWeek {
        let days = DayKeys.weekDays(weekStart).map { key in
            RackDay(key: key, items: Receipt.timeline(state.days[key]))
        }
        return RackWeek(id: weekStart, days: days, isOpen: days.contains { $0.beans > 0 })
    }

    /// 第一個有紀錄（番茄或作廢）的日子；讀不懂的日期鍵不算。一筆都沒有是 nil。
    static func firstRecord(_ state: AppState) -> String? {
        state.days
            .filter { Receipt.hasRecord($0.value) && DayKeys.dateOf($0.key) != nil }
            .keys
            .min()
    }

    /// 今天在 first 到 last（都含）的前面、裡面還是後面。
    static func place(_ todayKey: String, first: String, last: String) -> TodayPlace {
        if todayKey < first {
            return .earlier
        }
        return todayKey > last ? .later : .shown
    }

    /// 標題寫哪個月：今天在畫面上就是今天那個月；不在時寫畫面上佔最多天的那個月，一樣多取早的。
    /// 回傳那個月在畫面上的第一天（照蒜日子 TodayOnScreen.titleDate）。
    static func titleKey(_ todayKey: String, first: String, last: String) -> String {
        if place(todayKey, first: first, last: last) == .shown {
            return todayKey
        }
        var winner = first
        var winnerDays = 0
        var current = first
        var currentDays = 0
        var key = first
        var steps = 0
        while key <= last, steps < Params.rackTitleDaysMax {
            if key.prefix(monthPrefix) == current.prefix(monthPrefix) {
                currentDays += 1
            } else {
                current = key
                currentDays = 1
            }
            if currentDays > winnerDays {
                winner = current
                winnerDays = currentDays
            }
            let next = DayKeys.shift(key, days: 1)
            // 讀不懂的鍵 shift 會原樣回來：不再往下數
            if next == key {
                break
            }
            key = next
            steps += 1
        }
        return winner
    }

    /// 專注筆記只露第一行（當天面板那一列的第二行）。
    static func firstLine(_ text: String) -> String {
        String(text.split(separator: "\n", omittingEmptySubsequences: true).first ?? "")
    }
}
