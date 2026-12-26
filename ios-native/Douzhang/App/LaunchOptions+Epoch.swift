/// 換時代的定格截圖（scripts/screens.sh 150–159）。
extension LaunchOptions {
    struct EpochShot: Equatable {
        var moment: PixelEraMoment
        /// 減少動態的樣子：場景直接是新的，只有布條
        var isStill = false
    }

    /// "tribe-epoch-75"、"-140"、"-230"、"-345"、"-400"：從上一個時代換到現在這個，定格在第幾秒（一百倍）。
    /// "tribe-epoch-still" 是減少動態的布條。待機與休息都直接在首頁演
    static var tribeEpoch: EpochShot? {
        let page = value("DOUZHANG_PAGE")
        let head = "tribe-epoch-"
        guard page.hasPrefix(head) else { return nil }
        let name = String(page.dropFirst(head.count))
        if name == "still" {
            return EpochShot(moment: .cheer, isStill: true)
        }
        return PixelEraMoment(rawValue: name).map { EpochShot(moment: $0) }
    }
}
