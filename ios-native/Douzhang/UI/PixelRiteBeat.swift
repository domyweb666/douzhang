import Foundation

/// 收下祭拜這一場，第幾秒要叫畫面做什麼。收下時排好一張，TribeDesk 照著一個一個做；
/// 被收掉（又開始計時、看不到了）就換一張或整張不做，還沒到的都不發。
struct PixelRiteBeat: Equatable {
    enum Kind: Equatable {
        /// 第幾包落地（從 0 數）、還差幾份沒加到數字上（最後一包是 0）
        case land(index: Int, left: Int)
        /// 從鈴響換成休息的樣子換完了
        case turned
        /// 講「進倉庫了」那句
        case greet
        /// 不用每一格都重畫了、全部演完
        case calm, end
    }

    /// 收下之後幾秒
    var time: Double
    var kind: Kind

    /// 照時刻排好；同一刻的照這裡寫的先後。
    /// 減少動態只有講話與演完；又開始計時（cut）之後只剩走回去
    static func list(_ play: PixelKneelPlay) -> [PixelRiteBeat] {
        var found: [PixelRiteBeat] = []
        let start = play.plan.cut ?? 0
        if play.plan.cut == nil {
            if !play.isStill {
                found += lands(play.plan.drop)
                found.append(PixelRiteBeat(time: Tokens.Turn.over, kind: .turned))
            }
            found.append(PixelRiteBeat(time: play.landed, kind: .greet))
        }
        let calms = max(start, play.calms)
        found.append(PixelRiteBeat(time: calms, kind: .calm))
        found.append(PixelRiteBeat(time: max(calms, play.ends), kind: .end))
        return found.stableSorted { $0.time }
    }

    /// 每一包落地，照落地的先後數
    private static func lands(_ drop: PixelDrop) -> [PixelRiteBeat] {
        drop.parcels.map(\.lands).sorted().enumerated().map { index, time in
            let left = drop.cue.amount - drop.got(at: time)
            return PixelRiteBeat(time: time, kind: .land(index: index, left: left))
        }
    }
}
