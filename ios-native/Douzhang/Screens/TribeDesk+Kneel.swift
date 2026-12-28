import Foundation

/// 收下那一刻畫面知道的：+N 原位的框、拖著放開的那顆（按鈕收下是 nil）、收下之後在不在休息、減少動態開著沒。
struct TribeKept {
    var home: CGRect
    var toss: Toss?
    var isResting: Bool
    var isStill: Bool
    var now: Millis
    /// +N 長什麼樣子；nil 就不畫它往下掉
    var token: BellToken?
    /// 收下前那一頁寫的字；nil 就只有新的那一頁淡入
    var faces: BellFaces?
    /// 收下前是哪個時代（重算部落之前記的）；nil 或沒有往前換就不演換時代
    var era: TribeEra?
}

/// 正在照表走的那一場。
struct TribeKneeling {
    var task: Task<Void, Never>?
    /// 還欠著「進倉庫了」那句：收下的時刻。講過了、休息那頁自己會寫、又開始計時是 nil
    var greets: Millis?
}

/// 收下祭拜（HH）：這裡排好、拿著、收掉，場景只負責畫。
/// 收掉的地方：演完（followKneel）、又開始計時走回去（leftHome → cutKneel）、
/// 進背景與地窖與整頁蓋上來（HomeTribeScene → dropKneel）、部落關掉（HomeTribe.refresh → dropKneel）。
extension TribeDesk {
    /// 收下了、部落也重算過了：排好這一場。按鈕與拖曳、換到休息或直接回待機，都走這裡。
    /// 場景還沒量好就不演，那句話照講。
    func beginKneel(_ kept: TribeKept, at start: Double = Date.now.timeIntervalSinceReferenceDate) {
        dropEpoch()
        dropSack()
        guard let shot = snapshot, let usual = stage else {
            if !kept.isResting {
                greet(now: kept.now)
            }
            return
        }
        // 換時代的這一次，地平線從這一刻起整段用同一條（舊的、新的取低）
        let into = crossing(kept)
        let stage = into.map { usual.lowered(for: $0) } ?? usual
        // 有包的趟先開包：祭拜等字母蓋到才開始，數字跟著面板數，+N 在原位淡掉、不往下掉
        let sack = openSack(kept, shot: shot, stage: stage, start: start)
        let plain = kneelCue(kept, shot: shot, stage: stage, start: start)
        let cue = sack.map { plain.opened(by: $0) } ?? plain
        floor = stage.floor
        kneel = PixelKneelPlay(
            plan: PixelKneelPlan(cue),
            goods: shot.lastGain?.goods ?? .stone,
            isStill: kept.isStill
        )
        let faces = sack == nil ? kept.faces : kept.facesWithToken
        turn = kept.isStill ? nil : HomeTurn(start: start, faces: faces)
        // 數字從收下前那一份開始，每一包落地加一次（開包的照面板加）；減少動態直接是總數
        let owes = !kept.isStill && cue.amount > 0
        owing = shot.lastGain.flatMap {
            owes ? TribeOwing(parts: $0.sure + $0.more, left: cue.amount) : nil
        }
        beginEpoch(kept, into: into, stage: stage)
        followKneel(greets: kept.isResting ? nil : kept.now)
        if let sack {
            clearToken()
            beginSack(sack)
        } else {
            dropToken(kept, stage: stage)
        }
    }

    /// 這一場祭拜要知道的全部
    private func kneelCue(
        _ kept: TribeKept,
        shot: TribeSnapshot,
        stage: PixelKneelStage,
        start: Double
    ) -> PixelKneelCue {
        // 有話要講的那一個拜完走去講話的位置，跟場景平常擺他的地方同一格
        let speaks = talk(goods: .stone, isResting: kept.isResting) != nil
        var cue = stage.cue(
            start: start,
            folk: max(speaks ? 1 : 0, shot.folk),
            amount: shot.lastGain?.amount ?? 0,
            home: kept.home.height > 0 ? Double(kept.home.midY) : nil,
            thrown: kept.toss.map { (Double($0.frame.midY), $0.speed) }
        )
        cue.cellar = stage.cells(Tokens.Pixel.deckSide + Tokens.Pixel.deckButton / 2)
        if speaks {
            let room = Double(max(0, stage.cols - Tokens.Kneel.body))
            cue.asker = (room * Tokens.TribeArt.askShare).rounded()
        }
        return cue
    }

    /// +N 從原位（拖曳是放手的地方）往下掉。減少動態當場不見。跟 kneel 同一下給：第一格就接在原位上。
    private func dropToken(_ kept: TribeKept, stage: PixelKneelStage) {
        clearToken()
        guard !kept.isStill, let face = kept.token, let play = kneel else { return }
        let usual = kept.home.width > 0 ? Double(kept.home.midX) : stage.left + stage.width / 2
        let midX = kept.toss.map { Double($0.frame.midX) } ?? usual
        token = PixelTokenFall(token: face, stage: stage, midX: midX)
        tokening = Task {
            if await rested(play.plan.drop.tokenEnds) {
                clearToken()
            }
        }
    }

    private func clearToken() {
        tokening?.cancel()
        tokening = nil
        if token != nil {
            token = nil
        }
    }

    /// 又開始計時：從當下的位置走回去；不用走的直接清掉。
    func cutKneel(at time: Double = Date.now.timeIntervalSinceReferenceDate) {
        dropSack()
        guard let next = kneel?.cut(at: time) else {
            dropKneel()
            return
        }
        clearToken()
        clearTurn()
        clearOwing()
        kneel = next
        followKneel(greets: nil)
    }

    /// 換頁換到一半收掉：直接是換好的樣子（又開始計時就是計時中的樣子）
    private func clearTurn() {
        if turn != nil {
            turn = nil
        }
    }

    /// 物資落地：數字加一次、往上跳一格
    private func land(left: Int) {
        guard let parts = owing?.parts else { return }
        owing = left > 0 ? TribeOwing(parts: parts, left: left) : nil
        nudge(nil)
    }

    /// 還沒落地的不等了：數字直接是總數，地窖鈕也彈回來
    private func clearOwing() {
        if owing != nil {
            owing = nil
        }
        if feel.cellarDips {
            feel.cellarDips = false
        }
    }

    /// 收掉：當場清掉，回來不補演。地平線先留著：現在放開，蓋上來那幾格看得到地跳一下。
    /// speaks 是只有看不到了、物資真的進倉庫了：那句話還沒講就補講一次。
    /// 換時代先收：這裡補講的那句才會帶到新時代
    func dropKneel(speaks: Bool = false) {
        dropEpoch(speaks: speaks)
        dropSack()
        let greets = kneeling.greets
        kneeling.task?.cancel()
        kneeling = TribeKneeling()
        clearToken()
        clearTurn()
        clearOwing()
        if kneel != nil {
            kneel = nil
        }
        if speaks, let greets {
            greet(now: greets)
        }
    }

    /// 剛收下的當下已經重算過：畫面的 onChange 不用再把整份紀錄掃一次。
    func tookKept(_ days: [String: DayRecord]) -> Bool {
        defer { keptDays = nil }
        return keptDays == days
    }

    /// 截圖走查：定格在那一刻。沒有剛收下的物資就當成石頭 50 份。
    func pose(_ moment: PixelKneelMoment) {
        guard let shot = snapshot, let stage else { return }
        let gain = shot.lastGain.flatMap { $0.amount > 0 ? $0 : nil }
        var cue = stage.cue(
            start: Date.now.timeIntervalSinceReferenceDate,
            folk: shot.folk,
            amount: max(gain?.amount ?? 0, Tokens.Glow.poseAmount),
            home: nil,
            thrown: nil
        )
        cue.cellar = stage.cells(Tokens.Pixel.deckSide + Tokens.Pixel.deckButton / 2)
        let plan = PixelKneelPlan(cue)
        dropKneel()
        kneel = PixelKneelPlay(
            plan: plan,
            goods: gain?.goods ?? .stone,
            hold: moment.past(in: plan)
        )
        if moment == .turn {
            let cells = PixelSunArc.cells(minutes: Double(Tokens.Glow.poseAmount))
            turn = HomeTurn(start: cue.start, cells: cells, isPosed: true)
        }
        if moment == .chips || moment == .turn {
            let text = WordsPixelBell.plus(plan.cue.amount)
            let tint = TagTint(color: gain?.color ?? .red)
            token = PixelTokenFall(
                token: BellToken(text: text, tint: tint),
                stage: stage,
                midX: stage.left + stage.width / 2
            )
        }
    }

    /// 跟著這一場走：照排好的那張表（PixelRiteBeat）一個一個做。greets 是收下的時刻；休息那頁自己會寫，給 nil。
    /// 每一個都等到「從收下起算第幾秒」，不是接著上一個再等：前面晚一點不會越積越晚
    private func followKneel(greets: Millis?) {
        kneeling.task?.cancel()
        guard let play = kneel else { return }
        kneeling.greets = greets
        let beats = PixelRiteBeat.list(play)
        let zero = ContinuousClock.now - .seconds(play.plan.cut ?? 0)
        kneeling.task = Task {
            for beat in beats {
                let time = zero + .seconds(beat.time)
                try? await Task.sleep(until: time, clock: .continuous)
                guard !Task.isCancelled else { return }
                follow(beat.kind)
            }
            kneeling.task = nil
        }
    }

    private func follow(_ kind: PixelRiteBeat.Kind) {
        switch kind {
        case let .land(index, left):
            feel.struck = TribeStrike(start: kneel?.plan.cue.start ?? 0, index: index)
            // 先開包的那一趟，這一下已經在字母蓋到時震過了
            if index == 0, kneel?.plan.cue.opens == nil {
                feel.landed += 1
            }
            if let left {
                land(left: left)
            }
        case .bowed:
            feel.bowed += 1
        case let .dip(isDown):
            feel.cellarDips = isDown
        case .turned:
            clearTurn()
        case .greet:
            if let greets = kneeling.greets {
                kneeling.greets = nil
                greet(now: greets)
            }
        case .calm:
            kneel?.isCalm = true
        case .end:
            kneel = nil
        }
    }

    /// 等這麼久；中間被換掉或清掉回 false
    private func rested(_ seconds: Double) async -> Bool {
        if seconds > 0 {
            try? await Task.sleep(for: .seconds(seconds))
        }
        return !Task.isCancelled
    }
}
