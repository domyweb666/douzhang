@testable import Douzhang
import Foundation

/// 出門測試共用的下半：蓋好建築、湊夠人數、買過東西、把霧走光。
extension TripTrail {
    /// 只剩這幾種建築，從第 20 塊地排起。
    mutating func raise(_ kinds: [CraftKind]) {
        plots = plots.filter { !CraftKind.isCraft(typeId: $0.value.typeId) }
        for (offset, kind) in kinds.enumerated() {
            plots[20 + offset] = TribePlot(
                typeId: kind.typeId,
                tier: TribeLand.craftTier,
                paid: kind.cost,
                startedAt: time,
                doneAt: time,
                parts: ["t1": kind.cost]
            )
        }
    }

    /// 靠房子湊到剛好這麼多人，還沒走過任何地方時才準。
    mutating func settle(people: Int) {
        plots = [:]
        var left = people - 1
        for typeId in ["t1", "t2", "t3", "t4", "t5"] {
            for tier in (1 ... TribeRule.tiers).reversed() where tier <= left {
                plots[plots.count] = TribeSample.plot(typeId, tier: tier)
                left -= tier
            }
        }
    }

    mutating func buy(_ key: TripBuyKey, spot: LandSpot? = nil, after wait: Millis = 0) {
        sheet.buys[key.text] = TripBuy(parts: ["t1": 1], time: time + wait, spot: spot)
    }

    /// 一趟一格走光。
    mutating func clearFog() {
        for spot in LandSpots.all {
            keep(25, "\(spot.text)||")
        }
    }

    /// 走三趟，一趟一格：(0,-1)、(1,-1)、(2,-1)，上面都沒有東西。
    mutating func goEast() {
        for text in ["0,-1||", "1,-1||", "2,-1||"] {
            keep(25, text)
        }
    }

    /// 收掉第幾顆（1 起），像使用者刪了那筆紀錄。
    mutating func erase(_ number: Int) {
        state.days[TripTrail.day]?.beans.removeAll { $0.id == "r\(1000 + number)" }
    }
}
