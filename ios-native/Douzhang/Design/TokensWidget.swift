/// 中的小工具上面那張部落小圖（app 畫好存起來，小工具一格一格放大）。單位都是格，一格存成一個像素。
/// 排法照 12-25 多米選的比較稿「乙」：蓋好的東西在地平線上站一排，營火與村民在最前面。
extension Tokens {
    enum WidgetArt {
        /// 整張幾格寬、幾格高（中的小工具那個窗大約三比一）
        static let cols = 128
        static let rows = 44
        /// 地平線在第幾格
        static let horizon = 31
        /// 太陽：平常靠右，離右邊、離上面幾格；專注中升高、往中間（在寬的幾成）。
        /// 窗比這張圖扁，圖的最上面會被切掉（iPhone SE 切 4.1 格、iPhone 17 切 2.3 格）：
        /// 離上面不准少於 5 格，不然太陽缺一塊（WidgetShelfTests 會查）
        static let sunInset = 8
        static let sunTop = 6
        static let sunTopFocus = 5
        static let sunShareFocus = 0.56
        /// 雲離左邊、離上面幾格（這個時代有雲才畫）
        static let cloudLeft = 8
        static let cloudTop = 6
        /// 遠處的樹與石頭、蓋好的東西，腳比地平線低幾格
        static let farSink = 1
        static let thingSink = 6
        /// 蓋好的東西最多畫幾樣；照這個順序放進五個位子（正中間留到最後：前面有營火）
        static let thingSeats = [1, 3, 0, 4, 2]
        /// 營火與村民的腳離底邊幾格
        static let frontFoot = 2
        /// 村民最多畫幾個；每個人的左邊離正中間幾格
        static let folkSeats = [-19, 10, -32, 23]

        // MARK: 樣本頁那幾張小工具上的假資料（今天 80 分、3 趟；專注中剩 24 分、走了四成多）

        static let sampleMinutes = 80
        static let sampleTrips = 3
        static let sampleLeft = 24
        static let samplePart = 0.42
        /// 樣本頁鎖定畫面那張卡：這一趟走完換幾份
        static let sampleGain = 25
    }
}
