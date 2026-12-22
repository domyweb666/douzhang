import Foundation

/// 一顆番茄多大：面積跟分鐘走，所以半徑跟√分鐘走。
/// 鈴響頁拖著收下的那顆往這個大小縮；收據「今天」那排小番茄用同一個比例。
enum BeanSize {
    /// 是 25 分鐘那顆的幾倍，還沒夾上下限。
    static func ratio(minutes: Double) -> Double {
        (minutes / Params.beanRefMinutes).squareRoot()
    }

    /// 半徑（pt）。太短的不會小到看不見，太長的不會大到撐爆。
    static func radius(minutes: Double) -> Double {
        let scale = ratio(minutes: minutes)
        return Params.beanRadius * min(Params.beanSizeMax, max(Params.beanSizeMin, scale))
    }
}
