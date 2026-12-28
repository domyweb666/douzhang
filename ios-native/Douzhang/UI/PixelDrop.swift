import Foundation

private typealias Art = Tokens.Kneel

/// 收下那一刻要知道的：什麼時候、幾個人、幾份、場景多大、那一顆從哪裡放手。
/// 位置與大小都是場景的格，row 從場景最上面往下算。
struct PixelKneelCue: Equatable {
    /// 收下的時刻（秒，跟場景的時刻同一個）
    var start: Double
    var folk: Int
    /// 這趟換到幾份；今天領完了是 0
    var amount: Int
    var cols: Int
    /// 場景幾格高、地平線在第幾格
    var rows: Int
    var horizon: Int
    /// +N 的中心在第幾格、往下多快（格/秒）；按鈕收下的 tapped 是 true
    var from: Double
    var speed = 0.0
    var tapped = true
    /// 地窖鈕的中心在橫的第幾格
    var cellar = 0.0
    /// 有值＝第一個村民等一下有話要講（TribeTalk）：拜完走去第幾格站著，不照平常走
    var asker: Double?
    /// 有值＝先開包（SackPlan）：幾秒蓋到。小包從那一刻、從包的中心（from）落下來，沒有 +N 往下掉
    var opens: Double?
    /// 拜幾下（照開包的等級）；nil＝照平常的
    var bows: Int?

    /// 壞掉的數字換成有定義的：時刻、位置不是數字當 0，人數夾在 0 到上限
    var safe: PixelKneelCue {
        var cue = self
        cue.start = start.isFinite ? start : 0
        cue.folk = min(TribeRule.folkMax, max(0, folk))
        cue.amount = max(0, amount)
        cue.cols = max(0, cols)
        cue.rows = max(0, rows)
        cue.from = from.isFinite ? min(Art.farRow, max(0, from)) : 0
        cue.speed = speed.isFinite ? min(Art.fastest, max(0, speed)) : 0
        cue.cellar = cellar.isFinite ? cellar : 0
        cue.asker = asker.flatMap { $0.isFinite ? $0 : nil }
        cue.opens = opens.flatMap { $0.isFinite ? max(0, $0) : nil }
        cue.bows = bows.map { min(Art.bows, max(1, $0)) }
        return cue
    }
}

/// +N 這一格在哪：中心在第幾格、淡到幾成。
struct PixelTokenSpot: Equatable {
    var row: Double
    var fade = 1.0
}

/// 一包物資的時間表：什麼時候從碎開的地方掉下來、落地、腳在第幾格。
struct PixelParcel: Equatable {
    var seat: ParcelSeat
    var leaves: Double
    var lands: Double
    var foot: Double
}

/// +N 往下掉、碎成一包一包物資落地的時間表。只看收下那一刻的東西算，秒數從收下起算。
struct PixelDrop: Equatable {
    let cue: PixelKneelCue
    /// 碎開的時刻、在第幾格碎開（不會比放手的地方高）
    let burst: Double
    let split: Double
    let parcels: [PixelParcel]

    private let gravity: Double

    /// cue 要是 safe 過的
    init(_ cue: PixelKneelCue) {
        let pace = PixelDash.pace(cols: cue.cols)
        let gravity = Art.gravity * pace
        let seats = PixelDrop.seats(cue.amount)
        let pile = Double(cue.rows - Art.pileFoot)
        // 最上面那一層的腳比最下面那層高幾格
        let rise = (seats.map(\.level).max() ?? 0) * Art.parcelTall
        let tall = rise + Art.parcelTall + Art.pileGap
        let usual = max(cue.from + Art.splitDrop, Double(cue.horizon) - Art.splitLift)
        // 放手的地方已經比整堆還低：就在手邊碎開，不往上飛
        let burstRow = max(cue.from, min(usual, pile - Double(tall)))
        // 開包的就在包的中心散開；包比整堆還低就往上讓一點，每一包都還是往下掉
        let split = cue.opens == nil ? burstRow : min(cue.from, pile - Double(tall))
        // 比最上面那一包還低：整堆一起往下挪，疊法不變，每一包都還是往下掉
        let base = max(pile, split + Double(rise))
        let wait = cue.tapped ? Art.tapWait : 0
        let usualBurst = seats.isEmpty ? Art.emptyWait : wait + PixelDrop.time(
            falling: split - cue.from,
            speed: cue.speed,
            gravity: gravity
        )
        let burst = cue.opens ?? usualBurst
        self.cue = cue
        self.gravity = gravity
        self.split = split
        self.burst = burst
        parcels = seats.enumerated().map { index, seat in
            let foot = max(split, base - Double(seat.level * Art.parcelTall))
            let leaves = burst + Double(index) * Art.parcelGap
            let fall = PixelDrop.time(
                falling: foot - split,
                speed: Art.parcelSpeed * pace,
                gravity: gravity
            )
            return PixelParcel(seat: seat, leaves: leaves, lands: leaves + fall, foot: foot)
        }
    }

    /// 幾份疊幾包：十份一包，最少一包、最多 parcelMost 包；0 份沒有
    static func seats(_ amount: Int) -> [ParcelSeat] {
        guard amount > 0 else { return [] }
        let count = (Double(amount) / Double(Art.perParcel)).rounded()
        let most = min(Art.parcelMost, Art.piles.count)
        return Art.piles[Int(min(Double(most), max(1, count))) - 1]
    }

    /// 全部落地的時刻；沒有物資時是村民開始動之後一下下
    var full: Double {
        parcels.map(\.lands).max() ?? burst + Art.fadeTime
    }

    /// 往下掉 falling 格要幾秒，一開始有 speed 這麼快
    private static func time(falling: Double, speed: Double, gravity: Double) -> Double {
        let drop = max(0, falling)
        let last: Double = speed * speed + 2 * gravity * drop
        return (last.squareRoot() - speed) / gravity
    }

    /// +N 這一格在哪；碎開了、淡掉了、開包的那一趟是 nil
    func token(at past: Double) -> PixelTokenSpot? {
        guard cue.opens == nil else { return nil }
        guard past.isFinite, past >= 0 else { return PixelTokenSpot(row: cue.from) }
        guard !parcels.isEmpty else {
            let left = 1 - past / Art.fadeTime
            return left > 0 ? PixelTokenSpot(row: cue.from, fade: left) : nil
        }
        guard past < burst else { return nil }
        let lift = cue.tapped ? Art.tapLift : 0
        let wait = cue.tapped ? Art.tapWait : 0
        if past < wait {
            let turn: Double = past / wait * Double.pi / 2
            return PixelTokenSpot(row: cue.from - lift * sin(turn))
        }
        let fall = past - wait
        let raised = lift * max(0, 1 - fall / Art.tapSettle)
        let went: Double = cue.speed * fall + gravity * fall * fall / 2
        return PixelTokenSpot(row: cue.from - raised + went)
    }

    /// 還在往下掉的那一包：腳在第幾格、掉了幾成
    func falling(_ parcel: PixelParcel, at past: Double) -> (foot: Double, share: Double) {
        let run = max(0, past - parcel.leaves)
        let speed = Art.parcelSpeed * PixelDash.pace(cols: cue.cols)
        let foot = split + speed * run + gravity * run * run / 2
        let whole = parcel.lands - parcel.leaves
        return (min(parcel.foot, foot), whole > 0 ? min(1, run / whole) : 1)
    }

    /// 這一格數字已經加了幾份：落地幾包就加幾包的，最後一包落地剛好等於總數
    func got(at past: Double) -> Int {
        guard !parcels.isEmpty else { return 0 }
        let landed = parcels.filter { past >= $0.lands }.count
        guard landed < parcels.count else { return cue.amount }
        return Int(Double(cue.amount) * Double(landed) / Double(parcels.count))
    }

    /// 數字這一格要不要往上跳一格
    func hops(at past: Double) -> Bool {
        parcels.contains { past >= $0.lands && past < $0.lands + Art.hopTime }
    }

    /// 第一包落地時整個場景上下挪幾點
    func shake(at past: Double) -> Double {
        guard let first = parcels.first?.lands else { return 0 }
        let run = past - first
        guard run >= 0, run < Art.shakeTime else { return 0 }
        return run < Art.shakeHalf ? Art.shakeDown : Art.shakeBack
    }
}
