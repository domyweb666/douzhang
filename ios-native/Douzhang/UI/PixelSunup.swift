import Foundation

private typealias Art = Tokens.Sunup

/// 按開始的那一段：待機的字淡掉、太陽沉下去再從左邊升起來、天色先暗再變清晨（II 第二批甲）。
/// 只看按下之後幾秒算；past 給無限大就是計時中的樣子。村民停下來看日出在 PixelWatch.swift。
enum PixelSunup {
    /// 畫面上分開走的幾塊：待機留下來淡掉的字、物資條、土層的鈕；計時中淡入的字
    enum Part: CaseIterable {
        case words, stock, deck, run
    }

    /// 弧線上的一點這一格的樣子：還沒冒、剛冒（大一格、亮黃）、平常那樣
    enum Dot {
        case hidden, hot, plain
    }

    /// 地平線上的一條暖色：從左邊畫幾格寬、上緣比地平線高幾格、多濃
    struct Band: Equatable {
        var cols: Int
        var lift: Int
        var fade: Double
    }

    /// 計時中的字最淡也留一點，一開始就點得到、念得到；待機的那幾塊淡到沒有
    static func look(_ part: Part, at past: Double) -> PixelTurn.Look {
        switch part {
        case .words:
            return PixelTurn.Look(opacity: 1 - gone(past))
        case .stock:
            let steps = Art.stockRise / Art.stockStep
            let drop = (gone(past) * steps).rounded() * Art.stockStep
            return PixelTurn.Look(opacity: 1 - gone(past), drop: -drop)
        case .deck:
            let share = PixelTurn.part(past, from: 0, over: Art.deckTime)
            return PixelTurn.Look(opacity: 1 - PixelTurn.slowing(share))
        case .run:
            let share = PixelTurn.part(past, from: Art.runWait, over: Art.runTime)
            return PixelTurn.Look(opacity: max(Tokens.Turn.faintest, share))
        }
    }

    /// 這一塊幾秒之後就不再變
    static func ends(_ part: Part) -> Double {
        switch part {
        case .words, .stock: Art.wordsTime
        case .deck: Art.deckTime
        case .run: Art.runWait + Art.runTime
        }
    }

    private static func gone(_ past: Double) -> Double {
        PixelTurn.part(past, from: 0, over: Art.wordsTime)
    }

    // MARK: 天色

    /// 從平常的天色變到暮色幾成、從暮色變到清晨幾成。一階一階變，兩頭慢
    static func dusk(_ past: Double) -> Double {
        stepped(past, from: Art.duskWait, over: Art.duskTime, steps: Art.duskSteps)
    }

    static func dawn(_ past: Double) -> Double {
        stepped(past, from: Art.dawnWait, over: Art.dawnTime, steps: Art.dawnSteps)
    }

    private static func stepped(
        _ past: Double,
        from: Double,
        over: Double,
        steps: Double
    ) -> Double {
        let share = PixelTurn.smooth(PixelTurn.part(past, from: from, over: over))
        return (share * steps).rounded(.down) / steps
    }

    // MARK: 太陽、雲、弧線

    /// 雲還剩幾成濃
    static func cloud(_ past: Double) -> Double {
        1 - PixelTurn.part(past, from: 0, over: Art.cloudTime)
    }

    /// 往右偏了幾成；沉下去幾成（越來越快）。1 是整顆在地平線下面
    static func slid(_ past: Double) -> Double {
        PixelTurn.part(past, from: Art.fallWait, over: Art.fallTime)
    }

    static func sunk(_ past: Double) -> Double {
        slid(past) * slid(past)
    }

    /// 太陽從左邊地平線下（0）升到弧線起點（1）走了幾成：一路慢下來、超過一點再落回
    static func rise(_ past: Double) -> Double {
        let share = rising(past)
        guard share >= Art.risePeak else {
            return PixelTurn.slowing(share / Art.risePeak) * Art.riseOver
        }
        let back = (share - Art.risePeak) / (1 - Art.risePeak)
        return Art.riseOver + (1 - Art.riseOver) * back
    }

    /// 升起來的那一段時間過了幾成
    private static func rising(_ past: Double) -> Double {
        PixelTurn.part(past, from: Art.riseWait, over: Art.riseTime)
    }

    /// 兩個位置中間的第幾個像素。share 可以超過 1：太陽升過頭的那一點點
    static func reach(_ from: Int, _ into: Int, share: Double) -> Int {
        guard share.isFinite else { return into }
        return from + Int((Double(into - from) * min(2, max(0, share))).rounded())
    }

    /// 弧線第 index 點（一共 cells 點）這一格的樣子
    static func dot(_ index: Int, of cells: Int, at past: Double) -> Dot {
        let share = PixelTurn.part(past, from: Art.arcWait, over: Art.arcTime)
        let age = share * Double(max(0, cells)) - Double(index)
        guard age > 0 else { return .hidden }
        return age < Art.arcHotSpan && share < 1 ? .hot : .plain
    }

    // MARK: 暖色、光芒

    /// 太陽升起時左邊地平線上的幾條，由下往上；沒有在升是空的
    static func bands(_ past: Double) -> [Band] {
        let share = rising(past)
        guard share > 0, share < 1 else { return [] }
        let warm = sin(min(1, share * Art.bandRush) * Double.pi)
        return (0 ..< Art.bands).map { index in
            let thick = Art.bandFade - Double(index) * Art.bandFadeStep
            return Band(
                cols: Art.bandWide - index * Art.bandLess,
                lift: Art.bandLift + index * Art.bandGap,
                fade: max(0, warm * thick)
            )
        }
    }

    /// 太陽探頭往外散的光芒：col、row 從太陽正中間算
    static func rays(_ past: Double) -> [PixelMote] {
        let from = Art.riseWait + Art.riseTime * Art.rayFrom
        let share = PixelTurn.part(past, from: from, over: Art.rayTime)
        guard share > 0, share < 1 else { return [] }
        let far = Art.rayNear + PixelTurn.slowing(share) * Art.rayGrow
        return (0 ..< Art.rays).map { index in
            let turn = Double(index) * 2 * Double.pi / Double(Art.rays)
            let angle = turn + Art.rayTurn
            return PixelMote(
                col: Int((cos(angle) * far).rounded()),
                row: Int((sin(angle) * far).rounded()),
                fade: 1 - share
            )
        }
    }
}

/// 截圖走查定格在按開始的哪一刻：太陽快沉完、太陽剛從左邊升起來。
enum PixelSunupMoment: String, CaseIterable {
    case fade, fall, rise

    var past: Double {
        switch self {
        case .fade: Tokens.Sunup.poseFade
        case .fall: Tokens.Sunup.poseFall
        case .rise: Tokens.Sunup.poseRise
        }
    }
}
