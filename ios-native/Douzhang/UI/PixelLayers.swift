import Foundation

private typealias Art = Tokens.Layers

/// 蓋房子這一格的樣子。rows 是已經放穩的最下面幾列；fresh 是新的那一層有幾列，正離地一格往下落。
struct PixelLayersFrame: Equatable {
    var rows = 0
    var fresh = 0
    /// 架子的柱子幾格高（0 是沒有）、有沒有橫的那一條（離頂 barDrop 格）
    var posts = 0
    var hasBar = false
    /// 還沒開始疊：空地那個「＋」在閃，這一下是不是亮的
    var isBlink = false
    var squash = 0
    var isFlash = false
    /// 離地的那一層往旁邊偏幾格（負的是左邊）
    var sway = 0

    /// 圖的第 row 列（0 是最上面，一共 tall 列）這一格畫在第幾列；還沒疊到的是 nil。
    /// 壓扁的時候抽掉中間一列，上面的往下補，像素還是整齊的
    func settled(_ row: Int, tall: Int) -> Int? {
        guard row >= tall - rows else { return nil }
        guard squash > 0 else { return row }
        let flat = tall / 2
        return row == flat ? nil : row < flat ? row + squash : row
    }

    /// 正離地的那一層。連底下那一列一起往上挪一格畫，中間才不會空一條
    func falling(_ row: Int, tall: Int) -> Int? {
        guard fresh > 0, row >= tall - rows - fresh, row <= tall - rows else { return nil }
        return row - 1
    }
}

/// 蓋房子的時間表：從原本蓋到的那幾列一層一層疊到這次蓋到的那幾列。整棟從空地蓋是六層；
/// 只送了一部分的層數照比例少，疊完把架子收掉，不壓、不閃。秒數從開始疊起算（past）。
struct PixelLayers: Equatable {
    /// 整張圖幾列、原本蓋到幾列、這次蓋到幾列
    let tall: Int
    let from: Int
    let into: Int
    let steps: Int

    init(tall: Int, from: Int = 0, into: Int? = nil) {
        let most = max(0, tall)
        let goal = min(most, max(0, into ?? most))
        self.tall = most
        self.into = goal
        self.from = min(goal, max(0, from))
        let share = most > 0 ? Double(goal - self.from) / Double(most) : 0
        steps = max(1, Int((Double(Art.steps) * share).rounded(.up)))
    }

    /// 這次就蓋好了
    var isWhole: Bool {
        into == tall
    }

    /// 疊到最後一層、架子倒完的時刻。蓋好的那一下（閃、壓、揚灰、村民跳、輕震）從 done 開始
    var raised: Double {
        Art.blinkTime + Double(steps) * Art.stepTime
    }

    var done: Double {
        raised + Art.fallTime
    }

    /// 第 step 層（從 0 數）放上去的時刻：揚一點灰、敲一下
    func knock(_ step: Int) -> Double {
        Art.blinkTime + Double(step) * Art.stepTime
    }

    func frame(at past: Double) -> PixelLayersFrame {
        guard past.isFinite, past >= 0 else { return PixelLayersFrame(rows: from) }
        if past < Art.blinkTime {
            let isBlink = Int(past / Art.blinkStep) % 2 == 1
            return PixelLayersFrame(rows: from, isBlink: from == 0 && isBlink)
        }
        if past >= done {
            return finished(at: past - done)
        }
        let turn = (past - Art.blinkTime) / Art.stepTime
        let step = min(steps - 1, Int(turn))
        let shown = past >= raised ? into : height(after: step + 1)
        let settled = height(after: step)
        let part = turn - Double(step)
        let isAir = past < raised && part < Art.airShare
        let posts = postTall(shown: shown, past: past)
        return PixelLayersFrame(
            rows: isAir ? settled : shown,
            fresh: isAir ? shown - settled : 0,
            posts: posts,
            hasBar: past < raised && posts > Art.barDrop,
            sway: isAir ? (step % 2 == 0 ? -Art.sway : Art.sway) : 0
        )
    }

    /// 疊完 step 層一共幾列：每一層差不多高，最後一層剛好到 into
    func height(after step: Int) -> Int {
        let share = Double(step) / Double(steps)
        return from + Int((Double(into - from) * share).rounded())
    }

    /// 架子比蓋到的地方高一點；疊滿之後越倒越快
    private func postTall(shown: Int, past: Double) -> Int {
        let high = min(tall + Art.postOver, shown + Art.postLift)
        let fall = max(0, past - raised) / Art.fallTime
        return max(0, high - Int((fall * fall * Double(high)).rounded()))
    }

    private func finished(at past: Double) -> PixelLayersFrame {
        guard isWhole, tall > 0 else { return PixelLayersFrame(rows: into) }
        return PixelLayersFrame(
            rows: into,
            squash: past < Art.squashTime ? 1 : 0,
            isFlash: past < Art.flashTime
        )
    }

    /// 蓋好之後第 place 個村民這一格跳幾格高；還沒輪到、跳完了是 nil。past 從 done 起算
    static func cheer(_ place: Int, at past: Double) -> Int? {
        let run = past - Double(place) * Art.cheerGap
        guard run >= 0, run < Art.cheerTime else { return nil }
        let part = PixelStroll.fraction(run / Art.cheerLap)
        guard part < 0.5 else { return 0 }
        return Int((sin(part * 2 * Double.pi) * Art.cheerHigh).rounded())
    }

    /// 蓋好之後 count 個村民全部跳完要幾秒
    static func cheerEnds(_ count: Int) -> Double {
        count > 0 ? Double(count - 1) * Art.cheerGap + Art.cheerTime : 0
    }
}
