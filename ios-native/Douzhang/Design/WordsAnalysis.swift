import Foundation

/// 分析頁重做的字（.analytics/2026-12-13-分析頁重做.md 的句子表，每句前面寫它的編號）。
/// 主詞是這週、這段、番茄，不是她；只並列數字，不寫好壞、不用百分比、計數是 0 的不寫。
/// 這週比上週少的時候只並列兩個數字，不寫「少」（多米 12-13 選 B）。
extension Words {
    // MARK: 第 1 張：這週跟上週比

    /// E-1：period 是「這週」「這個月」或某一段的名字。
    static func compareTitle(_ result: CompareResult, period: String) -> String {
        "\(period)跟\(previousName(result))比起來呢？"
    }

    /// 上一段叫什麼：還沒過完是「上週」「上個月」，翻到以前是「前一週」「前一個月」。
    private static func previousName(_ result: CompareResult) -> String {
        switch (result.unit, result.isOpen) {
        case (.week, true): "上週"
        case (.month, true): "上個月"
        case (.week, false): "前一週"
        case (.month, false): "前一個月"
        }
    }

    /// 還沒過完的比「同一段」，過完了是整段對整段。
    private static func segmentWord(_ result: CompareResult) -> String {
        result.isOpen ? "同一段" : ""
    }

    /// 第 1 張的單位：「週」「個月」。
    private static func unitWord(_ unit: CompareUnit) -> String {
        unit == .week ? "週" : "個月"
    }

    /// 這一段算到哪天：「週四」「12 日」。
    private static func reachWord(_ unit: CompareUnit, _ key: String) -> String {
        unit == .week
            ? "週" + weekdayShort[DayKeys.weekdayIndex(key)]
            : "\(Int(key.suffix(2)) ?? 0) 日"
    }

    /// 「到週四」「到 12 日」：數字前面空一格。
    private static func untilWord(_ unit: CompareUnit, _ key: String) -> String {
        unit == .week ? "到" + reachWord(unit, key) : "到 " + reachWord(unit, key)
    }

    /// 「到週四專注 8 小時 35 分」；過完的那段是「11月30日 那週專注 9 小時」。
    private static func lead(_ result: CompareResult, period: String) -> String {
        let amount = duration(result.current.minutes)
        return result.isOpen
            ? "\(untilWord(result.unit, result.lastKey))專注 \(amount)"
            : "\(period)專注 \(amount)"
    }

    /// E-2：第一行。
    static func compareAnswer(_ result: CompareResult, period: String) -> String {
        let opening = lead(result, period: period)
        let previous = previousName(result) + segmentWord(result)
        switch result.kind {
        case .empty:
            return statsEmpty
        case .first:
            let next = result.unit == .week
                ? "下週一起，這裡會跟上週同一段比。"
                : "下個月起，這裡會跟上個月同一段比。"
            return "這是第一\(unitWord(result.unit))，\(opening)。" + (result.isOpen ? next : "")
        case .noPrevious:
            let which = result.isOpen ? previousName(result) + "這幾天" : previousName(result)
            return "\(which)沒有番茄，這次先不比。\(opening)。"
        case let .back(start, sum):
            let that = result.unit == .week ? "那週" : "那個月"
            return "\(opening)。上一次有番茄的是 \(backName(result.unit, start))，"
                + "\(that)\(segmentWord(result)) \(duration(sum.minutes))。"
        case let .compared(sum):
            let diff = result.current.minutes - sum.minutes
            if abs(diff) < Params.Analysis.sameMinutes {
                return "\(opening)，跟\(previous)差不多。"
            }
            // E-2b：少的時候不寫「少」，並列上一段的數字
            return diff > 0
                ? "\(opening)，比\(previous)多 \(duration(diff))。"
                : "\(opening)，\(previous)是 \(duration(sum.minutes))。"
        }
    }

    /// 斷了回來時比的那一段：「11月2日 那週」「2026年10月」。
    private static func backName(_ unit: CompareUnit, _ start: String) -> String {
        unit == .week ? weekOf(start) : monthTitle(start)
    }

    /// 橫條上面這一段的名字：「這週・到週四」，第一週是「這週・週二到週四」。
    static func compareNowLabel(_ result: CompareResult, period: String) -> String {
        guard result.isOpen else { return period }
        let reach = reachWord(result.unit, result.lastKey)
        let until = untilWord(result.unit, result.lastKey)
        let start = Analysis.periodStart(result.unit, of: result.lastKey)
        if case let .first(since) = result.kind, since > start {
            let from = reachWord(result.unit, since)
            return since == result.lastKey ? "\(period)・\(reach)" : "\(period)・\(from)\(until)"
        }
        return "\(period)・\(until)"
    }

    /// 空心那條的名字：「上週同一段」；斷了回來是「11月2日 那週同一段」。沒有空心那條是 nil。
    static func comparePastLabel(_ result: CompareResult) -> String? {
        switch result.kind {
        case .compared: previousName(result) + segmentWord(result)
        case let .back(start, _): backName(result.unit, start) + segmentWord(result)
        default: nil
        }
    }

    /// E-4：收下、作廢那兩格的大數字。0 寫「沒有」。
    static let factKept = "收下"
    static let factVoided = "作廢"

    static func factCount(_ count: Int) -> String {
        count > 0 ? "\(count) 顆" : "沒有"
    }

    /// E-4：收下那格下面的小字。
    static func factKeptNote(_ result: CompareResult) -> String? {
        switch result.kind {
        case let .compared(sum): "\(previousName(result))\(segmentWord(result)) \(sum.beans) 顆"
        case .noPrevious: "\(previousName(result))\(segmentWord(result))沒有番茄"
        case let .first(since): "\(reachWord(result.unit, since))開始用"
        default: nil
        }
    }

    /// E-4：作廢那格下面的小字。
    static func factVoidNote(_ result: CompareResult) -> String? {
        guard case let .compared(sum) = result.kind else { return nil }
        let head = previousName(result) + segmentWord(result)
        return sum.voids > 0 ? "\(head) \(sum.voids) 顆" : "\(head)沒有"
    }

    /// 橫條後面那段淡色底的小字。
    static let usualTag = "平常"

    /// E-3：平常範圍那行。第一段、斷了回來不寫範圍。
    static func compareNote(_ result: CompareResult) -> String? {
        let unit = unitWord(result.unit)
        switch result.kind {
        case .empty, .back:
            return nil
        case .first:
            return "用滿四\(unit)，這裡會多一段你平常的範圍。"
        case .noPrevious, .compared:
            guard let usual = result.usual else {
                let left = max(1, Params.Analysis.usualMin - result.usualCount)
                return "再用 \(left) \(unit)，這裡會多一段你平常的範圍。"
            }
            return "淡色那段是平常：過去四\(unit)\(segmentWord(result))，你平常 \(usualSpan(usual))。"
        }
    }

    private static func usualSpan(_ usual: ClosedRange<Double>) -> String {
        let low = duration(usual.lowerBound)
        let high = duration(usual.upperBound)
        return low == high ? low : "\(low)到 \(high)"
    }

    // MARK: 第 2 張：時間花在哪

    /// E-5
    static func whereQuestion(_ period: String) -> String {
        "\(period)時間花在哪？"
    }

    /// E-6：最多講前兩名；兩名差不到 10 分鐘寫差不多。tags 由多到少。
    static func whereAnswer(_ tags: [StatsTag]) -> String {
        guard let first = tags.first else { return statsEmpty }
        let one = "\(first.shownName)最多，\(duration(first.minutes))"
        guard tags.count > 1 else { return "都是\(first.shownName)，\(duration(first.minutes))。" }
        let second = tags[1]
        if first.minutes - second.minutes < Params.Analysis.sameMinutes {
            return "\(first.shownName)和\(second.shownName)差不多："
                + "\(duration(first.minutes))、\(duration(second.minutes))。"
        }
        return "\(one)；\(second.shownName) \(duration(second.minutes))。"
    }
}

/// 長條那一列、圓餅那一塊、第一行共用：刪掉的標籤註明（已刪除）；右邊多久與幾顆。
extension StatsTag {
    var shownName: String {
        removed ? Words.removedName(type.name) : type.name
    }

    var amount: String {
        Words.tagAmount(minutes, beans: beans)
    }
}
