import Foundation

/// 正在演的那一次按開始，與等著收掉它的那個工作。
struct TribeSunup {
    var play: HomeSunup?
    var task: Task<Void, Never>?
}

/// 按開始（II 第二批甲）：leftHome 那一刻排好、拿著、收掉，畫面只問它。
/// 收掉的地方：演完（followSunup）、不在計時中了與進背景與進地窖（HomeTribeScene）、
/// 進聚焦模式與部落關掉（場景不見，也在 HomeTribeScene）、又按一次開始。
extension TribeDesk {
    /// 看著按下去的那一次。press 是按下前待機那一頁寫的東西；turned 是收下換頁轉到第幾秒（沒有是 nil）。
    /// 場景還沒量好就不演。還在祭拜、換時代的正走回去、剛講完話的另外走，都不停下來看日出。
    func beginSunup(_ press: HomeIdleFaces, turned: Double?, at start: Double) {
        dropSunup()
        guard let stage, let folk = snapshot?.folk else { return }
        let watch = PixelWatchPlan(
            start: start,
            folk: kneel == nil && epoch.play == nil ? folk : 0,
            cols: stage.cols,
            skipped: hushed == nil ? nil : 0
        )
        sunup.play = HomeSunup(start: start, faces: press, watch: watch, turned: turned)
        followSunup(watch.ends)
    }

    /// 天空演完先停掉，村民全部走回去了才清掉。
    /// 每一個都等到「從按下起算第幾秒」，不是接著上一個再等
    private func followSunup(_ ends: Double) {
        let zero = ContinuousClock.now
        sunup.task = Task {
            let risen = zero + .seconds(Tokens.Sunup.over)
            try? await Task.sleep(until: risen, clock: .continuous)
            guard !Task.isCancelled else { return }
            sunup.play?.isRisen = true
            try? await Task.sleep(until: zero + .seconds(ends), clock: .continuous)
            guard !Task.isCancelled else { return }
            sunup = TribeSunup()
        }
    }

    /// 收掉：當場就是該有的樣子，回來不補演
    func dropSunup() {
        guard sunup.play != nil else { return }
        sunup.task?.cancel()
        sunup = TribeSunup()
    }

    /// 截圖走查：計時中那一頁定格在按開始的那一刻。字早就換好了，所以沒有待機那一頁要疊
    func pose(sunup moment: PixelSunupMoment) {
        guard let stage, let folk = snapshot?.folk else { return }
        dropSunup()
        let start = Date.now.timeIntervalSinceReferenceDate
        var watch = PixelWatchPlan(start: start, folk: folk, cols: stage.cols)
        watch.hold = moment.past
        sunup.play = HomeSunup(start: start, watch: watch, hold: moment.past)
    }
}
