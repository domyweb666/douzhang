import Foundation

/// 「下一樣」還差多少（LL 規格 1.3）。哪一樣是 TribeSnapshot.grove.next 挑的，這裡只加總成一個數。
/// 首頁大時間下面那一顆、日記、倉庫都拿這一份，幾個地方的數字才對得上。不存任何東西。
struct TribeGoal: Equatable {
    var god: TribeGod
    /// 第幾棟，1 起
    var tier: Int
    /// 以前的工地，還在蓋
    var isSite: Bool
    /// 還要付的（兩種加起來；倉庫那一列只算它自己那一種）
    var want: Int
    /// 其中還差的（0＝現在就付得起）
    var lack: Int
    /// 這趟走完還差：包先裝缺的，所以就是還差的減掉這趟換到的，不小於 0
    var left: Int
}

extension TribeGoal {
    /// gain 是這趟走完會換到幾份（沒有在算哪一趟就不給）。
    /// 選了不釘、三十樣都蓋好：回 nil，畫面那一行不出現。
    static func find(_ shot: TribeSnapshot, gain: Int = 0) -> TribeGoal? {
        let next = shot.grove.next
        return make(
            shot,
            want: next.need.values.reduce(0, +),
            lack: next.lack.values.reduce(0, +),
            gain: gain
        )
    }

    /// 只看一種物資：下一樣不用這一種就是 nil。
    static func find(_ shot: TribeSnapshot, goods: TribeGoods) -> TribeGoal? {
        guard let want = shot.grove.next.need[goods] else { return nil }
        return make(shot, want: want, lack: shot.grove.next.lack[goods] ?? 0, gain: 0)
    }

    private static func make(
        _ shot: TribeSnapshot,
        want: Int,
        lack: Int,
        gain: Int
    ) -> TribeGoal? {
        guard let item = shot.grove.next.item else { return nil }
        return TribeGoal(
            god: item.god,
            tier: item.tier,
            isSite: shot.grove.cell(item)?.state == .site,
            want: want,
            lack: lack,
            left: max(0, lack - max(0, gain))
        )
    }
}
