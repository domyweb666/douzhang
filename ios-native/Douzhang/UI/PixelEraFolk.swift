import Foundation

private typealias Art = Tokens.Era

/// 一個村民這一格的樣子：在哪、什麼動作，衣服是不是新時代的，是不是正被掃到閃白。
struct PixelEraFolk: Equatable {
    var gait: PixelGait
    var isNew = false
    var isFlash = false
}

/// 換時代時村民怎麼動：跪著起身 → 朝營火站著、嚇一跳 → 正面站著等 → 舉手跳 → 走回平常的地方。
/// 位置跟收下祭拜用同一套格子（cue.kneel.cue.cols），畫的時候照 PixelKneelPlay 一樣換算。
extension PixelEraPlan {
    func folk(_ index: Int, at past: Double) -> PixelEraFolk {
        let here = gait(index, at: past)
        guard dyes.indices.contains(index) else { return PixelEraFolk(gait: here, isNew: true) }
        let run = clock(past) - dyes[index]
        return PixelEraFolk(
            gait: here,
            isNew: run >= 0,
            isFlash: run >= 0 && run < Art.folkFlash
        )
    }

    /// 全部的人走回平常地方的時刻
    var homes: Double {
        cue.kneel.seats.indices
            .map { index in homeward(index).ends { goal(index, at: $0) } }
            .max() ?? min(cut ?? Art.walkAt, Art.walkAt)
    }

    private func gait(_ index: Int, at past: Double) -> PixelGait {
        let kneel = cue.kneel
        let cols = kneel.cue.cols
        guard past.isFinite, kneel.seats.indices.contains(index) else {
            return PixelStroll.gait(index, time: start + past, cols: cols)
        }
        if cue.isStill {
            return PixelKneelPlan.still(index, at: past, cue: kneel.cue)
        }
        let back = homeward(index)
        if cut != nil, past < back.leaves {
            // 場景的時刻比收掉那一刻早一點點：先站在那裡，不回到跪的位子
            return PixelGait(col: back.from, move: .stand)
        }
        if past < back.leaves {
            return staged(index, at: past)
        }
        let spot = goal(index, at: past)
        if let walking = back.gait(index, at: past, goal: spot) {
            return walking
        }
        if index == 0, cut == nil, kneel.cue.asker != nil {
            return PixelGait(col: spot, move: .front)
        }
        return PixelStroll.gait(index, time: start + past, cols: cols)
    }

    /// 還沒開始走回去：第幾個人什麼時候起身照跪拜排的，起身之前就是跪拜的樣子
    private func staged(_ index: Int, at past: Double) -> PixelGait {
        let kneel = cue.kneel
        let seat = kneel.seats[index]
        let rises = seat.quits - kneel.rises
        guard past >= rises else { return kneel.gait(index, at: kneel.rises + past) }
        var gait = PixelGait(
            col: seat.dash.into,
            move: past < Art.wallAt ? .stand : .front,
            isLeft: !seat.isLeftSide
        )
        let rank = Double(seat.rank)
        let first = Art.cheerAt + rank * Art.cheerGap
        if past < first {
            // 還跪著的先起身才跳
            gait.lift = startled(past - max(Art.startleAt + rank * Art.startleGap, rises))
        } else {
            cheer(&gait, first: first, at: past)
        }
        return gait
    }

    /// 嚇一跳：離地幾格
    private func startled(_ run: Double) -> Int {
        guard run >= 0, run < Art.startleEnd else { return 0 }
        return run >= Art.startleRise && run < Art.startleTop ? Art.startleHigh : 1
    }

    /// 舉手跳。趕不及在走回去之前落地的那一下不跳，手先放下來
    private func cheer(_ gait: inout PixelGait, first: Double, at past: Double) {
        let room = Art.walkAt - first - Art.cheerAir * Art.cheerLap
        let hops = max(0, Int((room / Art.cheerLap).rounded(.down)) + 1)
        let laps = (past - first) / Art.cheerLap
        guard laps < Double(hops) else { return }
        gait.move = .raise
        let air = PixelStroll.fraction(laps) / Art.cheerAir
        gait.lift = air < 1 ? Int((sin(air * Double.pi) * Art.cheerHigh).rounded()) : 0
    }

    /// 從哪裡、幾秒開始走回去
    private func homeward(_ index: Int) -> PixelHomeward {
        let seat = cue.kneel.seats[index]
        let isStray = cut != nil && strays.indices.contains(index)
        return PixelHomeward(
            from: isStray ? strays[index] : seat.dash.into,
            leaves: cut ?? Art.walkAt,
            pace: seat.dash.pace
        )
    }

    /// 平常此刻該在第幾格；等一下要講話的那個是講話的地方，收掉了就不講
    private func goal(_ index: Int, at past: Double) -> Double {
        let kneel = cue.kneel
        guard cut != nil else { return kneel.goal(index, at: kneel.rises + past) }
        return PixelStroll.col(index, time: start + past, cols: kneel.cue.cols)
    }
}
