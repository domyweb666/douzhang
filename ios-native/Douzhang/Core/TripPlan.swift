import Foundation

/// 去得了哪裡，與村民自己挑路。純函式。
enum TripPlan {
    /// 現在去得了而且還沒帶回來：工具有了；深處還要近處先帶回來、人夠多。
    static func canGo(_ find: TripFind, _ shot: TripSnapshot) -> Bool {
        isOpen(find, shot) && shot.people >= TripRule.people(for: find)
    }

    /// 近處帶回來了，只差人數：還差幾個。不是這種情況回 0。
    static func peopleShort(_ find: TripFind, _ shot: TripSnapshot) -> Int {
        guard isOpen(find, shot) else { return 0 }
        return max(0, TripRule.people(for: find) - shot.people)
    }

    /// 這一樣還要走幾分鐘。作廢的一顆可能走過頭，那就是 0，下一顆不管多短都會到。
    static func left(_ find: TripFind, _ shot: TripSnapshot) -> Double {
        max(0, TripRule.minutes(find) - shot.walked[find, default: 0])
    }

    /// 下一趟：選過的優先；不行就先挑走到一半剩最少的，再來近處，最後深處，都照表的順序。
    static func next(_ shot: TripSnapshot, chosen: TripFind?) -> TripFind? {
        if let chosen, canGo(chosen, shot) {
            return chosen
        }
        let open = TripFind.all.filter { canGo($0, shot) }
        let halfway = open.filter { shot.walked[$0] != nil }
        let nearest = halfway.stableSorted { left($0, shot) }.first
        return nearest ?? open.first { $0.depth == 1 } ?? open.first
    }

    /// 除了人數以外的條件都成立。
    private static func isOpen(_ find: TripFind, _ shot: TripSnapshot) -> Bool {
        guard shot.found[find] == nil, shot.tools.contains(find.tool) else { return false }
        guard find.depth > 1 else { return true }
        let near = TripFind(place: find.place, tool: find.tool, depth: 1)
        return shot.found[near] != nil
    }
}
