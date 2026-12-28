import Foundation

private typealias Move = Tokens.SackFx

/// 碎片、光點、星星的一顆：左上角在第幾格、幾格見方、哪個顏色。
struct SackSpark: Equatable {
    /// 這趟的標籤色、哪一級光的亮色、深色、中心色、白
    enum Ink: Equatable {
        case goods, white
        case light(Int), deep(Int), core(Int)
    }

    var col: Int
    var row: Int
    var side = 1
    var ink: Ink
}

/// 開包飛出來的那些東西。先照固定的種子把每一顆的方向與快慢排好，之後每一格只看第幾秒算在哪。
struct SackSparks: Equatable {
    private struct Star: Equatable {
        var col, row: Double
        var phase: Int
    }

    private struct Mote: Equatable {
        var born, col, drift, rise: Double
        var ink: SackSpark.Ink
    }

    /// 爆出來的一顆：每秒往右、往下幾格
    private struct Bit: Equatable {
        var across, down: Double
        var side: Int
        var ink: SackSpark.Ink
    }

    private struct Fall: Equatable {
        var born, col, speed, sway: Double
        var side: Int
        var ink: SackSpark.Ink
    }

    private let plan: SackPlan
    /// 光芒的中心、稀有的東西在第幾格
    private let middle: Double
    private let core: Double
    private let rareRow: Double
    private let stars: [Star]
    private let motes: [Mote]
    private let bits: [Bit]
    private let falls: [Fall]
    private let bursts: [Bit]

    init(_ plan: SackPlan, place: SackPlace) {
        let level = plan.cue.grade.rawValue
        let cols = Double(place.stage.cols)
        self.plan = plan
        middle = Double(place.stage.cols / 2)
        core = Double(place.core)
        rareRow = Double(place.rareRow)
        guard !plan.cue.isStill else {
            (stars, motes, bits, falls, bursts) = ([], [], [], [], [])
            return
        }
        stars = level == SackGrade.s.rawValue
            ? SackSparks.stars(cols: cols, rows: Double(place.stage.rows)) : []
        motes = SackSparks.motes(plan, middle: middle)
        bits = SackSparks.bits(level)
        falls = SackSparks.falls(level, cols: cols, from: plan.hit)
        bursts = plan.rare == nil ? [] : SackSparks.bursts()
    }

    // MARK: 這一格

    /// 這一格看得到的每一顆。演完是空的
    func list(at past: Double) -> [SackSpark] {
        twinkles(past) + rising(past) + flying(past) + falling(past) + bursting(past)
    }

    /// 藕紫光亮著時的星星：一閃一閃，最亮的那一拍是十字
    private func twinkles(_ past: Double) -> [SackSpark] {
        let over = plan.hit + SackPlan.seconds(Tokens.Sack.dawnWaitMs)
        guard let from = plan.tiers.last, past >= from, past < over else { return [] }
        let beat = Int(past / SackPlan.seconds(Move.starMs))
        let level = SackGrade.s.rawValue
        return stars.flatMap { star -> [SackSpark] in
            let step = (beat + star.phase) % 4
            guard step < 2 else { return [] }
            let col = Int(star.col.rounded())
            let row = Int(star.row.rounded())
            let dot = SackSpark(col: col, row: row, ink: .core(level))
            guard step == 0 else { return [dot] }
            let arms = [(-1, 0), (1, 0), (0, -1), (0, 1)]
            return [dot] + arms.map { SackSpark(col: col + $0.0, row: row + $0.1, ink: .white) }
        }
    }

    /// 光亮著時往上冒的光點
    private func rising(_ past: Double) -> [SackSpark] {
        let life = SackPlan.seconds(Move.moteLife)
        return motes.compactMap { mote in
            let share = (past - mote.born) / life
            guard share >= 0, share < 1 else { return nil }
            return SackSpark(
                col: Int((mote.col + mote.drift * share).rounded()),
                row: Int((core - Move.moteLift - mote.rise * share).rounded()),
                ink: mote.ink
            )
        }
    }

    /// 字母蓋到那一下，包裡的東西爆出來
    private func flying(_ past: Double) -> [SackSpark] {
        let run = past - plan.hit
        guard run >= 0, run < SackPlan.seconds(Move.bitsMs) else { return [] }
        return bits.map { spread($0, run: run, row: core - Move.bitLift, fall: Move.bitFall) }
    }

    /// 稀有的東西亮相時散開的
    private func bursting(_ past: Double) -> [SackSpark] {
        guard let rare = plan.rare, past >= rare.shows, past < rare.flies else { return [] }
        let run = past - rare.shows
        return bursts.map { spread($0, run: run, row: rareRow, fall: Move.sparkFall) }
    }

    private func spread(_ bit: Bit, run: Double, row: Double, fall: Double) -> SackSpark {
        let down: Double = bit.down * run + fall * run * run
        return SackSpark(
            col: Int((middle + bit.across * run).rounded()),
            row: Int((row + down).rounded()),
            side: bit.side,
            ink: bit.ink
        )
    }

    /// A、S 從上面飄下來的
    private func falling(_ past: Double) -> [SackSpark] {
        falls.enumerated().compactMap { index, fall in
            let run = past - fall.born
            guard run >= 0, run < SackPlan.seconds(Move.fallMs) else { return nil }
            let turn: Double = run * 1000 / Move.fallSwayMs + Double(index)
            return SackSpark(
                col: Int((fall.col + sin(turn) * fall.sway).rounded()),
                row: Int((fall.speed * run).rounded()) - 2,
                side: fall.side,
                ink: fall.ink
            )
        }
    }
}

/// 一開始排好的那幾串，照原型 drawFx() 的亂數與先後。
extension SackSparks {
    private static func stars(cols: Double, rows: Double) -> [Star] {
        var dice = SackRandom(Move.seed &* 977 &+ UInt32(SackGrade.s.rawValue))
        return (0 ..< Move.stars).map { _ in
            let col = Move.starSide + dice.next() * (cols - Move.starSide * 2)
            let row = Move.starTop + dice.next() * (rows - Move.starTop - Move.starFoot)
            return Star(col: col, row: row, phase: Int(dice.next() * 4))
        }
    }

    private static func motes(_ plan: SackPlan, middle: Double) -> [Mote] {
        var dice = SackRandom(Move.seed &* 31 &+ 5)
        var found: [Mote] = []
        var born = plan.tiers.first ?? plan.reveal
        while born < plan.reveal {
            let level = plan.tiers.lastIndex { born >= $0 } ?? 0
            let wide = Move.moteWide + Double(level) * Move.moteMore
            let col = middle + (dice.next() - 0.5) * wide
            let drift = (dice.next() - 0.5) * Move.moteDrift
            let rise = Move.moteRise + dice.next() * Move.moteHigh
            let ink: SackSpark.Ink = found.count % 3 == 0 ? .core(level) : .light(level)
            found.append(Mote(born: born, col: col, drift: drift, rise: rise, ink: ink))
            born += SackPlan.seconds(Move.moteMs - level * Move.moteLess)
        }
        return found
    }

    private static func bits(_ level: Int) -> [Bit] {
        var dice = SackRandom(Move.seed &* 131 &+ 9)
        let inks: [SackSpark.Ink] = [.goods, .light(2), .deep(level), .goods, .core(level)]
        return (0 ..< Move.bits[level]).map { _ in
            let angle = -Double.pi * (Move.bitEdge + dice.next() * Move.bitSpan)
            let speed = Move.bitSlow + dice.next() * Move.bitFast
            let side = dice.next() < Move.bitBig ? 2 : 1
            let ink = inks[min(inks.count - 1, Int(dice.next() * Double(inks.count)))]
            return Bit(across: cos(angle) * speed, down: sin(angle) * speed, side: side, ink: ink)
        }
    }

    private static func falls(_ level: Int, cols: Double, from start: Double) -> [Fall] {
        var dice = SackRandom(Move.seed &* 53 &+ 3)
        let gold: [SackSpark.Ink] = [.light(2), .deep(2), .white]
        let inks = level == SackGrade.s.rawValue ? [.light(2), .deep(2), .deep(3), .white] : gold
        return (0 ..< Move.falls[level]).map { index in
            let born = start + dice.next() * SackPlan.seconds(Move.fallBornMs)
            let col = dice.next() * cols
            let speed = Move.fallSlow + dice.next() * Move.fallFast
            let sway = dice.next() * Move.fallSway
            return Fall(
                born: born,
                col: col,
                speed: speed,
                sway: sway,
                side: index % 5 == 0 ? 2 : 1,
                ink: inks[index % inks.count]
            )
        }
    }

    private static func bursts() -> [Bit] {
        var dice = SackRandom(Move.seed &* 71 &+ 1)
        let inks: [SackSpark.Ink] = [.light(2), .white, .deep(3)]
        return (0 ..< Move.sparks).map { index in
            let angle = dice.next() * Double.pi * 2
            let speed = Move.sparkSlow + dice.next() * Move.sparkFast
            return Bit(
                across: cos(angle) * speed,
                down: sin(angle) * speed,
                side: index % 4 == 0 ? 2 : 1,
                ink: inks[index % inks.count]
            )
        }
    }
}

/// 原型用的那個亂數（mulberry32）：同一個種子永遠是同一串。
struct SackRandom {
    private var seed: UInt32

    init(_ seed: UInt32) {
        self.seed = seed
    }

    /// 0 到 1（不含 1）
    mutating func next() -> Double {
        seed = seed &+ 0x6D2B_79F5
        var mix = (seed ^ (seed >> 15)) &* (seed | 1)
        mix ^= mix &+ ((mix ^ (mix >> 7)) &* (mix | 61))
        return Double(mix ^ (mix >> 14)) / 4_294_967_296
    }
}
