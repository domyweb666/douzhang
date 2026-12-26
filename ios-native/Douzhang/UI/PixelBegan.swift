import Foundation

/// 正在播的那一次小拜。播起來的那一刻把怎麼跑排好，之後每一格只問它第幾秒（PixelField 拿著）。
struct PixelBegan: Equatable {
    var worship: PixelWorship
    /// 開始的時刻（秒）
    var start: Double
    /// 跳、跑過去、拜、走回去。減少動態與舉手的定格沒有，照 PixelFolk.stance
    var plan: PixelVisitPlan?
    /// 過了 calms：在走回去，畫得少一點（PixelField 到時候改）
    var isCalm = false

    /// before 是上一次還沒演完的（連蓋兩樣）：村民從當下的位置接著跑。
    /// walker 是第一個村民講完話走回去走到第幾格，沒在走是 nil
    init(
        _ rite: PixelRite,
        count: Int,
        cols: Int,
        isStill: Bool,
        after before: PixelBegan? = nil,
        walker: Double? = nil
    ) {
        worship = rite.worship
        start = rite.start
        let isPosed = rite.worship.hold && !rite.worship.cheers
        plan = isStill || isPosed ? nil : PixelVisitPlan(
            rite,
            count: count,
            cols: cols,
            after: before?.plan,
            walker: walker
        )
    }

    /// 又開始計時，正在走回去
    var isCut: Bool {
        plan?.cut != nil
    }

    /// 換了一次、被提早收掉都是新的：收尾的那個 task 看它重來
    var mark: String {
        "\(worship.seq)-\(plan?.cut?.past ?? -1)"
    }

    /// 幾秒之後不用每一格都畫、幾秒全部走回去
    var calms: Double {
        plan.map { $0.cut?.past ?? $0.rises } ?? ends
    }

    var ends: Double {
        plan?.ends ?? Tokens.TribeArt.riteStill
    }

    /// 這個時刻是第幾秒；定格的固定在跳起來那一刻
    func past(_ time: Double) -> Double {
        worship.hold ? PixelBuildMoment.hopPast : time - start
    }

    /// 又開始計時：從這一刻的位置走回去。沒在跑的、已經演完的回 nil，直接收掉。
    /// skipped 那個人不算：他在講話，另外從講話的地方走回去
    func cut(at time: Double, without skipped: Int?) -> PixelBegan? {
        guard !worship.hold,
              let next = plan?.cut(at: time - start, without: skipped) else { return nil }
        var play = self
        play.plan = next
        return play
    }
}
