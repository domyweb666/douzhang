import Foundation

/// 番茄工作法頁最上面那張示意圖的字（12-15，比較稿 B 番茄串）。
extension Words {
    /// 卡片裡最上面那行灰字：這張圖在畫什麼
    static func rhythmSampleHead(_ settings: AppSettings) -> String {
        switch settings.restMode {
        case .auto:
            settings.restLongEvery > 0
                ? "\(settings.restLongEvery) 顆番茄走一輪"
                : "每顆做完都休短休息"
        case .smart:
            "做越久，休越久"
        case .own:
            "休多久自己決定"
        }
    }

    /// 卡片右下那行灰字（蒜日子月曆樣式頁的「範例行程」）
    static func rhythmSampleCaption(_ mode: RestMode, len: Double) -> String {
        mode == .smart ? "範例：長短不一的三顆" : "範例：一顆 \(Int(len)) 分"
    }

    /// 休息膠囊上的字；排不下換小一號那排時只寫數字
    static func rhythmSampleRest(_ minutes: Int, long: Bool, compact: Bool) -> String {
        if compact {
            return "\(minutes)"
        }
        return long ? "長休 \(minutes)" : "休 \(minutes)"
    }

    /// 不計時的膠囊：播放圖示後面的字
    static let rhythmSampleOpen = "按開始"

    /// 整張圖給讀屏念的一句
    static func rhythmSampleA11y(_ steps: [RhythmStep]) -> String {
        let parts = steps.map { step in
            let did = "做 \(Int(step.focus)) 分"
            switch step.after {
            case let .rest(minutes, long):
                return "\(did)\(long ? "長休息" : "休") \(minutes) 分"
            case .open:
                return "\(did)，休息不倒數，按開始才接下一顆"
            case .end:
                return did
            }
        }
        return "示意圖：" + parts.joined(separator: "，")
    }
}
