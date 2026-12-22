/// 一個時代的天與地：天空、靠近地平線那一條、地面、地面最上緣、地上的小點。
struct TribeArtLook: Equatable {
    let sky: TintPair
    let haze: TintPair
    /// 計時剛開始的天空與那一條：比平常暗一點、暖一點，照進度變回平常的顏色
    let dawnSky: TintPair
    let dawnHaze: TintPair
    let ground: TintPair
    let ridge: TintPair
    let speck: TintPair
    /// 地上的小點一個多寬（格）：石器是碎石、農耕是田壟、青銅是鋪石、鐵器是鐵渣、城邦是石板縫
    let speckWidth: Int
}

/// 五個時代的天與地。色碼只寫在 TokensTribeArt.swift 與這個檔，每色淺色、深色外觀各一個值。
extension Tokens.TribeArt {
    static let stoneLook = TribeArtLook(
        sky: TintPair(0xF3D9B5, 0x3B2F3A),
        haze: TintPair(0xF8E6C8, 0x4A3A40),
        dawnSky: TintPair(0xE8C4A8, 0x2A2230),
        dawnHaze: TintPair(0xF1D3B0, 0x3A2C36),
        ground: TintPair(0xC9A877, 0x5C4A38),
        ridge: TintPair(0xB08F60, 0x4A3B2C),
        speck: TintPair(0xA88759, 0x6E5942),
        speckWidth: 1
    )
    static let farmingLook = TribeArtLook(
        sky: TintPair(0xA9D6EA, 0x22364A),
        haze: TintPair(0xCDE8F2, 0x2E4A5E),
        dawnSky: TintPair(0xE3C9B8, 0x1E2838),
        dawnHaze: TintPair(0xF0D8C0, 0x2C3848),
        ground: TintPair(0x9CC873, 0x3E5A34),
        ridge: TintPair(0x7FB05A, 0x314A2A),
        speck: TintPair(0x86B862, 0x4C6C40),
        speckWidth: 3
    )
    static let bronzeLook = TribeArtLook(
        sky: TintPair(0x8FC7EE, 0x1C2C48),
        haze: TintPair(0xBFE0F5, 0x2A4060),
        dawnSky: TintPair(0xDDC3BC, 0x182238),
        dawnHaze: TintPair(0xEED6C4, 0x283450),
        ground: TintPair(0xA8C97A, 0x40583A),
        ridge: TintPair(0x8AAE60, 0x33482E),
        speck: TintPair(0xD8C9A0, 0x6A6450),
        speckWidth: 2
    )
    /// 鐵器：偏冷的天、深一點的草地，地上是鐵渣碎石
    static let ironLook = TribeArtLook(
        sky: TintPair(0xB8C4E8, 0x1E2440),
        haze: TintPair(0xD6DCF2, 0x2C3458),
        dawnSky: TintPair(0xDCC0C4, 0x1A1E34),
        dawnHaze: TintPair(0xECD2CC, 0x2A2E4A),
        ground: TintPair(0x8FB07A, 0x38503A),
        ridge: TintPair(0x76965F, 0x2C402E),
        speck: TintPair(0x6F7F86, 0x55606A),
        speckWidth: 2
    )
    /// 城邦：晴空、米色的石板廣場，小點是石板縫
    static let cityLook = TribeArtLook(
        sky: TintPair(0x9FD4F5, 0x18284A),
        haze: TintPair(0xD4ECFA, 0x28406A),
        dawnSky: TintPair(0xE6CBBE, 0x162038),
        dawnHaze: TintPair(0xF2DCC8, 0x263252),
        ground: TintPair(0xD9CDB0, 0x4E4A40),
        ridge: TintPair(0xBDB092, 0x3E3A32),
        speck: TintPair(0xC4B694, 0x605A4C),
        speckWidth: 4
    )
    static let looks: [TribeEra: TribeArtLook] = [
        .stone: stoneLook,
        .farming: farmingLook,
        .bronze: bronzeLook,
        .iron: ironLook,
        .city: cityLook,
    ]

    static func look(_ era: TribeEra) -> TribeArtLook {
        looks[era] ?? stoneLook
    }
}
