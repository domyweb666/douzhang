import Foundation

/// 出門的數字，與編號的對照表。玩法在 .vibe/update-feel-1220/AA-迷霧地圖規格.md。
enum TripRule {
    /// 出門紀錄最多留幾筆：多的丟掉編號字串最小的（最舊的）
    static let ordersMax = 4000
    /// 湊成的紀錄最多留幾筆。比自己新的版本的配方也留著，所以比現在的配方多很多
    static let mixesMax = 1000
    /// 花掉物資的紀錄最多留幾筆：多的丟掉最新的
    static let buysMax = 4000
    /// 番茄編號、配方編號最多幾個字
    static let orderIdChars = 64

    /// 平常幾趟會抽到一次隨機的發現
    static let luck = 10
    /// 有雞舍的話
    static let coopLuck = 4
    /// 連續幾趟沒發現，下一趟就一定有
    static let dryMax = 2
    /// 沒帶回來的每一樣至少留幾格霧給它。剩的格子不夠就一定有，不然地圖走完會有拿不到的
    static let rush = 8
    /// 第一題等第幾趟收下：第一次休息留給湊東西
    static let firstAskTrips = 2

    /// 第一趟只從這兩樣抽：都跟營火湊得起來，第一次休息就湊得成
    static let starters = [
        TripFind(place: .river, number: 1),
        TripFind(place: .forest, number: 5),
    ]
    /// 出發時抽的十四樣，照編號排
    static let loose = TripFind.all.filter { LandMaker.fixed[$0] == nil }
    /// 讀檔時每筆都要查一次，所以先建好表，不用 TripFind(id:) 一個一個比
    static let finds: [String: TripFind] = Dictionary(
        uniqueKeysWithValues: TripFind.all.map { ($0.id, $0) }
    )
}
