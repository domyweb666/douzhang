import Foundation

/// 倉庫第二張「每一種物資，離下一樣多遠」的一列（GG 規格 4.3 與第 14 節；指標 M10、M11、M12）。
/// 一種物資一列。每次從部落現在的樣子重新算，不存任何東西。
struct CellarStock: Equatable, Identifiable {
    /// 物資的 rawValue
    var id: String
    var god: TribeGod
    var goods: TribeGoods
    var tagName: String
    var color: TomatoColor
    /// 現有（M10）：TribeStock.balance，跟首頁物資條同一個數字
    var balance: Int
    /// 一共花掉（M12）：TribeStock.spent，不分週。0 畫面上不寫
    var spent: Int
    /// 這一段（這週）進幾份。呼叫端對不上帳（整份字典是 nil）就是 nil：那半句不寫
    var gained: Int?
    /// 這一段給這種物資的標籤專注幾分鐘（含延長）：四捨五入到整數分，跟 Words.duration 寫出來的同一個數
    var minutes: Int
    /// 下一樣（M11）裡這一種的那一份。下一樣不用這一種是 nil，那一行不出現
    var goal: TribeGoal?
    /// 那一條進度：現有 ÷ 要的，0...1，最多滿格。沒有下一樣是 nil
    var share: Double?
}

/// 怎麼算。純函式，只讀不寫。
extension CellarStock {
    /// 倉庫的每一列，照物資的順序（TribeSnapshot.stocks）。
    /// gains：這一段每種物資進幾份（PixelRackGot.total(這幾天, goods:)）；對不上帳整份給 nil。
    /// minutes：這一段每個標籤專注幾分鐘（Stats.stats 的 tags）。標籤 → 分鐘，在這裡併成物資。
    /// 還沒拿過的物資不列：現有、一共花掉、這一段進的、這一段的時間都是 0。
    static func rows(
        _ shot: TribeSnapshot,
        gains: [String: Int]?,
        minutes: [String: Double]
    ) -> [CellarStock] {
        let spent = minutes.reduce(into: [TribeGoods: Double]()) { sums, pair in
            sums[Grove.goods(typeId: pair.key), default: 0] += pair.value
        }
        return shot.stocks.compactMap { stock -> CellarStock? in
            let made = CellarStock(
                stock,
                goal: TribeGoal.find(shot, goods: stock.goods),
                gained: gains.map { max(0, $0[stock.id] ?? 0) },
                minutes: TribeRule.whole((spent[stock.goods] ?? 0).rounded())
            )
            return made.isBlank ? nil : made
        }
    }

    private init(_ stock: TribeStock, goal: TribeGoal?, gained: Int?, minutes: Int) {
        self.init(
            id: stock.id,
            god: stock.god,
            goods: stock.goods,
            tagName: stock.tagName,
            color: stock.color,
            balance: stock.balance,
            spent: stock.spent,
            gained: gained,
            minutes: minutes,
            goal: goal,
            share: goal.map { CellarStock.fill(stock.balance, want: $0.want) }
        )
    }

    /// 四樣都是 0：還沒拿過，這一列不出現。
    private var isBlank: Bool {
        balance <= 0 && spent <= 0 && (gained ?? 0) <= 0 && minutes <= 0
    }

    /// 現有 ÷ 要的，夾在 0...1。要的是 0（壞資料）當滿格。
    private static func fill(_ balance: Int, want: Int) -> Double {
        guard want > 0 else { return 1 }
        return min(1, max(0, Double(balance) / Double(want)))
    }
}
