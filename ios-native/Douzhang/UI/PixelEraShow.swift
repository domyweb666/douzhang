import Foundation

private typealias Art = Tokens.Era

/// 多疊的一團火苗：比平常那一團往旁邊、往上各幾格，畫第幾張（PixelFlame.frames）。
struct PixelEraFlame: Equatable {
    var aside: Int
    var lift: Int
    var step: Int
}

/// 右下角那樣東西這一格畫哪個時代的。
enum PixelEraCorner: Equatable {
    case old, empty, new
}

/// 煙火裡同一個顏色的那幾點：升空的那一條、炸開的一圈。
struct PixelEraSpark: Equatable {
    enum Tone: Equatable {
        case trail
        /// 第幾發的外圈
        case burst(Int)
        case core
    }

    /// col 從左邊算；row 從地平線算，往上是負的
    var motes: [PixelMote]
    var tone: Tone
}

/// 營火、震、右下角、煙火、布條、牌子：都只看第幾秒。
extension PixelEraPlan {
    // MARK: 營火

    /// 營火竄到幾成：0 就是平常的營火，下面那幾樣都不用畫
    func flare(at past: Double) -> Double {
        let now = clock(past)
        guard now > 0, now.isFinite else { return 0 }
        let grown = PixelTurn.part(now, from: 0, over: Art.flareIn)
        let gone = PixelTurn.part(now, from: Art.waveAt + Art.flareHold, over: Art.flareOut)
        return grown * (1 - gone)
    }

    /// 疊在平常那一團後面的火苗。time 是場景的時刻，跟平常的營火同一個拍子
    static func flames(_ flare: Double, time: Double) -> [PixelEraFlame] {
        guard flare > Art.flameLeast else { return [] }
        let beat = PixelDust.fireStep(time)
        return Art.flameLifts.enumerated().map { index, high in
            PixelEraFlame(
                aside: (index - 1) * Art.flameAside * (1 + beat % 2),
                lift: Int((min(1, flare) * high).rounded()),
                step: (beat + index) % 2 + index % 2 * 2
            )
        }
    }

    /// 多出來的火星，加在平常那幾顆（PixelDust.embers）之外。座標跟它一樣：
    /// col 從火的正中間、row 從火的腳
    static func embers(_ flare: Double, at past: Double) -> [PixelMote] {
        guard flare > 0, past.isFinite else { return [] }
        let hot = min(1, flare)
        let rise = Art.emberRise + hot * Art.emberRiseMore
        let sway = Art.emberSway + hot * Art.emberSwayMore
        return (0 ..< Int((hot * Art.emberMore).rounded())).map { index in
            let lag = Double(index) * Art.emberGap + PixelDust.noise(index) * Art.emberJitter
            let share = PixelStroll.fraction(past * Art.emberRate + lag)
            let aside = sin(share * 6 + Double(index) * 2) * sway
            return PixelMote(
                col: Int(aside.rounded()),
                row: -Int((Tokens.Glow.emberLift + share * rise).rounded()),
                fade: 1 - share
            )
        }
    }

    /// 腳邊那圈光的第 row 列（-glowRows...glowRows，0 是火的腳那一列）往兩邊各幾格
    static func glow(_ flare: Double, row: Int) -> Int {
        let flat = Double(row) / Art.glowFlat
        guard flare > 0, flat.magnitude < 1 else { return 0 }
        return Int((Art.glowHalf * min(1, flare) * (1 - flat * flat).squareRoot()).rounded())
    }

    // MARK: 震

    /// 整個場景這一格往下挪幾點
    func shake(at past: Double) -> Double {
        let now = clock(past)
        if now >= Art.rumbleAt, now < Art.rumbleEnd {
            return Int(now / Art.rumbleBeat) % 2 == 1 ? Art.rumble : -Art.rumble
        }
        let run = now - Art.bigAt - Art.bigTime
        guard run >= 0, run < Art.quakeEnd else { return 0 }
        return Art.quake[run < Art.quakeDown ? 0 : run < Art.quakeUp ? 1 : 2]
    }

    // MARK: 右下角

    func corner(at past: Double) -> PixelEraCorner {
        let now = clock(past)
        if now < Art.sinkAt + Art.cornerGone {
            return .old
        }
        return now < Art.bigAt + Art.cornerBack ? .empty : .new
    }

    // MARK: 煙火

    /// 這一格的每一條、每一圈。沒有煙火的時候是空的，不配置
    func sparks(at past: Double) -> [PixelEraSpark] {
        let now = clock(past)
        guard let first = Art.fireAt.first, let last = Art.fireAt.last, now >= first,
              now < last + Art.fireRise + Art.fireBurst else { return [] }
        let pace = PixelDash.pace(cols: wave.middle * 2)
        return Art.fireAt.indices.flatMap { index -> [PixelEraSpark] in
            let run = now - Art.fireAt[index]
            let col = Double(wave.middle) + Art.fireAside[index] * pace
            guard run >= 0 else { return [] }
            guard run >= Art.fireRise else { return [trail(index, col: col, at: run)] }
            return burst(index, col: col, at: run - Art.fireRise)
        }
    }

    /// 升空的那一條：越下面越淡
    private func trail(_ index: Int, col: Double, at run: Double) -> PixelEraSpark {
        let share = PixelTurn.slowing(run / Art.fireRise)
        let high = Art.fireFrom + (Art.fireLift[index] - Art.fireFrom) * share
        let motes = (0 ..< Art.trailSteps * Art.trailTall).map { (step: Int) -> PixelMote in
            let fade = 1 - Double(step / Art.trailTall) * Art.trailFade
            let row = step - Int(high.rounded())
            return PixelMote(col: Int(col.rounded()), row: row, fade: fade)
        }
        return PixelEraSpark(motes: motes, tone: .trail)
    }

    /// 炸開：外圈是這一發的顏色，裡面那圈是亮的；最後往下掉、一閃一閃
    private func burst(_ index: Int, col: Double, at run: Double) -> [PixelEraSpark] {
        let share = run / Art.fireBurst
        guard share >= 0, share <= 1 else { return [] }
        let isLit = Int((run + Art.fireRise) / Art.fireFlicker) % 2 == 1
        let late = isLit ? Art.flickerOn : Art.flickerOff
        var seed = PixelMote(col: 0, row: 0, side: share < Art.fireBig ? 2 : 1)
        seed.fade = share > Art.fireLate ? late : 1
        let drop: Double = share * share * Art.fireDrop
        let middle = -Art.fireLift[index] + drop
        func ring(_ dots: Int, reach: Double, tone: PixelEraSpark.Tone) -> PixelEraSpark {
            let far = PixelTurn.slowing(share) * reach
            let motes = (0 ..< dots).map { (dot: Int) -> PixelMote in
                let turn = Double(dot) / Double(dots)
                let angle: Double = turn * 2 * Double.pi + Double(index)
                var mote = seed
                mote.col = Int((col + cos(angle) * far).rounded())
                mote.row = Int((middle + sin(angle) * far).rounded())
                return mote
            }
            return PixelEraSpark(motes: motes, tone: tone)
        }
        return [
            ring(Art.outerDots, reach: Art.outerReach, tone: .burst(index)),
            ring(Art.coreDots, reach: Art.coreReach, tone: .core),
        ]
    }

    // MARK: 布條、牌子、字

    /// 布條展開幾成（0 是只有桿子）；不在畫面上是 nil。減少動態直接整條出現、直接收
    func banner(at past: Double) -> Double? {
        if cue.isStill {
            return past >= 0 && past < Art.stillTime ? 1 : nil
        }
        let now = clock(past)
        guard now >= Art.flagAt, now < Art.flagEnd + Art.flagOut else { return nil }
        let shown = PixelTurn.slowing(PixelTurn.part(now, from: Art.flagAt, over: Art.flagIn))
        let gone = PixelTurn.smooth(PixelTurn.part(now, from: Art.flagEnd, over: Art.flagOut))
        return shown * (1 - gone)
    }

    /// 左上牌子寫哪個時代
    func plate(at past: Double) -> TribeEra {
        clock(past) >= Art.flagAt ? cue.into : cue.from
    }

    /// 左上牌子這一格往上跳幾點
    func plateHop(at past: Double) -> Double {
        let run = clock(past) - Art.flagAt
        return run >= 0 && run < Art.plateTime ? Art.plateHop : 0
    }

    /// 休息那頁「進了◯◯時代」那一行可以出來了：布條開始收才換它
    func showsNote(at past: Double) -> Bool {
        cue.isStill ? past.isNaN || past >= Art.stillTime : clock(past) >= Art.flagEnd
    }
}
