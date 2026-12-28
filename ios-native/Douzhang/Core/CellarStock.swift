import Foundation

/// 倉庫第二張「每一種物資，離下一樣多遠」的一列（LL 規格 4.2；指標 M10、M11、M12）。
/// 一種物資一列，拿過才列。每次從部落現在的樣子重新算，不存任何東西。
/// 專注多久不在這裡：一趟帶回哪種物資看下一樣缺什麼，跟標籤不是一對一（時間在第一張，照標籤）。
struct CellarStock: Equatable, Identifiable {
    /// 物資的 rawValue
    var id: String
    var goods: TribeGoods
    /// 現有（M10）：TribeStock.balance，跟首頁物資條同一個數字
    var balance: Int
    /// 一共花掉（M12）：TribeStock.spent，不分週。0 畫面上不寫
    var spent: Int
    /// 這一段（這週）進幾份。呼叫端對不上帳（整份字典是 nil）就是 nil：那半句不寫
    var gained: Int?
    /// 下一樣（M11）裡這一種的那一份。下一樣不用這一種是 nil，那一行不出現
    var goal: TribeGoal?
    /// 下一樣要的兩種都夠了。只有自己這種夠不算：另一種可能還差
    var isReady: Bool
    /// 那一條進度：現有 ÷ 要的，0...1，最多滿格。沒有下一樣是 nil
    var share: Double?
}

/// 怎麼算。純函式，只讀不寫。
extension CellarStock {
    /// 倉庫的每一列，照物資的順序（TribeSnapshot.stocks）。
    /// gains：這一段每種物資進幾份（PixelRackGot.gains）；對不上帳整份給 nil。
    /// 還沒拿過的物資不列：現有、一共花掉、這一段進的都是 0。
    static func rows(_ shot: TribeSnapshot, gains: [TribeGoods: Int]?) -> [CellarStock] {
        let isReady = GroveGoal(shot.grove.next).isReady
        return shot.stocks.compactMap { stock -> CellarStock? in
            let goal = TribeGoal.find(shot, goods: stock.goods)
            let made = CellarStock(
                id: stock.id,
                goods: stock.goods,
                balance: stock.balance,
                spent: stock.spent,
                gained: gains.map { max(0, $0[stock.goods] ?? 0) },
                goal: goal,
                isReady: isReady,
                share: goal.map { CellarStock.fill(stock.balance, want: $0.want) }
            )
            return made.isBlank ? nil : made
        }
    }

    /// 三樣都是 0：還沒拿過，這一列不出現。
    private var isBlank: Bool {
        balance <= 0 && spent <= 0 && (gained ?? 0) <= 0
    }

    /// 現有 ÷ 要的，夾在 0...1。要的是 0（壞資料）當滿格。
    private static func fill(_ balance: Int, want: Int) -> Double {
        guard want > 0 else { return 1 }
        return min(1, max(0, Double(balance) / Double(want)))
    }
}
