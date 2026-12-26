import Foundation

private typealias Art = Tokens.Kneel

/// 一個人從 from 跑到 into（都是第幾格）：goes 秒起跑，加速到全速，到了就停。
/// pace 是這個畫面比原型寬幾倍，速度跟著放大。
struct PixelDash: Equatable {
    var from: Double
    var into: Double
    var goes: Double
    var pace: Double

    /// 原型 150 格寬是 1；壞掉的寬度也不會是 0
    static func pace(cols: Int) -> Double {
        Double(max(1, cols)) / Art.baseCols
    }

    var length: Double {
        abs(into - from)
    }

    var isLeft: Bool {
        into < from
    }

    /// 幾秒跑到
    var reached: Double {
        let speed = Art.runSpeed * pace
        let near = speed * Art.runRamp / 2
        guard length > near else { return goes + (2 * length * Art.runRamp / speed).squareRoot() }
        return goes + Art.runRamp + (length - near) / speed
    }

    func col(at past: Double) -> Double {
        guard past > goes else { return from }
        guard past < reached else { return into }
        let speed = Art.runSpeed * pace
        let run = past - goes
        let slow: Double = speed * run * run / Art.runRamp / 2
        let fast: Double = speed * (run - Art.runRamp / 2)
        let went = min(length, run < Art.runRamp ? slow : fast)
        return isLeft ? from - went : from + went
    }

    /// 還沒跑到時的樣子：兩格輪流，腳併起來那一格離地。只差幾步的走過去。
    func gait(at past: Double) -> PixelGait {
        let spot = col(at: past)
        guard length >= Art.runLeast
        else { return PixelGait(col: spot, move: .stand, isLeft: isLeft) }
        let isWide = Int(max(0, min(past, reached) - goes) / Art.runStep) % 2 == 1
        return PixelGait(
            col: spot,
            move: isWide ? .runWide : .runNarrow,
            isLeft: isLeft,
            lift: isWide ? 0 : 1
        )
    }

    /// 由左到右排好的一排人各自什麼時候起跑（from 與 into 都由左到右）：近的先跑。
    /// 往同一邊跑的，前面那個先動，後面的才不會穿過他；反方向的兩個人路線本來就不重疊。
    static func lined(_ row: [PixelDash], seeds: [Int], after start: Double) -> [PixelDash] {
        var row = row
        let near = row.indices.sorted { left, right in
            row[left].length == row[right].length
                ? left < right : row[left].length < row[right].length
        }
        for (order, spot) in near.enumerated() {
            let seed = seeds.indices.contains(spot) ? seeds[spot] : spot
            row[spot].goes = start + Double(order) * Art.turnGap
                + PixelStroll.scatter(seed + 1) * Art.turnJitter
        }
        for spot in row.indices.dropFirst() where row[spot].isLeft && row[spot - 1].isLeft {
            row[spot].goes = max(row[spot].goes, row[spot - 1].goes + Art.tailGap)
        }
        let rights = row.indices.dropLast().filter { !row[$0].isLeft && !row[$0 + 1].isLeft }
        for spot in rights.reversed() {
            row[spot].goes = max(row[spot].goes, row[spot + 1].goes + Art.tailGap)
        }
        return row
    }
}

/// 拜完走回自己本來該在的地方：那個地方一直在動，走得比它快，追上了就照平常走。
struct PixelHomeward: Equatable {
    var from: Double
    /// 幾秒開始走
    var leaves: Double
    var pace: Double

    /// 追上了是 nil。goal 是平常此刻該在第幾格
    func col(at past: Double, goal: Double) -> Double? {
        let went = max(0, past - leaves) * Art.backSpeed * pace
        let gap = goal - from
        guard went < abs(gap) else { return nil }
        return from + (gap < 0 ? -went : went)
    }

    func gait(_ index: Int, at past: Double, goal: Double) -> PixelGait? {
        guard let spot = col(at: past, goal: goal) else { return nil }
        let feet = max(0, past - leaves) / Art.backStep + PixelStroll.scatter(index)
        let isStep = Int(min(feet, Art.farRow)) % 2 == 1
        return PixelGait(col: spot, move: isStep ? .step : .stand, isLeft: goal < from)
    }

    /// 幾秒追上：goal 給一個時刻回那一刻該在第幾格
    func ends(goal: (Double) -> Double) -> Double {
        var past = leaves
        while past < leaves + Art.backMost, col(at: past, goal: goal(past)) != nil {
            past += Art.backScan
        }
        return past
    }
}
