import Foundation

/// 12-13 改版 C：設定頁「番茄工作法」改成 iPhone 設定清單（多米選 B 版），三個小圓點（12-13 搬到最上面）的讀屏字。
/// 字照比較稿 `.uiux/2026-12-13-改版比較/工作法-頁面-行事曆.html` 第一區、第二區的 B 版。
extension Words {
    // MARK: 番茄工作法

    /// 三種休息各一列：上面一行名字（照舊的 restModeAuto、restModeSmart、restModeSelf）。
    static func restModeTitle(_ mode: RestMode) -> String {
        switch mode {
        case .auto: restModeAuto
        case .smart: restModeSmart
        case .own: restModeSelf
        }
    }

    /// 名字下面那句白話。
    static func restModeLine(_ mode: RestMode) -> String {
        switch mode {
        case .auto: "每顆休一樣久，幾顆換一次長休息。"
        case .smart: "這顆做越久，休越久。"
        case .own: "休息不倒數，想回來再按開始。"
        }
    }

    /// 這一區最下面那行：照現在的設定講休息怎麼算。數字跟著設定與 Params 走，不寫死。
    static func restFooter(_ settings: AppSettings) -> String {
        switch settings.restMode {
        case .auto:
            settings.restLongEvery > 0
                ? "到點會響。第 \(settings.restLongEvery) 顆做完那次休 \(settings.restLongMinutes) 分，再從頭數。"
                : "到點會響。長休息關著，每顆做完都休短休息。"
        case .smart:
            "做的分鐘除以 \(Int(Params.SmartRest.divisor)) 就是休息，"
                + "最少 \(Params.SmartRest.minMinutes) 分、最多 \(Params.SmartRest.maxMinutes) 分。"
                + "今天每做滿 \(Int(Params.SmartRest.bonusEvery)) 分，"
                + "那次多休 \(Params.SmartRest.bonusMinutes) 分。"
        case .own:
            "休息不倒數，也不會響，所以沒有休息長度要設。"
        }
    }

    // MARK: 最上面的小圓點

    /// 讀屏念的：第 2 頁，共 3 頁（後面再念那頁的名字）。
    static func pageDots(_ number: Int, of total: Int) -> String {
        "第 \(number) 頁，共 \(total) 頁"
    }
}
