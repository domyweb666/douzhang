private typealias Art = Tokens.Era

/// 換時代的一陣灰：幾秒揚起來、從哪一條線、什麼顏色。先排好，每一格只看哪幾陣還在。
struct PixelEraPuff: Equatable {
    /// 腳在哪一條線
    enum Line: Equatable {
        /// 地平線那一排的腳（horizonPx 再往下 horizonSink 格）：跟那一排畫在同一層
        case skyline
        /// 最前面那一排的腳（frontFoot）
        case front
        /// 第幾排地的腳
        case row(Int)
    }

    enum Tone: Equatable {
        /// 舊時代、新時代地上小點的顏色（TribeArtLook.speck）
        case old, new
        /// 平常的灰（Tokens.Glow.dust）
        case plain
    }

    let time: Double
    let line: Line
    let tone: Tone
    let puff: PixelPuff
}

/// 這一格的一陣灰。motes 的 col 從畫面左邊算、row 從那條線算（往上是負的）
struct PixelEraDust: Equatable {
    var line: PixelEraPuff.Line
    var tone: PixelEraPuff.Tone
    var motes: [PixelMote]
}

extension PixelEraPuff {
    static func list(
        _ cue: PixelEraCue,
        olds: [PixelEraBlock],
        news: [PixelEraBlock]
    ) -> [PixelEraPuff] {
        let walls = (olds + news).enumerated().compactMap { index, block -> PixelEraPuff? in
            puff(of: block, seed: index)
        }
        let plots = (0 ..< TribeRule.plotCount).compactMap { plot -> PixelEraPuff? in
            guard let opens = PixelEraPlan.opens(plot, cue: cue) else { return nil }
            let middle = Double(cue.now.left(of: plot)) + Double(Tokens.TribeArt.plotWide) / 2
            let columns = max(1, TribeRule.gridColumns)
            return PixelEraPuff(
                time: opens,
                line: .row(plot / columns),
                tone: .plain,
                puff: PixelPuff(
                    mid: middle,
                    foot: -Art.rowDustLift,
                    reach: Art.rowReach,
                    count: Art.rowDust,
                    seed: Art.rowSeed + plot
                )
            )
        }
        return walls + plots + [corner(cue)].compactMap { $0 }
    }

    /// 牆動的那一刻就揚；遠處的冒到七成才揚，沉下去的不揚（跟原型一樣）
    private static func puff(of block: PixelEraBlock, seed: Int) -> PixelEraPuff? {
        let half = Double(block.sprite.width) / 2
        let isTile = block.kind == .oldWall || block.kind == .wall
        guard block.kind != .oldFar else { return nil }
        let isBig = block.kind == .big
        let count = isTile ? Art.wallDust : isBig ? Art.bigDust : Art.farDust
        return PixelEraPuff(
            time: isTile ? block.goes : block.goes + block.over * Art.dustShare,
            line: .skyline,
            tone: block.isOld ? .old : .new,
            puff: PixelPuff(
                mid: block.mid,
                foot: 0,
                reach: isBig ? half + Art.bigReach : half,
                count: count,
                seed: seed + (isTile ? Art.wallSeed : Art.farSeed)
            )
        )
    }

    /// 右下角換成新的那一下。石器的那一樣就是營火、畫面窄到放不下的沒有
    private static func corner(_ cue: PixelEraCue) -> PixelEraPuff? {
        let sprite = PixelArtScenery.decor(cue.into).corner
        let fire = PixelArtScenery.campfire
        guard sprite != fire,
              let col = cue.now.cornerCol(width: sprite.width, fireWidth: fire.width)
        else { return nil }
        return PixelEraPuff(
            time: Art.bigAt + Art.cornerBack,
            line: .front,
            tone: .plain,
            puff: PixelPuff(
                mid: Double(col) + Double(sprite.width) / 2,
                foot: 0,
                reach: Art.cornerReach,
                count: Art.cornerDust,
                seed: Art.cornerSeed
            )
        )
    }
}

extension PixelEraPlan {
    /// 這一格的每一陣灰。isSkyline 分兩層要：地平線那一排的畫在地塊後面，其他的在會動的那一層
    func dust(at past: Double, isSkyline: Bool) -> [PixelEraDust] {
        let now = clock(past)
        guard now >= Art.sinkAt, now.isFinite else { return [] }
        return puffs.compactMap { puff in
            let run = now - puff.time
            guard run >= 0, run <= Tokens.Glow.puffTime, (puff.line == .skyline) == isSkyline
            else { return nil }
            let motes = PixelDust.puff(puff.puff, at: run)
            return PixelEraDust(line: puff.line, tone: puff.tone, motes: motes)
        }
    }
}
