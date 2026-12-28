import Foundation

private typealias Art = Tokens.Sack
private typealias Move = Tokens.SackFx

/// 包這一格在哪：中心離畫面正中間幾格、腳離地平線幾格（往下是正的），像素圖一格放大幾倍寬、幾倍高。
struct SackBag: Equatable {
    var col: Double
    var foot: Double
    var wide: Double
    var tall: Double
}

/// 等級的字母這一格：幾倍大、往面板走了幾成（0 在包上、1 在面板裡）、多濃。
struct SackMark: Equatable {
    var grow: Double
    var share = 0.0
    var fade = 1.0
}

/// 稀有的東西這一格：是哪一樣、幾倍大、往面板第三行走了幾成、名字出來了沒。
struct SackPrize: Equatable {
    var rare: SackRare
    var grow = 1.0
    var share = 0.0
    var isNamed = false
}

/// 開包這一格長什麼樣子（照原型的 render()）。都只看從按下起算第幾秒，不記前一格。
extension SackPlan {
    /// 走幾成，分幾階跳：像素的動畫不要滑的
    static func stepped(
        _ past: Double,
        from: Double,
        ms span: Int,
        steps: Int
    ) -> Double {
        let share = part(past, from: from, over: seconds(span))
        return (share * Double(steps) + 1e-6).rounded(.down) / Double(steps)
    }

    /// 天色暗到幾成
    func dim(at past: Double) -> Double {
        if let rare, past >= rare.from {
            let into = SackPlan.stepped(
                past, from: rare.from, ms: Art.rareDimMs, steps: Art.rareDimSteps
            )
            let gone = SackPlan.stepped(
                past, from: rare.flies, ms: Art.rareDawnMs, steps: Art.dimSteps
            )
            return Art.rareDim * min(into, 1 - gone)
        }
        let into = SackPlan.stepped(past, from: 0, ms: Art.dimMs, steps: Art.dimSteps)
        let dawn = hit + SackPlan.seconds(Art.dawnWaitMs)
        let gone = SackPlan.stepped(past, from: dawn, ms: Art.dawnMs, steps: Art.dimSteps)
        return Art.dim * into * (1 - gone)
    }

    // MARK: 包

    /// 包這一格；爆開之後是 nil。seat 是村民頭上那一包的位置
    func bag(at past: Double, seat: SackSeat) -> SackBag? {
        guard past < hit else { return nil }
        let foot = -Double(Art.footLift)
        guard past >= lands else { return toss(past, seat: seat, foot: foot) }
        guard let level = tier(at: past) else {
            return SackBag(
                col: 0, foot: foot, wide: Move.flatWide / Move.cell, tall: Move.flatTall / Move.cell
            )
        }
        return swelling(past, level: level, foot: foot + Double(level))
    }

    /// 從村民頭上拋到中間：越來越大，走一條弧線
    private func toss(_ past: Double, seat: SackSeat, foot: Double) -> SackBag {
        let share = SackPlan.part(past, from: 0, over: lands)
        let more = min(Move.tossGrow, (share * Move.tossSteps).rounded(.down))
        let size = (Move.tossFrom + more) / Move.cell
        let arc = sin(Double.pi * share) * Move.tossArc
        let high: Double = seat.foot + (foot - seat.foot) * share - arc
        return SackBag(
            col: (seat.col * (1 - share)).rounded(),
            foot: high.rounded(),
            wide: size,
            tall: size
        )
    }

    /// 光一級一級亮：先鼓起來、左右晃，最後憋住不動，看不出還會不會升
    private func swelling(_ past: Double, level: Int, foot: Double) -> SackBag {
        let size = Move.tierSize + Double(level)
        let run = past - tiers[level]
        let until = level + 1 < tiers.count ? tiers[level + 1] : reveal
        if past >= until - SackPlan.seconds(Move.holdMs) {
            return SackBag(
                col: 0, foot: foot, wide: (size + 1) / Move.cell, tall: (size - 1) / Move.cell
            )
        }
        if run < SackPlan.seconds(Move.puffMs) {
            return SackBag(
                col: 0,
                foot: foot - Move.puffLift,
                wide: size / Move.cell,
                tall: (size + 1) / Move.cell
            )
        }
        let isRight = Int(run / SackPlan.seconds(Move.swayMs)) % 2 == 1
        let sway: Double = level >= 2 ? 2 : 1
        return SackBag(
            col: isRight ? sway : -sway, foot: foot, wide: size / Move.cell, tall: size / Move.cell
        )
    }

    // MARK: 字母

    /// 等級的字母；還沒蓋下來是 nil。停在面板上之後一直是同一個樣子
    func mark(at past: Double) -> SackMark? {
        guard past >= reveal else { return nil }
        if past < hit {
            let share = SackPlan.part(past, from: reveal, over: hit - reveal)
            let grow = Move.markFrom + (Move.markInto - Move.markFrom) * share * share
            return SackMark(grow: grow, fade: min(1, share * Move.markFade))
        }
        if past < leaves {
            let isFlat = past < hit + SackPlan.seconds(Move.markFlatMs)
            return SackMark(grow: isFlat ? Move.markFlat : Move.markInto)
        }
        let share = SackPlan.flown(past, from: leaves, into: panel)
        return SackMark(grow: Move.markInto + (1 - Move.markInto) * share, share: share)
    }

    /// 飛過去：一開始快，分幾階
    private static func flown(_ past: Double, from: Double, into: Double) -> Double {
        let steps = Double(Move.flySteps)
        return (eased(past, from: from, into: into) * steps + 1e-6).rounded(.down) / steps
    }

    // MARK: 面板

    /// 面板淡入幾成
    func shown(at past: Double) -> Double {
        let from = leaves + SackPlan.seconds(Move.panelWaitMs)
        return SackPlan.stepped(past, from: from, ms: Move.panelMs, steps: Move.panelSteps)
    }

    /// 保底那一行淡入幾成
    func baseShown(at past: Double) -> Double {
        SackPlan.stepped(past, from: panel, ms: Move.rowMs, steps: Move.rowSteps)
    }

    /// 多帶的那一行淡入幾成
    func extraShown(at past: Double) -> Double {
        guard let extra else { return 0 }
        return SackPlan.stepped(past, from: extra, ms: Move.rowMs, steps: Move.rowSteps)
    }

    /// 面板下面那塊小牌淡入幾成：數完才出來。減少動態一開始就在
    func goalShown(at past: Double) -> Double {
        guard !cue.isStill else { return 1 }
        return SackPlan.stepped(past, from: extraEnds, ms: Move.rowMs, steps: Move.rowSteps)
    }

    /// 稀有的那一行：飛進來那一刻才有
    func rareShown(at past: Double) -> Double {
        guard let rare else { return 0 }
        return past >= rare.settles ? 1 : 0
    }

    // MARK: 稀有的東西

    /// 輪著閃、亮相、飛進面板的那一樣；不在那一段是 nil
    func prize(at past: Double) -> SackPrize? {
        guard let rare, let found = cue.rare, past >= rare.from, past < rare.settles else {
            return nil
        }
        if past >= rare.flies {
            let share = SackPlan.flown(past, from: rare.flies, into: rare.settles)
            return SackPrize(rare: found, grow: 1 + (Move.flyInto - 1) * share, share: share)
        }
        if past >= rare.shows {
            let run = past - rare.shows
            let step = Int(run / SackPlan.seconds(Move.popShowMs))
            return SackPrize(
                rare: found,
                grow: Move.popShow[min(step, Move.popShow.count - 1)],
                isNamed: run >= SackPlan.seconds(Move.nameMs)
            )
        }
        let step = Int((past - rare.from) / SackPlan.seconds(Move.popInMs))
        return SackPrize(
            rare: spun(past, rare: rare, found: found),
            grow: Move.popIn[min(step, Move.popIn.count - 1)]
        )
    }

    /// 輪到哪一張：倒著數，最後一張剛好是要給的那一樣
    private func spun(_ past: Double, rare: SackRareTimes, found: SackRare) -> SackRare {
        let ring = [found] + cue.teases.filter { $0 != found }
        let turn = rare.turns.firstIndex { past < $0 } ?? rare.turns.count - 1
        let left = rare.turns.count - 1 - turn
        let spot = (ring.count - left % ring.count) % ring.count
        return ring[spot]
    }

    // MARK: 震與閃

    /// 整個場景這一格挪幾點
    func jolt(at past: Double) -> (x: Double, y: Double) {
        if let rare, past >= rare.shows {
            let run = past - rare.shows
            return run < SackPlan.seconds(Art.rareJoltMs)
                ? SackPlan.shove(run, by: Art.rareJolt) : (0, 0)
        }
        if past >= hit {
            let run = past - hit
            let span = SackPlan.seconds(Art.hitJoltMs)
            guard run < span else { return (0, 0) }
            let most = Art.hitJolts[cue.grade.rawValue]
            return SackPlan.shove(run, by: most * (1 - run / span))
        }
        // 第 1 級亮起來不震：剛落地
        guard let level = tier(at: past), level > 0 else { return (0, 0) }
        let run = past - tiers[level]
        return run < SackPlan.seconds(Art.tierJoltMs)
            ? SackPlan.shove(run, by: Art.tierJolt) : (0, 0)
    }

    private static func shove(_ run: Double, by most: Double) -> (x: Double, y: Double) {
        let step = min(Art.jolts.count - 1, Int(run / seconds(Art.joltMs)))
        let way = Art.jolts[step]
        return ((way.x * most).rounded(), (way.y * most).rounded())
    }

    /// 閃白幾成
    func flash(at past: Double) -> Double {
        if let rare, past >= rare.shows {
            return SackPlan.blink(past - rare.shows, Art.rareFlashes)
        }
        return past >= hit ? SackPlan.blink(past - hit, Art.flashes) : 0
    }

    private static func blink(_ run: Double, _ list: [Double]) -> Double {
        guard run >= 0, run < seconds(Art.joltMs * list.count) else { return 0 }
        return list[min(list.count - 1, Int(run / seconds(Art.joltMs)))]
    }

    /// 場景要挪的每一格的時刻：照著醒來問 jolt，不用每一格都算。
    /// 每一格都晚一點點問：剛好壓在邊上會問到前一格，最後一格就停在挪著的地方
    var joltTimes: [Double] {
        func steps(_ from: Double, _ span: Int) -> [Double] {
            stride(from: 0, through: span, by: Art.joltMs).map {
                from + SackPlan.seconds($0 + Art.joltLateMs)
            }
        }
        guard !cue.isStill else { return [] }
        let lit = tiers.dropFirst().flatMap { steps($0, Art.tierJoltMs) }
        let shown = rare.map { steps($0.shows, Art.rareJoltMs) } ?? []
        return lit + steps(hit, Art.hitJoltMs) + shown
    }
}
