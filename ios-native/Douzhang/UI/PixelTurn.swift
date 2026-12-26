import Foundation

private typealias Art = Tokens.Turn

/// 收下之後從鈴響換成休息的那一段：太陽升上去、弧線收掉、字淡出淡入、物資條滑下來。
/// 只看收下之後幾秒算；past 給無限大就是換好的樣子。
enum PixelTurn {
    /// 畫面上分開走的幾塊：新的一頁的字與鈕、物資條；鈴響那一頁留下來淡掉的字、「今天」那條、土層的鈕
    enum Part: CaseIterable {
        case words, stock, bell, today, deck
    }

    /// 一塊這一格的樣子：幾成濃、離原位往下幾點
    struct Look: Equatable {
        var opacity = 1.0
        var drop = 0.0
    }

    /// 新的那一頁最淡也留一點，一開始就點得到、念得到；舊的那幾塊不收點擊，淡到沒有
    static func look(_ part: Part, at past: Double) -> Look {
        switch part {
        case .words:
            Look(opacity: max(Art.faintest, rest(past)))
        case .stock:
            Look(opacity: max(Art.faintest, stock(past)), drop: -stockRise(past))
        case .bell:
            Look(opacity: bell(past))
        case .today:
            Look(opacity: bell(past), drop: (1 - bell(past)) * Art.todayDrop)
        case .deck:
            Look(opacity: deck(past))
        }
    }

    /// 這一塊幾秒之後就不再變
    static func ends(_ part: Part) -> Double {
        switch part {
        case .words: Art.restWait + Art.restTime
        case .stock: Art.stockWait + Art.stockTime
        case .bell, .today: Art.bellTime
        case .deck: Art.deckTime
        }
    }

    /// 截圖走查定格的那一格。太陽升到一半時物資條早就停好了：物資條自己用滑到一半的那一刻
    static func pose(_ part: Part) -> Double {
        part == .stock ? Art.stockWait + Art.stockTime / 5 : sunHalf
    }

    /// 太陽升到一半的時刻
    static var sunHalf: Double {
        Art.sunWait + Art.sunTime / 2
    }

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

    /// 兩個位置中間的第幾個像素：0 剛好是起點、1 剛好是終點
    static func mix(_ from: Int, _ into: Int, share: Double) -> Int {
        guard share.isFinite else { return into }
        return from + Int((Double(into - from) * min(1, max(0, share))).rounded())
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

    /// 鈴響時土層的鈕剩幾成：一開始淡得快
    static func deck(_ past: Double) -> Double {
        1 - slowing(part(past, from: 0, over: Art.deckTime))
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
