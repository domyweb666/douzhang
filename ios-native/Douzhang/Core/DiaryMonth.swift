import Foundation

/// 「整個月」的一格：那天疊哪幾塊、有沒有蓋好東西。
struct DiaryMonthCell: Equatable, Identifiable {
    /// 日期鍵
    var key: String
    /// 疊起來的色塊，一趟一塊，裡面是那一趟的標籤編號；早的在前（疊在最下面）
    var blocks: [String]
    /// 疊不下的還有幾趟；都疊得下是 0（畫面就不寫）
    var more: Int
    /// 有作廢、一趟都沒收下：畫一塊空心的
    var isHollow: Bool
    /// 那天最後蓋好的那一棟。物資做的東西沒有自己那條線的圖，不算
    var mark: TribeRaise?
    /// 那天繩上有沒有事：有才點得回去
    var hasKnots: Bool
    var isToday: Bool
    /// 為了湊滿一週補進來的別月日子
    var isOutside: Bool

    var id: String {
        key
    }

    /// 那天一共收下幾趟
    var trips: Int {
        blocks.count + more
    }
}

/// 「這個月」那一段的事實。只數做了的，不跟上個月比。換到幾份不在這裡算：那個算法住在畫面那一層。
struct DiaryMonthSum: Equatable {
    /// 專注幾分鐘（含延長）、收下幾趟：跟倉庫切到月是同一份 Stats
    var minutes: Double
    var trips: Int
    /// 作廢幾筆：一趟都沒收下時才拿來寫「沒有收下的」
    var voids: Int
    /// 這個月繩上有沒有任何一件事
    var hasKnots: Bool
    /// 蓋好的每一樣，早的在前
    var built: [TribeRaise]
    /// 樹上學會幾樣、拿到幾張貼紙
    var learned: Int
    var stickers: Int
    /// 這個月有收下的標籤，時間多的在前
    var tags: [TagType]
}

/// 日記「整個月」（GG5）：一個月的格子與下面那一段。純函式，只讀不寫，都從排好的繩（DiaryRope.days）數。
enum DiaryMonth {
    /// 這個月的格子，一列一週（週一到週日），前後補滿別月的日子。month 給那個月的哪一天都可以。
    static func weeks(_ days: [DiaryDay], month: String, todayKey: String) -> [[DiaryMonthCell]] {
        let first = DayKeys.shiftMonth(month, months: 0)
        let next = DayKeys.shiftMonth(month, months: 1)
        let known = Dictionary(days.map { ($0.key, $0) }) { kept, _ in kept }
        var rows: [[DiaryMonthCell]] = []
        var monday = DayKeys.weekStart(first)
        while monday < next {
            rows.append(DayKeys.weekDays(monday).map { key in
                var cell = face(known[key], key: key)
                cell.isToday = key == todayKey
                cell.isOutside = key < first || key >= next
                return cell
            })
            monday = DayKeys.shiftWeek(monday, weeks: 1)
        }
        return rows
    }

    /// 這個月（1 號到月底，不含補進來的日子）做了什麼、部落長了什麼。
    static func sum(_ state: AppState, days: [DiaryDay], month: String) -> DiaryMonthSum {
        let keys = Stats.rangeDays(.month, selected: month)
        let result = Stats.stats(state, keys: keys)
        let inside = Set(keys)
        // 繩是新的那天在上，倒過來才是早的在前
        let shown = days.reversed().filter { inside.contains($0.key) }
        let knots = shown.flatMap(\.knots)
        var found = DiaryMonthSum(
            minutes: result.minutes,
            trips: result.beans,
            voids: shown.reduce(0) { $0 + $1.voids },
            hasKnots: !knots.isEmpty,
            built: [],
            learned: 0,
            stickers: 0,
            tags: result.tags.map(\.type)
        )
        for knot in knots {
            switch knot {
            case let .built(raise): found.built.append(raise)
            case .learned: found.learned += 1
            case let .sticker(names, _): found.stickers += names.count
            case .trip, .voided, .era, .started: break
            }
        }
        return found
    }

    private static func face(_ day: DiaryDay?, key: String) -> DiaryMonthCell {
        let knots = day?.knots ?? []
        let trips = knots.compactMap { knot -> String? in
            guard case let .trip(bean) = knot else { return nil }
            return bean.typeId
        }
        let houses = knots.compactMap { knot -> TribeRaise? in
            guard case let .built(raise) = knot, raise.craft == nil else { return nil }
            return raise
        }
        return DiaryMonthCell(
            key: key,
            blocks: Array(trips.prefix(DiaryWeek.most)),
            more: max(0, trips.count - DiaryWeek.most),
            isHollow: day?.isVoidOnly ?? false,
            mark: houses.last,
            hasKnots: !knots.isEmpty,
            isToday: false,
            isOutside: false
        )
    }
}
