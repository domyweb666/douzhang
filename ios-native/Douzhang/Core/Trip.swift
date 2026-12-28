import Foundation

/// 以前村民出門那時候留下的紀錄（12-24 起不出門了，地圖 12-28 刪掉）。
/// 現在只從裡面算一件事：以前多搬回來幾份物資。純函式，每次都從番茄與出門紀錄重新算。
enum Trip {
    /// 以前多搬回來的物資：標籤 → 份數。沒出過門就不用算。
    /// 每一趟搬得動幾份是出門那一刻寫在那一趟裡的，所以不用知道地圖長怎樣、走到哪。
    /// 作廢的、不到十分鐘的不算，分鐘留到下一趟。
    static func hauled(_ state: AppState, sheet: TripSheet) -> [String: Int] {
        guard !sheet.orders.isEmpty else { return [:] }
        var asked: [String: Int] = [:]
        var carry = 0.0
        for step in TripLog(state, orders: sheet.orders).steps {
            // 壞掉的分鐘（NaN、負的）當沒走
            let minutes = carry + (step.minutes > 0 ? step.minutes : 0)
            guard step.isKept, TribeRule.whole(minutes) >= TripRule.campMinutes else {
                carry = minutes
                continue
            }
            carry = 0
            asked[step.key] = step.order.haul
        }
        return Tribe.hauls(state, asked: asked)
    }
}
