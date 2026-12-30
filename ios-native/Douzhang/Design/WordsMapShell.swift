/// 地圖空殼上的字：只有開發版與 TestFlight 版看得到，不進詞彙表。
enum WordsMapShell {
    static let title = "地圖空殼"
    static let usual = "平常的量"
    static let full = "最滿的量"
    static let zoomIn = "放大"
    static let zoomOut = "縮小"
    static let home = "回家"
    static let wide = "放大成整頁"
    static let window = "回首頁的窗"
    static let clock = "25:00"
    static let hint = "拖一下、兩指縮放，這裡會寫這一次順不順。右上切到平常的量，點樹可以開地。"
    static let mapLabel = "地圖"

    static func reading(_ reading: MapReading) -> String {
        "這一次：每秒 \(reading.perSecond) 格，最久一格 \(reading.longestMs) 毫秒，"
            + "掉 \(reading.dropped) 格（共 \(reading.frames) 格）"
    }

    static func worst(_ reading: MapReading) -> String {
        "目前最差的一次：掉 \(reading.dropped) 格，最久 \(reading.longestMs) 毫秒"
    }

    static func painted(_ tenths: Int) -> String {
        "開一塊地重畫花了 \(tenths / 10).\(tenths % 10) 毫秒"
    }
}
