import Foundation

/// 番茄架行事曆（12-13 照抄蒜日子）的數字：月檢視排幾週、一格放幾顆、時間軸一打開捲到哪。
extension Params {
    /// 月檢視排到今天那週之後幾週：下面要有一整個畫面高的週，今天那週才捲得到最上面
    /// （收成一行的週一週約 52 點；8 週不夠，走查截圖 12-13 停在最底、今天那週掉到中間）
    static let rackWeeksAhead = 20
    /// 最多往回排幾週（約十年）：壞檔裡很舊的日期不會排出幾萬週
    static let rackWeeksBack = 520
    /// 標題數畫面上哪個月天數最多，最多數幾天（畫面上頂多幾週）
    static let rackTitleDaysMax = 400
    /// 攤開的週一格最多幾個方塊（照蒜日子 DayColumn.maxChips），再多寫「還有 N 顆」
    static let rackChipsMax = 5
    /// 收成一行的週一格最多幾個色點（照蒜日子 CollapsedWeek）
    static let rackDotsMax = 4
    /// 時間軸畫面上沒有今天、也沒有番茄時，一打開捲到早上幾點（照蒜日子）
    static let rackStartHour = 7
    /// 看得到今天時，最多從現在往回幾個鐘頭開始看：再多，小手機上現在那條線會掉到畫面外
    static let rackLookBackHours = 7
    static let hoursPerDay = 24
    /// 剛進月曆時等多久再捲一次到今天那週、清掉與放回之間隔多久（毫秒，照蒜日子 settleFirstScroll）：
    /// 上面那些收成一行的週高度還沒量好就捲，會差半列
    static let rackSettleMs = 150
    static let rackSettleGapMs = 50
}
