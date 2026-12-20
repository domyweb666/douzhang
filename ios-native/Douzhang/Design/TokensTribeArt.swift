import CoreGraphics

/// 一個時代的天與地：天空、靠近地平線那一條、地面、地面最上緣、地上的小點。
struct TribeArtLook: Equatable {
    let sky: TintPair
    let haze: TintPair
    let ground: TintPair
    let ridge: TintPair
    let speck: TintPair
    /// 地上的小點一個多寬（格）：石器是碎石、農耕是田壟、青銅是鋪石
    let speckWidth: Int
}

/// 遊戲層「神之意志」用程式畫的像素圖（12-20，先替代正式的圖）：色盤與尺寸。
/// 一張圖是幾行字，每個字對這裡一個顏色；色碼只寫在這個檔，每色淺色、深色外觀各一個值。
extension Tokens {
    enum TribeArt {
        // MARK: 色盤

        /// 這個字不畫
        static let clearKey: Character = "."
        /// 標籤色、標籤色壓深：畫建築時換成那條線的番茄色（屋頂、旗子、繩結）
        static let tagKey: Character = "T"
        static let tagShadeKey: Character = "t"
        /// 壓深的那個往墨色靠多少（1 是不靠）
        static let tagShadeMix = 0.72

        static let palette: [Character: TintPair] = [
            // 墨色、白、奶油（泥牆）
            "k": TintPair(0x2B2329, 0x1E181C),
            "w": TintPair(0xFFFFFF, 0xE6E2DC),
            "c": TintPair(0xE9D8B8, 0xC4B598),
            // 石頭淺、深
            "g": TintPair(0xB9B2A6, 0x9A948A),
            "G": TintPair(0x7F786E, 0x68625A),
            // 木頭淺、深
            "b": TintPair(0xB5824F, 0x966B41),
            "B": TintPair(0x7A5231, 0x644327),
            // 稻草淺、深
            "y": TintPair(0xE8C96A, 0xC2A857),
            "Y": TintPair(0xC39A3E, 0xA17F33),
            // 葉子淺、深
            "l": TintPair(0x8CC25A, 0x73A04A),
            "L": TintPair(0x4E8B3A, 0x3F722F),
            // 火：紅、橘、黃
            "r": TintPair(0xE8542E, 0xC24626),
            "o": TintPair(0xF29E38, 0xCB842F),
            "f": TintPair(0xFFD95A, 0xF2CC55),
            // 皮膚
            "s": TintPair(0xF2C9A0, 0xCFAB88),
            // 藍淺、深（嘰喳鳥）
            "u": TintPair(0x7CC4E8, 0x67A4C4),
            "U": TintPair(0x3E7CB1, 0x336794),
            // 洞口、門裡面
            "n": TintPair(0x4A3A2C, 0x33281E),
            // 紫淺、深（敲門小鬼）
            "p": TintPair(0xA98BE0, 0x8E74BD),
            "P": TintPair(0x6F54A8, 0x5C468C),
            // 青銅
            "m": TintPair(0xD09A4A, 0xAE803D),
            // 沒有指定標籤色時的預設（紅番茄）
            "T": TintPair(0xF04438, 0xF04438),
            "t": TintPair(0xA8322B, 0xA8322B),
        ]

        /// 還沒蓋的建築：整張塗成這個灰，再淡到這麼多
        static let ghost = TintPair(0x8E8E93, 0x8E8E93)
        static let ghostOpacity = 0.35

        // MARK: 三個時代的天與地

        static let stoneLook = TribeArtLook(
            sky: TintPair(0xF3D9B5, 0x3B2F3A),
            haze: TintPair(0xF8E6C8, 0x4A3A40),
            ground: TintPair(0xC9A877, 0x5C4A38),
            ridge: TintPair(0xB08F60, 0x4A3B2C),
            speck: TintPair(0xA88759, 0x6E5942),
            speckWidth: 1
        )
        static let farmingLook = TribeArtLook(
            sky: TintPair(0xA9D6EA, 0x22364A),
            haze: TintPair(0xCDE8F2, 0x2E4A5E),
            ground: TintPair(0x9CC873, 0x3E5A34),
            ridge: TintPair(0x7FB05A, 0x314A2A),
            speck: TintPair(0x86B862, 0x4C6C40),
            speckWidth: 3
        )
        static let bronzeLook = TribeArtLook(
            sky: TintPair(0x8FC7EE, 0x1C2C48),
            haze: TintPair(0xBFE0F5, 0x2A4060),
            ground: TintPair(0xA8C97A, 0x40583A),
            ridge: TintPair(0x8AAE60, 0x33482E),
            speck: TintPair(0xD8C9A0, 0x6A6450),
            speckWidth: 2
        )
        static let looks: [TribeEra: TribeArtLook] = [
            .stone: stoneLook,
            .farming: farmingLook,
            .bronze: bronzeLook,
        ]

        static func look(_ era: TribeEra) -> TribeArtLook {
            looks[era] ?? stoneLook
        }

        // MARK: 尺寸（單位：格）

        /// 一棟建築最多幾格見方；場景橫的至少切成幾格（一格對到整數個螢幕像素，不夠整除的多出幾格）
        static let spriteSide = 16
        static let sceneColumns = 120
        /// 場景寬是高的幾倍
        static let sceneAspect: CGFloat = 1.78
        /// 兩棟之間空幾格；左右各留幾格給精怪與儀式
        static let plotGap = 2
        static let edgeColumns = 18
        /// 建築最多排幾排：原本的大小、縮小之後
        static let rowsFull = 2
        static let rowsShrunk = 3
        /// 排三排時，排與排的距離至少要建築高的幾成（不到就只排兩排、再縮小）
        static let rowKeep = 0.75
        /// 從上往下數，在場景高的幾成：地平線、後排建築的腳、前排的腳、只有一排時的腳、
        /// 精怪的腳、最前面村民與營火的腳
        static let horizon = 0.4
        static let backLine = 0.68
        static let frontLine = 0.95
        static let soloLine = 0.84
        static let spiritLine = 0.66
        static let propLine = 0.98
        /// 地平線上的樹、石頭、牆往地面裡踩幾格；地平線上方那條淡色幾格高
        static let horizonSink = 2
        static let hazeRows = 3
        /// 太陽離上緣幾格、在寬的幾成；雲的底在第幾格
        static let sunTop = 4
        static let sunShare = 0.84
        static let cloudLine = 12
        /// 最前面的村民、營火離左右邊幾格
        static let cornerInset = 1
        /// 地上的小點：每隔幾列一排、大約每幾格一個
        static let speckStep = 3
        static let speckEvery = 29

        // MARK: 動態

        /// 營火閃、精怪上下浮，一拍多久（秒）。只有兩格，不補間；減少動態時整幅不動
        static let beat = 0.6
    }
}
