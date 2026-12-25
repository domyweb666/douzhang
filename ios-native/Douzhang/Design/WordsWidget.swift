import Foundation

/// 桌面與鎖定畫面小工具上的字。擴充不編 Words：這些字由 app 抄進那一包（Core/WidgetPlan）。
/// 「今天」「開始」「到了」與 app 的名字用原本的 today、start、liveRipe、appName。
extension Words {
    /// 點陣數字後面的單位：「24 分」
    static let widgetMinute = "分"
    /// 「剩 24 分」
    static let widgetLeft = "剩"
    /// 兩段字中間：「專注部落・今天 1 小時 20 分」
    static let widgetDot = "・"
}
