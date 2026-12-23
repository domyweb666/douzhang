import SwiftUI

private typealias Art = Tokens.TribeArt

/// 頭上有泡泡、有話要問的村民：站在哪、點得到哪。
extension PixelFieldGrid {
    /// 頭上有泡泡的村民左邊在第幾格
    func askCol(width: Int) -> Int {
        col(Art.askShare, width: width)
    }

    /// 泡泡加村民整個點得到的框（點，PixelField 的座標）
    var askFrame: CGRect {
        let folk = PixelArtSpirits.villager
        let bubble = PixelArtTrek.bubble
        let wide = max(folk.width, bubble.width)
        let tall = folk.height + Art.askLift + bubble.height
        let left = askCol(width: folk.width) + (folk.width - wide) / 2
        let body = rect(x: left * unit, y: frontFoot - tall * unit, cols: wide, rows: tall)
        return PixelFieldGrid.reachable(body)
    }

    /// 太小的框撐到手指點得到：左右平均撐，上下只往上撐，才不會搶到下面那排地
    static func reachable(_ frame: CGRect) -> CGRect {
        let wide = max(frame.width, Art.touchSide)
        let tall = max(frame.height, Art.touchSide)
        return CGRect(x: frame.midX - wide / 2, y: frame.maxY - tall, width: wide, height: tall)
    }
}
