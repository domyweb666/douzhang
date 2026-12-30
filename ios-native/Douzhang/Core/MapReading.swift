/// 一次拖動或縮放量到的：畫了幾格、每秒幾格、最久的一格、掉了幾格。
struct MapReading: Equatable {
    var frames: Int
    var perSecond: Int
    var longestMs: Int
    var dropped: Int

    /// 比較差的那一次：先看掉幾格，再看最久的一格
    func isWorse(than other: MapReading) -> Bool {
        (dropped, longestMs) > (other.dropped, other.longestMs)
    }
}
