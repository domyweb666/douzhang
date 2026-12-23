import Foundation

/// 迷霧地圖的數字。玩法在 .vibe/update-feel-1220/AA-迷霧地圖規格.md。
enum LandRule {
    /// 一區從中心往外幾格
    static let reach = 5
    /// 產生地圖最多試幾次
    static let turns = 64
    /// 出發時最多排幾步、一步最多幾格
    static let legsMax = 7
    static let legSpots = 2
    /// 動靜看得多遠；帳篷旁邊多一格
    static let sight = 2
    static let tentSight = 1
    /// 腳印指的那格在幾格以內算近
    static let nearWay = 3
    /// 存檔裡的座標最遠到哪，再遠的是壞資料
    static let farthest = 200

    /// 不到這麼久在門口紮營，分鐘留到下一趟
    private static let campMinutes = 10
    private static let stepMinutes = 25
    private static let stepEarly = 5
    private static let stepsMax = 4

    /// 這麼久走幾格：0...4，不含加成（more）。壞掉的分鐘當 0。
    static func steps(minutes: Double) -> Int {
        let whole = TribeRule.whole(minutes)
        guard whole >= campMinutes else { return 0 }
        return min(stepsMax, max(1, (whole + stepEarly) / stepMinutes))
    }

    /// 出發時的本事多走幾步。count 是照分鐘的步數，石輪要兩步以上才轉得起來；紮營什麼都不加。
    static func more(_ order: TripOrder, steps count: Int) -> Int {
        guard count > 0 else { return 0 }
        let wheel = order.wheel && count > 1
        return [wheel, order.isNear, order.hasFood].filter { $0 }.count
    }

    /// 帶著的乾糧有沒有真的多走一步。排好的路本來就走得完就不算吃掉，留著下次用。
    static func eats(_ order: TripOrder, steps count: Int) -> Bool {
        order.hasFood && order.legs.count >= count + more(order, steps: count)
    }
}

extension LandSpot {
    /// 由北到南、由西到東。分數一樣時靠它分先後，每台結果才會一樣
    func isBefore(_ other: LandSpot) -> Bool {
        y == other.y ? x < other.x : y < other.y
    }

    /// 座標不是壞資料。還沒做的地區也算
    var isInReach: Bool {
        let range = -LandRule.farthest ... LandRule.farthest
        return range.contains(x) && range.contains(y)
    }
}
