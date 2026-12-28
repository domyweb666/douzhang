import CoreGraphics

/// 場景裡講話的村民、朝天空拜要的尺寸與秒數（12-23）。色盤在 TokensTribeArt.swift。
extension Tokens.TribeArt {
    // MARK: 講話的村民

    /// 講話的村民站在寬的幾成（營火左邊，不走動才點得準）；泡泡離頭頂幾格
    static let askShare = 0.3
    static let askLift = 1

    /// 講完話走回平常的地方幾秒
    static let leaveTime = 1.2

    // MARK: 朝天空拜

    /// 不是蓋在地上的那種拜：村民圍在營火左右；光點從營火上面幾格開始飄、左右排多寬
    static let skyShare = 0.5
    static let skySparkLift = 10
    static let skySparkWide = 30
}
