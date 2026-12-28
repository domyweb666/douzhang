import Foundation

/// 疊房子時要出的那一聲。start 是哪一次：連蓋兩樣，兩次的第一層也算不同的。
struct TribeKnock: Equatable {
    var start: Double
    /// 第幾層；蓋好那一聲接在最後一層後面
    var index: Int
    var isDone = false
}

/// 正在疊的那一塊地（HH 第三段後半之三）。資料在送物資那一刻就存好了，這裡只管畫到哪。
struct TribeRaising {
    /// 場景照它畫（PixelBuildPlay）；nil＝全部是真的狀態
    var play: PixelBuildPlay?
    /// 疊的是哪一棟：別台改了、拆了就對不上
    var built: TribeBuilt?
    /// 還沒疊完：疊完那一刻才拜、才震、才講
    var owed: TribeDone?
    var knock: TribeKnock?
    /// 現在看得到、會動的部落場景（TribeRaiseFeel 登記）。一個都沒有（減少動態、單元測試）就不疊，當場蓋好
    var seats: Set<UUID> = []
    var task: Task<Void, Never>?
}

/// 花完物資之後畫面做什麼。蓋房子先一層一層疊上去，疊完才拜、才震、才講「蓋好了」。
/// 收掉的地方：又開始計時（leftHome）、部落關掉（HomeTribe.refresh）、又蓋一樣與拆掉與搬家（cheer）、
/// 別台改了那塊地（refresh → checkRaising）、離開首頁與進背景與整頁部落開關與樹頁蓋上來（watch）。
/// 收掉就是把 play 換成 nil：場景馬上照真的狀態畫，沒有半棟；還沒到的敲、震、拜都不做。
extension TribeDesk {
    /// 正在疊、或蓋好的光點還沒散完
    var isRaising: Bool {
        raising.play != nil
    }

    /// 新手第一樣蓋好了那句：疊完才寫
    var shownBuilt: TribeBuilt? {
        raising.owed == nil ? firstBuilt : nil
    }

    /// 動工、送物資：疊上去，疊完村民拜一次，蓋好了是全體拜加輕震。正在換時代就不疊。拆掉只有那種物資跳一下。搬家只講一句。
    /// hadSheet 是從半頁送的：等它收起來才開始疊；選地模式直接點地的不用等
    func cheer(_ done: TribeDone, hadSheet: Bool) {
        dropRaising()
        switch done.deed {
        case .started, .gave:
            // 收下到換完時代這一段，地會換位置：不疊，直接蓋好
            if raising.seats.isEmpty || epoch.play != nil {
                crown(done, wasSeen: false)
            } else {
                raise(done, wait: hadSheet ? Tokens.Layers.sheetWait : 0)
            }
        case .cleared:
            nudge(done.built.goods.rawValue)
            say(WordsTribeUI.refunded(done))
        case .moved:
            say(WordsTribeUI.moved(done))
        }
    }

    private func line(_ done: TribeDone) -> String {
        if done.finished {
            return WordsTribeUI.built(done, row: openedRow)
        }
        return done.deed == .started ? WordsTribeUI.begun(done) : WordsTribeUI.raised(done)
    }

    /// 疊到這次的高度了：拜、震、講。看著疊完的先在原地跳
    private func crown(_ done: TribeDone, wasSeen: Bool) {
        let full = done.finished
        bow(at: done.plot, full: full, shakes: full, cheers: full && wasSeen)
        say(line(done))
    }

    private func raise(_ done: TribeDone, wait: Double) {
        let built = done.built
        let sprite = built.sprite
        let before = built.cost > 0 ? Double(built.paid - done.moved) / Double(built.cost) : 0
        let play = PixelBuildPlay(
            plot: done.plot,
            wide: sprite.width,
            layers: PixelLayers(
                tall: sprite.height,
                from: sprite.rowsUp(before),
                into: sprite.rowsUp(built.share)
            ),
            start: Date.now.timeIntervalSinceReferenceDate + wait,
            wasEmpty: done.deed == .started
        )
        raising.play = play
        raising.built = built
        raising.owed = done
        // 每一個都等到「從開始疊起算第幾秒」，不是接著上一個再等：不會越積越晚
        let zero = ContinuousClock.now + .seconds(wait)
        raising.task = Task {
            for beat in PixelBuildBeat.list(play) {
                let time = zero + .seconds(beat.time)
                try? await Task.sleep(until: time, clock: .continuous)
                guard !Task.isCancelled else { return }
                follow(beat.kind, of: play)
            }
        }
    }

    private func follow(_ kind: PixelBuildBeat.Kind, of play: PixelBuildPlay) {
        switch kind {
        case let .knock(index):
            raising.knock = TribeKnock(start: play.start, index: index)
        case .done:
            guard let done = raising.owed else { return }
            raising.owed = nil
            if done.finished {
                let index = play.layers.steps
                raising.knock = TribeKnock(start: play.start, index: index, isDone: true)
            }
            crown(done, wasSeen: true)
        case .settled:
            raising.play?.isRaised = true
        case .end:
            raising.play = nil
            raising.task = nil
        }
    }

    /// 收掉：直接是真的狀態。speaks 是只有看不到了、房子真的蓋好了：那句話照講，不震、不拜
    func dropRaising(speaks: Bool = false) {
        guard raising.play != nil else { return }
        raising.task?.cancel()
        raising.task = nil
        raising.play = nil
        raising.built = nil
        let owed = raising.owed
        raising.owed = nil
        if speaks, let owed {
            say(line(owed))
        }
    }

    /// 重算過了：那塊地不是正在疊的那一棟、那個份數了（別台改了、清掉資料），就不疊了
    func checkRaising() {
        guard let play = raising.play, let built = raising.built else { return }
        let plots = snapshot?.plots ?? []
        let now = plots.indices.contains(play.plot) ? plots[play.plot].built : nil
        let isSame = now?.typeId == built.typeId && now?.tier == built.tier
            && now?.paid == built.paid
        if !isSame {
            dropRaising()
        }
    }

    /// 一個場景看得到、會動了，或看不到了。哪一個變了都收掉：進地窖、進背景、開關整頁部落、樹頁蓋上來
    func watch(_ seat: UUID, isOn: Bool, speaks: Bool = false) {
        guard raising.seats.contains(seat) != isOn else { return }
        dropRaising(speaks: speaks)
        if isOn {
            raising.seats.insert(seat)
        } else {
            raising.seats.remove(seat)
        }
    }

    /// 截圖走查：最高的那一棟定格在疊到一半、蓋好閃一下、村民跳起來。
    func pose(raising moment: PixelBuildMoment) {
        let plots = snapshot?.plots ?? []
        let done = plots.indices.filter { index in
            if case .done = plots[index] {
                return true
            }
            return false
        }
        let tall = { (index: Int) in plots[index].built?.sprite.height ?? 0 }
        guard let plot = done.max(by: { tall($0) < tall($1) }),
              let built = plots[plot].built else { return }
        dropRaising()
        let layers = PixelLayers(tall: built.sprite.height)
        raising.built = built
        raising.play = PixelBuildPlay(
            plot: plot,
            wide: built.sprite.width,
            layers: layers,
            start: Date.now.timeIntervalSinceReferenceDate,
            wasEmpty: true,
            hold: moment.past(in: layers)
        )
        if moment == .hop {
            bow(at: plot, full: true, shakes: false, hold: true, cheers: true)
        }
    }
}
