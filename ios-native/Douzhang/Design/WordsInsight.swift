import Foundation

/// 分析相關的字。照 .analytics/07-圖表與文案.md 的字串表，每句前面寫它的編號。
/// 只給計數與範圍：不寫多了少了、不用百分比、計數是 0 的項目不寫出來。
/// 分析頁 12-13 重做的字在 WordsAnalysis.swift、WordsAnalysisRecent.swift。
extension Words {
    /// 作廢原因第二個以前叫「訊息」，現在叫「有人找」。舊資料不改，讀的時候當同一種。
    static let legacyPingReason = "訊息"
    /// 句子裡的簡稱；按鈕上的全名是 noteThought「冒出念頭」
    static let thoughtShort = "念頭"
    static let thisMonth = "這個月"

    /// 存著的作廢原因 → 畫面上的名字。
    static func voidReason(_ stored: String) -> String {
        stored == legacyPingReason ? notePing : stored
    }

    /// G-2：鈴響頁第二行。兩個數字一樣就只寫一個。
    static func usual(_ range: ClosedRange<Int>) -> String {
        range.lowerBound == range.upperBound
            ? "你平常 \(range.lowerBound) 顆"
            : "你平常 \(range.lowerBound) 到 \(range.upperBound) 顆"
    }

    /// O-2 到 O-5：作廢答完回待機那一行。
    static func voidedThisWeek(_ nth: Int, reason: String) -> String {
        let shown = voidReason(reason)
        return shown == voidReasons.last
            ? "這週第 \(nth) 顆選「\(shown)」作廢。"
            : "這週第 \(nth) 顆因為\(shown)作廢。"
    }

    /// 記一筆的種類在句子裡怎麼叫。
    static func jotName(_ kind: JotKind) -> String {
        kind == .notes ? thoughtShort : notePing
    }

    /// J-2、J-3：沒寫字的那幾筆合成一行。
    static func jotTimes(_ kind: JotKind, _ times: Int) -> String {
        "\(jotName(kind)) \(times) 次"
    }

    /// 有寫字的一筆。
    static func jotLine(_ kind: JotKind, _ text: String) -> String {
        "\(jotName(kind))：\(text)"
    }

    /// 一顆記的東西列成幾行：有寫字的一筆一行，沒寫字的那幾筆合成最後一行。
    static func jotLines(_ kind: JotKind, _ all: [String]) -> [String] {
        let written = all.filter { !$0.isEmpty }
        let blank = all.count - written.count
        let lines = written.map { jotLine(kind, $0) }
        return blank > 0 ? lines + [jotTimes(kind, blank)] : lines
    }

    /// D-2：每個標籤一列右邊的字。
    static func tagAmount(_ minutes: Double, beans: Int) -> String {
        "\(duration(minutes))・\(beans) 顆"
    }

    /// D-9：清單上每一顆的標題。
    static func jotItemTitle(dayKey: String, start: Millis, name: String) -> String {
        "\(weekday(dayKey)) \(TimeText.hhmm(start))・\(name)"
    }
}
