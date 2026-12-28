import Foundation

/// 一棵樹上的房子蓋好就有的（LL 規格 1.4）。不進存檔，每次從地上蓋好的算。
enum GrovePerk: Equatable, Sendable {
    /// 那種物資的小東西、全部的小東西只要幾份
    case small(TribeGoods, Int), allSmall(Int)
    /// 之後的房子，那種物資、每一種物資少百分之幾
    case cut(TribeGoods, Int), allCut(Int)
    /// 每天第一趟、每一趟多幾份
    case daily(Int), perTrip(Int)
    /// 多幾個村民、幾份物資可以換一份
    case folk(Int), swap(Int)
}

/// 三十樣各給什麼、畫面照什麼順序排。要哪兩種物資、各幾份在 GroveItem，不在這裡再抄一張。
enum GroveTable {
    /// 上一排蓋好幾樣就開下一排
    static let openAt = 3
    /// 小東西打折之後幾份、一天第一趟與每一趟多幾份
    static let smallCut = 30
    static let daily = 10
    static let perTrip = 3

    /// 六位神的順序跟物資一樣：一樣多的時候照這個挑
    static let gods: [TribeGod] = [.earth, .forge, .wisdom, .stars, .strength, .nameless]

    /// 三十樣，一排一排
    static let items: [GroveItem] = (1 ... TribeRule.tiers).flatMap { tier in
        gods.map { GroveItem(god: $0, tier: tier) }
    }

    private static let perks: [TribeGod: [[GrovePerk]]] = [
        .earth: line(.grain, second: [.cut(.grain, 15)], third: [.daily(daily)], last: [.swap(2)]),
        .forge: line(.stone, second: [.cut(.stone, 15)], third: [.allCut(5)], last: [.allCut(5)]),
        .wisdom: line(
            .pigment,
            second: [.cut(.pigment, 10)],
            third: [.daily(daily)],
            last: [.allCut(5)]
        ),
        .stars: line(
            .wood,
            second: [.cut(.wood, 10), .daily(daily)],
            third: [.daily(daily)],
            last: [.allCut(5)]
        ),
        .strength: line(
            .hide,
            second: [.cut(.hide, 10), .folk(2)],
            third: [.folk(1)],
            last: [.folk(2)]
        ),
        .nameless: line(
            .clay,
            second: [.cut(.clay, 10)],
            third: [.daily(daily)],
            last: [.allSmall(smallCut)]
        ),
    ]

    /// 第 1 棟都是那種小東西便宜，第 4 棟都是每一趟多幾份
    private static func line(
        _ goods: TribeGoods,
        second: [GrovePerk],
        third: [GrovePerk],
        last: [GrovePerk]
    ) -> [[GrovePerk]] {
        [[.small(goods, smallCut)], second, third, [.perTrip(perTrip)], last]
    }

    /// 這一樣蓋好給什麼；小東西沒有。
    static func perks(_ item: GroveItem) -> [GrovePerk] {
        guard let line = perks[item.god], line.indices.contains(item.tier - 1) else { return [] }
        return line[item.tier - 1]
    }
}
