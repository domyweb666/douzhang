import Foundation

private typealias Art = Tokens.Turn

/// 收下之後從鈴響換成休息的那一段：太陽升上去、弧線收掉、字淡出淡入、物資條滑下來。
/// 只看收下之後幾秒算；past 給無限大就是換好的樣子。
enum PixelTurn {
    /// 從第 from 秒起 over 秒走了幾成，夾在 0 到 1；不是數字當走完了
    static func part(_ past: Double, from: Double, over: Double) -> Double {
        guard !past.isNaN else { return 1 }
        guard over > 0 else { return past >= from ? 1 : 0 }
        return min(1, max(0, (past - from) / over))
    }

    /// 兩頭慢中間快
    static func smooth(_ share: Double) -> Double {
        let safe = min(1, max(0, share))
        return safe * safe * (3 - 2 * safe)
    }

    /// 一開始快、越來越慢
    static func slowing(_ share: Double) -> Double {
        let left = 1 - min(1, max(0, share))
        return 1 - left * left * left
    }

    /// 太陽從弧線終點（0）升到時間旁邊（1）走了幾成
    static func sun(_ past: Double) -> Double {
        smooth(part(past, from: Art.sunWait, over: Art.sunTime))
    }

    /// 弧線從左邊收掉了幾格
    static func arcGone(_ past: Double, cells: Int) -> Int {
        let most = max(0, cells)
        return Int(part(past, from: 0, over: Art.arcTime) * Double(most))
    }

    static func cloud(_ past: Double) -> Double {
        part(past, from: Art.cloudWait, over: Art.cloudTime)
    }

    /// 鈴響的字、休息的字各剩幾成
    static func bell(_ past: Double) -> Double {
        1 - part(past, from: 0, over: Art.bellTime)
    }

    static func rest(_ past: Double) -> Double {
        part(past, from: Art.restWait, over: Art.restTime)
    }

    /// 物資條離原位還有幾點（往上是正的）：一次動一整點
    static func stockRise(_ past: Double) -> Double {
        let left = 1 - slowing(part(past, from: Art.stockWait, over: Art.stockTime))
        return (left * Art.stockRise / Art.stockStep).rounded() * Art.stockStep
    }

    static func stock(_ past: Double) -> Double {
        part(past, from: Art.stockWait, over: Art.stockTime)
    }
}
