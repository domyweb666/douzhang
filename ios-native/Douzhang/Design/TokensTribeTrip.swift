import CoreGraphics

/// 出門探險在部落場景裡要的尺寸與秒數（12-23）。色盤在 TokensTribeArt.swift。
extension Tokens.TribeArt {
    // MARK: 頭上有泡泡的村民

    /// 泡泡手指點得到的最小邊長（點）
    static let touchSide = DomyTokens.Size.touch
    /// 有話要問的村民站在寬的幾成（營火左邊，不走動才點得準）；泡泡離頭頂幾格
    static let askShare = 0.3
    static let askLift = 1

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
