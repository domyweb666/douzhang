import Foundation

/// 匯出表格與寫進行事曆的字（12-28）：設定頁那兩列、表格的欄名。
extension Words {
    // MARK: 匯出表格

    static let tableRow = "匯出表格"
    /// 第一列的欄名，順序就是 TableRule 每一列的順序
    static let tableHeads = [
        "日期", "開始", "結束", "分鐘", "標籤", "在做什麼", "筆記",
        "收下或作廢", "作廢原因", noteThought, notePing,
    ]
    static let tableKept = "收下"
    static let tableVoided = "作廢"
    /// 記一筆只點了種類、沒寫字的那一筆
    static let tableJotBlank = "沒寫字"
    static let tableJotJoin = "；"

    static func tableFile(_ day: String) -> String {
        "\(appName)紀錄-\(day).csv"
    }

    // MARK: 寫進行事曆

    static let calendarRow = "寫進行事曆"
    static let calendarNote = "只寫打開之後收下的。之後在 app 裡刪掉，行事曆不會跟著刪。"

    static func calendarLine(_ problem: CalendarProblem) -> String {
        switch problem {
        case .noAccess: "沒有行事曆的權限，現在寫不進去。點這裡去設定打開。"
        case .failed: "上一趟沒寫進行事曆。點這裡去設定看看權限。"
        }
    }
}
