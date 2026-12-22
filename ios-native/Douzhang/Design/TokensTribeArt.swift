import CoreGraphics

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
            // 鐵淺、深
            "i": TintPair(0x9AA7B4, 0x7F8B97),
            "I": TintPair(0x5C6975, 0x4A5560),
            // 白石淺、暗
            "a": TintPair(0xF1ECE0, 0xCFCABF),
            "A": TintPair(0xCFC6B4, 0xA8A092),
            // 瓦淺、深
            "e": TintPair(0xC96F4A, 0xA85C3D),
            "E": TintPair(0x9A4E33, 0x7E402A),
            // 水淺、深
            "q": TintPair(0x6FC3D8, 0x5AA0B2),
            "Q": TintPair(0x3F93B0, 0x337A93),
            // 金、青銅深
            "d": TintPair(0xF2C14E, 0xCFA542),
            "M": TintPair(0x9A6C2E, 0x805A26),
            // 棕色頭髮、皮膚暗面
            "h": TintPair(0x6B4A32, 0x573C28),
            "S": TintPair(0xD9A87C, 0xB58C67),
            // 深紅：固定的旗，不跟標籤色
            "R": TintPair(0xB8342C, 0x982B25),
        ]

        /// 還沒蓋的建築：整張塗成這個灰，再淡到這麼多
        static let ghost = TintPair(0x8E8E93, 0x8E8E93)
        static let ghostOpacity = 0.35

        // 五個時代的天與地在 TokensTribeLooks.swift

        // MARK: 尺寸（單位：格）

        /// 一樣東西最多幾格寬、幾格高
        static let spriteWide = 18
        static let spriteTall = 20
        /// 場景橫的至少切成幾格（一格對到整數個螢幕像素，不夠整除的多出幾格）
        static let sceneColumns = 120
        /// 地面原本幾格高：地面比這個高時格子貼著底邊，多的空在地平線與第一排中間
        static let fieldRows = 104
        /// 一塊地幾格寬、幾格高；地面上緣到第一排的腳幾格
        static let plotWide = 19
        static let plotTall = 20
        static let plotTop = 25
        /// 地平線往上最多畫到幾格（太陽、雲、樹）：再上面留給時間與按鈕的字
        static let skylineRows = 40
        /// 地平線上的樹、石頭、牆往地面裡踩幾格；地平線上方那條淡色幾格高
        static let horizonSink = 2
        static let hazeRows = 3
        /// 太陽在寬的幾成；太陽、雲的底離地平線幾格
        static let sunShare = 0.84
        static let sunLift = 16
        static let cloudLift = 28
        /// 學會的儀式：離左右邊幾格、腳往地面裡踩幾格（站在地平線與第一排中間）
        static let spiritInset = 1
        static let spiritSink = 8
        /// 還在出沒的精怪走在兩排地中間：腳比上面那一排的腳再低幾格
        static let roamDrop = 3
        /// 精怪點得到的框比圖往外多幾格（走的時候左右也各留這麼多）
        static let spiritTouch = 3
        /// 最前面那一排的營火與村民，腳離底邊幾格
        static let frontFoot = 4
        /// 地上的小點：每隔幾列一排、大約每幾格一個
        static let speckStep = 3
        static let speckEvery = 29

        // MARK: 地塊上的記號

        /// 空地的小「＋」、還沒開墾的那塊淡色：同一個顏色，淡的程度不一樣
        static let mark = TintPair(0x2B2329, 0xF2E8DA)
        static let markOpacity = 0.28
        static let lockedOpacity = 0.08
        /// 「＋」一筆幾格長、中心離那一排的腳幾格；還沒開墾的那塊幾格高
        static let markArm = 3
        static let markLift = 7
        static let lockedRows = 15
        /// 半頁開著的那一塊外面那圈框
        static let pick = TintPair(0xFFF6E0, 0xFFF6E0)
        static let pickOpacity = 0.9

        // MARK: 動態

        /// 營火閃、精怪上下浮、村民走一步，一拍多久（秒）。不補間；減少動態時整幅不動
        static let walkBeat = 0.42
        /// 村民來回一趟大約幾秒；每多一個人慢幾成、起點錯開幾成
        static let walkLap = 140.0
        static let walkSpread = 0.17
        static let walkPhase = 0.37
        /// 再疊一個比較快的來回（一趟是 walkLap 的幾成、佔幾成），走起來才不會像節拍器
        static let walkQuick = 0.29
        static let walkMix = 0.3
        /// 精怪左右來回一趟幾秒；第二隻慢幾成、起點也錯開幾成
        static let roamLap = 90.0
        static let roamSpread = 0.31
        /// 停著的時候（看不到、減少動態、進背景）精怪固定在這一刻的位置：畫的與點的用同一個
        static let roamRest = 12.0

        // MARK: 崇拜（給物資之後村民朝那塊地拜）

        /// 崇拜中一拍多久（秒）
        static let riteBeat = 0.13
        /// 走過去、走回來各幾秒
        static let riteGather = 0.3
        /// 舉手、彎腰來回幾次，一共幾秒
        static let riteBows = 3
        static let riteTime = 1.6
        /// 減少動態：原地舉手停幾秒
        static let riteStill = 1.0
        /// 只送了一部分：最近的幾個人拜
        static let riteFew = 2
        /// 拜的人左右排開，一個人佔橫的幾成
        static let riteGap = 0.085
        /// 光點幾顆、最多飄幾格；起點離那一排的腳幾格、單數顆再高幾格
        static let sparkCount = 5
        static let sparkRise = 12
        static let sparkBase = 8
        static let sparkStep = 4
    }
}
