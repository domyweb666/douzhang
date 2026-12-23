import Foundation

/// 現在在部落裡等的一位。since 是第幾趟收下時到的
struct GuestWait: Equatable {
    var number: Int
    var since: Int
}

/// 誰在等，照招待的紀錄與走過的趟數重新算。純函式：同步、刪掉一顆之後兩台看到的一樣。
/// 建築只看現在有的：拆了澡堂，靠它開始的客人就不來了，重蓋從那時重新數。
struct GuestList {
    private var here: [GuestWait] = []
    private var served: Set<Int> = []
    private var upcoming = 0
    /// 從第幾趟之後開始數
    private var anchor: Int
    private let gap: Int
    private let seats: Int

    private init(anchor: Int, crafts: Set<CraftKind>) {
        self.anchor = anchor
        gap = GuestRule.gap(crafts)
        seats = GuestRule.seats(crafts)
    }

    /// opening 是第幾趟之後開始會有客人；還沒開始是 nil。hosts 照時刻排，walked 是每一趟收下的時刻。
    static func waiting(
        hosts: [LandNews],
        walked: [Millis],
        opening: Int?,
        crafts: Set<CraftKind>
    ) -> [GuestWait] {
        guard let opening else { return [] }
        var list = GuestList(anchor: opening, crafts: crafts)
        var trips = 0
        for host in hosts {
            while trips < walked.count, walked[trips] <= host.time {
                trips += 1
            }
            list.fill(trips)
            list.serve(host.guest.number, trips: trips)
        }
        list.fill(walked.count)
        // 之後才招待的也不算在等：別台的時鐘可能不準
        let done = Set(hosts.map(\.guest.number))
        return list.here.filter { !done.contains($0.number) }.sorted { $0.number < $1.number }
    }

    private mutating func fill(_ trips: Int) {
        guard trips >= anchor + gap else { return }
        while here.count < seats {
            if !served.contains(upcoming) {
                here.append(GuestWait(number: upcoming, since: anchor + gap))
            }
            upcoming += 1
        }
    }

    private mutating func serve(_ number: Int, trips: Int) {
        here.removeAll { $0.number == number }
        served.insert(number)
        anchor = max(anchor, trips)
    }
}
