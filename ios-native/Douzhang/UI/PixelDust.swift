import Foundation

private typealias Art = Tokens.Glow

/// 一小顆灰或光：左上角在第幾格（row 從場景最上面往下算）、幾格見方、多濃。
struct PixelMote: Equatable {
    var col: Int
    var row: Int
    var side = 1
    var fade = 1.0
}

/// 一陣灰從哪裡揚起來：中心、腳在第幾格、往兩邊開幾格、幾顆；seed 讓每一陣長得不一樣。
struct PixelPuff: Equatable {
    var mid: Double
    var foot: Double
    var reach: Double
    var count: Int
    var seed: Int
}

/// 灰、光點、火星這一格在哪。只看傳進來的時刻算，不用亂數：同一個時刻畫幾次都一樣。
enum PixelDust {
    /// 編號打散成 0 到 1（原型的 rnd）：相鄰的編號看不出關係，光點才不會排成一條線
    static func noise(_ seed: Int) -> Double {
        PixelStroll.fraction(sin(Double(seed) * 127.1 + 311.7) * 43758.5453)
    }

    /// 一開始很快、越來越慢
    static func eased(_ share: Double) -> Double {
        let left = 1 - min(1, max(0, share))
        return 1 - left * left * left
    }

    /// 揚起來 past 秒之後：往兩邊散、先高後低
    static func puff(_ puff: PixelPuff, at past: Double) -> [PixelMote] {
        guard past >= 0, past <= Art.puffTime else { return [] }
        let share = past / Art.puffTime
        return (0 ..< max(0, puff.count)).map { index in
            let luck = noise(puff.seed * 13 + index)
            let side = share < Art.puffBig && luck > Art.puffBig ? 2 : 1
            let first: Double = puff.reach * (0.5 + luck * 0.4)
            let went: Double = first + eased(share) * (3 + luck * 5)
            let high = sin(share * Double.pi) * (1.5 + luck * 3)
            return PixelMote(
                col: Int((puff.mid + (index % 2 == 1 ? went : -went)).rounded()),
                row: Int((puff.foot - high).rounded()) - side,
                side: side,
                fade: share > Art.puffLate ? Art.puffThin : Art.puffFade
            )
        }
    }

    /// 營火第幾張（0 到 3：兩張圖，再左右翻過各一張）
    static func fireStep(_ time: Double) -> Int {
        guard time.isFinite else { return 0 }
        let beats = (time / Art.fireBeat).magnitude.truncatingRemainder(dividingBy: 4)
        return min(3, Int(beats))
    }

    /// 營火飄的火星。col 從火的正中間算、row 從火的腳算（往上是負的）
    static func embers(_ time: Double) -> [PixelMote] {
        guard time.isFinite else { return [] }
        return (0 ..< Art.embers).map { index in
            let share = PixelStroll.fraction(time * Art.emberRate + Double(index) * Art.emberGap)
            let sway = sin(share * 6 + Double(index) * 2) * Art.emberSway
            return PixelMote(
                col: Int(sway.rounded()),
                row: -Int((Art.emberLift + share * Art.emberRise).rounded()),
                fade: 1 - share
            )
        }
    }
}

/// 收下祭拜的灰與光點。
extension PixelKneelPlan {
    /// 正中間在第幾格；最下面那層物資的腳在第幾格
    var middle: Int {
        cue.cols / 2
    }

    var pile: Double {
        Double(cue.rows - Tokens.Kneel.pileFoot)
    }

    /// 還沒被提早收掉
    private func counts(_ moment: Double) -> Bool {
        cut.map { moment < $0 } ?? true
    }

    /// 物資落地的灰
    func landDust(at past: Double) -> [PixelMote] {
        drop.parcels.indices.flatMap { index -> [PixelMote] in
            let parcel = drop.parcels[index]
            guard counts(parcel.lands) else { return [] }
            let puff = PixelPuff(
                mid: Double(middle + parcel.seat.offset),
                foot: parcel.foot,
                reach: Art.landReach,
                count: parcel.seat.level > 0 ? Art.landFew : Art.landMany,
                seed: index + 3
            )
            return PixelDust.puff(puff, at: past - parcel.lands)
        }
    }

    /// 額頭貼地那一下的灰：各自照自己慢的那一點點。foot 是村民的腳在第幾格
    func bowDust(at past: Double, foot: Double) -> [PixelMote] {
        guard past >= begins, past < rises else { return [] }
        let lows = downs
        return seats.enumerated().flatMap { index, seat in
            lows.flatMap { low -> [PixelMote] in
                let moment = low + seat.lag
                guard counts(moment), seat.dash.reached + Art.bowSettled < moment else { return [] }
                let puff = PixelPuff(
                    mid: seat.dash.into + (seat.isLeftSide ? Art.bowLeft : Art.bowRight),
                    foot: foot,
                    reach: 1,
                    count: Art.bowMany,
                    seed: index + 60
                )
                return PixelDust.puff(puff, at: past - moment)
            }
        }
    }

    /// 光裡往上飄的光點。每 moteBigEvery 顆的第一顆畫大的（畫的人自己看第幾顆）
    func motes(at past: Double) -> [PixelMote] {
        let shine = glow(at: past)
        guard shine > 0 else { return [] }
        return (0 ..< Art.motes).map { index in
            let life = Art.moteLife + PixelDust.noise(index) * Art.moteLifeMore
            let lag = PixelDust.noise(index + 20) * Art.moteLag
            let share = PixelStroll.fraction((past + lag) / life)
            let sway = sin(share * 5 + Double(index) * 2) * Art.moteSway
            let wide = (PixelDust.noise(index + 40) - 0.5) * Art.moteWide
            return PixelMote(
                col: Int((Double(middle) + sway + wide).rounded()),
                row: Int((pile - Art.moteLift - share * Art.moteRise).rounded()),
                fade: shine * sin(share * Double.pi)
            )
        }
    }

    /// 額頭貼地時往外散的光圈；最後一拜散得最遠
    func rings(at past: Double) -> [PixelMote] {
        downs.enumerated().flatMap { turn, low -> [PixelMote] in
            let run = past - low
            guard counts(low), run >= 0, run < Art.ringTime else { return [] }
            let share = run / Art.ringTime
            let grow = turn == bows - 1 ? Art.ringLast : Art.ringGrow
            let reach = Art.ringFrom + PixelDust.eased(share) * grow
            return (0 ..< Art.ringDots).map { index in
                let angle = Double.pi * (Double(index) + 0.5) / Double(Art.ringDots)
                let high = sin(angle) * reach * Art.ringTall + Art.ringLift
                return PixelMote(
                    col: Int((Double(middle) + cos(angle) * reach * Art.ringWide).rounded()),
                    row: Int((pile - high).rounded()),
                    fade: 1 - share
                )
            }
        }
    }
}
