import CoreGraphics

private typealias Art = Tokens.Era

/// 一塊地畫在哪：第幾塊、它那一排這一格的樣子。
/// 平常那一排照格子算（PixelFieldGrid.usual），換時代時照時間表（PixelEraPlan.row）。
struct PixelPlotSpot: Equatable {
    var index: Int
    var row: PixelEraRow
}

extension PixelFieldGrid {
    /// 平常第 plot 塊地：腳與高就是格子的，不跳、不閃、不淡
    func usual(_ plot: Int) -> PixelPlotSpot {
        PixelPlotSpot(index: plot, row: PixelEraRow(foot: foot(of: plot), pitch: pitch))
    }
}

extension PixelEraPlay {
    /// 會動的那一層問景與衣服要用的秒數。還沒開始（剛從停著變成會動的那一格，時刻還是舊的）是
    /// 負的，照舊時代；演完、又開始計時收掉的是無限大，照新時代
    func scenePast(_ time: Double) -> Double {
        guard scenery != nil else { return .infinity }
        return past(time) ?? (time < plan.start ? -.infinity : .infinity)
    }
}

/// 天地那一張這一格要的兩個半徑（格）：新的露到哪、墊在下面的亮圈到哪。0 不畫，無限大是整張。
struct PixelEraRadii: Equatable {
    var shown = 0.0
    var rim = 0.0
}

extension PixelEraWave {
    /// 第 index 段在螢幕的哪裡（點，場景的座標）；還沒圈到是 nil
    func box(_ index: Int, radius: Double, grid: PixelFieldGrid) -> CGRect? {
        guard let span = span(index, radius: radius) else { return nil }
        // 列數從底邊往上量，高不夠整除的零頭在最上面，跟營火、村民同一種
        let rise = grid.heightPx / grid.unit - span.row
        return grid.rect(
            x: span.left * grid.unit,
            y: grid.heightPx - rise * grid.unit,
            cols: span.cols,
            rows: span.tall
        )
    }
}

extension PixelEraPlan {
    func radii(at past: Double) -> PixelEraRadii {
        switch tide(at: past) {
        case .old: PixelEraRadii()
        case let .spreading(radius, rim): PixelEraRadii(shown: radius, rim: rim ?? 0)
        case .new: PixelEraRadii(shown: .infinity)
        }
    }

    /// 地平線那一層鋪在哪（螢幕像素）：最高的那一樣與揚起來的灰都放得下，下緣就是那一排的腳
    var skylineBand: (top: Int, foot: Int) {
        let grid = cue.now
        let foot = grid.horizonPx + Tokens.TribeArt.horizonSink * grid.unit
        let tallest = (olds + news).map(\.sprite.height).max() ?? 0
        return (max(0, foot - max(tallest, Art.dustRoom) * grid.unit), foot)
    }

    /// 這個人的衣服是不是新時代的、是不是正被掃到閃白。收掉之後一律是新的；
    /// 跪拜沒排到的人跟著圈一開始擴就換，不閃
    func suit(_ index: Int, at past: Double) -> (isNew: Bool, isFlash: Bool) {
        guard cut == nil else { return (true, false) }
        guard dyes.indices.contains(index) else { return (clock(past) >= Art.waveAt, false) }
        let run = clock(past) - dyes[index]
        return (run >= 0, run >= 0 && run < Art.folkFlash)
    }

    /// 第 row 排現在比演完的位置低幾個螢幕像素（往上是負的）。
    /// 精怪、房子的煙、地翻開的灰平常照新的格子算，演的時候加上它
    func slip(_ row: Int, at past: Double) -> Int {
        guard lanes.indices.contains(row), let here = self.row(row, at: past) else { return 0 }
        return here.foot - lanes[row].into
    }

    /// shakes 的 moment 這一刻到了要挪幾點。計時醒來可能差一點點：最早也算到剛過 moment，
    /// 不然會停在前一下、最後那一下回不到 0
    func shake(after moment: Double, now: Double) -> Double {
        shake(at: max(now, moment + Art.shakeSlack))
    }

    /// 挪的時候上緣、下緣最多露出幾點
    static let shakeRoom: (above: Double, below: Double) = {
        let all = Art.quake + [Art.rumble, -Art.rumble]
        return (all.max() ?? 0, -(all.min() ?? 0))
    }()
}
