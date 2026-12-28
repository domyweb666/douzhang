import Foundation

private typealias Art = Tokens.Sack

/// 這一包要演的全部。
struct SackCue: Equatable {
    /// 按下「收下」的時刻（秒，跟 PixelKneelCue.start 同一個）
    var start: Double
    var grade: SackGrade
    /// 這趟自己換到的、房子給的、多帶的，各幾份
    var base: Int
    var tech: Int
    var extra: Int
    /// 這一包多的那一樣；C、B、A 與都拿過了的 S 是 nil
    var rare: SackRare?
    /// 揭曉前輪著閃的那幾樣（SackRule.teases）
    var teases: [SackRare]
    var isStill: Bool

    var total: Int {
        base + tech + extra
    }
}

/// 開包的時間表。純函式：給等級與有沒有稀有的東西，每一拍的時刻就排好了，
/// 畫的那邊只問「從按下起算第幾秒」，不記前一格。單位秒。這一格長什麼樣子在 SackLook.swift。
struct SackPlan: Equatable {
    let cue: SackCue
    /// 包落到中間；壓扁一格之後光出來＝tiers 的第一個
    let lands: Double
    /// 每一級光幾秒亮起來，有幾級就幾個
    let tiers: [Double]
    /// 字母開始蓋下來、蓋到（祭拜的起點）、開始縮回面板
    let reveal: Double
    let hit: Double
    let leaves: Double
    /// 面板到位，保底那一行開始數；數完
    let panel: Double
    let baseEnds: Double
    /// 多帶的那一行；C 是 nil
    let extra: Double?
    let extraEnds: Double
    /// 稀有的東西開始輪、亮相、開始飛、進到面板；沒有是 nil
    let rare: SackRareTimes?
    /// 整段排完的時刻（減少動態也照排，拿來畫最後的樣子）
    let last: Double
    /// 演完的時刻：減少動態只有淡入那一下
    let ends: Double

    init(_ cue: SackCue) {
        let level = cue.grade.rawValue
        var clock = Art.tossMs + Art.squashMs
        var tiers: [Int] = []
        for wait in Art.tierMs.prefix(level + 1) {
            tiers.append(clock)
            clock += wait
        }
        let hit = clock + Art.stampMs
        let panel = hit + Art.stayMs + Art.shrinkMs
        let baseEnds = panel + Art.baseMs
        let extra = level > 0 ? baseEnds + Art.rowGapMs : nil
        let extraEnds = extra.map { $0 + Art.extraMs } ?? baseEnds
        let rare = cue.rare.map { found in
            SackRareTimes(from: extraEnds + Art.rareGapMs, spins: SackPlan.spins(cue, found))
        }
        self.cue = cue
        self.tiers = tiers.map(SackPlan.seconds)
        self.extra = extra.map(SackPlan.seconds)
        self.rare = rare
        lands = SackPlan.seconds(Art.tossMs)
        reveal = SackPlan.seconds(clock)
        self.hit = SackPlan.seconds(hit)
        leaves = SackPlan.seconds(hit + Art.stayMs)
        self.panel = SackPlan.seconds(panel)
        self.baseEnds = SackPlan.seconds(baseEnds)
        self.extraEnds = SackPlan.seconds(extraEnds)
        last = SackPlan.seconds((rare?.settledMs ?? extraEnds) + Art.tailMs)
        ends = cue.isStill ? Art.stillTime : last
    }

    static func seconds(_ milliseconds: Int) -> Double {
        Double(milliseconds) / 1000
    }

    /// 每一張閃多久；只剩這一樣沒拿就不輪，直接亮相
    private static func spins(_ cue: SackCue, _ rare: SackRare) -> [Int] {
        cue.teases.contains { $0 != rare } ? Art.spinMs : []
    }

    // MARK: 光與數字

    /// 現在亮到第幾級光（0 起）；還沒出來、已經爆開了是 nil。減少動態沒有光
    func tier(at past: Double) -> Int? {
        guard !cue.isStill, past < hit else { return nil }
        return tiers.lastIndex { past >= $0 }
    }

    /// 物資條這一刻加到幾份。最後剛好等於總數
    func got(at past: Double) -> Int {
        let now = counts(at: past)
        return now.base + now.tech + now.extra
    }

    /// 面板上三行各數到幾
    func counts(at past: Double) -> SackCounts {
        guard !cue.isStill else {
            return SackCounts(base: cue.base, tech: cue.tech, extra: cue.extra)
        }
        let first = SackPlan.eased(past, from: panel, into: baseEnds)
        let more = extra.map { SackPlan.eased(past, from: $0, into: extraEnds) } ?? 1
        return SackCounts(
            base: Int((Double(cue.base) * first).rounded()),
            tech: Int((Double(cue.tech) * first).rounded()),
            extra: Int((Double(cue.extra) * more).rounded())
        )
    }

    /// 走了幾成（0 到 1）；一開始快、越後面越慢
    static func eased(_ past: Double, from: Double, into: Double) -> Double {
        let left = 1 - part(past, from: from, over: into - from)
        return 1 - left * left
    }

    /// 走了幾成（0 到 1）
    static func part(_ past: Double, from: Double, over: Double) -> Double {
        guard past.isFinite, over > 0 else { return past > from ? 1 : 0 }
        return min(1, max(0, (past - from) / over))
    }
}

/// 面板上三行各數到幾份。
struct SackCounts: Equatable {
    var base = 0
    var tech = 0
    var extra = 0
}

/// 稀有的東西那一段的時刻（秒）。
struct SackRareTimes: Equatable {
    let from: Double
    /// 每一張到第幾秒為止；不輪是空的
    let turns: [Double]
    let shows: Double
    let flies: Double
    let settles: Double
    let settledMs: Int

    init(from start: Int, spins: [Int]) {
        var clock = start
        var turns: [Int] = []
        for wait in spins {
            clock += wait
            turns.append(clock)
        }
        settledMs = clock + Art.showMs + Art.flyMs
        from = SackPlan.seconds(start)
        self.turns = turns.map(SackPlan.seconds)
        shows = SackPlan.seconds(clock)
        flies = SackPlan.seconds(clock + Art.showMs)
        settles = SackPlan.seconds(settledMs)
    }
}
