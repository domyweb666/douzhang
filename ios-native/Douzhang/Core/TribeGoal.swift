import Foundation

/// 一條線的「下一樣」：下一棟要蓋的房子離現在還多遠（GG 規格 4.1）。
/// 首頁大時間下面那一顆、「這趟為誰專注」的清單、倉庫、鈴響頁都拿這一份，幾個地方的數字才對得上。
/// 一個標籤一條線，各算各的；每次從樹與地塊重新算，不存任何東西。
struct TribeGoal: Equatable {
    /// 哪個標籤那條線、那條線的神（房子的名字與小圖看神與第幾棟）
    var typeId: String
    var god: TribeGod
    /// 那條線的第幾棟，1 起
    var tier: Int
    /// 已經動工、還在蓋
    var isSite: Bool
    /// 要的：工地是價錢減掉已經送的；會蓋的是蓋的價錢；還沒學的是學蓋法的價錢加蓋的價錢
    var want: Int
    /// 還差：要的減掉這個標籤現有的，不小於 0（0＝現在就付得起）
    var lack: Int
    /// 這趟走完還差：還差的減掉這趟會換到的，不小於 0（0＝這趟走完就付得起）
    var left: Int
}

/// 怎麼找。純函式，只讀不寫。小東西、技術、祭典、合不當下一樣：只看主幹那五棟。
extension TribeGoal {
    /// 這個標籤那條線的下一樣。gain 是這趟走完會換到幾份（沒有在算哪一趟就不給）。
    /// 標籤不在設定裡（刪掉了）、五棟都蓋好、價錢取不到：回 nil，畫面那一行不出現。
    static func find(_ shot: TribeSnapshot, typeId: String, gain: Int = 0) -> TribeGoal? {
        guard let line = shot.tree.lines.first(where: { $0.id == typeId }) else { return nil }
        return find(line: line, land: shot.plots, gain: gain)
    }

    /// line 是樹上那一頁，land 是每塊地現在怎樣（TribeSnapshot.plots），兩個要出自同一份地塊。
    static func find(line: TreeLine, land: [TribePlotState], gain: Int = 0) -> TribeGoal? {
        guard let target = site(line, land: land) ?? next(line) else { return nil }
        let lack = max(0, target.want - line.stock.balance)
        return TribeGoal(
            typeId: line.id,
            god: line.stock.god,
            tier: target.tier,
            isSite: target.isSite,
            want: target.want,
            lack: lack,
            left: max(0, lack - max(0, gain))
        )
    }

    /// 目標是哪一棟、要幾份
    private struct Target {
        var tier: Int
        var want: Int
        var isSite: Bool
    }

    /// 這條線的工地（一條線最多一個）：要的＝它的價錢 − 已經送的。
    private static func site(_ line: TreeLine, land: [TribePlotState]) -> Target? {
        let sites = land.compactMap { state -> TribeBuilt? in
            guard case let .site(built) = state else { return nil }
            return built
        }
        guard let built = sites.first(where: { $0.typeId == line.id && $0.tier > 0 }) else {
            return nil
        }
        return Target(tier: built.tier, want: max(0, built.cost - built.paid), isSite: true)
    }

    /// 沒有工地：主幹由第一棟往後，第一格還沒蓋好的。會蓋了收蓋的價錢，還沒學的加上學蓋法的價錢。
    /// buildCosts 少了項（對不上主幹那幾格）就取不到蓋的價錢：當沒有下一樣。
    private static func next(_ line: TreeLine) -> Target? {
        guard line.buildCosts.count == line.trunk.count,
              let index = line.trunk.firstIndex(where: { $0.state != .built }) else { return nil }
        let build = line.buildCosts[index]
        switch line.trunk[index].state {
        case .learned:
            return Target(tier: index + 1, want: build, isSite: false)
        case .open:
            return Target(tier: index + 1, want: line.trunk[index].cost + build, isSite: false)
        case .locked, .site, .built, .done:
            return nil
        }
    }
}
