import Foundation

/// 週報月報的數字（.analytics/05-指標字典.md 的 M2、M14、M15）。都是 ⚪ 起點，量過再調。
extension Params {
    enum Week {
        /// 觀察看幾週（含那一週）：四週就是指標字典寫的 28 天
        static let window = 4
        /// 同一則隔幾週才能再出現：剛好跟上一次看的那 28 天不重疊
        static let restWeeks = 4
        /// 哪個時段做得完：一段至少幾趟、頭尾至少跨幾天、收下占的比例至少差幾個十分之一
        static let partTrips = 10
        static let partDays = 14
        static let partGapTenths = 3
        /// 作廢停在哪：至少幾趟；一趟切成幾段
        static let voidTrips = 5
        static let voidParts = 3
        /// 部落那週最多列幾條，多的寫「還有 N 樣」
        static let deedsMost = 3
    }
}
