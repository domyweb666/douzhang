import CoreGraphics

/// 出門探險在部落場景裡要的尺寸與秒數（12-23）。色盤在 TokensTribeArt.swift。
extension Tokens.TribeArt {
    // MARK: 頭上有泡泡的村民

    /// 泡泡手指點得到的最小邊長（點）
    static let touchSide = DomyTokens.Size.touch
    /// 有話要問的村民站在寬的幾成（營火左邊，不走動才點得準）；泡泡離頭頂幾格
    static let askShare = 0.3
    static let askLift = 1

    // MARK: 客人

    /// 客人站在寬的幾成：營火右邊一位接一位，不走動才點得準
    static let guestShares = [0.63, 0.76]
    /// 不是蓋在地上的那種拜：村民圍在營火左右；光點從營火上面幾格開始飄、左右排多寬
    static let skyShare = 0.5
    static let skySparkLift = 10
    static let skySparkWide = 30

    // MARK: 客人留下的東西

    /// 每一樣的中心在寬的幾成，照先擺哪裡排。後面那排在地平線下面，讓開兩邊的儀式；
    /// 前面那排在最後一排地與營火中間，營火旁邊與右下角最後才擺。最寬的一樣 16 格，剛好不疊
    static let goodyBack = [0.44, 0.69, 0.19, 0.565, 0.315, 0.815]
    static let goodyFront = [0.1875, 0.8125, 0.3125, 0.6875, 0.0625, 0.4375, 0.5625, 0.9375]
    /// 最多畫幾樣（最新的）
    static let goodyMost = goodyBack.count + goodyFront.count
    /// 後面那排的腳比地平線低幾格；前面那排的腳離底邊幾格；一個隔一個再往下幾格，才不會排成一條線
    static let goodySink = 6
    static let goodyFoot = 12
    static let goodyStep = 2

    // MARK: 出門

    /// 走出畫面幾秒、這段一秒重畫幾次
    static let leaveTime = 1.2
    static let leaveBeat = 1.0 / 60
    /// 顧火的人離營火幾格
    static let keeperGap = 1
    /// 遠遠的人影：最多幾個、兩個中間空幾格、腳往地面裡踩幾格（多半踩在地上，深色外觀的天太暗會看不到）
    static let trekMost = 4
    static let trekGap = 2
    static let trekSink = 4
    /// 人影從寬的幾成走到幾成
    static let trekFrom = 0.1
    static let trekInto = 0.9

    // MARK: 小圖

    /// 出門用的小圖一格照這麼多格算：最寬的地點圖剛好放滿
    static let tripIconSide = 18
}
