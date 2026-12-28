import Foundation

/// 正在照表走的那一包：聲音、震動、物資條的那張表，與等著把整層拿掉的那一個。
struct TribeOpening {
    var beats: Task<Void, Never>?
    var closes: Task<Void, Never>?
}

/// 收下之後開包（KK）：這裡排好、拿著、收掉，SackLayer 只負責畫。
/// 收掉的地方跟祭拜一樣（dropKneel、cutKneel）；祭拜先演完、面板還停著時按開始，走 leftHome。
/// 沒有包的趟（不到十分鐘、今天領完了）這裡什麼都不做，全部照祭拜原本的演。
extension TribeDesk {
    /// 剛收下的這趟有包就排好；沒有是 nil。扛著它的是鈴響時舉籃子的那一個
    func openSack(
        _ kept: TribeKept,
        shot: TribeSnapshot,
        stage: PixelKneelStage,
        start: Double
    ) -> SackPlay? {
        let nearest = SackPlace.porter(folk: shot.folk, time: start, cols: stage.cols)
        let carrier = porter ?? nearest ?? 0
        if porter != nil {
            porter = nil
        }
        guard let gain = shot.lastGain else { return nil }
        let seat = SackPlace.seat(porter: carrier, time: start, stage: stage)
        var play = SackPlay(
            gain: gain,
            teases: gain.sack?.rare.map(SackRule.teases) ?? [],
            start: start,
            // 面板的上緣由物資條現在的下緣決定（HomeSackSpot）
            place: SackPlace(stage: stage, top: stage.top, seat: seat),
            isStill: kept.isStill
        )
        // 新手還在帶路時首頁沒有那一顆，這裡也不放
        play?.goal = shot.step == nil ? GroveGoal(shot.grove.next) : nil
        return play
    }

    /// 開始演。祭拜那一份（kneel）要先排好：場景跟著它震
    func beginSack(_ play: SackPlay) {
        sack = play
        kneel?.sack = play.plan
        followSack(play)
        closeSack(play)
    }

    /// 點了場景任何地方：演到一半直接是結果，面板停著就收掉。祭拜照原本的時刻，不動
    func skipSack(at time: Double = Date.now.timeIntervalSinceReferenceDate) {
        guard let play = sack else { return }
        let next = play.tapped(at: time)
        guard next != play else { return }
        if play.skipped == nil, next.skipped != nil {
            opening.beats?.cancel()
            opening.beats = nil
            kneel?.sack = nil
            settleOwing()
        }
        sack = next
        closeSack(next)
    }

    /// 當場收掉，不淡、不補演；還沒數完的直接是總數
    func dropSack() {
        opening.beats?.cancel()
        opening.closes?.cancel()
        opening = TribeOpening()
        guard sack != nil else { return }
        sack = nil
        kneel?.sack = nil
        if owing != nil {
            owing = nil
        }
    }

    /// 截圖走查：真的最後那一趟，開包定格在那一刻
    func pose(sack shot: SackSampleShot) {
        guard let snapshot, let stage, let gain = snapshot.lastGain,
              gain.sack?.grade == shot.grade else { return }
        dropKneel()
        let start = Date.now.timeIntervalSinceReferenceDate
        let kept = TribeKept(home: .zero, isResting: true, isStill: false, now: gain.time)
        guard var play = openSack(kept, shot: snapshot, stage: stage, start: start) else { return }
        play.hold = shot.past(play.plan)
        let usual = stage.cue(
            start: start,
            folk: snapshot.folk,
            amount: gain.amount,
            home: nil,
            thrown: nil
        )
        let plan = PixelKneelPlan(usual.opened(by: play))
        let isDown = shot.moment == .kneel
        let hold = isDown ? PixelKneelMoment.down.past(in: plan) : play.hold
        kneel = PixelKneelPlay(plan: plan, goods: gain.goods, hold: hold)
        kneel?.sack = play.plan
        let left = gain.amount - play.plan.got(at: play.past(start))
        owing = left > 0 ? TribeOwing(parts: gain.sure + gain.more, left: left) : nil
        sack = play
    }
}

private extension TribeDesk {
    /// 照 SackBeat 那張表一個一個做。每一個都等到「從按下起算第幾秒」，前面晚一點不會越積越晚
    func followSack(_ play: SackPlay) {
        let beats = SackBeat.list(play.plan)
        let zero = ContinuousClock.now
        opening.beats = Task {
            for beat in beats {
                let time = zero + .seconds(beat.time)
                try? await Task.sleep(until: time, clock: .continuous)
                guard !Task.isCancelled else { return }
                follow(beat.kind, extra: play.plan.cue.extra)
            }
        }
    }

    func follow(_ kind: SackBeat.Kind, extra: Int) {
        switch kind {
        case let .thud(loud):
            sound(isPop: false, loud: loud)
        case let .pop(loud):
            sound(isPop: true, loud: loud)
        case .hit:
            feel.stamped += 1
            sound(isPop: false, loud: 1)
        case .shown:
            feel.shown += 1
            sound(isPop: true, loud: 1)
        case let .count(left):
            count(left: left, extra: extra)
        case .done:
            break
        }
    }

    func sound(isPop: Bool, loud: Double) {
        let count = (feel.tone?.count ?? 0) + 1
        feel.tone = TribeTone(count: count, isPop: isPop, loud: loud)
    }

    /// 物資條跟著面板數。一行數完才往上跳一格：每加一份都跳的話，數字會一直抖
    func count(left: Int, extra: Int) {
        guard let parts = owing?.parts else { return }
        owing = left > 0 ? TribeOwing(parts: parts, left: left) : nil
        if left == 0 || left == extra {
            nudge(nil)
        }
    }

    /// 還沒數完就跳過：數字直接是總數
    func settleOwing() {
        guard owing != nil else { return }
        owing = nil
        nudge(nil)
    }

    /// 淡完就把整層拿掉。點過之後時刻會變，重排一次
    func closeSack(_ play: SackPlay) {
        opening.closes?.cancel()
        let left = play.gone - Date.now.timeIntervalSinceReferenceDate
        opening.closes = Task {
            try? await Task.sleep(for: .seconds(max(0, left)))
            guard !Task.isCancelled else { return }
            sack = nil
            kneel?.sack = nil
        }
    }
}

extension TribeKept {
    /// 有包的趟：+N 跟鈴響的字一起在原位淡掉；拖著放開的在放手的地方
    var facesWithToken: BellFaces? {
        var made = faces
        made?.token = token
        made?.tokenFrame = toss?.frame ?? home
        return made
    }
}
