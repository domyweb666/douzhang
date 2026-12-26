private typealias Art = Tokens.TribeArt

/// 村民的姿勢：平常走路、拜的時候舉手與彎腰輪流。
enum PixelPose: Equatable {
    case walk
    case raise
    case bow
}

/// 一個村民此刻在哪、什麼姿勢。share 是橫的幾成（0 貼左、1 貼右）
struct PixelStance: Equatable {
    var share: Double
    var pose: PixelPose
}

/// 正在播的一次崇拜
struct PixelRite: Equatable {
    var worship: PixelWorship
    /// 開始的時刻（秒）
    var start: Double
    /// 那塊地的中心在橫的幾成
    var target: Double
}

/// 村民出門：正在往右走出畫面（start 是按開始那一刻、past 是過了幾秒），或已經都出去了
enum PixelOuting: Equatable {
    case leaving(start: Double, past: Double)
    case away
}

/// 村民走到哪、誰在拜、拜到第幾格。全部只看傳進來的時刻算，不讀時鐘、不用亂數、不存狀態，
/// 所以同一個時刻不管畫幾次都在同一個地方，停了再動也接得上。
enum PixelFolk {
    /// 平常走到哪：兩個不一樣快的來回疊在一起，每個人的快慢與起點都錯開
    static func walk(index: Int, time: Double) -> Double {
        guard time.isFinite else { return 0 }
        let seat = Double(index)
        let lap = Art.walkLap * (1 + seat * Art.walkSpread)
        let slow = wave(time / lap + seat * Art.walkPhase)
        let quick = wave(time / (Art.walkLap * Art.walkQuick) + seat * Art.walkPhase * 2)
        return min(1, max(0, slow * (1 - Art.walkMix) + quick * Art.walkMix))
    }

    /// 這次誰要拜：蓋好了是全部；只送一部分是開始那一刻離那塊地最近的幾個
    static func joins(count: Int, rite: PixelRite) -> [Int] {
        guard count > 0 else { return [] }
        let everyone = Array(0 ..< count)
        guard !rite.worship.full else { return everyone }
        let near = everyone.sorted { left, right in
            let gapLeft = abs(PixelStroll.share(left, time: rite.start) - rite.target)
            let gapRight = abs(PixelStroll.share(right, time: rite.start) - rite.target)
            return gapLeft == gapRight ? left < right : gapLeft < gapRight
        }
        return near.prefix(max(0, Art.riteFew)).sorted()
    }

    /// 收到拜的訊號要不要從頭播。old 是場景上一次看到的第幾次（剛出現時跟現在的一樣）：
    /// 一出現就帶著的舊訊號不重播（整頁部落蓋上來時，上一次的還留著），截圖定格例外；
    /// 這個場景現在不演（isSkipped）就不播，之後開放了也不補
    static func begins(_ worship: PixelWorship, after old: Int?, isSkipped: Bool) -> Bool {
        !isSkipped && (worship.seq != old || worship.hold)
    }

    /// 這次崇拜全長幾秒：走過去＋拜＋走回來；減少動態只有原地舉手那一段
    static func length(still: Bool) -> Double {
        still ? Art.riteStill : Art.riteGather * 2 + Art.riteTime
    }

    /// 沒有在播、已經播完、沒參加的：照常走
    static func stance(
        index: Int,
        count: Int,
        time: Double,
        rite: PixelRite?,
        still: Bool
    ) -> PixelStance {
        let roam = PixelStance(share: PixelStroll.share(index, time: time), pose: .walk)
        guard let rite else { return roam }
        let joined = joins(count: count, rite: rite)
        guard joined.contains(index) else { return roam }
        let past = time - rite.start
        if still {
            // 減少動態：不走位、不彎腰，原地舉手停一下
            let raised = rite.worship.hold || past >= 0 && past < Art.riteStill
            return raised ? PixelStance(share: roam.share, pose: .raise) : roam
        }
        let spot = slot(index: index, joined: joined, rite: rite)
        if rite.worship.hold {
            return PixelStance(share: spot, pose: .raise)
        }
        guard past >= 0, past < length(still: false) else { return roam }
        let from = PixelStroll.share(index, time: rite.start)
        return moving(past: past, from: from, spot: spot, roam: roam)
    }

    /// 小拜（stance 算的）換成畫的那一格。沒參加的、還沒開始、拜完了照平常走；減少動態站著看你
    static func gait(
        _ here: PixelStance,
        index: Int,
        time: Double,
        still: Bool,
        cols: Int
    ) -> PixelGait {
        let col = here.share * Double(max(0, cols - Tokens.Kneel.body))
        switch here.pose {
        case .raise: return PixelGait(col: col, move: .raise)
        case .bow: return PixelGait(col: col, move: .bow)
        case .walk:
            let roam = PixelStroll.gait(index, time: time, cols: cols)
            let isRoaming = !still && here.share == PixelStroll.share(index, time: time)
            return isRoaming ? roam : PixelGait(col: col, move: .front)
        }
    }

    /// 那塊地上方的光點各自往上飄了幾格。後面的飄得快一點，才不會排成一條線
    static func sparks(time: Double, rite: PixelRite?, still: Bool) -> [Int] {
        guard let rite, Art.sparkCount > 0 else { return [] }
        let rest = Array(repeating: 0, count: Art.sparkCount)
        if rite.worship.hold {
            return rest
        }
        let past = time - rite.start
        if still {
            return past >= 0 && past < Art.riteStill ? rest : []
        }
        return rises((past - Art.riteGather) / Art.riteTime)
    }

    /// 拜到幾成（0 到 1）時光點各飄了幾格；不在拜的時候沒有
    static func rises(_ share: Double) -> [Int] {
        guard share >= 0, share < 1 else { return [] }
        return (0 ..< max(0, Art.sparkCount)).map { index in
            let reach = Double(Art.sparkRise) * Double(Art.sparkCount + index + 1)
            return Int((share * reach / Double(Art.sparkCount * 2)).rounded(.down))
        }
    }

    /// 三角波：0 → 1 → 0，一圈是 1（祭典裡跑的人也用它，PixelShowFolk.swift）
    static func wave(_ turns: Double) -> Double {
        let part = turns - turns.rounded(.down)
        return 1 - abs(part * 2 - 1)
    }

    private static func mix(_ from: Double, _ goal: Double, _ share: Double) -> Double {
        from + (goal - from) * min(1, max(0, share))
    }

    /// 參加的人在那塊地下面左右排開。照開始那一刻的位置由左到右排，走過去才不會互相穿過
    private static func slot(index: Int, joined: [Int], rite: PixelRite) -> Double {
        let order = joined.sorted { left, right in
            let fromLeft = PixelStroll.share(left, time: rite.start)
            let fromRight = PixelStroll.share(right, time: rite.start)
            return fromLeft == fromRight ? left < right : fromLeft < fromRight
        }
        let place = Double(order.firstIndex(of: index) ?? 0)
        let half = Double(max(0, order.count - 1)) / 2 * Art.riteGap
        // 那塊地在最邊邊時整排往裡面挪，不要有人走出畫面
        let middle = max(min(rite.target, 1 - half), half)
        return min(1, max(0, middle - half + place * Art.riteGap))
    }

    /// 播放中的三段：滑過去 → 舉手、彎腰輪流（從舉手開始）→ 滑回此刻本來該在的地方
    private static func moving(
        past: Double,
        from: Double,
        spot: Double,
        roam: PixelStance
    ) -> PixelStance {
        if past < Art.riteGather {
            return PixelStance(share: mix(from, spot, past / Art.riteGather), pose: .walk)
        }
        let bowing = past - Art.riteGather
        if bowing < Art.riteTime {
            let steps = max(1, Art.riteBows * 2)
            let step = min(steps - 1, Int(bowing / Art.riteTime * Double(steps)))
            return PixelStance(share: spot, pose: step % 2 == 0 ? .raise : .bow)
        }
        let back = (bowing - Art.riteTime) / Art.riteGather
        return PixelStance(share: mix(spot, roam.share, back), pose: .walk)
    }
}
