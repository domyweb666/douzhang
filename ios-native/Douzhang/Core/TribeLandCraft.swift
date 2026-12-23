import Foundation

/// 地塊上的新建築：一次付滿、一種一棟、任何標籤的物資都收。
/// 存法跟房子一樣是一塊 TribePlot，typeId 是 "craft-<編號>"、tier 是 1，另外記付了哪幾種。
extension TribeLand {
    static let craftTier = 1

    /// 這塊地上的東西原價幾份；第幾棟不對回 nil。
    /// 新建築（craft- 開頭）12-24 起一律回 nil：地圖收起來了，讀檔與 TribeLand.clean 靠這個把它們丟掉，
    /// 付的明細跟著地塊一起不見，物資就回到各自的標籤。當場蓋（build）不經過這裡，沒掛的檔照樣編得過。
    static func cost(_ typeId: String, tier: Int) -> Int? {
        CraftKind.isCraft(typeId: typeId) ? nil : TribeRule.cost(tier: tier)
    }

    /// 蓋好的建築。
    static func crafts(_ plots: [Int: TribePlot]) -> Set<CraftKind> {
        var built: Set<CraftKind> = []
        for plot in plots.values {
            if let kind = CraftKind(typeId: plot.typeId), plot.paid >= kind.cost {
                built.insert(kind)
            }
        }
        return built
    }

    /// 付的明細對不上（太多、寫壞了）就當沒花：建築照留，物資不能憑空少。
    static func fairParts(_ plot: TribePlot, cost: Int) -> [String: Int]? {
        guard CraftKind.isCraft(typeId: plot.typeId), let parts = plot.parts,
              TribePurse.isSound(parts), parts.values.reduce(0, +) <= cost else { return nil }
        return parts
    }

    /// 湊出來了、還沒蓋的，照價錢。
    static func craftOffers(
        _ made: [MixKind: Millis],
        stocks: [TribeStock],
        plots: [Int: TribePlot]
    ) -> [CraftOffer] {
        let have = TribePurse.total(stocks)
        let built = crafts(plots)
        return CraftKind.allCases
            .filter { made[$0.source] != nil && !built.contains($0) }
            .stableSorted { Double($0.cost) }
            .map { CraftOffer(kind: $0, cost: $0.cost, need: max(0, $0.cost - have)) }
    }

    /// 在空地上蓋一種建築。snapshot 要是用同一份 plots、同一份出門紀錄剛算的。
    static func build(
        _ kind: CraftKind,
        at plot: Int,
        plots: [Int: TribePlot],
        snapshot: TribeSnapshot,
        now: Millis
    ) -> Result<(plots: [Int: TribePlot], done: TribeDone), TribeFail> {
        guard snapshot.hasFire else { return .failure(.noFire) }
        guard let spot = state(at: plot, in: snapshot) else { return .failure(.outOfRange) }
        switch spot {
        case let .locked(era): return .failure(.locked(era))
        case .site, .done: return .failure(.taken)
        case .empty: break
        }
        guard plots[plot] == nil else { return .failure(.taken) }
        guard let offer = snapshot.craftOffers.first(where: { $0.kind == kind }) else {
            return .failure(.notOffered)
        }
        guard let parts = TribePurse.pay(offer.cost, from: snapshot.stocks) else {
            return .failure(.short(need: offer.need))
        }
        let made = TribePlot(
            typeId: kind.typeId,
            tier: craftTier,
            paid: offer.cost,
            startedAt: now,
            doneAt: now,
            parts: parts
        )
        var next = plots
        next[plot] = made
        let done = TribeDone(
            deed: .started,
            plot: plot,
            built: craft(kind, paid: offer.cost),
            moved: offer.cost,
            finished: true
        )
        return .success((plots: next, done: done))
    }

    /// 建築沒有標籤：神、物資、顏色填一個固定的，名字是空的，畫面看 craft 那一欄。
    static func craft(_ kind: CraftKind, paid: Int) -> TribeBuilt {
        let god = TribeGod.nameless
        return TribeBuilt(
            typeId: kind.typeId,
            god: god,
            goods: TribeRule.goods(god),
            tagName: "",
            color: .red,
            tier: craftTier,
            paid: paid,
            cost: kind.cost,
            canGive: 0,
            laterFirst: false,
            craft: kind
        )
    }
}

extension TribeRaise {
    /// 部落史這一條是新建築的話，是哪一種
    var craft: CraftKind? {
        CraftKind(typeId: typeId)
    }
}
