import CoreGraphics

/// 出門探險在部落場景裡要的尺寸與秒數（12-23）。色盤在 TokensTribeArt.swift。
extension Tokens.TribeArt {
    // MARK: 擺出來的那排

    /// 一樣佔幾格寬、最高幾格；兩樣中間空幾格
    static let shelfSlot = 16
    static let shelfTall = 12
    static let shelfGap = 2
    /// 兩邊的儀式擋到時往中間擠，一樣最少還是佔這麼寬
    static let shelfTight = 12
    /// 腳往地面裡踩幾格：比柵欄、城牆前面一點，比兩邊的儀式後面一點
    static let shelfSink = 4
    /// 泡泡與擺出來的，手指點得到的最小邊長（點）
    static let touchSide = DomyTokens.Size.touch

    // MARK: 頭上有泡泡的村民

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
