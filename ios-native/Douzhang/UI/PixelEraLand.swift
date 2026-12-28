import Foundation

private typealias Art = Tokens.Era

/// 一排地換位置的時間表。腳在第幾個螢幕像素，跟 PixelFieldGrid.foot 同一種。
struct PixelEraLane: Equatable {
    /// 第幾排（0 最後面）
    let row: Int
    let from: Int
    let into: Int
    let pitches: [Int]
    /// 圈到的時刻
    let sweeps: Double
    /// 原本畫面上沒有這一排
    let isFresh: Bool

    var moves: Bool {
        from != into
    }

    /// 這一排不再變的時刻：會動的等落地壓完，淡進來的等淡完，其他的只有房子閃白那一下。
    /// 一排的高變了也算會動
    var settles: Double {
        if moves || pitches.first != pitches.last {
            return sweeps + Art.hopSquashEnd
        }
        return sweeps + (isFresh ? Art.rowFade : Art.houseFlash)
    }

    static func list(_ cue: PixelEraCue, wave: PixelEraWave) -> [PixelEraLane] {
        (0 ..< cue.now.rows).map { row in
            let isFresh = row >= cue.was.rows
            let into = cue.now.foot(row: row)
            let from = isFresh ? into : cue.was.foot(row: row)
            return PixelEraLane(
                row: row,
                from: from,
                into: into,
                pitches: [isFresh ? cue.now.pitch : cue.was.pitch, cue.now.pitch],
                sweeps: wave.swept(col: Double(wave.middle), foot: from),
                isFresh: isFresh
            )
        }
    }
}

/// 一排地這一格的樣子。
struct PixelEraRow: Equatable {
    /// 腳在第幾個螢幕像素、一排幾格高（還沒開墾的那塊淡色照它畫）
    var foot: Int
    var pitch: Int
    /// 房子離地幾格、壓扁幾格、閃白；「＋」與淡色那塊不跟著跳、不閃
    var lift = 0
    var squash = 0
    var isFlash = false
    /// 整排幾成濃：原本沒有的那一排淡進來
    var fade = 1.0
}

/// 一塊地翻開到哪了。
enum PixelEraPatch: Equatable {
    /// 這次沒有要翻開，照真的狀態畫
    case usual
    /// 真的狀態已經是空地，畫面先照還沒開墾的畫
    case shut
    /// 翻開了：isFlash 那幾格整塊閃白，isGold 時「＋」是金色；都不是就是平常的「＋」
    case open(isFlash: Bool, isGold: Bool)
}

extension PixelEraPlan {
    /// 第 row 排這一格在哪。畫面上沒有的那一排是 nil
    func row(_ row: Int, at past: Double) -> PixelEraRow? {
        guard lanes.indices.contains(row) else { return nil }
        let lane = lanes[row]
        let run = clock(past) - lane.sweeps
        let share = PixelTurn.part(run, from: 0, over: Art.hopTime)
        let unit = max(1, cue.now.unit)
        let cells = Double((lane.into - lane.from) / unit) * PixelTurn.smooth(share)
        var found = PixelEraRow(
            foot: lane.from + Int(cells.rounded()) * unit,
            pitch: share > 0.5 ? lane.pitches[1] : lane.pitches[0],
            isFlash: run >= 0 && run < Art.houseFlash,
            fade: lane.isFresh ? PixelTurn.part(run, from: 0, over: Art.rowFade) : 1
        )
        if lane.moves {
            found.lift = Int((sin(share * Double.pi) * Art.hopHigh).rounded())
            found.squash = run >= Art.hopTime && run < Art.hopSquashEnd ? 1 : 0
        }
        return found
    }

    /// 第 plot 塊地翻開了沒
    func patch(_ plot: Int, at past: Double) -> PixelEraPatch {
        guard let opens = PixelEraPlan.opens(plot, cue: cue) else { return .usual }
        let run = clock(past) - opens
        guard run >= 0 else { return .shut }
        return .open(isFlash: run < Art.rowFlash, isGold: run < Art.rowGold)
    }

    /// 這次多開的地幾秒翻開：從中間往外，左右一對一起。這次沒有要翻開的是 nil
    static func opens(_ plot: Int, cue: PixelEraCue) -> Double? {
        let columns = max(1, TribeRule.gridColumns)
        guard plot >= 0 else { return nil }
        // 樹已經開出來的那幾排不是這次開的，不能先蓋起來再翻開
        let fresh = max(cue.land, TribeRule.openRows(cue.from))
            ..< max(cue.land, TribeRule.openRows(cue.into))
        guard fresh.contains(plot / columns) else { return nil }
        let column = plot % columns
        let half = columns / 2
        let rank = column < half ? half - 1 - column : column - half
        return Art.rowAt + Double(rank) * Art.rowGap
    }
}
