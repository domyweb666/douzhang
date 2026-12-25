@testable import Douzhang
import XCTest

/// 設定頁換成像素介面（介面改版 DD6）之後純算的部分：示意圖色塊的大小、主題色塊排不排得下。
/// 標籤那一列的字 GG3 跟著那一區拿掉了（現在的字在 TribeGodsWordsTests）。
final class PixelSettingsTests: XCTestCase {
    func test每趟一樣長時色塊就是原本的大小() {
        let side = Tokens.PixelSettings.stepSide(minutes: 25, shortest: 25, compact: false)
        XCTAssertEqual(side, Tokens.PixelSettings.stepSwatch)
        let small = Tokens.PixelSettings.stepSide(minutes: 25, shortest: 25, compact: true)
        XCTAssertEqual(small, Tokens.PixelSettings.stepSwatchSmall)
    }

    func test做越久色塊越大但有上限而且是整數點() {
        let base = Tokens.PixelSettings.stepSwatch
        let longer = Tokens.PixelSettings.stepSide(minutes: 50, shortest: 25, compact: false)
        XCTAssertGreaterThan(longer, base)
        XCTAssertEqual(longer, longer.rounded())
        let longest = Tokens.PixelSettings.stepSide(minutes: 500, shortest: 25, compact: false)
        let most = (base * CGFloat(Tokens.RhythmChain.tomatoMaxRatio)).rounded()
        XCTAssertEqual(longest, most)
    }

    func test最短那趟沒有長度時不會算爆() {
        let side = Tokens.PixelSettings.stepSide(minutes: 25, shortest: 0, compact: false)
        XCTAssertEqual(side, Tokens.PixelSettings.stepSwatch)
    }

    func test七個主題色塊加選取框在小手機排得下() {
        // 375 點寬的手機：扣掉頁面左右內距、面板的線與面板裡的留白，分給七個色塊
        let room = 375 - Tokens.Layout.screenMargin * 2 - Tokens.Pixel.unit * 2
            - Tokens.Layout.cardPad * 2
        let slot = room / 7
        let chip = Tokens.PixelSettings.themeChip + Tokens.Pixel.unitSmall * 2
        let ring = Tokens.Pixel.pickGap + Tokens.Pixel.unit
        // 選取框往外凸，不能碰到旁邊那個色塊
        XCTAssertGreaterThan(slot - chip, ring)
    }
}
