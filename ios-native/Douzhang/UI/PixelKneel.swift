private typealias Art = Tokens.Kneel

/// 一包物資這一格畫在哪：左邊在第幾格、腳在第幾格、壓扁幾格、還在往下掉（後面拖一條光）。
struct PixelParcelSpot: Equatable {
    var index: Int
    var col: Double
    var foot: Double
    var squash = 0
    var isFalling = false
}

/// 一個人在這一場裡的位子與時間：從哪跑到哪、中間往外第幾個、跪哪一邊、慢別人多久、幾秒起身。
struct PixelKneelSeat: Equatable {
    var dash: PixelDash
    var rank: Int
    var isLeftSide: Bool
    var lag: Double
    var quits: Double
}

/// 收下物資後全村跪拜的時間表。收下那一刻的東西給進來就全部排好，之後每一格只看時刻算：
/// 不讀時鐘、不用亂數、不記走到哪，同一個時刻畫幾次都一樣。秒數從收下那一刻起算（past）。
/// 每個人這一格的樣子在 PixelKneelGait.swift。
struct PixelKneelPlan: Equatable {
    let cue: PixelKneelCue
    let drop: PixelDrop
    /// 照村民的編號
    let seats: [PixelKneelSeat]
    let bows: Int
    /// 第一拜開始、最後一拜起來開始收的時刻
    let begins: Double
    let rises: Double
    /// 提早收掉的時刻（又開始計時）：沒跪完的從當下的位置走回去；nil＝照常演完
    var cut: Double?
    /// 收掉那一刻第一個村民站在第幾格：他本來要走去講話，改成走回平常的地方；nil＝照 cut 算
    var strayed: Double?

    init(_ given: PixelKneelCue) {
        let cue = given.safe
        let drop = PixelDrop(cue)
        let row = PixelKneelPlan.row(cue, after: drop.burst + Art.turnWait)
        let bows = drop.parcels.isEmpty ? Art.bowsEmpty : cue.bows ?? Art.bows
        let begins = PixelKneelPlan.start(row, full: drop.full, bows: bows)
        let rises = begins + Double(bows - 1) * Art.bowBeat + Art.leanEnd
            + Art.downLast + Art.riseWait
        self.cue = cue
        self.drop = drop
        self.bows = bows
        self.begins = begins
        self.rises = rises
        seats = row.map { seat in
            var seat = seat
            // 晚到的至少跪好了才起身
            seat.quits = max(rises + seat.lag * Art.leaveLag, seat.dash.reached + Art.settleTime)
            return seat
        }
    }

    // MARK: 排位子

    /// 照收下那一刻的位置由左到右排，左邊的人跪左邊、右邊的人跪右邊，離中間近的坐裡面。
    /// 照編號回。after 是最快幾秒起跑
    private static func row(_ cue: PixelKneelCue, after: Double) -> [PixelKneelSeat] {
        let spots = (0 ..< cue.folk).map { PixelStroll.col($0, time: cue.start, cols: cue.cols) }
        let order = spots.indices.sorted { left, right in
            spots[left] == spots[right] ? left < right : spots[left] < spots[right]
        }
        let middle = cue.cols / 2
        let half = order.count == 1
            ? (spots[0] < Double(middle) - Art.fireHalf ? 1 : 0) : (order.count + 1) / 2
        let pace = PixelDash.pace(cols: cue.cols)
        let raw = order.enumerated().map { place, index in
            PixelDash(
                from: spots[index],
                into: seat(place, half: half, count: order.count, cols: cue.cols),
                goes: after,
                pace: pace
            )
        }
        let dashes = PixelDash.lined(raw, seeds: order, after: after)
        var seats = [PixelKneelSeat?](repeating: nil, count: order.count)
        for (place, index) in order.enumerated() {
            let isLeft = place < half
            let rank = isLeft ? half - 1 - place : place - half
            let late = PixelStroll.scatter(index + Art.widest) * Art.lagJitter
            seats[index] = PixelKneelSeat(
                dash: dashes[place],
                rank: rank,
                isLeftSide: isLeft,
                lag: Double(rank) * Art.lagStep + late,
                quits: 0
            )
        }
        return seats.compactMap { $0 }
    }

    /// 由左到右第 place 個人跪在第幾格。人多、畫面窄就擠近一點，不跪到畫面外面
    static func seat(_ place: Int, half: Int, count: Int, cols: Int) -> Double {
        let middle = cols / 2
        let most = cols - Art.body
        let left = middle - Art.leftSeat
        let right = middle + Art.rightSeat
        let room = min(left - Art.seatEdge, most - Art.seatEdge - right)
        let inside = max(1, max(half, count - half) - 1)
        let gap = min(Art.seatGap, max(0, room) / inside)
        let toLeft: Int = left - (half - 1 - place) * gap
        let toRight: Int = right + (place - half) * gap
        let spot = place < half ? toLeft : toRight
        return Double(min(max(0, most), max(0, spot)))
    }

    /// 第一拜什麼時候開始：物資都落地了、八成五的人到了；再晚到的也趕得上最後一拜
    private static func start(_ seats: [PixelKneelSeat], full: Double, bows: Int) -> Double {
        let come = seats.map(\.dash.reached).sorted()
        let ready = full + Art.fullWait
        guard let last = come.last else { return ready }
        let crowd = Int((Double(come.count) * Art.crowdShare).rounded(.up)) - 1
        let most = come[min(come.count - 1, max(0, crowd))] + Art.crowdWait
        let late = last + Art.crowdWait - Double(bows - 1) * Art.bowBeat
        return max(ready, most, late)
    }

    // MARK: 時刻

    /// 每一拜額頭貼地的時刻（最中間那個人的）；最後一個就是震那一下的時候
    var downs: [Double] {
        (0 ..< bows).map { (turn: Int) -> Double in
            begins + Double(turn) * Art.bowBeat + Art.leanEnd
        }
    }

    /// 要震、要響的兩個時刻：第一包落地（沒有物資是 nil）、最後一拜額頭貼地。
    /// 先開包的那一趟，震在字母蓋到那一格（SackPlan.jolt），落地不再震
    var firstLand: Double? {
        cue.opens == nil ? drop.parcels.first?.lands : nil
    }

    var lastDown: Double {
        begins + Double(bows - 1) * Art.bowBeat + Art.leanEnd
    }

    /// 幾秒之後不用每一格都重畫了：都起身走回去了
    var calms: Double {
        let slow = seats.map(\.quits).max() ?? rises
        return min(cut ?? .infinity, slow) + Art.leaveWalk
    }

    /// 全部演完的時刻：每個人都走回平常該在的地方、小包都收好、光都暗了
    var ends: Double {
        let homes = seats.indices.map { index in
            homeward(index).ends { goal(index, at: $0) }
        }
        let light = min(cut ?? .infinity, rises) + Art.lightOut
        let store = drop.parcels.indices.map { stores($0) + Art.storeTime }
        return (homes + store + [light]).max() ?? light
    }

    /// 第 index 包幾秒跳進地窖鈕
    func stores(_ index: Int) -> Double {
        let usual = rises + Art.storeWait + Double(index) * Art.storeGap
        guard let cut else { return usual }
        return min(usual, cut + Double(index) * Art.cutGap)
    }

    // MARK: 物資、光、數字

    /// 這一格看得到的每一包。提早收掉時還在空中的直接不見，落了地的照樣跳進地窖
    func parcels(at past: Double) -> [PixelParcelSpot] {
        guard past.isFinite else { return [] }
        return drop.parcels.indices.compactMap { parcel($0, at: past) }
    }

    private func parcel(_ index: Int, at past: Double) -> PixelParcelSpot? {
        let parcel = drop.parcels[index]
        guard past >= parcel.leaves else { return nil }
        if let cut, past >= cut, cut < parcel.lands {
            return nil
        }
        let middle = Double(cue.cols / 2) - Double(Art.parcelWide) / 2
        let rest = middle + Double(parcel.seat.offset)
        if past < parcel.lands {
            let fall = drop.falling(parcel, at: past)
            let col = middle + (rest - middle) * fall.share
            return PixelParcelSpot(index: index, col: col, foot: fall.foot, isFalling: true)
        }
        let leaves = stores(index)
        if past < leaves {
            let isFlat = past < parcel.lands + Art.squashTime || past > leaves - Art.storeCrouch
            return PixelParcelSpot(
                index: index,
                col: rest,
                foot: parcel.foot,
                squash: isFlat ? 1 : 0
            )
        }
        let share = (past - leaves) / Art.storeTime
        guard share < 1 else { return nil }
        let goalCol = cue.cellar - Double(Art.parcelWide) / 2
        let goalFoot = Double(cue.rows) + Art.storeSink
        // 拋物線：一半的地方最高，越靠近終點壓得越低
        let hump: Double = 4 * share * (1 - share)
        let arch: Double = hump * Art.storeRise * (1 - share * Art.storeFlat)
        return PixelParcelSpot(
            index: index,
            col: rest + (goalCol - rest) * share,
            foot: parcel.foot + (goalFoot - parcel.foot) * share - arch
        )
    }

    /// 物資數字已經加了幾份。提早收掉就直接是總數
    func got(at past: Double) -> Int {
        if let cut, past >= cut {
            return cue.amount
        }
        return drop.got(at: past)
    }

    /// 地窖鈕這一格要不要往下壓：每一包跳進去的那一下
    func dips(at past: Double) -> Bool {
        drop.parcels.indices.contains { index in
            let hit = stores(index) + Art.storeTime
            if let cut, cut < drop.parcels[index].lands {
                return false
            }
            return past >= hit && past < hit + Tokens.Turn.cellarTime
        }
    }

    /// 天上那道光多亮（0 到 1）：碎開時亮起來、額頭貼地時最亮、起身時暗掉
    func light(at past: Double) -> Double {
        let isLow = downs.contains { past >= $0 && past < $0 + Art.lightBow }
        let full = drop.parcels.isEmpty ? Art.lightEmpty : 1
        return glow(at: past) * (isLow ? 1 : Art.lightUsual) * full
    }

    /// 只看亮起來與暗下去（0 到 1），不管拜到哪：飄的光點用
    func glow(at past: Double) -> Double {
        guard past.isFinite else { return 0 }
        let shown = PixelTurn.part(past, from: drop.burst, over: Art.lightIn)
        var gone = PixelTurn.part(past, from: rises, over: Art.lightOut)
        if let cut {
            gone = max(gone, PixelTurn.part(past, from: cut, over: Art.cutFade))
        }
        return shown * (1 - gone)
    }
}
