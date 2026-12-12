import Foundation

/// 分析頁下半段「最近四週」的字（.analytics/2026-12-13-分析頁重做.md 的 E-7 到 E-19）。
/// 第 3 張只寫「收下最多」「作廢比較多」，不寫「最有生產力」；都接具體數字。
extension Words {
    // MARK: 小標

    /// E-7
    static let recentTitle = "最近四週"
    static let recentNothing = "這四週沒有番茄。"

    /// E-7：「11月13日到12月10日・收下 60 顆、作廢 13 顆」；剛開始用是「用了 3 天・…」。
    static func recentLine(_ summary: RecentSummary) -> String {
        let head = summary.usedDays.map { "用了 \($0) 天" }
            ?? "\(monthDay(summary.fromKey))到\(monthDay(summary.todayKey))"
        let counts = countList([("收下", summary.beans), ("作廢", summary.voids)], unit: " 顆")
        return counts.isEmpty ? head : "\(head)・\(counts)"
    }

    /// 「名字 幾」用頓號接起來；幾是 0 的不寫。unit 接在數字後面。
    private static func countList(_ parts: [(String, Int)], unit: String = "") -> String {
        parts.filter { $0.1 > 0 }.map { "\($0.0) \($0.1)\(unit)" }.joined(separator: "、")
    }

    // MARK: 第 3 張：時段

    /// E-8
    static let slotTitle = "哪個時段比較做得完？"
    static let slotNames = ["上午", "下午", "晚上", "深夜"]
    static let slotHours = ["6–12 點", "12–18 點", "18–24 點", "0–6 點"]
    static let legendKept = "收下"
    static let legendVoided = "作廢"

    /// 每個時段右邊：「26 顆・作廢 2」，都沒有寫「沒有番茄」。
    static func slotAmount(_ slot: SlotCount) -> String {
        switch (slot.beans > 0, slot.voids > 0) {
        case (true, true): "\(slot.beans) 顆・作廢 \(slot.voids)"
        case (true, false): "\(slot.beans) 顆"
        case (false, true): "作廢 \(slot.voids)"
        case (false, false): "沒有番茄"
        }
    }

    /// E-9、E-9b：第一行。不到門檻講還要多久，計數照畫。
    static func slotAnswer(_ result: SlotResult) -> String {
        guard result.enough else {
            let have = result.beans > 0 ? "、收下 \(result.beans) 顆" : ""
            return "用滿兩週、收下 \(Params.Analysis.slotBeans) 顆以後，這裡會說哪個時段比較做得完。"
                + "現在用了 \(result.spanDays) 天\(have)。"
        }
        let most = result.top.map { "\(slotNames[$0])收下最多，\(result.slots[$0].beans) 顆。" }
            ?? "各時段收下的差不多。"
        if let index = result.voidSlot {
            let slot = result.slots[index]
            return most + "\(slotNames[index])開始的番茄作廢比較多：\(slot.total) 顆裡 \(slot.voids) 顆。"
        }
        return most + (result.voidEven ? "各時段作廢的差不多。" : "")
    }

    // MARK: 第 4 張：作廢停在哪裡

    /// E-10
    static let stopTitle = "作廢的番茄，停在哪裡？"
    /// 時間軸前段那塊淡色底的字
    static let earlyTag = "前 \(Params.Analysis.earlyMinutes) 分鐘"
    /// E-19
    static let seeEach = "看每一顆 ›"
    static let seeEachA11y = "看每一顆"
    /// 看每一顆那張半頁的標題
    static let eachTitle = "最近四週的每一顆"
    private static let noReason = "沒選"

    /// 時間軸下面的刻度：「0」「10 分」「50 分」。
    static func axisMinutes(_ minutes: Int) -> String {
        minutes == 0 ? "0" : "\(minutes) 分"
    }

    /// 一格疊不下的那幾顆。
    static func moreDots(_ count: Int) -> String {
        "+\(count)"
    }

    /// E-11、E-14：第一行。fresh＝剛開始用（四週還沒滿），寫「這幾天」。
    static func stopAnswer(_ result: StopResult, fresh: Bool, firstWeek: Bool) -> String {
        let span = fresh ? "這幾天" : "這四週"
        guard result.voids > 0 else {
            return result.tally.jots > 0 ? "\(span)沒有作廢。" : "\(span)沒有作廢，也沒有記一筆。"
        }
        let early = Params.Analysis.earlyMinutes
        if result.voids >= Params.Analysis.stopMin {
            return result.early > 0
                ? "\(result.voids) 顆裡 \(result.early) 顆停在前 \(early) 分鐘。"
                : "\(result.voids) 顆都停在第 \(early) 分鐘以後。"
        }
        guard firstWeek, result.voids <= Params.Analysis.stopListMax else {
            return "作廢 \(result.voids) 顆。"
        }
        let each = result.minutes.map { String($0) }.joined(separator: "、")
        let why = result.reason.isEmpty ? "" : "・\(voidReason(result.reason))"
        return "作廢 \(result.voids) 顆，停在第 \(each) 分鐘\(why)。"
    }

    /// E-12：原因。有選原因的不到門檻就不寫這行；沒選的照實寫。
    static func stopReasons(_ tally: JotTally) -> String? {
        guard tally.reasoned >= Params.Insight.splitMin else { return nil }
        let parts = tally.reasons.map { ($0.reason, $0.count) } + [(noReason, tally.unfilled)]
        return "原因：\(countList(parts))。"
    }

    /// E-13：記一筆。一筆都沒有不寫；不到門檻不分種類。
    static func stopJots(_ tally: JotTally) -> String? {
        guard tally.jots > 0 else { return nil }
        let head = "計時中記了 \(tally.jots) 筆"
        guard tally.jots >= Params.Insight.splitMin else { return head + "。" }
        return head + "：" + countList([(thoughtShort, tally.notes), (notePing, tally.pings)]) + "。"
    }

    // MARK: 第 5 張：每個標籤的長度

    /// E-15
    static let lengthTitle = "每個標籤現在的長度，撐得住嗎？"
    /// 四種結束，圖例與計數同一組名字
    static let outcomeBell = "響了就收"
    static let outcomeFlow = "延長"
    static let outcomeEarly = "提早做完"
    static let outcomeVoid = "作廢"
    /// 這四週的番茄都是刪掉的標籤，沒有可以改長度的
    static let lengthNone = "這四週沒有現在這幾個標籤的番茄。"
    /// E-18
    static let editLength = "改長度"

    static func editLengthA11y(_ name: String) -> String {
        "改\(name)的長度"
    }

    /// E-15b：延長最多的、作廢最多的各至少 3 次才講；兩個都沒有寫多半響了就收。沒有標籤夠列不寫。
    static func lengthLeadLine(_ lead: LengthLead) -> String? {
        guard lead.any else { return nil }
        var parts: [String] = []
        if let row = lead.flowed {
            parts.append("\(row.type.name)延長了 \(row.outcome.flowed) 次")
        }
        if let row = lead.voided {
            let outcome = row.outcome
            parts.append("\(row.type.name) \(outcome.total) 顆裡作廢 \(outcome.voidMinutes.count) 顆")
        }
        return parts.isEmpty ? "各標籤多半響了就收。" : parts.joined(separator: "；") + "。"
    }

    /// E-16、E-17：「32 顆：響了就收 21、延長 6、提早做完 1、作廢 4。作廢的停在第 6 到 18 分鐘。」
    static func lengthCounts(_ outcome: LengthOutcome) -> String {
        let parts = [
            (outcomeBell, outcome.onBell),
            (outcomeFlow, outcome.flowed),
            (outcomeEarly, outcome.doneEarly),
            (outcomeVoid, outcome.voidMinutes.count),
        ]
        return "\(outcome.total) 顆：\(countList(parts))。" + voidStops(outcome.voidMinutes)
    }

    /// E-17：作廢的停在第幾分鐘。少的一個個列，多了寫範圍。
    private static func voidStops(_ minutes: [Int]) -> String {
        guard let first = minutes.first, let last = minutes.last else { return "" }
        if minutes.count <= Params.Insight.lengthListMax {
            let each = minutes.map { String($0) }.joined(separator: "、")
            return "作廢的停在第 \(each) 分鐘。"
        }
        return first == last ? "作廢的停在第 \(first) 分鐘。" : "作廢的停在第 \(first) 到 \(last) 分鐘。"
    }

    /// E-16 不到門檻：「現在 50 分，再 1 顆，這裡會列出它們怎麼結束的。」
    static func lengthWait(_ type: TagType, outcome: LengthOutcome) -> String {
        let left = Params.Insight.lengthMin - outcome.total
        return "現在 \(typeLen(type.len))，再 \(left) 顆，這裡會列出它們怎麼結束的。"
    }
}
