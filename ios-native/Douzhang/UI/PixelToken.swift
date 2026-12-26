private typealias Art = Tokens.Glow

/// 大數字的一小格：在點陣裡的第幾欄、第幾列。
struct PixelChipMark: Equatable {
    var col: Int
    var row: Int
}

/// 大數字碎開後的一小塊：左上角離碎開的地方幾格（往右、往下是正的）、幾格見方、什麼顏色。
struct PixelChip: Equatable {
    enum Tone {
        case ink, hot, cool
    }

    var col: Int
    var row: Int
    var side: Int
    var tone: Tone
}

/// +N 碎成光點那一段（原型 token 的最後一段）。跟時間表一樣只看收下後幾秒算。
extension PixelDrop {
    /// 最後一塊光點不見（沒有物資是淡完）的時刻：之後 +N 那一層就可以拿掉
    var tokenEnds: Double {
        parcels.isEmpty ? Tokens.Kneel.fadeTime : burst + Art.chipLife + Art.chipLifeMore
    }

    /// 碎開的那一小段，十字白光從中心往外幾格；還沒碎、過了是 nil
    func cross(at past: Double) -> Int? {
        let run = past - burst
        guard !parcels.isEmpty, run >= 0, run < Art.crossTime else { return nil }
        return Int((Art.crossFrom + run / Art.crossTime * Art.crossGrow).rounded())
    }

    /// 這一格看得到的每一塊。marks 是大數字的格子，wide、tall 是它幾欄幾列，size 是它的一格等於場景幾格
    func chips(
        _ marks: [PixelChipMark],
        wide: Int,
        tall: Int,
        size: Double,
        at past: Double
    ) -> [PixelChip] {
        let run = past - burst
        guard !parcels.isEmpty, run >= 0 else { return [] }
        let pace = PixelDash.pace(cols: cue.cols)
        return marks.enumerated().compactMap { index, mark in
            let luck = PixelDust.noise(index)
            let life = Art.chipLife + luck * Art.chipLifeMore
            guard run <= life else { return nil }
            let lift = PixelDust.noise(index + Art.chipSeed)
            let across = Double(mark.col) - Double(wide) / 2
            let aside = (luck - 0.5) * Art.chipSpread + across * Art.chipOut
            let down = Art.chipDown - lift * Art.chipUp + Art.chipFall * run
            let high = (Double(mark.row) - Double(tall) / 2) * size
            let hot: PixelChip.Tone = lift > Art.chipHotFrom ? .hot : .cool
            return PixelChip(
                col: Int((across * size + aside * pace * run).rounded()),
                row: Int((high + down * pace * run).rounded()),
                side: run > life * Art.chipSmallFrom ? 1 : 2,
                tone: run < Art.chipInk ? .ink : hot
            )
        }
    }
}
