private typealias Art = Tokens.Era

/// 換時代要知道的全部：從哪個時代到哪個、跪拜那一場怎麼收尾、換前換後的格子。
/// 一次跨兩個時代就直接給頭尾那兩個。
struct PixelEraCue: Equatable {
    var from: TribeEra
    var into: TribeEra
    /// 收下那一刻排好的跪拜：村民站在它排的位子上，這一段從它的 rises 開始
    var kneel: PixelKneelPlan
    /// 換前、換後的格子。大小與地平線要一樣，只差排幾排（TribeLand.shownRows）
    var was: PixelFieldGrid
    var now: PixelFieldGrid
    /// 減少動態：一開始就是新的樣子，只有布條出現一下
    var isStill = false
    /// 樹已經開出來的地有幾排（GroveShot.landRows）：這幾排不是換時代開的
    var land = 0

    /// 兩份格子對不起來（大小不一樣、排數變少）時照換後的畫，不排「跳到新位置」
    var safe: PixelEraCue {
        let isSame = was.unit == now.unit && was.cols == now.cols
            && was.heightPx == now.heightPx && was.horizonPx == now.horizonPx
        guard !isSame || was.rows > now.rows else { return self }
        var cue = self
        cue.was = now
        return cue
    }
}

/// 換時代的時間表。收下那一刻排好（跪拜還沒開始就有），之後每一格只看時刻算：不讀時鐘、不用亂數、不記狀態。
/// 秒數（past）從跪拜收尾那一刻起算，負的就是還在跪拜：問什麼都是舊的樣子，村民照跪拜的走。
/// 演完、收掉之後問什麼都是新的樣子，村民照平常走。
/// 每一塊牆、每一排地、每一陣灰的時刻都先算好。各層怎麼畫在 PixelEraSkyline、PixelEraLand、
/// PixelEraFolk、PixelEraShow，什麼時候叫畫面做什麼在 PixelEraBeat。
struct PixelEraPlan: Equatable {
    let cue: PixelEraCue
    /// 第 0 秒的時刻（跟場景畫村民的時刻同一個）。減少動態是收下那一刻，不等跪拜
    let start: Double
    let wave: PixelEraWave
    /// 地平線上舊的、新的每一塊，照平常畫的先後（前面的先畫）
    let olds: [PixelEraBlock]
    let news: [PixelEraBlock]
    /// 畫面上每一排地，由後往前
    let lanes: [PixelEraLane]
    let puffs: [PixelEraPuff]
    /// 每個村民幾秒換衣服，照村民的編號
    let dyes: [Double]
    /// 提早收掉的時刻（又開始計時）：景直接是新的，村民從當下的位置走回去；nil＝照常演完
    private(set) var cut: Double?
    /// 收掉那一刻每個村民在第幾格
    private(set) var strays: [Double] = []
    /// 幾秒之後不用每一格都畫、幾秒全部演完（村民都走回去了）
    private(set) var calms = Art.stillTime
    private(set) var ends = Art.stillTime

    /// 沒有往前換時代、跪拜已經被收掉的不演，是 nil
    init?(_ given: PixelEraCue) {
        guard given.into > given.from, given.kneel.cut == nil else { return nil }
        let cue = given.safe
        let wave = PixelEraWave(grid: cue.now)
        let kneel = cue.kneel
        let half = Double(Tokens.Kneel.body) / 2
        self.cue = cue
        self.wave = wave
        start = kneel.cue.start + (cue.isStill ? 0 : kneel.rises)
        olds = PixelEraBlock.sinking(cue.from, grid: cue.was)
        news = PixelEraBlock.rising(cue.into, grid: cue.now)
        lanes = PixelEraLane.list(cue, wave: wave)
        dyes = kneel.seats.map { seat in
            wave.swept(away: seat.dash.into + half - Double(kneel.cue.cols / 2))
        }
        puffs = PixelEraPuff.list(cue, olds: olds, news: news)
        if !cue.isStill {
            calms = max(Art.walkAt, Art.flagEnd + Art.flagOut)
            ends = max(calms, homes)
        }
    }

    /// 時間表是輸入算出來的：輸入一樣就一樣，不用一塊一塊比
    static func == (left: PixelEraPlan, right: PixelEraPlan) -> Bool {
        left.cue == right.cue && left.cut == right.cut
    }

    /// 場景的這個時刻是第幾秒。收下之前、演完了、手機時鐘被改是 nil。
    /// 減少動態時場景停著、時刻留在過去，所以只要還留著就算在演
    func past(_ time: Double) -> Double? {
        if cue.isStill {
            return 0
        }
        let past = time - start
        let earliest = cue.kneel.cue.start - start - Tokens.Glow.early
        guard past.isFinite, past > earliest, past < ends + Tokens.Glow.late else { return nil }
        return past
    }

    /// 又開始計時了：景直接是新的，村民從當下的位置走回去。
    /// 還在跪拜（交給 PixelKneelPlay.cut）、減少動態、演完了的回 nil，整個清掉就好
    func cut(at time: Double) -> PixelEraPlan? {
        guard !cue.isStill, cut == nil, let run = past(time), run >= 0, run < ends
        else { return nil }
        var next = self
        next.strays = cue.kneel.seats.indices.map { folk($0, at: run).gait.col }
        next.cut = run
        next.calms = run
        next.ends = next.homes
        return next
    }

    /// 畫景用的秒數：減少動態、收掉之後、不是數字的，都當成早就演完
    func clock(_ past: Double) -> Double {
        if cue.isStill || past.isNaN {
            return .infinity
        }
        if let cut, past >= cut {
            return .infinity
        }
        return past
    }
}
