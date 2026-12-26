private typealias Art = Tokens.Era

/// 換時代時只在某幾段要每格重畫的三層。會動的那一層（營火、村民、灰、煙火）整段都要，不在這裡。
enum PixelEraLayer: CaseIterable {
    /// 天地：舊的、新的各一張，只換遮罩
    case tide
    /// 地平線那一排與它的灰
    case skyline
    /// 地塊
    case plots
}

/// 換時代第幾秒要叫畫面做什麼。排好一張，TribeDesk 照著一個一個做（跟 PixelRiteBeat 一樣）；
/// 被收掉就換一張或整張不做，還沒到的都不發。
struct PixelEraBeat: Equatable {
    enum Kind: Equatable {
        /// 地面震起來、舊的開始沉：各悶響一聲
        case rumble
        /// 牆立起來第幾下（從 0 數）、遠處第幾樣冒出來、多開的地翻開第幾下、第幾發煙火炸開
        case wall(Int), far(Int), open(Int), pop(Int)
        /// 最大的一座落定：中等震一次、響一聲
        case big
        /// 布條展開、左上牌子換字：震 .success、響一聲
        case flag
        /// 布條開始收：休息那頁的字換出來
        case fold
        /// 這一層開始每格重畫、可以停了
        case wakes(PixelEraLayer), rests(PixelEraLayer)
        /// 不用每一格都重畫了、全部演完（整個清掉）
        case calm, end
    }

    /// 第幾秒，跟 PixelEraPlan 同一個起點
    var time: Double
    var kind: Kind

    /// 照時刻排好；同一刻的照這裡寫的先後。減少動態只有布條與演完；收掉之後只剩走回去
    static func list(_ plan: PixelEraPlan) -> [PixelEraBeat] {
        var found: [PixelEraBeat] = []
        if plan.cue.isStill {
            found.append(PixelEraBeat(time: 0, kind: .flag))
        } else if plan.cut == nil {
            found = sounds(plan) + layers(plan)
        }
        found.append(PixelEraBeat(time: plan.calms, kind: .calm))
        found.append(PixelEraBeat(time: plan.ends, kind: .end))
        return found.stableSorted { $0.time }
    }

    /// 這一下多大聲（按開始那一聲的幾倍）；不出聲的是 nil。
    /// 地翻開的第一下跟布條同一刻，讓給布條
    static func loud(_ kind: Kind) -> Double? {
        switch kind {
        case .rumble: Art.rumbleLoud
        case .wall: Art.wallLoud
        case .far: Art.farLoud
        case .big: Art.bigLoud
        case .flag: Art.flagLoud
        case let .open(index): index == 0 ? nil : Art.rowLoud
        case .pop: Art.popLoud
        case .fold, .wakes, .rests, .calm, .end: nil
        }
    }

    private static func sounds(_ plan: PixelEraPlan) -> [PixelEraBeat] {
        let rumbles = [Art.rumbleAt, Art.sinkAt].map { PixelEraBeat(time: $0, kind: .rumble) }
        let hasWall = plan.news.contains { $0.kind == .wall }
        let step = Art.wallSpread / Double(Art.wallKnocks)
        let walls = (0 ..< (hasWall ? Art.wallKnocks : 0)).map { index in
            let time: Double = Art.wallAt + Art.wallKnockLag + Double(index) * step
            return PixelEraBeat(time: time, kind: .wall(index))
        }
        let rises = plan.news.filter { $0.kind == .far }.map(\.goes).sorted()
        let far = rises.enumerated().map { index, goes in
            PixelEraBeat(time: goes + Art.farKnockLag, kind: .far(index))
        }
        let opens = (0 ..< TribeRule.gridColumns).map { index in
            PixelEraBeat(time: Art.rowAt + Double(index) * Art.rowTick, kind: .open(index))
        }
        let pops = Art.fireAt.enumerated().map { index, time in
            PixelEraBeat(time: time + Art.fireRise, kind: .pop(index))
        }
        let big = PixelEraBeat(time: Art.bigAt + Art.bigKnockLag, kind: .big)
        let flag = PixelEraBeat(time: Art.flagAt, kind: .flag)
        let fold = PixelEraBeat(time: Art.flagEnd, kind: .fold)
        return rumbles + walls + far + [big, flag] + opens + pops + [fold]
    }

    private static func layers(_ plan: PixelEraPlan) -> [PixelEraBeat] {
        PixelEraLayer.allCases.flatMap { layer in
            plan.runs(layer).flatMap { run in
                [
                    PixelEraBeat(time: run.lowerBound, kind: .wakes(layer)),
                    PixelEraBeat(time: run.upperBound, kind: .rests(layer)),
                ]
            }
        }
    }
}

extension PixelEraPlan {
    /// 這一層哪幾段要每格重畫；中間都是不動的，畫一次就好。減少動態、收掉之後沒有
    func runs(_ layer: PixelEraLayer) -> [ClosedRange<Double>] {
        guard !cue.isStill, cut == nil else { return [] }
        switch layer {
        case .tide:
            return [Art.waveAt ... Art.waveAt + Art.waveTime]
        case .skyline:
            let gone = settles(olds, tone: .old)
            let done = settles(news, tone: .new)
            return [Art.sinkAt ... max(Art.sinkAt, gone), Art.wallAt ... max(Art.wallAt, done)]
        case .plots:
            return hops + turns
        }
    }

    /// 這幾塊都站好（或沉完）、它們的灰也散了
    private func settles(_ blocks: [PixelEraBlock], tone: PixelEraPuff.Tone) -> Double {
        let still = blocks.map { $0.goes + $0.over + ($0.kind == .big ? Art.bigFlash : 0) }
        let flat = blocks.filter { $0.kind == .far }.map { $0.goes + $0.over + Art.farSquash }
        let clear = puffs.filter { $0.line == .skyline && $0.tone == tone }
            .map { $0.time + Tokens.Glow.puffTime }
        return (still + flat + clear).max() ?? 0
    }

    /// 一排一排跳過去的那一段
    private var hops: [ClosedRange<Double>] {
        guard let first = lanes.map(\.sweeps).min(), let last = lanes.map(\.settles).max()
        else { return [] }
        return [first ... max(first, last)]
    }

    /// 地翻開閃白的那一段，與「＋」從金色變回平常的那一段
    private var turns: [ClosedRange<Double>] {
        let opens = (0 ..< TribeRule.plotCount).compactMap { PixelEraPlan.opens($0, cue: cue) }
        guard let first = opens.min(), let last = opens.max() else { return [] }
        return [
            first ... last + Art.rowFlash,
            first + Art.rowGold ... last + Art.rowGold,
        ]
    }
}
