import Foundation

/// 看過的建議卡與神諭，只留在這支手機。
extension TribeBook {
    func hasSeenCard(_ kind: TribeSpiritKind) -> Bool {
        seenCards.contains(kind)
    }

    /// 建議卡打開看過了。
    func markCardSeen(_ kind: TribeSpiritKind) {
        guard seenCards.insert(kind).inserted else { return }
        save()
    }

    /// 這一週的神諭還沒看過。沒有神諭回 false。
    func isOracleNew(_ oracle: TribeOracle?) -> Bool {
        guard let oracle else { return false }
        return oracle.weekKey != seenOracleWeek
    }

    /// 這一週的神諭看過了。
    func markOracleSeen(_ weekKey: String) {
        guard weekKey != seenOracleWeek else { return }
        seenOracleWeek = weekKey
        save()
    }
}
