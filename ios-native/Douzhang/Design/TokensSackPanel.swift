import SwiftUI

/// 開包那張面板的尺寸與字（KK；照原型 src.html 的 buildPanel）。單位都是點，尺寸是線裡面的。
extension Tokens {
    enum SackPanel {
        /// 面板多寬、裡面四邊留多少；上緣離物資條多遠，S 多一行就往上讓一點
        static let wide: CGFloat = 330
        static let pad: CGFloat = 14
        static let top: CGFloat = 22
        static let topRare: CGFloat = 12
        /// 上半與四格中間、字母與字中間、行與行中間、一行裡面、四格中間
        static let gap: CGFloat = 12
        static let markGap: CGFloat = 14
        static let rowGap: CGFloat = 5
        static let inGap: CGFloat = 8
        /// 一種物資的色塊、名字、數字中間；面板到下面那塊小牌
        static let shareGap: CGFloat = 5
        static let goalGap: CGFloat = 8
        /// 字放很大時，物資加稀有的東西超過幾行就不放那塊小牌
        static let goalRows = 4
        static let gradeGap: CGFloat = 8
        /// 字母的方塊邊長、一格幾點；四格等級多高、字母一格幾點、字母到字
        static let mark: CGFloat = 64
        static let markCell: CGFloat = 6
        static let gradeTall: CGFloat = 52
        static let gradeCell: CGFloat = 2
        static let gradeIn: CGFloat = 4
        /// 標題前面、每一行前面的色塊
        static let titleSwatch: CGFloat = 8
        static let rowSwatch: CGFloat = 9
        /// 稀有的東西：那一行的小圖、亮相的方塊、裡面的圖各一格幾點；名字離方塊中心多遠
        static let rareCell: CGFloat = 2
        static let prize: CGFloat = 84
        static let prizeCell: CGFloat = 4
        static let prizeName: CGFloat = 78

        static let titleFont = Fonts.tab.weight(.bold)
        static let rowFont = Fonts.sub.weight(.bold)
        static let noteFont = Fonts.tab
        static let gradeFont = Font.system(.caption2).weight(.bold)
        static let nameFont = Fonts.bodyStrong.weight(.heavy)
        /// 亮相時名字的描邊：四邊各一點
        static let nameEdge: CGFloat = 2
    }
}

extension Tokens {
    /// 開包的樣本頁（SackSamplePage）：定格與假的那一趟，只有開發版與 TestFlight 版看得到
    enum SackSample {
        /// 地平線在場景的幾成高；上面那一排離螢幕上緣多遠；至少幾個村民
        static let horizon = 0.635
        static let headTop: CGFloat = 64
        static let folk = 3
        /// 定格比那一拍早、晚幾秒；亮相之後幾秒
        static let early = 0.12
        static let late = 0.09
        static let shown = 0.25
        /// 45 分的一趟，四級各多帶幾份、房子給幾份
        static let minutes = 45.0
        static let extras = [0, 9, 23, 45]
        static let tech = 13
    }
}
