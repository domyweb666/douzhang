/// 以前村民帶回來的東西的圖總表：二十四樣發現、六樣紀念物各是哪一張。
/// 現在沒有畫面在用，留給開包（KK-開包規格第 4 節）。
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

    /// 表上找不到的畫營火，不當掉（測試查過每一樣都有）
    static func find(_ find: TripFind) -> PixelSprite {
        let line = finds[find.place] ?? []
        let index = find.number - TripFind.numbers.lowerBound
        return line.indices.contains(index) ? line[index] : PixelArtScenery.campfire
    }

    static func keep(_ keep: TripKeep) -> PixelSprite {
        keeps[keep] ?? PixelArtScenery.campfire
    }
}
