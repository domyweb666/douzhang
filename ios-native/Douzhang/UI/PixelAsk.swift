import SwiftUI

private typealias Art = Tokens.TribeArt

/// 在講話的村民站在哪。
extension PixelFieldGrid {
    /// 在講話的村民左邊在第幾格
    func askCol(width: Int) -> Int {
        col(Art.askShare, width: width)
    }
}
