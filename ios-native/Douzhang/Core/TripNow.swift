import Foundation

/// 照紀錄算到現在的樣子。畫面與出發都從這裡開始，兩邊看到的才會一樣。
struct TripNow {
    let walk: LandWalk
    let ledger: TripLedger
    let gains: TripGains
    let made: [MixKind: Millis]
    /// 手上有的，營火在最前，照拿到的先後
    let items: [TripGot]
    let gear: LandGear
    /// 蓋好的建築、家與走到的平地各第幾級
    let crafts: Set<CraftKind>
    let camps: [LandSpot: Int]
    let people: Int
    let waits: [GuestWait]
    /// 最後收下的那顆，有沒有出門都算
    let newest: TripLast?
    private let seed: UInt32

    init(_ state: AppState, sheet: TripSheet, plots: [Int: TribePlot], draft: UInt32) {
        let seed = sheet.land?.seed ?? draft
        let ledger = TripLedger(sheet.buys, seed: seed)
        let log = TripLog(state, orders: sheet.orders)
        let walk = LandWalk(map: LandMaker.map(seed), steps: log.steps, news: ledger.hosts)
        let gains = TripAsk.gains(sheet.answers)
        let raw = TripNow.raw(walk, gains)
        let made = MixRule.made(sheet.mixes, from: raw.map(\.item))
        let mixed = MixKind.allCases.compactMap { kind in
            made[kind].map { TripGot(item: .made(kind), time: $0) }
        }
        let crafts = TribeLand.crafts(plots)
        let camps = ledger.camps(walk.open)
        var gear = LandGear(made: Set(made.keys), hints: gains.hints)
        gear.camps = camps
        gear.isWide = crafts.contains(.sun)
        let settlers = camps.values.reduce(0) { $0 + CampRule.folk(level: $1) }
        self.seed = seed
        newest = log.newest
        self.ledger = ledger
        self.walk = walk
        self.gains = gains
        self.made = made
        self.crafts = crafts
        self.camps = camps
        self.gear = gear
        items = (raw + mixed).stableSorted { $0.time }
        people = TribeLand.people(plots) + gains.folk + gear.folk + settlers + walk.goodies.count
        waits = GuestList.waiting(
            hosts: ledger.hosts,
            walked: walk.walked,
            opening: TripNow.opening(walk, plots: plots),
            crafts: crafts
        )
    }

    /// 營火、帶回來的、回答得到的。營火一開始就有，排在最前。
    private static func raw(_ walk: LandWalk, _ gains: TripGains) -> [TripGot] {
        let finds = walk.finds.map { find in
            TripGot(item: .find(find), time: walk.found[find] ?? 0)
        }
        return [TripGot(item: .fire, time: -.infinity)] + finds + gains.keeps
    }

    /// 第幾趟之後開始會有客人：東西到齊、霧散光、有澡堂，最早的那個。
    private static func opening(_ walk: LandWalk, plots: [Int: TribePlot]) -> Int? {
        let bath = plots.values.first { $0.typeId == CraftKind.bath.typeId }?.doneAt
        let bathAt = bath.map { time in walk.walked.filter { $0 <= time }.count }
        return [walk.fullAt, walk.clearAt, bathAt].compactMap { $0 }.min()
    }
}

/// 從上面再算出來的。
extension TripNow {
    /// 霧散光、隨機的也都帶回來了。
    var isDone: Bool {
        walk.edge.isEmpty && TripRule.loose.allSatisfy { walk.found[$0] != nil }
    }

    /// 最後一趟之後才到手的。
    var fresh: Set<TripItem> {
        guard let since = walk.lastWalked else { return [] }
        return Set(items.filter { $0.time >= since }.map(\.item))
    }

    /// 出門會帶著走的那一份乾糧還在。
    var hasFood: Bool {
        ledger.lastFood >= walk.eaten
    }

    /// 最後改建的據點，沒有就是家。隊伍從它旁邊走。
    var base: LandSpot {
        ledger.raises.last { camps[$0.spot] != nil }?.spot ?? .home
    }

    /// 等著的客人；onlyNew 只要這一趟收下時才到的。
    func guests(onlyNew: Bool = false) -> [TripGuest] {
        let order = GuestRule.order(seed: seed)
        return waits
            .filter { !onlyNew || $0.since == walk.trips }
            .map { GuestRule.guest($0.number, order: order) }
    }

    var deeds: [TripDeed] {
        let raises = ledger.raises
            .filter { camps[$0.spot] != nil }
            .map { TripDeed.raised($0.spot, level: $0.level, time: $0.time) }
        let hosts = ledger.hosts.map { TripDeed.hosted($0.guest, time: $0.time) }
        let goodies = walk.goodies.map { TripDeed.brought($0.guest, time: $0.time) }
        return (raises + hosts + goodies).stableSorted { $0.time }
    }

    /// 看得到的固定發現，有人說得出配什麼的那幾格。
    func matches(_ signs: [LandSpot: LandSign]) -> [LandSpot: LandMatch] {
        let hands = Set(items.map(\.item))
        let talkers = camps.filter { $0.value >= 1 }.map(\.key)
        var known: [LandSpot: LandMatch] = [:]
        for spot in signs.keys {
            guard case let .find(find)? = walk.map.tiles[spot]?.kind,
                  walk.found[find] == nil else { continue }
            let isNear = talkers.contains { $0.gap(spot) <= CampRule.talk }
            guard isNear || crafts.contains(.paint) else { continue }
            if let mate = MixRule.partner(of: .find(find), in: hands) {
                known[spot] = .with(mate)
            } else {
                // 要寫全名：只寫 .none 會被當成把這一格拿掉
                known[spot] = LandMatch.none
            }
        }
        return known
    }
}
