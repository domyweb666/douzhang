private typealias Art = Tokens.TribeArt

/// 送物資蓋東西時的小拜：跑到那塊地下面排好，舉手彎腰三次，再走回去。誰拜、怎麼排跟原本一樣
/// （PixelFolk），只有過去改成用跑的、回來改成用走的。房子剛在眼前疊好的那一次（worship.cheers），
/// 先在原地輪流跳，跳完才跑。秒數從收到拜的訊號起算（past）；疊房子的那一次，訊號是疊完那一刻才給的。
/// 減少動態、舉手的定格照舊走 PixelFolk.stance。
struct PixelVisitPlan: Equatable {
    let rite: PixelRite
    let cols: Int
    /// 參加的人（村民編號，由左到右）與各自怎麼跑
    private(set) var order: [Int]
    private(set) var dashes: [PixelDash]
    /// 開始拜、拜完的時刻
    let begins: Double
    let rises: Double
    /// 有值＝又開始計時了：從那一刻的位置走回去
    private(set) var cut: PixelVisitCut?
    /// 上一次還沒走回去就又拜一次：這次沒去的人那一刻在第幾格，從那裡走回去
    private(set) var strays: [Int: Double] = [:]

    /// before 是上一次還沒演完的：每個人從當下的位置接著跑，不瞬移。
    /// walker 有值＝第一個村民剛講完話、正走回去，此刻在第幾格：從那裡起跑
    init(
        _ rite: PixelRite,
        count: Int,
        cols: Int,
        after before: PixelVisitPlan? = nil,
        walker: Double? = nil
    ) {
        let cols = max(0, cols)
        let last = before.flatMap { $0.cols == cols ? $0 : nil }
        let spots = (0 ..< min(TribeRule.folkMax, max(0, count))).map { (index: Int) -> Double in
            // 上一次還管著的照上一次走，剛講完話的那個照他走回去的走，跟畫的先後一樣
            if let last, last.leads(index) {
                return last.gait(index, at: rite.start - last.rite.start).col
            }
            if index == 0, let walker {
                return walker
            }
            return PixelStroll.col(index, time: rite.start, cols: cols)
        }
        let order = PixelVisitPlan.joins(spots, rite: rite, cols: cols)
        let goals = PixelVisitPlan.slots(order.count, rite: rite, cols: cols)
        let pace = PixelDash.pace(cols: cols)
        let raw = zip(order, goals).map { index, goal in
            PixelDash(from: spots[index], into: goal, goes: 0, pace: pace)
        }
        let wait = rite.worship.cheers
            ? PixelLayers.cheerEnds(order.count) : Tokens.Visit.wait
        let dashes = PixelDash.lined(raw, seeds: order, after: wait)
        self.rite = rite
        self.cols = cols
        self.order = order
        self.dashes = dashes
        begins = (dashes.map(\.reached).max() ?? wait) + Tokens.Visit.settle
        rises = begins + Art.riteTime
        if last != nil {
            for index in spots.indices where !order.contains(index) {
                strays[index] = spots[index]
            }
        }
    }

    /// 這個人歸不歸這一次管；不歸的照平常走
    func leads(_ index: Int) -> Bool {
        strays[index] != nil || order.contains(index)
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
        guard past.isFinite, past >= 0 else { return roam }
        if let stray = strays[index] {
            let home = PixelHomeward(from: stray, leaves: 0, pace: PixelDash.pace(cols: cols))
            return home.gait(index, at: past, goal: roam.col) ?? roam
        }
        guard let place = order.firstIndex(of: index) else { return roam }
        if let cut, past >= cut.past {
            let home = PixelHomeward(
                from: cut.cols[place],
                leaves: cut.past,
                pace: dashes[place].pace
            )
            return home.gait(index, at: past, goal: roam.col) ?? roam
        }
        let dash = dashes[place]
        if past < dash.goes {
            let lift = hop(index, at: past)
            return PixelGait(col: dash.from, move: lift == nil ? .front : .raise, lift: lift ?? 0)
        }
        if past < dash.reached {
            return dash.gait(at: past)
        }
        if past < begins {
            return PixelGait(col: dash.into, move: .front)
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
        let pace = PixelDash.pace(cols: cols)
        var walks = order.indices.map { place -> (Int, PixelHomeward) in
            let home = cut.map {
                PixelHomeward(from: $0.cols[place], leaves: $0.past, pace: pace)
            }
            return (order[place], home ?? homeward(dashes[place]))
        }
        walks += strays.map { ($0.key, PixelHomeward(from: $0.value, leaves: 0, pace: pace)) }
        let last = walks.map { index, home in
            home.ends { PixelStroll.col(index, time: rite.start + $0, cols: cols) }
        }.max()
        return max(last ?? 0, cut?.past ?? rises)
    }

    private func homeward(_ dash: PixelDash) -> PixelHomeward {
        PixelHomeward(from: dash.into, leaves: rises, pace: dash.pace)
    }

    /// 剛蓋好，這個人這一格跳幾格高；沒參加、還沒輪到、跳完了是 nil。
    /// 在講話的那個不去拜，也照這個在原地跳
    func hop(_ index: Int, at past: Double) -> Int? {
        guard rite.worship.cheers, cut == nil,
              let place = order.firstIndex(of: index) else { return nil }
        return PixelLayers.cheer(place, at: past)
    }

    /// 那塊地上方的光點各飄了幾格：拜的時候才有
    func sparks(at past: Double) -> [Int] {
        cut == nil ? PixelFolk.rises((past - begins) / Art.riteTime) : []
    }

    /// 又開始計時：每個人從這一刻的位置走回去。已經收過、全部走回去了是 nil。
    /// skipped 那個人拿掉，不歸這裡管
    func cut(at past: Double, without skipped: Int? = nil) -> PixelVisitPlan? {
        guard cut == nil, past.isFinite, past < ends else { return nil }
        let moment = max(0, past)
        var next = self
        next.order.removeAll { $0 == skipped }
        if let skipped {
            next.strays[skipped] = nil
        }
        next.dashes = zip(order, dashes).filter { $0.0 != skipped }.map(\.1)
        next.cut = PixelVisitCut(
            past: moment,
            cols: next.order.map { gait($0, at: moment).col }
        )
        return next
    }
}

/// 小拜在第幾秒被收掉、那一刻每個人（照 order）在第幾格。
struct PixelVisitCut: Equatable {
    var past: Double
    var cols: [Double]
}
