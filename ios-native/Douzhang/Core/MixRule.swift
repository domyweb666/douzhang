import Foundation

/// 湊東西的規則。配方在 MixTable.swift，句子在 WordsMix。純函式，沒有亂數。
extension MixRule {
    /// 每收下一趟可以湊幾次，湊成一樣就收工
    static let tries = 2

    /// 這兩樣湊得成什麼，不分先後。
    static func recipe(_ one: TripItem, _ two: TripItem) -> MixRecipe? {
        all.first { recipe in
            (recipe.first == one && recipe.second == two)
                || (recipe.first == two && recipe.second == one)
        }
    }

    /// 現在手上就湊得成的，剛到手的優先。
    static func hint(_ shot: TripSnapshot) -> MixRecipe? {
        let items = Set(shot.items)
        let ready = all.filter { shot.made[$0.made] == nil && canMix($0, items) }
        let fresh = ready.first { recipe in
            shot.fresh.contains(recipe.first) || shot.fresh.contains(recipe.second)
        }
        return fresh ?? ready.first
    }

    /// 手上的哪一樣跟它湊得起來。
    static func partner(of item: TripItem, in hands: Set<TripItem>) -> TripItem? {
        for recipe in all {
            if recipe.first == item, hands.contains(recipe.second) {
                return recipe.second
            }
            if recipe.second == item, hands.contains(recipe.first) {
                return recipe.first
            }
        }
        return nil
    }

    /// 看得到整種地形的動靜，只在那種地形還有固定的發現沒找到時有用。
    static func isUseful(_ recipe: MixRecipe, _ shot: TripSnapshot) -> Bool {
        guard case let .reveal(place)? = recipe.effect else { return true }
        return shot.map.tiles.contains { spot, tile in
            guard case let .find(find) = tile.kind else { return false }
            return find.place == place && shot.open[spot] == nil
        }
    }

    /// 用得到這一樣的配方都湊成了（一個配方都沒有的也算）。
    static func isSpent(_ item: TripItem, made: Set<MixKind>) -> Bool {
        all.allSatisfy { recipe in
            (recipe.first != item && recipe.second != item) || made.contains(recipe.made)
        }
    }

    /// 排序過的鍵：甲配乙跟乙配甲是同一對。
    static func pair(_ one: TripItem, _ two: TripItem) -> String {
        let ids = SyncJoin.precedes(two.id, one.id) ? [two.id, one.id] : [one.id, two.id]
        return ids.joined(separator: "+")
    }

    /// 沒湊成講哪一組的第幾句。turn 沒有除過，用的人自己取餘數；同一對每次都一樣。
    static func flop(_ one: TripItem, _ two: TripItem) -> (kind: MixFlop, turn: Int) {
        let turn = pair(one, two).utf8.reduce(0) { $0 + Int($1) }
        return (flopKind(one, two), turn)
    }

    /// 這些東西裡有沒有兩樣湊得起來。
    static func canMix(_ items: Set<TripItem>) -> Bool {
        all.contains { canMix($0, items) }
    }

    /// 湊成過的裡面，現在算數的。材料不見了（紀錄被刪）就先藏起來，材料回來又會出現；
    /// 湊出來的可以再當材料，所以一直找到沒有新的為止。
    static func made(_ mixes: [String: Millis], from items: [TripItem]) -> [MixKind: Millis] {
        var held = Set(items)
        var made: [MixKind: Millis] = [:]
        var left = all.filter { mixes[$0.made.rawValue] != nil }
        while let index = left.firstIndex(where: { canMix($0, held) }) {
            let kind = left.remove(at: index).made
            made[kind] = mixes[kind.rawValue]
            held.insert(.made(kind))
        }
        return made
    }

    private static func canMix(_ recipe: MixRecipe, _ items: Set<TripItem>) -> Bool {
        items.contains(recipe.first) && items.contains(recipe.second)
    }

    private static func flopKind(_ one: TripItem, _ two: TripItem) -> MixFlop {
        if alive.contains(one), alive.contains(two) {
            return .alive
        }
        switch (tool(one), tool(two)) {
        case let (kind?, nil), let (nil, kind?): return kind
        default: return .any
        }
    }

    /// 營火、石刀、水罐各有自己的句子。
    private static func tool(_ item: TripItem) -> MixFlop? {
        switch item {
        case .fire: .fire
        case .keep(.blade): .blade
        case .keep(.jar): .jar
        default: nil
        }
    }
}
