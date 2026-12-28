import Foundation

/// 收下一趟，村民扛回來的那一包有多好。只決定多帶多少，C 就是照實（KK-開包規格.md）。
/// 不進存檔，每次從紀錄算。
enum SackGrade: Int, CaseIterable, Comparable, Sendable {
    // swiftlint:disable:next identifier_name
    case c, b, a, s

    static func < (left: SackGrade, right: SackGrade) -> Bool {
        left.rawValue < right.rawValue
    }
}

/// 稀有的東西：S 級多帶回來的那一樣。順序就是拿到的順序：第幾個 S 就拿第幾樣。不影響任何數字。
/// 名字跟圖的名字一樣（PixelArtFinds*、PixelArtKeeps）。
enum SackRare: String, CaseIterable, Sendable {
    case berries, dog, blueStone, flute, honey, plume
    case glowfish, fawn, iceFlower, blade, water, nest
    case roundStone, jar, frog, snow, feather, crab
    case handprint, cane, catfish, hotSpring, riverFlag, mountainFlag
}

/// 一趟開出來的。
struct SackOpen: Equatable, Sendable {
    var grade: SackGrade
    /// 多帶幾份；C 是 0
    var extra: Int
    /// S 才可能有；都拿過了是 nil
    var rare: SackRare?
}

/// 每一趟開出來的，全部從紀錄重新算（跟 TreeBonus 同一種東西）。
struct SackHauls: Equatable {
    /// 標籤 → 多帶的合計
    var byType: [String: Int] = [:]
    /// 那一趟的編號（Tribe.key(of:)）→ 開出來的。沒有包的趟不在裡面
    var byBean: [String: SackOpen] = [:]
    /// 拿到的，照順序
    var rares: [SackRare] = []
}
