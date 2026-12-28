import Foundation

private typealias Art = Tokens.Sack

/// 開包這一段，第幾秒要叫畫面以外的做什麼：聲音、震動、物資條的數字。
/// 跟 PixelRiteBeat 同一種寫法：TribeDesk 照著一個一個做，跳過或收掉就整張不做、數字直接是總數。
struct SackBeat: Equatable {
    enum Kind: Equatable {
        /// 咚、啵，各是滿音量的幾成
        case thud(Double)
        case pop(Double)
        /// 字母蓋到：重震一下、咚滿音量、祭拜從這一刻開始
        case hit
        /// 物資條還差幾份沒加上去（0 是加完了）
        case count(left: Int)
        /// 稀有的東西亮相：輕震一下、啵滿音量
        case shown
        /// 演完了，面板停著
        case done
    }

    /// 按下之後幾秒
    var time: Double
    var kind: Kind

    /// 這一下要震
    var isFelt: Bool {
        kind == .hit || kind == .shown
    }

    /// 照時刻排好。減少動態只有一聲咚，數字一開始就是總數
    static func list(_ plan: SackPlan) -> [SackBeat] {
        guard !plan.cue.isStill else {
            return [
                SackBeat(time: 0, kind: .count(left: 0)),
                SackBeat(time: 0, kind: .thud(1)),
                SackBeat(time: plan.ends, kind: .done),
            ]
        }
        var found = [SackBeat(time: plan.lands, kind: .thud(Art.thudLoud))]
        found += zip(plan.tiers, Art.popLoud).map { SackBeat(time: $0, kind: .pop($1)) }
        found.append(SackBeat(time: plan.hit, kind: .hit))
        found += counts(plan)
        if let rare = plan.rare {
            found.append(SackBeat(time: rare.shows, kind: .shown))
        }
        found.append(SackBeat(time: plan.ends, kind: .done))
        return found
    }

    /// 數字換值的那幾下：跟面板同一條算式，值沒變的不排
    private static func counts(_ plan: SackPlan) -> [SackBeat] {
        var found: [SackBeat] = []
        var before = 0
        func add(_ time: Double) {
            let now = plan.got(at: time)
            guard now != before else { return }
            before = now
            found.append(SackBeat(time: time, kind: .count(left: plan.cue.total - now)))
        }
        for time in stride(from: plan.panel, to: plan.baseEnds, by: Art.countBeat) {
            add(time)
        }
        add(plan.baseEnds)
        if let extra = plan.extra {
            for time in stride(from: extra, to: plan.extraEnds, by: Art.countBeat) {
                add(time)
            }
            add(plan.extraEnds)
        }
        return found
    }
}
