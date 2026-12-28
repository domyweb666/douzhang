import Accessibility
import Foundation

/// 正在演的那一次換時代，與照表走的那個工作。
struct TribeEpoch {
    /// 場景、牌子、布條、休息那一行照它畫；nil＝全部是真的狀態
    var play: PixelEraPlay?
    var task: Task<Void, Never>?
    /// 減少動態又直接回待機：「進倉庫了」那句同一刻講，已經連新時代一起念了，布條那一次不念
    var isTold = false
    /// 布條還沒展開就看不到了：欠一句「進了◯◯時代」，回到首頁看得到時才講（tellEra）
    var debt: TribeEra?
}

/// 換時代（II 第二批丙）：收下那一刻跟祭拜一起排好、拿著、收掉，畫面只問它。
/// 只有收下一趟造成的才有（TribeKept.era）；同步、匯入、設定改的直接是新的樣子。
/// 收掉的地方：演完（followEpoch）、又開始計時（leftHome → cutEpoch）、
/// 進背景與地窖與整頁蓋上來與部落關掉（dropKneel）、重算完對不上了（refresh → checkEpoch）。
extension TribeDesk {
    /// 這一趟換到了哪個時代；沒有往前換是 nil
    func crossing(_ kept: TribeKept) -> TribeEra? {
        guard let from = kept.era, let shot = snapshot, let into = shot.lastGain?.era,
              into > from, into == shot.era else { return nil }
        return into
    }

    /// 接在剛排好的祭拜後面。stage 是已經取低的那一份（PixelKneelStage.lowered）
    func beginEpoch(_ kept: TribeKept, into: TribeEra?, stage: PixelKneelStage) {
        guard let into, let from = kept.era, let kneel else { return }
        let given = epochCue(from: from, into: into, kneel: kneel.plan, stage: stage)
        guard var cue = given else { return }
        cue.isStill = kept.isStill
        guard let plan = PixelEraPlan(cue) else { return }
        epoch.play = PixelEraPlay(plan: plan)
        // 誰念在這裡就決定好：兩張表都排在第 0 秒，哪一個先跑到不一定
        epoch.isTold = kept.isStill && !kept.isResting && hasNews(now: kept.now)
        followEpoch()
    }

    private func epochCue(
        from: TribeEra,
        into: TribeEra,
        kneel: PixelKneelPlan,
        stage: PixelKneelStage
    ) -> PixelEraCue? {
        guard let shot = snapshot else { return nil }
        let plots = shot.plots
        let tree = shot.grove.landRows
        return PixelEraCue(
            from: from,
            into: into,
            kneel: kneel,
            was: stage.grid(rows: TribeLand.shownRows(era: from, plots: plots, tree: tree)),
            now: stage.grid(rows: TribeLand.shownRows(era: into, plots: plots, tree: tree)),
            land: tree
        )
    }

    /// 又開始計時：景直接是新的，村民從當下的位置走回去。
    /// 回 false 是沒有在演、還在跪拜、減少動態：已經清掉了，照原本的收祭拜
    func cutEpoch(at time: Double) -> Bool {
        guard let play = epoch.play else { return false }
        guard let next = play.plan.cut(at: time) else {
            dropEpoch()
            return false
        }
        // 跪拜那一份以為人早就走了，不能再問它；這裡會連換時代一起清掉
        dropKneel()
        epoch.play = PixelEraPlay(plan: next)
        followEpoch()
        return true
    }

    /// 收掉：當場就是新的樣子，回來不補演。
    /// speaks 是只有看不到了：布條還沒展開的話先欠著。現在講沒有人看得到，回來時早就收掉了
    func dropEpoch(speaks: Bool = false) {
        guard let play = epoch.play else { return }
        epoch.task?.cancel()
        let isOwed = speaks && play.plan.cut == nil && !play.paces.isFlagged
        epoch = TribeEpoch(debt: isOwed ? play.plan.cue.into : nil)
    }

    /// 首頁又看得到了（HomeTribeScene）：欠著的那句現在講。休息那頁自己有一行、又開始計時了就不講
    func tellEra(_ phase: Phase) {
        guard let era = epoch.debt else { return }
        epoch.debt = nil
        guard phase == .idle, snapshot?.era == era else { return }
        say(WordsTribeUI.eraOpened(era))
    }

    /// 重算過了：不是要換到的那個時代（退回那一趟、別台又往前），就不演了
    func checkEpoch() {
        if let play = epoch.play, snapshot?.era != play.plan.cue.into {
            dropEpoch()
        }
    }

    /// 剛收下那句。布條還沒展開、或那句新時代還欠著時，只講換到什麼
    func gainLine(_ gain: TribeGain) -> String {
        let waits = epoch.play.map { $0.scenery != nil && !$0.paces.isFlagged } ?? false
        guard waits || epoch.debt != nil else { return WordsTribeUI.gainFull(gain) }
        return WordsTribeUI.gain(gain)
    }

    /// 左上牌子現在寫哪個時代：演到布條展開以前是舊的
    var plateEra: TribeEra? {
        guard let shot = snapshot else { return nil }
        return epoch.play?.plate ?? shot.era
    }

    /// 截圖走查：定格在從上一個時代換過來的那一刻。
    func pose(epoch moment: PixelEraMoment, isStill: Bool) {
        guard let shot = snapshot, let usual = stage,
              let from = TribeEra(rawValue: shot.era.rawValue - 1) else { return }
        dropKneel()
        let stage = usual.lowered(for: from)
        let kneel = PixelKneelPlan(stage.cue(
            start: Date.now.timeIntervalSinceReferenceDate,
            folk: shot.folk,
            amount: Tokens.Glow.poseAmount,
            home: nil,
            thrown: nil
        ))
        let given = epochCue(from: from, into: shot.era, kneel: kneel, stage: stage)
        guard var cue = given else { return }
        cue.isStill = isStill
        guard let plan = PixelEraPlan(cue) else { return }
        floor = stage.floor
        // 減少動態的布條一開始就在，只停一下
        epoch.play = PixelEraPlay(plan: plan, hold: isStill ? 0 : moment.past)
    }
}

extension PixelKneelStage {
    /// 收下那一刻地面多高
    var floor: TribeFloor {
        TribeFloor(groundPx: heightPx - horizonPx, width: width)
    }
}

private extension TribeDesk {
    /// 照排好的那張表一個一個做。每一個都等到「從這一段的第 0 秒算起第幾秒」，前面晚一點不會越積越晚
    func followEpoch() {
        epoch.task?.cancel()
        guard let play = epoch.play else { return }
        let plan = play.plan
        let past = plan.cut ?? (plan.cue.kneel.cue.start - plan.start)
        let zero = ContinuousClock.now - .seconds(past)
        epoch.task = Task {
            for beat in PixelEraBeat.list(plan) {
                let time = zero + .seconds(beat.time)
                try? await Task.sleep(until: time, clock: .continuous)
                guard !Task.isCancelled else { return }
                follow(beat, of: play)
            }
        }
    }

    func follow(_ beat: PixelEraBeat, of play: PixelEraPlay) {
        play.follow(beat)
        if !play.isStill, let loud = PixelEraBeat.loud(beat.kind) {
            feel.thud = TribeThud(count: (feel.thud?.count ?? 0) + 1, loud: loud)
        }
        switch beat.kind {
        case .big:
            feel.quaked += 1
        case .flag:
            if !play.isStill {
                feel.flagged += 1
            }
            announce(play.plan.cue.into)
        case .end:
            epoch = TribeEpoch()
        case .rumble, .wall, .far, .open, .pop, .fold, .wakes, .rests, .calm:
            break
        }
    }

    /// 布條展開：讀屏念一次。「進倉庫了」那句會連著講的（beginEpoch 決定的）不念
    func announce(_ era: TribeEra) {
        guard !epoch.isTold else { return }
        AccessibilityNotification.Announcement(WordsTribeUI.eraOpened(era)).post()
    }
}
