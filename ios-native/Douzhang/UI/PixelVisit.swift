private typealias Art = Tokens.TribeArt

/// 送物資蓋東西時的小拜：跑到那塊地下面排好，舉手彎腰三次，再走回去。誰拜、怎麼排跟原本一樣
/// （PixelFolk），只有過去改成用跑的、回來改成用走的。蓋好了的那一次，等房子疊完輪流跳一下才拜。
/// 秒數從送的那一刻起算（past）。減少動態、截圖定格照舊走 PixelFolk.stance。
struct PixelVisitPlan: Equatable {
    let rite: PixelRite
    let cols: Int
    /// 參加的人（村民編號，由左到右）與各自怎麼跑
    let order: [Int]
    let dashes: [PixelDash]
    /// 有值＝房子幾秒蓋好：從那一刻輪流跳
    let done: Double?
    /// 開始拜、拜完的時刻
    let begins: Double
    let rises: Double

    /// done 給整棟蓋好的時刻（PixelLayers.done 加上等半頁收起來的那一段）；只送一部分的給 nil
    init(_ rite: PixelRite, count: Int, cols: Int, done: Double? = nil) {
        let cols = max(0, cols)
        let spots = (0 ..< min(TribeRule.folkMax, max(0, count))).map {
            PixelStroll.col($0, time: rite.start, cols: cols)
        }
        let order = PixelVisitPlan.joins(spots, rite: rite, cols: cols)
        let goals = PixelVisitPlan.slots(order.count, rite: rite, cols: cols)
        let pace = PixelDash.pace(cols: cols)
        let raw = zip(order, goals).map { index, goal in
            PixelDash(from: spots[index], into: goal, goes: 0, pace: pace)
        }
        let dashes = PixelDash.lined(raw, seeds: order, after: Tokens.Visit.wait)
        let come = (dashes.map(\.reached).max() ?? 0) + Tokens.Visit.settle
        let cheered = done.map { $0 + PixelLayers.cheerEnds(order.count) } ?? 0
        self.rite = rite
        self.cols = cols
        self.order = order
        self.dashes = dashes
        self.done = done
        begins = max(come, cheered)
        rises = begins + Art.riteTime
    }

    /// 橫的能走幾格、那塊地在第幾格
    private static func target(_ rite: PixelRite, cols: Int) -> (room: Double, spot: Double) {
        let room = Double(max(0, cols - Tokens.Kneel.body))
        return (room, rite.target.isFinite ? min(1, max(0, rite.target)) * room : 0)
    }

    /// 這次誰拜，由左到右：蓋好了是全部，只送一部分是最近的幾個
    private static func joins(_ spots: [Double], rite: PixelRite, cols: Int) -> [Int] {
        let goal = target(rite, cols: cols).spot
        let near = spots.indices.sorted { left, right in
            let gaps = (abs(spots[left] - goal), abs(spots[right] - goal))
            return gaps.0 == gaps.1 ? left < right : gaps.0 < gaps.1
        }
        let few = rite.worship.full ? spots.count : max(0, Art.riteFew)
        return near.prefix(few).sorted { left, right in
            spots[left] == spots[right] ? left < right : spots[left] < spots[right]
        }
    }

    /// 由左到右各站在第幾格。那塊地在最邊邊時整排往裡面挪，不要有人走出畫面
    private static func slots(_ count: Int, rite: PixelRite, cols: Int) -> [Double] {
        let (room, goal) = target(rite, cols: cols)
        let half = Double(max(0, count - 1)) / 2 * Art.riteGap * room
        let middle = max(min(goal, room - half), half)
        return (0 ..< count).map { place in
            let spot = middle - half + Double(place) * Art.riteGap * room
            return min(room, max(0, spot)).rounded()
        }
    }

    func gait(_ index: Int, at past: Double) -> PixelGait {
        let time = rite.start + past
        let roam = PixelStroll.gait(index, time: time, cols: cols)
        guard past.isFinite, past >= 0, let place = order.firstIndex(of: index) else { return roam }
        let dash = dashes[place]
        if past < dash.goes {
            return PixelGait(col: dash.from, move: .front, lift: hop(place, at: past) ?? 0)
        }
        if past < dash.reached {
            return dash.gait(at: past)
        }
        if past < begins {
            guard let lift = hop(place, at: past) else {
                return PixelGait(col: dash.into, move: .front)
            }
            return PixelGait(col: dash.into, move: .raise, lift: lift)
        }
        if past < rises {
            let steps = max(1, Art.riteBows * 2)
            let step = min(steps - 1, Int((past - begins) / Art.riteTime * Double(steps)))
            return PixelGait(col: dash.into, move: step % 2 == 0 ? .raise : .bow)
        }
        return homeward(dash).gait(index, at: past, goal: roam.col) ?? roam
    }

    /// 全部走回平常該在的地方的時刻
    var ends: Double {
        order.indices.map { place in
            homeward(dashes[place]).ends { past in
                PixelStroll.col(order[place], time: rite.start + past, cols: cols)
            }
        }.max() ?? rises
    }

    private func homeward(_ dash: PixelDash) -> PixelHomeward {
        PixelHomeward(from: dash.into, leaves: rises, pace: dash.pace)
    }

    private func hop(_ place: Int, at past: Double) -> Int? {
        done.flatMap { PixelLayers.cheer(place, at: past - $0) }
    }
}
