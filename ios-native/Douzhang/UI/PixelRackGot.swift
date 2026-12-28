import Foundation

/// 時間軸、當天清單上的一趟。TimelineItem 沒有帶那一趟的編號，用它帶的這幾樣認。
struct PixelRackTrip: Hashable {
    var dayKey: String
    var start: Millis
    var typeId: String
    var len: Double
    var flow: Double

    init(_ item: TimelineItem, dayKey: String) {
        self.dayKey = dayKey
        start = item.start
        typeId = item.typeId
        len = item.len
        flow = item.flow
    }
}

/// 「這天換到」的一樣：哪個標籤、幾份。
struct PixelRackShare: Equatable, Identifiable {
    var type: TagType
    var amount: Int

    var id: String {
        type.id
    }
}

/// 紀錄頁的「換到」：每一趟專注換到幾份物資（介面改版 DD7）。純算，只讀不寫。
/// 存檔裡沒有記每一趟換到幾份：倉庫的累計本來就是每次從紀錄與樹重新算的（Tribe.earned）。
/// 這裡用同一個走法把那個累計拆回每一趟：每分鐘 1 份、照每日上限（Tribe.dayPower），
/// 加上房子給的（Tribe.bonus，蓋好之前的趟不補）與開包多帶的（Tribe.sacks）。
/// 不算以前地圖搬回來的、換物資換進來的、花掉的。
/// 拆完按物資跟倉庫進來的（Grove.flow）對帳，有任何一種對不上就整份不給（find 回 nil），畫面上就不寫「換到」。
struct PixelRackGot: Equatable {
    /// 日期鍵 → 標籤編號（Tribe.owner 的那個）→ 那天換到幾份
    fileprivate(set) var byDay: [String: [String: Int]] = [:]
    /// 日期鍵 → 哪種物資 → 那天進幾份。同一批份數換一個分法，加起來跟 byDay 一樣
    fileprivate(set) var goodsByDay: [String: [TribeGoods: Int]] = [:]
    /// 認得出來的每一趟換到幾份
    fileprivate(set) var byTrip: [PixelRackTrip: Int] = [:]
    /// 每一趟開出什麼、拿到哪幾樣。跟著這一份一起留著（RackSeen），日記與倉庫不用再走一遍紀錄
    fileprivate(set) var sacks = SackHauls()

    /// 走法跟 Tribe.powerByType 一模一樣：日期鍵由小到大、同一天照收下時刻、每日上限用 dayPower、
    /// 歸屬用 Tribe.owner；取整數在累計上取（一趟 0.5 份不會每次都被捨掉）。
    static func find(_ state: AppState, sheet: TribeSheet) -> PixelRackGot? {
        // 對帳的那一邊只算紀錄帶回來的：地塊與換物資不算
        let land = TribeSheet(tree: TreeLog(nodes: sheet.tree.nodes), carry: sheet.carry)
        let tally = GroveTally(state, sheet: sheet)
        let sacks = tally.sacks
        let bonus = Tribe.extras(state, plots: sheet.plots, tree: sheet.tree, sacks: sacks)
        var walk = PixelRackWalk(bonus: bonus, carry: sheet.carry)
        walk.found.sacks = sacks
        var power: [String: Double] = [:]
        for dayKey in state.days.keys.sorted() {
            let beans = (state.days[dayKey]?.beans ?? []).stableSorted { $0.keptAt }
            var used = 0.0
            for bean in beans {
                let add = Tribe.minutes(bean)
                let typeId = Tribe.owner(state, bean).id
                let before = power[typeId] ?? 0
                let after = before + Tribe.dayPower(used: used, add: add)
                used += add
                power[typeId] = after
                let base = max(0, TribeRule.whole(after) - TribeRule.whole(before))
                walk.add(bean, dayKey: dayKey, typeId: typeId, base: base)
            }
        }
        return walk.settled(against: Grove.flow(
            tally.trips,
            more: tally.more,
            sheet: land,
            hauled: [:]
        ).into)
    }

    /// 這一趟換到幾份。作廢的、認不出來的、0 份的都回 nil：畫面就不寫。
    func amount(_ item: TimelineItem, dayKey: String) -> Int? {
        guard item.kind == .bean, let amount = byTrip[PixelRackTrip(item, dayKey: dayKey)],
              amount > 0 else { return nil }
        return amount
    }

    /// 這幾天一共換到幾份；typeId 有給就只算那個標籤。
    func total(_ keys: [String], typeId: String? = nil) -> Int {
        keys.reduce(0) { sum, key in
            let day = byDay[key] ?? [:]
            guard let typeId else { return sum + day.values.reduce(0, +) }
            return sum + (day[typeId] ?? 0)
        }
    }

    /// 這幾天那種物資一共進幾份。
    func total(_ keys: [String], goods: TribeGoods) -> Int {
        keys.reduce(0) { $0 + (goodsByDay[$1]?[goods] ?? 0) }
    }

    /// 這天每個標籤換到幾份：多的在前，一樣多照設定裡的順序。沒有就是空的。
    func shares(_ dayKey: String, state: AppState) -> [PixelRackShare] {
        let day = byDay[dayKey] ?? [:]
        let found = day.keys.sorted().compactMap { typeId -> PixelRackShare? in
            guard let amount = day[typeId], amount > 0 else { return nil }
            return PixelRackShare(type: Machine.typeOf(state, typeId), amount: amount)
        }
        let order = state.settings.types.map(\.id)
        let placed = found.stableSorted { Double(order.firstIndex(of: $0.type.id) ?? order.count) }
        return placed.stableSorted { -Double($0.amount) }
    }
}

/// 一趟一趟記下來，最後對帳。
private struct PixelRackWalk {
    /// 技術多給的加開包多帶的：番茄編號（Tribe.key(of:)）→ 份數。拿過就拿掉，同一個編號只拿一次
    var bonus: [String: Int]
    /// TribeSheet.carry
    var carry: [String: [GroveLoad]]
    var found = PixelRackGot()
    /// 每種物資拆出來的加總，最後跟倉庫的對
    var sums: [TribeGoods: Int] = [:]
    /// 有多拿的那幾趟：番茄編號 → 是哪一趟
    var bonused: [String: PixelRackTrip] = [:]
    /// 分不清楚的那幾趟：最後拿掉，畫面上不寫
    var unsure: Set<PixelRackTrip> = []
    /// 撞號的兩趟不在同一天、又有多拿的：那幾份該算在哪一天分不出來
    /// （每個標籤的加總照樣對得上，對帳擋不到），整份不給
    var isSplit = false

    mutating func add(_ bean: Bean, dayKey: String, typeId: String, base: Int) {
        let key = Tribe.key(of: bean)
        let extra = bonus.removeValue(forKey: key) ?? 0
        let amount = base + extra
        for (goods, count) in Grove.spread(amount, typeId: typeId, loads: carry[key] ?? []) {
            sums[goods, default: 0] += count
            found.goodsByDay[dayKey, default: [:]][goods, default: 0] += count
        }
        if amount > 0 {
            found.byDay[dayKey, default: [:]][typeId, default: 0] += amount
        }
        // 時間軸上的那一格由 Receipt.timeline 自己做：開始時刻怎麼推只有它知道
        guard let item = Receipt.timeline(DayRecord(beans: [bean])).first else { return }
        let trip = PixelRackTrip(item, dayKey: dayKey)
        if let twin = bonused[key] {
            // 兩趟撞號：多拿的分不出是誰的
            unsure.insert(twin)
            unsure.insert(trip)
            if twin.dayKey != dayKey {
                isSplit = true
            }
        } else if extra > 0 {
            bonused[key] = trip
        }
        // 兩趟在時間軸上長得一模一樣、份數卻不同：分不出哪一格是哪一趟
        if let known = found.byTrip[trip], known != amount {
            unsure.insert(trip)
        }
        found.byTrip[trip] = amount
    }

    /// 每種物資的加總都跟倉庫的累計一樣才給；有一個對不上就整份不給。
    func settled(against earned: [TribeGoods: Int]) -> PixelRackGot? {
        guard !isSplit,
              sums.filter({ $0.value > 0 }) == earned.filter({ $0.value > 0 }) else { return nil }
        var done = found
        for trip in unsure {
            done.byTrip[trip] = nil
        }
        return done
    }
}
