private typealias Art = Tokens.Kneel

/// 跪拜那一場裡每個人這一格的樣子：舉手等 → 嚇一跳 → 跑過來 → 三拜 → 起身 → 走回去 → 平常走路。
extension PixelKneelPlan {
    /// past 是收下之後幾秒；負的是還在鈴響
    func gait(_ index: Int, at past: Double) -> PixelGait {
        guard past.isFinite, seats.indices.contains(index) else {
            return PixelStroll.gait(index, time: cue.start + past, cols: cue.cols)
        }
        guard past >= 0 else {
            return PixelStroll.cheer(index, time: cue.start + past, cols: cue.cols)
        }
        if index == 0, let strayed, let cut, past < cut {
            // 場景的時刻比收掉那一刻早一點點：先站在那裡，不回到跪的位子
            return PixelGait(col: strayed, move: .stand)
        }
        let seat = seats[index]
        if past < leaves(seat) {
            return staged(seat, at: past)
        }
        if past < homeward(index).leaves {
            return rising(seat, at: past - seat.quits)
        }
        let spot = goal(index, at: past)
        if let back = homeward(index).gait(index, at: past, goal: spot) {
            return back
        }
        if index == 0, cue.asker != nil {
            return PixelGait(col: spot, move: .front)
        }
        return PixelStroll.gait(index, time: cue.start + past, cols: cue.cols)
    }

    /// 減少動態：不跑、不跳，站在收下那一刻的地方，朝著營火跪著低頭 stillTime 秒，再站起來
    static func still(_ index: Int, at past: Double, cue given: PixelKneelCue) -> PixelGait {
        let cue = given.safe
        let col = PixelStroll.col(index, time: cue.start, cols: cue.cols)
        let isLeft = col + Double(Art.body) / 2 > Double(cue.cols) / 2
        guard past >= 0, past < Art.stillTime else { return PixelGait(col: col, move: .front) }
        return PixelGait(col: col, move: .lean, isLeft: isLeft)
    }

    // MARK: 走回去

    /// 幾秒離開跪的位子：平常是起身那一刻；提早收掉就是那一刻
    private func leaves(_ seat: PixelKneelSeat) -> Double {
        min(cut ?? .infinity, seat.quits)
    }

    /// 從哪裡、幾秒開始走回去。提早收掉的不站起來等，當下就走
    func homeward(_ index: Int) -> PixelHomeward {
        let seat = seats[index]
        let pace = seat.dash.pace
        if let cut, index == 0, let strayed {
            return PixelHomeward(from: strayed, leaves: cut, pace: pace)
        }
        if let cut, cut < seat.quits {
            return PixelHomeward(from: seat.dash.col(at: cut), leaves: cut, pace: pace)
        }
        return PixelHomeward(from: seat.dash.into, leaves: seat.quits + Art.leaveWalk, pace: pace)
    }

    /// 平常此刻該在第幾格；等一下要講話的那個是講話的地方
    func goal(_ index: Int, at past: Double) -> Double {
        if index == 0, let asker = cue.asker {
            return asker
        }
        return PixelStroll.col(index, time: cue.start + past, cols: cue.cols)
    }

    // MARK: 還沒起身

    private func staged(_ seat: PixelKneelSeat, at past: Double) -> PixelGait {
        let dash = seat.dash
        if past < dash.goes {
            let lift = startled(past - drop.burst)
            return PixelGait(col: dash.from, move: .raise, lift: lift)
        }
        if past < dash.reached {
            return dash.gait(at: past)
        }
        return PixelGait(
            col: dash.into,
            move: worship(seat, at: past),
            isLeft: !seat.isLeftSide
        )
    }

    /// 碎開那一刻嚇一跳：離地幾格
    private func startled(_ past: Double) -> Int {
        guard past >= Art.startleAt, past < Art.startleEnd else { return 0 }
        return past < Art.startleTop ? Art.startleHigh : 1
    }

    /// 到了之後：站一下、俯身跪下來，再一拜一拜。晚到的先跪著，跟下一拜
    private func worship(_ seat: PixelKneelSeat, at past: Double) -> PixelMove {
        let come = past - seat.dash.reached
        if come < Art.settleTime {
            return come < Art.standTime ? .stand : .lean
        }
        let run = past - begins - seat.lag
        guard run >= 0 else { return .kneel }
        let turn = Int(min(Double(bows - 1), run / Art.bowBeat))
        let start = Double(turn) * Art.bowBeat
        guard begins + seat.lag + start >= seat.dash.reached + Art.catchUp else { return .kneel }
        return bow(run - start, isLast: turn == bows - 1)
    }

    /// 一拜裡面第幾秒是什麼動作
    private func bow(_ past: Double, isLast: Bool) -> PixelMove {
        let ends = Art.leanEnd + (isLast ? Art.downLast : Art.downTime)
        switch past {
        case ..<Art.kneelEnd: return .kneel
        case ..<Art.praiseEnd: return .praise
        case ..<Art.leanEnd: return .lean
        case ..<ends: return .down
        case ..<(ends + Art.riseTime): return .lean
        default: return .kneel
        }
    }

    /// 起身：站一下，單數的人舉手跳一下
    private func rising(_ seat: PixelKneelSeat, at past: Double) -> PixelGait {
        let col = seat.dash.into
        guard past >= Art.leaveStand else {
            return PixelGait(col: col, move: .stand, isLeft: !seat.isLeftSide)
        }
        guard seat.rank % 2 == 1 else { return PixelGait(col: col, move: .front) }
        let isUp = past > Art.leaveHopFrom && past < Art.leaveHopInto
        return PixelGait(col: col, move: .raise, lift: isUp ? 1 : 0)
    }
}
