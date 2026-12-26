private typealias Art = Tokens.Era

/// 地平線上的一塊牆或遠處的一樣東西：擺在哪、幾秒開始動、動多久。
struct PixelEraBlock: Equatable {
    enum Kind: Equatable {
        /// 舊的，沉下去：牆、遠處的東西
        case oldWall, oldFar
        /// 新的：牆、遠處的東西、最後落定的最大那座
        case wall, far, big
    }

    let sprite: PixelSprite
    /// 左邊在第幾格；腳跟平常一樣（地平線再往下 horizonSink 格）
    let col: Int
    let kind: Kind
    let goes: Double
    let over: Double

    var isOld: Bool {
        kind == .oldWall || kind == .oldFar
    }

    /// 中心在第幾格
    var mid: Double {
        Double(col) + Double(sprite.width) / 2
    }
}

/// 一塊這一格的樣子。rows 是地面上露出最上面幾列（腳那條線不動，像從地裡長出來）：
/// 0 不畫，等於圖的高就照平常畫整張。
struct PixelEraStand: Equatable {
    var rows: Int
    /// 壓扁一格：拿掉中間一列，腳不動
    var squash = 0
    /// 整張同一個亮色（Tokens.Era.flash）
    var isFlash = false
}

extension PixelEraBlock {
    /// past 要是 PixelEraPlan.clock 過的
    func stand(at past: Double) -> PixelEraStand {
        let tall = sprite.height
        let share = PixelTurn.part(past, from: goes, over: over)
        guard !isOld else {
            let left: Double = Double(tall) * (1 - PixelTurn.smooth(share))
            return PixelEraStand(rows: Int(left.rounded()))
        }
        let shown: Double = Double(tall) * PixelTurn.slowing(share)
        let settled = past - goes - over
        guard settled > 0, kind != .wall else { return PixelEraStand(rows: Int(shown.rounded())) }
        let isBig = kind == .big
        let flat = isBig ? Art.bigFlash : Art.farSquash
        return PixelEraStand(
            rows: tall,
            squash: settled < flat ? 1 : 0,
            isFlash: isBig && settled < Art.bigFlash
        )
    }

    /// 舊的那一排：從中間往兩邊沉下去
    static func sinking(_ era: TribeEra, grid: PixelFieldGrid) -> [PixelEraBlock] {
        let decor = PixelArtScenery.decor(era)
        let walls = tiles(decor, grid: grid, kind: .oldWall, over: Art.sinkTime) { away in
            Art.sinkAt + away * Art.sinkSpread
        }
        let far = decor.far.map { prop -> PixelEraBlock in
            let col = grid.col(prop.share, width: prop.sprite.width)
            let away = aside(Double(col) + Double(prop.sprite.width) / 2, grid: grid)
            return PixelEraBlock(
                sprite: prop.sprite,
                col: col,
                kind: .oldFar,
                goes: Art.sinkAt + Art.sinkFarWait + away * Art.sinkSpread,
                over: Art.sinkFarTime
            )
        }
        return walls + far
    }

    /// 新的那一排：牆從中間往兩邊立起來，遠處的一樣一樣冒，最大的一座最後
    static func rising(_ era: TribeEra, grid: PixelFieldGrid) -> [PixelEraBlock] {
        let decor = PixelArtScenery.decor(era)
        let walls = tiles(decor, grid: grid, kind: .wall, over: Art.wallTime) { away in
            Art.wallAt + away * Art.wallSpread
        }
        let order = turns(era, count: decor.far.count)
        let far = decor.far.enumerated().map { index, prop -> PixelEraBlock in
            let turn = order[index]
            let isBig = turn == decor.far.count - 1
            return PixelEraBlock(
                sprite: prop.sprite,
                col: grid.col(prop.share, width: prop.sprite.width),
                kind: isBig ? .big : .far,
                goes: isBig ? Art.bigAt : Art.farAt + Double(turn) * Art.farGap,
                over: isBig ? Art.bigTime : Art.farTime
            )
        }
        return walls + far
    }

    /// far 的每一個排第幾個冒出來。佈景改了、順序表對不上時照 far 的先後
    static func turns(_ era: TribeEra, count: Int) -> [Int] {
        let usual = Array(0 ..< count)
        guard let order = Art.farOrder[era], order.sorted() == usual else { return usual }
        return usual.map { order.firstIndex(of: $0) ?? $0 }
    }

    /// 鋪滿的那一條，跟平常一樣多鋪一格。goes 給離中間幾成，回幾秒開始
    private static func tiles(
        _ decor: PixelDecor,
        grid: PixelFieldGrid,
        kind: Kind,
        over: Double,
        goes: (Double) -> Double
    ) -> [PixelEraBlock] {
        guard let tile = decor.tile, tile.width > 0 else { return [] }
        return stride(from: 0, to: grid.cols + 1, by: tile.width).map { col in
            let away = aside(Double(col) + Double(tile.width) / 2, grid: grid)
            return PixelEraBlock(sprite: tile, col: col, kind: kind, goes: goes(away), over: over)
        }
    }

    /// 離正中間幾成：0 是正中間、1 是畫面邊
    private static func aside(_ mid: Double, grid: PixelFieldGrid) -> Double {
        let half = Double(max(1, grid.cols)) / 2
        return min(1, (mid - half).magnitude / half)
    }
}

extension PixelEraPlan {
    /// 舊的還要不要畫、新的要不要開始畫：兩排不會同時在
    func showsOlds(at past: Double) -> Bool {
        clock(past) < Art.wallAt
    }

    /// 一塊這一格的樣子（olds、news 都問這裡）
    func stand(_ block: PixelEraBlock, at past: Double) -> PixelEraStand {
        block.stand(at: clock(past))
    }

    /// 天地那一張這一格怎麼畫
    func tide(at past: Double) -> PixelEraTide {
        let now = clock(past)
        guard now > Art.waveAt else { return .old }
        guard now < Art.waveAt + Art.waveTime else { return .new }
        let radius = wave.radius(at: now)
        let isEdged = radius < wave.reach * Art.rimUntil
        return .spreading(radius: radius, rim: isEdged ? radius + Art.rimWide : nil)
    }
}
