import Foundation

/// 週報算好的那一本：紀錄、部落、日子、買了沒有變才整本重來，翻過的那幾張留在記憶體，不存檔。
/// 畫面自己重畫、來回翻都不重算。
@MainActor
final class WeekDesk {
    private var source: WeekSource?
    private(set) var book = WeekBook(
        WeekSource(state: Store.blank(), tribe: nil, todayKey: "", isFull: false)
    )
    private var pages: [String: WeekReport] = [:]

    func refreshed(_ next: WeekSource) -> WeekDesk {
        if next != source {
            source = next
            book = WeekBook(next)
            pages = [:]
        }
        return self
    }

    func page(_ weekKey: String) -> WeekReport? {
        if let kept = pages[weekKey] {
            return kept
        }
        let made = book.report(weekKey)
        pages[weekKey] = made
        return made
    }
}
