import Foundation

private typealias Move = Tokens.SackFx

/// 一張光芒長什麼樣子：同樣的只算一次（SackRayBook）。
struct SackRayLook: Hashable {
    /// 第幾級的顏色
    var level: Int
    /// 光芒幾格長、幾道、轉到第幾格
    var reach: Double
    var beams: Int
    var turn: Int
    /// 整張塗中心那個最亮的色
    var isWhite: Bool
}

/// 光芒這一格：哪一張，外面那一圈在幾格（沒有是 nil）。
struct SackRays: Equatable {
    var look: SackRayLook
    var ring: Double?
}

/// 光芒一格一格是什麼顏色。只存光芒佔到的那一塊，左上角在場景的第幾格。
struct SackRayGrid: Equatable {
    /// 不畫、中心、亮的、深的
    enum Ink: UInt8 {
        case clear, core, light, deep
    }

    let left: Int
    let top: Int
    let cols: Int
    let rows: Int
    let inks: [Ink]

    /// 中心在第 x、y 格，超出場景（wide × tall）的不算。照原型的 rays()
    init(_ look: SackRayLook, x: Int, y: Int, wide: Int, tall: Int) {
        let far = Int(look.reach.rounded(.up)) + 1
        let left = max(0, x - far)
        let top = max(0, y - far)
        let cols = max(0, min(wide, x + far + 1) - left)
        let rows = max(0, min(tall, y + far + 1) - top)
        var inks: [Ink] = []
        inks.reserveCapacity(cols * rows)
        for row in top ..< top + rows {
            for col in left ..< left + cols {
                let isEven = (col + row) % 2 == 0
                inks.append(Self.ink(look, across: col - x, down: row - y, isEven: isEven))
            }
        }
        self.left = left
        self.top = top
        self.cols = cols
        self.rows = rows
        self.inks = inks
    }

    /// 離中心橫的、直的各幾格的那一格
    private static func ink(
        _ look: SackRayLook,
        across: Int,
        down: Int,
        isEven: Bool
    ) -> Ink {
        let side = Double(across)
        let fall = Double(down)
        let far = (side * side + fall * fall).squareRoot()
        guard far > max(Move.coreLeast, look.reach * Move.coreShare) else { return .core }
        guard far <= look.reach else { return .clear }
        let sector = Double.pi / Double(look.beams)
        let turned = atan2(fall, side) + Double(look.turn) * sector / Double(Move.turnParts)
        let whole = 2 * Double.pi
        let angle = turned - (turned / whole).rounded(.down) * whole
        let part = Int(angle / sector)
        guard part % 2 == 0 else { return .clear }
        let long = part % 4 == 0 ? look.reach : look.reach * Move.shortBeam
        guard far <= long, far <= long * Move.loosePart || isEven else { return .clear }
        if look.isWhite {
            return .core
        }
        return far < long * Move.lightPart ? .light : .deep
    }
}

extension SackPlan {
    /// 包後面的光芒；光還沒出來、爆開收掉之後是 nil
    func rays(at past: Double) -> SackRays? {
        let over = hit + SackPlan.seconds(Tokens.Sack.dawnWaitMs)
        guard !cue.isStill, past < over,
              let level = tiers.lastIndex(where: { past >= $0 }) else { return nil }
        let run = past - tiers[level]
        let tone = Tokens.Sack.tones[level]
        let before = level > 0 ? Tokens.Sack.tones[level - 1].reach : Move.firstReach
        let share = SackPlan.stepped(run, from: 0, ms: Move.growMs, steps: Move.growSteps)
        let isLast = past >= reveal
        let reach = before + (tone.reach - before) * share
        let ringTime = SackPlan.seconds(Move.ringMs)
        let wide = Move.ringFrom + (tone.reach * Move.ringOver - Move.ringFrom) * run / ringTime
        return SackRays(
            look: SackRayLook(
                level: level,
                reach: isLast ? reach * Move.burst : reach,
                beams: tone.beams,
                turn: SackPlan.turn(past),
                isWhite: isLast || run < SackPlan.seconds(Move.whiteMs)
            ),
            ring: run < ringTime ? wide : nil
        )
    }

    /// 稀有的東西後面的光芒
    func rareRays(at past: Double) -> SackRays? {
        guard !cue.isStill, let rare, past >= rare.from, past < rare.flies else { return nil }
        let share = SackPlan.stepped(
            past, from: rare.from, ms: Move.rareGrowMs, steps: Move.growSteps
        )
        let run = past - rare.shows
        let isShown = run >= 0
        let grown = Move.rareFrom + (Move.rareInto - Move.rareFrom) * share
        let ringTime = SackPlan.seconds(Move.rareRingMs)
        let wide = Move.rareRingFrom + (Move.rareRingInto - Move.rareRingFrom) * run / ringTime
        return SackRays(
            look: SackRayLook(
                level: SackGrade.s.rawValue,
                reach: isShown ? Move.rareReach : grown,
                beams: Move.rareBeams,
                turn: SackPlan.turn(past),
                isWhite: isShown && run < SackPlan.seconds(Move.whiteMs)
            ),
            ring: isShown && run < ringTime ? wide : nil
        )
    }

    /// 轉到第幾格。長短四道一輪，轉回一樣的就用同一張
    private static func turn(_ past: Double) -> Int {
        Int(max(0, past) / seconds(Move.turnMs)) % (4 * Move.turnParts)
    }
}
