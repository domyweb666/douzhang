/// 週報的截圖走查（scripts/screens.sh 250–266）。只開畫面：不碰買了沒，正式 build 一律是 nil。
extension LaunchOptions {
    struct WeeklyShot: Equatable {
        /// 照買了的樣子畫
        var isPaid: Bool
        /// 往回翻幾張
        var back = 0
        /// 翻到最近一張有「上個月」的
        var isMonth = false
        /// 停在最下面
        var isEnd = false
    }

    /// DOUZHANG_PAGE 是 "weekly"；DOUZHANG_RACK 是 "free"、"paid"、"paid-2"、"paid-month"，後面可以加 "-end"
    static var weekly: WeeklyShot? {
        guard value("DOUZHANG_PAGE") == "weekly" else { return nil }
        let words = value("DOUZHANG_RACK").split(separator: "-").map(String.init)
        return WeeklyShot(
            isPaid: words.first == "paid",
            back: words.compactMap { Int($0) }.first ?? 0,
            isMonth: words.contains("month"),
            isEnd: words.contains("end")
        )
    }
}
