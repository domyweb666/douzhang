import Foundation

/// 出門紀錄的數字：讀檔、合併時收到哪裡為止。紀錄 12-24 起不再寫新的，這些都是為了讀得懂以前的。
enum TripRule {
    /// 出門紀錄最多留幾筆：多的丟掉編號字串最小的（最舊的）
    static let ordersMax = 4000
    /// 湊成的紀錄最多留幾筆。比自己新的版本的配方也留著，所以比現在的配方多很多
    static let mixesMax = 1000
    /// 花掉物資的紀錄最多留幾筆：多的丟掉最新的
    static let buysMax = 4000
    /// 番茄編號、配方編號最多幾個字
    static let orderIdChars = 64
    /// 一趟最多排幾步、一步最多幾格、最多搬幾份
    static let legsMax = 7
    static let legSpots = 2
    static let haulMax = 500
    /// 存檔裡的座標最遠到哪，再遠的是壞資料
    static let farthest = 200
    /// 不到這麼久在門口紮營：沒搬東西，分鐘留到下一趟
    static let campMinutes = 10
    /// 回答過的題號，每題兩個選項
    static let asks = 1 ... 12
    static let picks = 0 ... 1
    /// 據點改建成第幾級
    static let campLevels = 1 ... 2
    /// 湊東西一次休息最多試幾次
    static let tries = 2

    /// 讀檔時每筆都要查一次，所以先建好表
    static let finds: [String: TripFind] = Dictionary(
        uniqueKeysWithValues: TripFind.all.map { ($0.id, $0) }
    )
}
