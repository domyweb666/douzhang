import Foundation

private typealias Art = Tokens.Breeze

/// 雲飄到哪、哪一棵樹在晃。只看時刻算，不用亂數、不存狀態：
/// 換頁、按開始、換時代時前後兩個畫面問同一個時刻，位置自然接得上。
/// 每一種都答得出「下一次變是什麼時候」，畫面只在那一刻重畫（PixelBreezeTimes）。
enum PixelBreeze {
    /// 樹梢歪掉的那一棵：第幾棵、往右（正的）或往左幾格
    struct Lean: Equatable {
        var tree: Int
        var side: Int
    }

    // MARK: 雲

    /// 到這一刻雲一共飄了幾格；壞掉的時刻當成沒飄
    static func cloudStep(_ time: Double) -> Int {
        whole(time, over: Art.cloudBeat) ?? 0
    }

    /// 首頁大時間左邊那一朵離原本的位置幾格：左右來回，不會飄到數字那裡
    static func cloudSway(_ step: Int) -> Int {
        let span = Art.cloudLeft + Art.cloudRight
        guard span > 0 else { return 0 }
        let lap = wrapped(step + Art.cloudLeft, room: span * 2)
        return min(lap, span * 2 - lap) - Art.cloudLeft
    }

    /// 天空沒有字的時候：一直往右飄，整朵出了右邊才從左邊外面進來。home 是原本在第幾格
    static func cloudDrift(_ step: Int, home: Int, width: Int, cols: Int) -> Int {
        wrapped(home + width + step, room: cols + width) - width
    }

    static func nextCloud(after time: Double) -> Double? {
        whole(time, over: Art.cloudBeat).map { Double($0 + 1) * Art.cloudBeat }
    }

    // MARK: 樹

    /// 這一刻在晃的那一棵；大多數時候沒有
    static func lean(_ time: Double, trees: Int) -> Lean? {
        guard let slot = whole(time, over: Art.treeSlot),
              let found = pick(slot, trees: trees) else { return nil }
        let beat = ((time - found.start) / Art.treeBeat + Art.slack).rounded(.down)
        guard beat >= 0, beat < Double(Art.treeLeans.count) else { return nil }
        let side = Art.treeLeans[Int(beat)]
        return side == 0 ? nil : Lean(tree: found.tree, side: side)
    }

    /// 這一刻之後樹的樣子下一次會變的時刻
    static func nextLean(after time: Double, trees: Int) -> Double? {
        guard trees > 0, let first = whole(time, over: Art.treeSlot) else { return nil }
        // 沒抽到樹的那幾輪跳過；找這麼多輪一定有
        for slot in first ... first + 100 {
            guard let found = pick(slot, trees: trees) else { continue }
            for beat in 0 ... Art.treeLeans.count {
                let moment = found.start + Double(beat) * Art.treeBeat
                if moment > time + Art.slack {
                    return moment
                }
            }
        }
        return nil
    }

    /// 第幾輪抽到哪一棵、幾秒開始晃
    private static func pick(_ slot: Int, trees: Int) -> (tree: Int, start: Double)? {
        // 打散用的編號不能太大，sin 會不準
        let seed = wrapped(slot, room: 9973) * 3
        guard trees > 0, PixelDust.noise(seed) >= Art.treeQuiet else { return nil }
        let tree = min(trees - 1, Int(PixelDust.noise(seed + 1) * Double(trees)))
        let wait = PixelDust.noise(seed + 2) * Art.treeWait
        return (tree, Double(slot) * Art.treeSlot + wait)
    }

    // MARK: 共用

    private static func whole(_ time: Double, over beat: Double) -> Int? {
        guard time.isFinite, beat > 0 else { return nil }
        return Int(exactly: (time / beat + Art.slack).rounded(.down))
    }

    private static func wrapped(_ value: Int, room: Int) -> Int {
        room > 0 ? (value % room + room) % room : 0
    }
}

extension PixelSprite {
    /// 上面那一截往旁邊歪幾格（正的往右）。左右各多留一樣寬，畫的時候往左退 |side| 格
    func leaned(_ side: Int) -> PixelSprite {
        let room = abs(side)
        let top = Int(Double(height) * Tokens.Breeze.treeTop)
        let clear = Tokens.TribeArt.clearKey
        return PixelSprite(rows.enumerated().map { index, row in
            let left = index < top ? room + side : room
            return String(repeating: clear, count: left) + row
                + String(repeating: clear, count: room * 2 - left)
        })
    }
}
