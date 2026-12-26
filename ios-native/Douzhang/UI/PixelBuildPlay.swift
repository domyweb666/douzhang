import Foundation

private typealias Art = Tokens.Layers

/// 蓋的時候會畫到的那一塊（格）：從那塊地的左邊算第幾格起、幾格寬，從那一排的腳往上幾格高。
struct PixelBuildRoom: Equatable {
    var left: Int
    var cols: Int
    var tall: Int
}

/// 正在蓋的那一塊地。時間表（PixelLayers）送物資那一刻排好就不再算，每一格只問它第幾秒、什麼樣子。
/// TribeDesk 拿著，兩層都照它畫：地面夾著的那一小張畫房子（PixelBuildPaint），會動的那一層畫灰與光點。
/// 收掉（換成 nil）就是真的狀態，沒有半棟。
struct PixelBuildPlay: Equatable {
    let plot: Int
    /// 那張圖幾格寬
    let wide: Int
    let layers: PixelLayers
    /// 開始疊的時刻（秒）：從半頁送的已經加上等它收起來的那一段
    let start: Double
    /// 原本是空地：先閃「＋」
    let wasEmpty: Bool
    /// 截圖走查用：定格在第幾秒，不結束
    var hold: Double?
    /// 疊完、也彈回原樣了：地面照真的狀態畫，不再重畫（TribeDesk 到時候改）
    var isRaised = false

    /// 場景的這個時刻是第幾秒。還沒開始是負的，畫的是送之前的樣子：
    /// 剛從停著變成會動的那一格，時間軸的時刻還是舊的，不能先閃一格蓋好的
    func past(_ time: Double) -> Double {
        if let hold {
            return hold
        }
        let past = time - start
        return past.isFinite ? past : 0
    }

    /// 房子不再變了的時刻；光點也散完了的時刻
    var settles: Double {
        layers.done + (layers.isWhole ? Art.squashTime : 0)
    }

    var ends: Double {
        layers.done + (layers.isWhole ? Art.sparkTime : 0)
    }

    /// 房子、架子、「＋」、離地與晃出去的那一層都在裡面；灰與光點不算，它們在會動的那一層。
    /// 架子在圖的左右各一格，圖比地寬的時候跟著往外
    var room: PixelBuildRoom {
        let field = Tokens.TribeArt.self
        let inset = (field.plotWide - wide) / 2
        let side = 1 + abs(Art.sway)
        let left = min(0, inset - side)
        let right = max(field.plotWide, inset + wide + side)
        let house = layers.tall + max(1, Art.postOver)
        let mark = field.markLift + field.markArm
        return PixelBuildRoom(left: left, cols: right - left, tall: max(house, mark))
    }

    /// 空地的「＋」還在
    func showsMark(at past: Double) -> Bool {
        wasEmpty && past < Art.blinkTime
    }

    /// 後面那層淡灰剪影：本來就是工地的一直在，從空地動工的疊起來才有；這次就蓋好的從空地蓋沒有。
    /// 蓋好壓扁的那一下不畫，免得上面露出一條
    func showsGhost(at past: Double) -> Bool {
        if layers.isWhole {
            return !wasEmpty && past < layers.done
        }
        return !wasEmpty || past >= Art.blinkTime
    }

    /// 灰這一格在哪：放一層揚一點，蓋好往兩邊散。
    /// col 從圖的左邊算；row 從那一排的腳算，往上是負的（光點也是）
    func dust(at past: Double) -> [PixelMote] {
        let half = Double(wide) / 2
        var found = (0 ..< layers.steps).flatMap { step -> [PixelMote] in
            let run = past - layers.knock(step)
            guard run >= 0, run <= Tokens.Glow.puffTime else { return [] }
            let puff = PixelPuff(
                mid: half,
                foot: -Double(layers.height(after: step)),
                reach: half,
                count: Art.dustFew,
                seed: step
            )
            return PixelDust.puff(puff, at: run)
        }
        if layers.isWhole {
            let puff = PixelPuff(
                mid: half,
                foot: 0,
                reach: half + 1,
                count: Art.dustMany,
                seed: Art.dustSeed
            )
            found += PixelDust.puff(puff, at: past - layers.done)
        }
        return found
    }

    /// 蓋好往外散的光點：左邊在第幾格、腳在第幾格。最後一段一閃一閃
    func sparks(at past: Double) -> [PixelMote] {
        let run = past - layers.done
        guard layers.isWhole, run >= 0, run < Art.sparkTime else { return [] }
        if run > Art.sparkLate, Int(run / Art.sparkFlicker) % 2 == 1 {
            return []
        }
        let reach = PixelDust.eased(run / Art.sparkTime)
        let (across, tall) = (Double(wide), Double(layers.tall))
        return (0 ..< Art.sparks).map { index in
            let angle = Double(index) * Art.sparkTurn + Art.sparkFrom
            let aside: Double = cos(angle) * reach * across * Art.sparkWide
            let rise: Double = sin(angle) * reach * tall * Art.sparkTall
            let col: Double = across / 2 - 1 + aside
            let high: Double = tall * Art.sparkLift + rise
            return PixelMote(col: Int(col.rounded()), row: -Int(high.rounded()))
        }
    }
}

/// 蓋房子第幾秒要叫畫面做什麼。被收掉之後還沒到的都不做。
struct PixelBuildBeat: Equatable {
    enum Kind: Equatable {
        /// 第幾層放上去了（從 0 數）：敲一下
        case knock(Int)
        /// 疊完了：拜、講那句話；蓋好的還有輕震與一聲
        case done
        /// 房子不再變了、光點散完了
        case settled, end
    }

    /// 開始疊之後幾秒
    var time: Double
    var kind: Kind

    static func list(_ play: PixelBuildPlay) -> [PixelBuildBeat] {
        let knocks = (0 ..< play.layers.steps).map { step in
            PixelBuildBeat(time: play.layers.knock(step) + Art.knockLag, kind: .knock(step))
        }
        return knocks + [
            PixelBuildBeat(time: play.layers.done, kind: .done),
            PixelBuildBeat(time: play.settles, kind: .settled),
            PixelBuildBeat(time: play.ends, kind: .end),
        ]
    }
}

/// 截圖走查定格在蓋房子的哪一刻。
enum PixelBuildMoment: String, CaseIterable {
    /// 疊到一半（新的一層正離地）、蓋好閃一下、村民跳起來
    case stack, flash, hop

    /// 跳起來那一刻是蓋好之後幾秒：第一個人第二下跳到最高
    static let hopPast = Art.cheerLap * 1.25

    func past(in layers: PixelLayers) -> Double {
        switch self {
        case .stack: layers.knock(layers.steps / 2) + Art.airShare * Art.stepTime / 2
        case .flash: layers.done + Art.flashTime / 2
        case .hop: layers.done + PixelBuildMoment.hopPast
        }
    }
}
