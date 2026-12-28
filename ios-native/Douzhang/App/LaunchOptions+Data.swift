import Foundation

/// 設定「資料」區與付費頁的截圖走查（"settings-data"、"full" 開頭的頁名）。
/// 只有畫面照那樣畫：買了沒照舊問 Apple，畫成買了的也用不了那些功能。正式 build 一律讀不到。
extension LaunchOptions {
    private static var dataShot: String? {
        let page = value("DOUZHANG_PAGE")
        return page.hasPrefix("settings-data") ? page : nil
    }

    /// 設定頁一打開就捲到「資料」那區。只捲畫面，不碰資料與買了沒
    static var opensData: Bool {
        dataShot != nil
    }

    /// "…-rows"：捲到完整版那兩列（最大字級時從區名開始看不到它們）
    static var opensDataRows: Bool {
        dataShot?.hasSuffix("-rows") == true
    }

    /// "settings-data-owned"、"settings-data-denied"：「資料」區畫成買了的樣子
    static var drawsOwned: Bool {
        dataShot?.contains("-owned") == true || drawsCalendarProblem
    }

    /// "settings-data-denied"：行事曆開著、權限被關掉的樣子
    static var drawsCalendarProblem: Bool {
        dataShot?.contains("-denied") == true
    }

    /// 打開就停在付費頁。只開畫面，不碰買了沒
    static var opensFull: Bool {
        value("DOUZHANG_PAGE") == "full" || opensFullEnd
    }

    /// "full-end"：付費頁的清單捲到最下面
    static var opensFullEnd: Bool {
        value("DOUZHANG_PAGE") == "full-end"
    }
}
