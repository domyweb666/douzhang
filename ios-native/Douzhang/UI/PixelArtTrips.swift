/// 出門與湊東西的圖總表：發現、紀念物、湊出來的、地形各是哪一張。
extension PixelArt {
    /// 每個地點八樣，照編號排
    static let finds: [TripPlace: [PixelSprite]] = [
        .river: PixelArtFindsRiver.all,
        .forest: PixelArtFindsForest.all,
        .mountain: PixelArtFindsMountain.all,
    ]

    static let keeps: [TripKeep: PixelSprite] = [
        .blade: PixelArtKeeps.blade,
        .jar: PixelArtKeeps.jar,
        .feather: PixelArtKeeps.feather,
        .cane: PixelArtKeeps.cane,
        .riverFlag: PixelArtKeeps.riverFlag,
        .mountainFlag: PixelArtKeeps.mountainFlag,
    ]

    static let mixes: [MixKind: PixelSprite] = [
        .jam: PixelArtMixes.jam,
        .chick: PixelArtKeeps.chick,
        .wheel: PixelArtMixes.wheel,
        .bone: PixelArtKeeps.bone,
        .boat: PixelArtMixes.boat,
        .lantern: PixelArtMixes.lantern,
        .headband: PixelArtKeeps.headband,
        .guest: PixelArtMixes.guest,
        .tablet: PixelArtMixes.roadMap,
        .doorChild: PixelArtMixes.doorChild,
        .drum: PixelArtKeeps.drum,
        .stumps: PixelArtMixes.stumps,
        .seat: PixelArtKeeps.seat,
        .well: PixelArtMixes.brimWell,
        .market: PixelArtMixes.honeyStall,
        .bigChick: PixelArtMixes.giantChick,
        .mural: PixelArtMixes.blueWall,
        .fountain: PixelArtMixes.warmPool,
        .field: PixelArtMixes.redField,
        .carving: PixelArtKeeps.carving,
        .stable: PixelArtMixes.deerShed,
        .sunstone: PixelArtMixes.glowStone,
        .pen: PixelArtMixes.bluePen,
        .armillary: PixelArtMixes.sunWheel,
        .knots: PixelArtMixes.knotRope,
        .scriptorium: PixelArtMixes.taleHouse,
        .watchtower: PixelArtMixes.lighthouse,
        .basket: PixelArtKeeps.basket,
    ]

    static let places: [TripPlace: PixelSprite] = [
        .river: PixelArtPlaces.river,
        .forest: PixelArtPlaces.forest,
        .mountain: PixelArtPlaces.mountain,
    ]

    /// 表上找不到的畫紮營那張，不當掉（測試查過每一樣都有）
    static func find(_ find: TripFind) -> PixelSprite {
        let line = finds[find.place] ?? []
        let index = find.number - TripFind.numbers.lowerBound
        return line.indices.contains(index) ? line[index] : camp()
    }

    static func keep(_ keep: TripKeep) -> PixelSprite {
        keeps[keep] ?? camp()
    }

    static func made(_ kind: MixKind) -> PixelSprite {
        mixes[kind] ?? camp()
    }

    static func item(_ item: TripItem) -> PixelSprite {
        switch item {
        case .fire: PixelArtScenery.campfire
        case let .find(found): find(found)
        case let .keep(kept): keep(kept)
        case let .made(kind): made(kind)
        }
    }

    static func place(_ place: TripPlace) -> PixelSprite {
        places[place] ?? camp()
    }

    /// 風景卡：什麼都沒遇到的那一格
    static func bio(_ bio: LandBio) -> PixelSprite {
        guard let spot = bio.place else { return PixelArtPlaces.meadow }
        return place(spot)
    }

    /// 還沒走到、在路上紮營的那張
    static func camp() -> PixelSprite {
        PixelArtPlaces.camp
    }
}
