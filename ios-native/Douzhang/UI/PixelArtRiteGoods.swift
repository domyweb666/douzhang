/// 物資的小包：一包十份，疊成一堆。全部 7 格寬、5 格高。
/// 由 .vibe/update-feel-1220/HH-收下祭拜/gen_swift.py 從 poses.py 產生，不要手改。
extension PixelArtRite {
    static let parcels: [TribeGoods: PixelSprite] = [
        .stone: PixelSprite([
            ".kkkkk.",
            "kgaggGk",
            "kggggGk",
            "kggGGGk",
            ".kkkkk.",
        ]),
        .grain: PixelSprite([
            "..kyk..",
            ".kcYck.",
            "kcyyyAk",
            "kccyccA",
            ".kkkkk.",
        ]),
        .pigment: PixelSprite([
            ".kkkkk.",
            "kooorrk",
            "keeeeEk",
            "keeeEEk",
            ".kkkkk.",
        ]),
        .wood: PixelSprite([
            ".kkkkk.",
            "kyYkyYk",
            "kYbkYbk",
            "kbBkbBk",
            ".kkkkk.",
        ]),
        .hide: PixelSprite([
            "kk...kk",
            "kckkkSk",
            ".kccSk.",
            "kccSSSk",
            "kkkkkkk",
        ]),
        .clay: PixelSprite([
            ".kkkkk.",
            "..keEk.",
            ".keceEk",
            ".keeeEk",
            ".kkkkk.",
        ]),
    ]
}
