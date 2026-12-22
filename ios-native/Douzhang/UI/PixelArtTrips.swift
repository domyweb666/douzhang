/// 出門探險的圖總表：每一樣發現、紀念物、地點各是哪一張。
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
        .carving: PixelArtKeeps.carving,
        .drum: PixelArtKeeps.drum,
        .bone: PixelArtKeeps.bone,
        .chick: PixelArtKeeps.chick,
        .feather: PixelArtKeeps.feather,
        .basket: PixelArtKeeps.basket,
        .headband: PixelArtKeeps.headband,
        .cane: PixelArtKeeps.cane,
        .seat: PixelArtKeeps.seat,
        .riverFlag: PixelArtKeeps.riverFlag,
        .mountainFlag: PixelArtKeeps.mountainFlag,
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

    static func item(_ item: TripItem) -> PixelSprite {
        switch item {
        case let .find(found): find(found)
        case let .keep(kept): keep(kept)
        }
    }

    /// 出門半頁的地點小圖
    static func place(_ place: TripPlace) -> PixelSprite {
        places[place] ?? camp()
    }

    /// 還沒走到、在路上紮營的那張
    static func camp() -> PixelSprite {
        PixelArtPlaces.camp
    }
}
