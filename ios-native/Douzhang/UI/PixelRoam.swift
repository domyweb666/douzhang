private typealias Art = Tokens.TribeArt

/// 還在出沒的精怪在部落裡怎麼走：左右來回，各走各的那條縫。
/// 只看傳進來的時刻算，不讀時鐘、不用亂數、不存狀態，所以畫的與點的對得起來。
enum PixelRoam {
    /// 這隻精怪此刻在橫的幾成（0 貼左、1 貼右）。只看時間，每次算都一樣
    static func share(_ kind: TribeSpiritKind, time: Double) -> Double {
        guard time.isFinite else { return 0 }
        // 第二隻慢一點、起點也錯開，兩隻才不會並排走
        let seat = Double(lane(kind))
        let lap = Art.roamLap * (1 + seat * Art.roamSpread)
        guard lap > 0 else { return 0 }
        let turns = time / lap + seat * Art.roamSpread
        let part = turns - turns.rounded(.down)
        // 三角波：0 → 1 → 0，一圈是 1
        return min(1, max(0, 1 - abs(part * 2 - 1)))
    }

    /// 走在第幾排的腳下面那條縫（0 起）：嘰喳鳥 0、敲門小鬼 1
    static func lane(_ kind: TribeSpiritKind) -> Int {
        switch kind {
        case .chatter: 0
        case .knocker: 1
        }
    }
}
