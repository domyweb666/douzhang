import SwiftUI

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
            let gapLeft = abs(walk(index: left, time: rite.start) - rite.target)
            let gapRight = abs(walk(index: right, time: rite.start) - rite.target)
            return gapLeft == gapRight ? left < right : gapLeft < gapRight
        }
        return near.prefix(max(0, Art.riteFew)).sorted()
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
        let roam = PixelStance(share: walk(index: index, time: time), pose: .walk)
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
        let from = walk(index: index, time: rite.start)
        return moving(past: past, from: from, spot: spot, roam: roam)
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
        let bowing = past - Art.riteGather
        guard bowing >= 0, bowing < Art.riteTime else { return [] }
        let share = bowing / Art.riteTime
        return rest.indices.map { index in
            let reach = Double(Art.sparkRise) * Double(Art.sparkCount + index + 1)
            return Int((share * reach / Double(Art.sparkCount * 2)).rounded(.down))
        }
    }

    /// 三角波：0 → 1 → 0，一圈是 1
    private static func wave(_ turns: Double) -> Double {
        let part = turns - turns.rounded(.down)
        return 1 - abs(part * 2 - 1)
    }

    private static func mix(_ from: Double, _ goal: Double, _ share: Double) -> Double {
        from + (goal - from) * min(1, max(0, share))
    }

    /// 參加的人在那塊地下面左右排開。照開始那一刻的位置由左到右排，走過去才不會互相穿過
    private static func slot(index: Int, joined: [Int], rite: PixelRite) -> Double {
        let order = joined.sorted { left, right in
            let fromLeft = walk(index: left, time: rite.start)
            let fromRight = walk(index: right, time: rite.start)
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

/// 場景會動的那一層：兩邊的儀式、走動的精怪、營火、右下角那樣東西、走動的村民、崇拜時的光點。
/// time 是這一格的時刻（秒）；不動的時候給同一個數字就會畫出同一張。
struct PixelFolkPainter {
    /// 哪個時代：村民有幾種長相看它
    var era: TribeEra
    var folk: Int
    var hasFire: Bool
    var spirits: [TribeSpiritKind]
    var learned: [TribeSpiritKind]
    var rite: PixelRite?
    var still: Bool
    var time: Double
    /// 精怪走到哪用的時刻（秒）：停著的時候 PixelField 給固定的 roamRest，跟點擊判斷同一個
    var roamTime: Double
    var dark: Bool
    var grid: PixelFieldGrid

    func draw(_ context: inout GraphicsContext) {
        guard grid.cols > 0, grid.heightPx > 0 else { return }
        let stage = PixelStage(grid: grid, inks: PixelInks.scene(dark: dark))
        // 第幾拍（0 或 1）：單數拍營火換一張、精怪浮起一格、村民換另一隻腳；
        // 減少動態時固定第 0 拍。時刻再大也先取餘數才轉整數，不會超出範圍
        let beats = time / Art.walkBeat
        let moving = !still && beats.isFinite
        let beat = moving ? Int(beats.truncatingRemainder(dividingBy: 2).magnitude) : 0
        drawSpirit(.chatter, left: true, beat: beat, &context, stage: stage)
        drawSpirit(.knocker, left: false, beat: beat, &context, stage: stage)
        if hasFire {
            let fire = beat == 1 ? PixelArtScenery.campfireAlt : PixelArtScenery.campfire
            stage.stamp(fire, &context, col: grid.fireCol(width: fire.width), foot: grid.frontFoot)
        }
        drawCorner(beat: beat, &context, stage: stage)
        drawFolk(step: beat == 1, &context, stage: stage)
        drawSparks(&context, stage: stage)
    }

    /// 這個時代右下角那樣東西（麥田、大旗、鐵砧、噴泉）：最前面那一排的右邊，畫在村民後面。
    /// 單數拍換另一張（有的話）。石器的那一樣就是營火本身，上面畫過了，不畫兩堆
    private func drawCorner(beat: Int, _ context: inout GraphicsContext, stage: PixelStage) {
        let decor = PixelArtScenery.decor(era)
        let fire = PixelArtScenery.campfire
        let width = decor.corner.width
        guard decor.corner != fire,
              let col = grid.cornerCol(width: width, fireWidth: fire.width) else { return }
        let sprite = beat == 1 ? decor.cornerAlt ?? decor.corner : decor.corner
        stage.stamp(sprite, &context, col: col, foot: grid.frontFoot)
    }

    /// 最前面那一排的村民：走路時一拍換一隻腳，舉手、彎腰不看 step
    private func drawFolk(step: Bool, _ context: inout GraphicsContext, stage: PixelStage) {
        let count = min(max(0, folk), TribeRule.folkMax)
        let looks = PixelArt.folkLooks(era)
        for index in 0 ..< count {
            let stance = PixelFolk.stance(
                index: index,
                count: count,
                time: time,
                rite: rite,
                still: still
            )
            let sprite = PixelArt.folk(index, pose: stance.pose, step: step, looks: looks)
            let col = grid.col(stance.share, width: sprite.width)
            stage.stamp(sprite, &context, col: col, foot: grid.frontFoot)
        }
    }

    /// 學會了畫儀式，站在地平線兩邊不動；還在出沒的在兩排地中間來回走
    /// （單數拍浮起一格、換另一格動作，兩隻錯開）；都不是就不畫
    private func drawSpirit(
        _ kind: TribeSpiritKind,
        left: Bool,
        beat: Int,
        _ context: inout GraphicsContext,
        stage: PixelStage
    ) {
        if learned.contains(kind) {
            guard let sprite = PixelArt.ritual(kind) else { return }
            let col = left ? Art.spiritInset : grid.cols - Art.spiritInset - sprite.width
            let foot = grid.horizonPx + Art.spiritSink * grid.unit
            stage.stamp(sprite, &context, col: col, foot: foot)
            return
        }
        // 量位置與點得到的框都用第一格；兩格同寬同高，換哪一格都站在同一個地方
        guard spirits.contains(kind),
              let sprite = PixelArt.spirit(kind, step: beat == 1) else { return }
        let lift = (beat + PixelRoam.lane(kind)) % 2
        let col = grid.roamCol(kind, time: roamTime)
        let foot = grid.roamFoot(kind) - lift * grid.unit
        stage.stamp(sprite, &context, col: col, foot: foot)
    }

    /// 光點在那塊地上面左右排開，單數顆起點高一點
    private func drawSparks(_ context: inout GraphicsContext, stage: PixelStage) {
        guard let rite else { return }
        let rises = PixelFolk.sparks(time: time, rite: rite, still: still)
        let plot = rite.worship.plot
        guard !rises.isEmpty, grid.shows(plot) else { return }
        let spark = PixelArtSmalls.spark
        let left = grid.left(of: plot)
        let foot = grid.foot(of: plot)
        let room = Art.plotWide - spark.width
        for (index, rise) in rises.enumerated() {
            let col = left + room * index / max(1, rises.count - 1)
            let lift = Art.sparkBase + (index % 2) * Art.sparkStep + rise
            stage.stamp(spark, &context, col: col, foot: foot - lift * grid.unit)
        }
    }
}
