private typealias Art = Tokens.Strata

/// 截圖走查定格在哪一刻：走到四成、走到八成五、停下來正在掉土。
enum StrataMoment: String {
    case half = "40"
    case late = "85"
    case crumbs

    /// 出發後第幾秒
    var past: Double {
        switch self {
        case .half: StrataGlide.moment(of: 0.4)
        case .late: StrataGlide.moment(of: 0.85)
        case .crumbs: Art.crumbWait + Art.crumbTime / 3
        }
    }
}

/// 地面與地窖之間的一趟：從哪裡出發、去哪、幾秒出發。只看時刻算，不記走到哪；
/// 途中反向就從當下的位置另外排一趟（turned），所以不會跳。
/// 走到幾成：0 是地面、1 是地窖。
struct StrataGlide: Equatable {
    /// 去地窖還是回地面
    private(set) var isBelow: Bool
    /// 減少動態：不位移，只淡入淡出
    private(set) var isStill = false
    /// 幾秒出發（timeIntervalSinceReferenceDate）；nil＝停好了
    private(set) var start: Double?
    /// 截圖走查定格在第幾秒
    private(set) var held: Double?
    /// 出發時走到幾成：第 0 個是整個畫面，後面是一張比一張晚的面板
    private var from: [Double]

    /// 停在地面或地窖
    init(isBelow: Bool) {
        self.isBelow = isBelow
        from = Array(repeating: isBelow ? 1 : 0, count: Art.lateMost + 1)
    }

    /// 定格在往下走的那一刻
    static func posed(_ moment: StrataMoment) -> StrataGlide {
        var glide = StrataGlide(isBelow: false)
        glide.isBelow = true
        glide.held = moment.past
        return glide
    }

    /// 換方向：從 now 這一刻的位置出發。本來就往那邊的不動，連點不會重頭走
    func turned(below: Bool, now: Double, isStill: Bool) -> StrataGlide {
        guard below != isBelow else { return self }
        let past = past(at: now)
        var next = self
        next.from = from.indices.map { share(at: past, row: $0) }
        next.isBelow = below
        next.isStill = isStill
        next.start = now
        next.held = nil
        return next
    }

    /// 走完了：停在目的地
    var settled: StrataGlide {
        var next = StrataGlide(isBelow: isBelow)
        next.isStill = isStill
        return next
    }

    // MARK: 現在是哪一種

    /// 還在走，或停在下面：地窖要在畫面樹上
    var showsCellar: Bool {
        isBelow || isMoving
    }

    var isMoving: Bool {
        start != nil
    }

    /// 地窖自己鋪底把主畫面整個蓋住：停好了、或減少動態。走的時候不鋪，土從主畫面的土層接下去
    var coversGround: Bool {
        isStill || (isBelow && !isMoving && held == nil)
    }

    // MARK: 時間

    /// 出發幾秒了。停好的是無限大；手機時鐘被往回調當剛出發
    func past(at now: Double) -> Double {
        if let held {
            return held
        }
        guard let start, now.isFinite else { return .infinity }
        return max(0, now - start)
    }

    /// 這一趟幾秒走完：下去要等最後一張面板停好、土掉完
    var ends: Double {
        if isStill {
            return Art.stillTime
        }
        guard isBelow else { return Art.time }
        let panels: Double = Art.time + Double(Art.lateMost) * Art.lateStep
        return max(panels, Art.crumbWait + Art.crumbTime)
    }

    // MARK: 走到幾成

    /// 起步軟、停得更軟
    static func curve(_ part: Double) -> Double {
        guard !part.isNaN else { return 1 }
        let safe = min(1, max(0, part))
        let left = 1 - safe
        return 1 - left * left * left * (1 + 3 * safe)
    }

    /// 第幾秒走到這麼多成（從地面出發）：曲線一路往上，對半找
    static func moment(of share: Double) -> Double {
        var low = 0.0
        var high = 1.0
        for _ in 0 ..< 40 {
            let middle = (low + high) / 2
            if curve(middle) < share {
                low = middle
            } else {
                high = middle
            }
        }
        return high * Art.time
    }

    /// row 是第幾張面板；0 是整個畫面。只有下去時面板才晚
    func share(at past: Double, row: Int = 0) -> Double {
        let spot = min(max(0, row), from.count - 1)
        let goal: Double = isBelow ? 1 : 0
        let went: Double
        if isStill {
            went = PixelTurn.smooth(PixelTurn.part(past, from: 0, over: Art.stillTime))
        } else {
            let wait: Double = isBelow ? Double(spot) * Art.lateStep : 0
            went = Self.curve((past - wait) / Art.time)
        }
        return from[spot] + (goal - from[spot]) * went
    }

    // MARK: 挪多少

    /// 主畫面往上幾點：對齊螢幕像素
    func rise(at past: Double, deep: Double, scale: Double) -> Double {
        guard !isStill, deep.isFinite, scale > 0 else { return 0 }
        return (deep * share(at: past) * scale).rounded() / scale
    }

    /// 地窖還差幾點才到位：全長減掉主畫面走了的，兩邊才不會有縫；到了剛好是 0
    func drop(at past: Double, deep: Double, scale: Double) -> Double {
        guard !isStill, deep.isFinite, scale > 0 else { return 0 }
        return (deep * scale).rounded() / scale - rise(at: past, deep: deep, scale: scale)
    }

    /// 第幾張面板比地窖外框再低幾點：晚停好的那一段
    func lag(at past: Double, row: Int, deep: Double) -> Double {
        guard !isStill, deep.isFinite else { return 0 }
        return (deep * (share(at: past) - share(at: past, row: row))).rounded()
    }

    // MARK: 幾成濃

    /// 主畫面土層的鈕
    func deckFade(at past: Double) -> Double {
        isStill ? 1 : max(Art.faintest, 1 - swap(at: past))
    }

    /// 地窖最上面那排牌子，與每一頁最上面那一列
    func roomFade(at past: Double) -> Double {
        isStill ? 1 : max(Art.faintest, swap(at: past))
    }

    /// 行囊那一整張紙：牌子開始淡入之前就已經是實的
    func paperFade(at past: Double) -> Double {
        guard !isStill else { return 1 }
        return max(Art.faintest, PixelTurn.part(share(at: past), from: 0, over: Art.swapFrom))
    }

    /// 地窖頂上那條草地
    func turfFade(at past: Double) -> Double {
        guard !isStill else { return 1 }
        return PixelTurn.part(share(at: past), from: Art.turfFrom, over: Art.turfOver)
    }

    /// 整個地窖：只有減少動態時才淡
    func veil(at past: Double) -> Double {
        isStill ? max(Art.faintest, share(at: past)) : 1
    }

    private func swap(at past: Double) -> Double {
        PixelTurn.part(share(at: past), from: Art.swapFrom, over: Art.swapOver)
    }
}

/// 停下來時從頂上掉的一粒土。
struct StrataCrumb: Equatable {
    /// 橫的第幾格（一共 crumbCols 格）
    var col: Int
    /// 離草地下緣那條線幾點
    var drop: Double
    /// 幾格寬
    var wide: Int
    var fade: Double
    var isPale: Bool

    /// 出發 past 秒時的那幾粒：只有下去、沒開減少動態才掉
    static func all(_ glide: StrataGlide, at past: Double) -> [StrataCrumb] {
        let run = past - Art.crumbWait
        guard glide.isBelow, !glide.isStill, run >= 0, run <= Art.crumbTime else { return [] }
        return (0 ..< Art.crumbCount).compactMap { one($0, at: run) }
    }

    private static func one(_ index: Int, at run: Double) -> StrataCrumb? {
        let fell: Double = run - PixelDust.noise(index) * Art.crumbLag
        let fade: Double = 1 - fell / Art.crumbFade
        guard fell >= 0, fade > 0 else { return nil }
        let side: Double = Art.crumbInset + PixelDust.noise(index + 30) * Art.crumbWide
        let went: Double = Art.crumbSpeed * fell + Art.crumbPull * fell * fell
        let drop: Double = (Art.crumbTop + went) / Art.crumbCell
        return StrataCrumb(
            col: Int(side.rounded()),
            drop: drop.rounded() * Art.crumbCell,
            wide: PixelDust.noise(index + 60) > Art.crumbBig ? 2 : 1,
            fade: fade,
            isPale: index % 3 == 0
        )
    }
}
