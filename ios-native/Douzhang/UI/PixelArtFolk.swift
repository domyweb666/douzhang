/// 村民其餘的圖：頭兩種走路的第二格（只換腳，頭與身體不動），
/// 鐵器時代起多的兩種——鐵匠與書生——各四格。全部 8 格寬；走路 10 高、舉手 12 高、彎腰 7 高。
enum PixelArtFolk {
    /// 村民走路的第二格
    static let villagerStep = PixelSprite([
        ".kkkkkk.",
        "knhhnnnk",
        "knssssnk",
        "kskssksk",
        ".kssSSk.",
        "kyyyyyYk",
        "sBBBBBBS",
        ".kyyyYk.",
        "..bBbB..",
        "..kkkk..",
    ])

    /// 農夫走路的第二格
    static let farmerStep = PixelSprite([
        "..YyyY..",
        "YyyyyyyY",
        "kossssok",
        "kskssksk",
        ".kssSSk.",
        "kllllLLk",
        "slllllLS",
        ".kllLLk.",
        "..bBbB..",
        "..kkkk..",
    ])

    /// 鐵匠：棕色頭髮、落腮鬍、灰衣服外面一件皮圍裙
    static let smith = PixelSprite([
        ".kkkkkk.",
        "khhhhhhk",
        "khsssshk",
        "kskssksk",
        ".khhhhk.",
        "kggggGGk",
        "sgBbbBGS",
        ".kBbBBk.",
        ".iI..iI.",
        ".kk..kk.",
    ])

    static let smithStep = PixelSprite([
        ".kkkkkk.",
        "khhhhhhk",
        "khsssshk",
        "kskssksk",
        ".khhhhk.",
        "kggggGGk",
        "sgBbbBGS",
        ".kBbBBk.",
        "..iIiI..",
        "..kkkk..",
    ])

    static let smithRaise = PixelSprite([
        "s......s",
        "s......s",
        "G.kkkk.G",
        "GkhhhhkG",
        "GhsssshG",
        "GskssksG",
        "GhhnnhhG",
        "kggggGGk",
        "kgBbbBGk",
        ".kBbBBk.",
        ".iI..iI.",
        ".kk..kk.",
    ])

    static let smithBow = PixelSprite([
        ".kkkkkk.",
        "khhhhhhk",
        "khhhhhhk",
        "kggggGGk",
        "sgBbbBGS",
        ".iI..iI.",
        ".kk..kk.",
    ])

    /// 書生：白頭髮、白鬍子、藍色長袍，前襟一道金邊
    static let scholar = PixelSprite([
        ".kkkkkk.",
        "kwwwwwak",
        "kwssssak",
        "kskssksk",
        ".kwwwak.",
        "kuudduUk",
        "suudduUS",
        "kuudduUk",
        "kuudduUk",
        ".kk..kk.",
    ])

    static let scholarStep = PixelSprite([
        ".kkkkkk.",
        "kwwwwwak",
        "kwssssak",
        "kskssksk",
        ".kwwwak.",
        "kuudduUk",
        "suudduUS",
        "kuudduUk",
        "kuudduUk",
        "..kkkk..",
    ])

    static let scholarRaise = PixelSprite([
        "s......s",
        "s......s",
        "U.kkkk.U",
        "UkwwwwkU",
        "UwssssaU",
        "UskssksU",
        "UwwnnwaU",
        "kuudduUk",
        "kuudduUk",
        "kuudduUk",
        "kuudduUk",
        ".kk..kk.",
    ])

    static let scholarBow = PixelSprite([
        ".kkkkkk.",
        "kwwwwwak",
        "kwwwwaak",
        "kuudduUk",
        "suudduUS",
        "kuudduUk",
        ".kk..kk.",
    ])

    static let all = [
        villagerStep, farmerStep,
        smith, smithStep, smithRaise, smithBow,
        scholar, scholarStep, scholarRaise, scholarBow,
    ]
}

/// 一種長相的四格：走路兩格（兩腳交替）、舉手、彎腰。
struct PixelFolkLook: Equatable {
    let walk: PixelSprite
    let step: PixelSprite
    let raise: PixelSprite
    let bow: PixelSprite
}

extension PixelArtFolk {
    /// 四種長相，照出現的先後：村民、農夫、鐵匠、書生
    static let looks = [
        PixelFolkLook(
            walk: PixelArtSpirits.villager,
            step: villagerStep,
            raise: PixelArtPoses.villagerRaise,
            bow: PixelArtPoses.villagerBow
        ),
        PixelFolkLook(
            walk: PixelArtSpirits.farmer,
            step: farmerStep,
            raise: PixelArtPoses.farmerRaise,
            bow: PixelArtPoses.farmerBow
        ),
        PixelFolkLook(walk: smith, step: smithStep, raise: smithRaise, bow: smithBow),
        PixelFolkLook(walk: scholar, step: scholarStep, raise: scholarRaise, bow: scholarBow),
    ]
}
