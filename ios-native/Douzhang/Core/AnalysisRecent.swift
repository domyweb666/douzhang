import Foundation

/// 下半段「最近四週」的小標：從哪天到哪天、收下幾顆、作廢幾顆。
struct RecentSummary: Equatable {
    /// 從這一刻起算（現在往前 recentDays 天）
    var since: Millis
    var fromKey: String
    var todayKey: String
    var beans = 0
    var voids = 0
    /// 第一筆紀錄落在這四週裡：從那天到今天幾天（含頭尾）。這四週之前就在用是 nil
    var usedDays: Int?
    /// 第一筆紀錄在這週（跟第 1 張的「這是第一週」同一個判斷）
    var firstWeek = false
}

/// 一個時段收下幾顆、作廢幾顆。
struct SlotCount: Equatable {
    var beans = 0
    var voids = 0

    var total: Int {
        beans + voids
    }
}

/// 第 3 張「哪個時段比較做得完？」（N2）。slots 依上午、下午、晚上、深夜排。
struct SlotResult: Equatable {
    var slots: [SlotCount]
    /// 這四週第一筆紀錄到今天幾天（含頭尾）
    var spanDays = 0
    /// 算進時段的收下顆數（沒存開始時刻的舊番茄不算）
    var beans = 0
    /// 用滿兩週、收下 20 顆了
    var enough = false
    /// 收下最多、而且明顯比第二多的那段；差不多是 nil
    var top: Int?
    /// 作廢占的比例明顯比較高的那段
    var voidSlot: Int?
    /// 有兩段以上夠比，比了差不多
    var voidEven = false
}

/// 第 4 張「作廢的番茄，停在哪裡？」（N3）。
struct StopResult: Equatable {
    /// 時間軸一格幾分鐘、每一格停了幾顆
    var bin: Int
    var columns: [Int]
    /// 每一顆停在第幾分鐘，照開始的先後
    var minutes: [Int]
    /// 停在前 earlyMinutes 分鐘的
    var early: Int
    /// 只有一顆時，它的原因（沒選是空的）
    var reason = ""
    /// 記一筆與作廢原因的計數、看每一顆的清單
    var tally: JotTally

    var voids: Int {
        minutes.count
    }

    /// 時間軸的全長（分鐘）
    var span: Int {
        bin * columns.count
    }
}

/// 第 5 張的一列：一個標籤、現在的長度、最近怎麼結束的（N4，就是 M2）。
struct LengthRow: Equatable {
    var type: TagType
    var outcome: LengthOutcome

    var enough: Bool {
        outcome.total >= Params.Insight.lengthMin
    }
}

/// 第 5 張第一行要點名的：延長最多的、作廢最多的標籤。
struct LengthLead: Equatable {
    var flowed: LengthRow?
    var voided: LengthRow?
    /// 至少一個標籤夠列
    var any = false
}

/// 分析頁下半段：最近四週，不跟 ‹ › 換段。純函式，只讀不寫。
extension Analysis {
    private static let msPerDay = 24 * Params.msPerHour

    /// 最近四週的格子：一筆放在它開始那天、照當時時區，所以往前多翻幾格（同 Insights.jotTally）。
    static func recentRecords(
        _ state: AppState,
        since: Millis
    ) -> [(key: String, day: DayRecord)] {
        let oldest = DayKeys.shift(Store.dayKey(since), days: -Params.Insight.zoneSlackDays)
        return state.days.filter { $0.key >= oldest }.map { (key: $0.key, day: $0.value) }
    }

    /// 最近四週從哪一刻算起：現在往前 recentDays 天（同 Insights 的長度結果與記一筆）。
    static func windowStart(now: Millis) -> Millis {
        now - Params.Insight.recentDays * msPerDay
    }

    /// 小標。usedDays 照整份資料最早那天：這四週之前就在用的不寫用了幾天。
    static func recent(_ state: AppState, now: Millis) -> RecentSummary {
        let since = windowStart(now: now)
        let todayKey = Store.dayKey(now)
        var summary = RecentSummary(since: since, fromKey: Store.dayKey(since), todayKey: todayKey)
        for (_, day) in recentRecords(state, since: since) {
            summary.beans += day.beans.filter { $0.began >= since }.count
            summary.voids += day.voids.filter { $0.began >= since }.count
        }
        if let first = firstRecordKey(state) {
            if first >= summary.fromKey {
                summary.usedDays = Insights.daysBetween(first, todayKey) + 1
            }
            summary.firstWeek = first >= DayKeys.weekStart(todayKey)
        }
        return summary
    }

    /// 開始時刻在當時時區是幾點：照那筆存的時區，沒存就照手機現在的。
    static func hour(_ time: Millis, zone: String?) -> Int {
        var calendar = Store.localCalendar()
        if let zone, let known = TimeZone(identifier: zone) {
            calendar.timeZone = known
        }
        return calendar.component(.hour, from: Store.date(time))
    }

    /// 幾點落在哪個時段：上午 6–12 是 0、下午 1、晚上 2、深夜 0–6 是 3。
    static func slotIndex(_ hour: Int) -> Int {
        let fromFirst = (hour - Params.Analysis.slotFirstHour + 24) % 24
        return min(fromFirst / Params.Analysis.slotHours, Params.Analysis.slotCount - 1)
    }

    /// 第 3 張：最近四週每個時段收下、作廢幾顆。收下沒存開始時刻的舊番茄不算；作廢沒存的往回推。
    static func slots(_ state: AppState, now: Millis) -> SlotResult {
        let since = windowStart(now: now)
        var slots = Array(repeating: SlotCount(), count: Params.Analysis.slotCount)
        var firstKey: String?
        for (key, day) in recentRecords(state, since: since) {
            let beans = day.beans.filter { $0.began >= since }
            let voids = day.voids.filter { $0.began >= since }
            if !beans.isEmpty || !voids.isEmpty {
                firstKey = min(firstKey ?? key, key)
            }
            for bean in beans {
                guard let start = bean.start else { continue }
                slots[slotIndex(hour(start, zone: bean.zone))].beans += 1
            }
            for entry in voids {
                slots[slotIndex(hour(entry.began, zone: entry.zone))].voids += 1
            }
        }
        var result = SlotResult(slots: slots)
        result.beans = slots.reduce(0) { $0 + $1.beans }
        result.spanDays = firstKey.map { Insights.daysBetween($0, Store.dayKey(now)) + 1 } ?? 0
        result.enough = result.spanDays >= Params.Analysis.slotDays
            && result.beans >= Params.Analysis.slotBeans
        guard result.enough else { return result }
        result.top = leader(slots)
        judgeVoids(&result)
        return result
    }

    /// 收下最多的那段要比第二多的多 slotLead 倍，才算有一段特別多。
    private static func leader(_ slots: [SlotCount]) -> Int? {
        let order = slots.indices.sorted { slots[$0].beans > slots[$1].beans }
        guard let first = order.first, order.count > 1 else { return nil }
        let top = Double(slots[first].beans)
        let second = Double(slots[order[1]].beans)
        return top > second && top >= second * Params.Analysis.slotLead ? first : nil
    }

    /// 夠比的時段（收下加作廢至少 slotVoidMin）有兩段以上，作廢占的比例差 slotVoidGap 以上才點名。
    private static func judgeVoids(_ result: inout SlotResult) {
        let slots = result.slots
        let fair = slots.indices.filter { slots[$0].total >= Params.Analysis.slotVoidMin }
        guard fair.count > 1 else { return }
        let share = { (index: Int) in Double(slots[index].voids) / Double(slots[index].total) }
        guard let most = fair.max(by: { share($0) < share($1) }),
              let least = fair.min(by: { share($0) < share($1) }) else { return }
        if share(most) - share(least) >= Params.Analysis.slotVoidGap {
            result.voidSlot = most
        } else {
            result.voidEven = true
        }
    }
}
