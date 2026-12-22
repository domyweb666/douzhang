import Foundation

/// 蓋這一樣用到的一顆番茄。
struct TribeSource: Equatable, Identifiable {
    /// 那顆的編號（Tribe.key(of:)）
    var key: String
    /// 收下的時刻（keptAt）
    var time: Millis
    var doing: String
    var minutes: Double
    /// 這顆有幾份用在這一樣上（取整數，至少 1）
    var amount: Int

    var id: String {
        key
    }
}

/// 一個標籤的累計線上的一段 [from, upto)，單位是份。
private struct TribeReach {
    var from: Double
    var upto: Double

    /// 跟另一段疊到多長；沒疊到是 0 或負的。
    func overlap(_ other: TribeReach) -> Double {
        min(upto, other.upto) - max(from, other.from)
    }
}

/// 一顆番茄在它那個標籤的累計線上佔哪一段。
private struct TribeShare {
    var bean: Bean
    var reach: TribeReach
}

/// 點房子看是哪幾顆番茄蓋的。物資在同一個標籤裡不分彼此，地塊只記付了幾份，
/// 所以用先進先出推回去：番茄照收下的先後各佔一段，地塊照動工的先後各佔一段，疊到的就是。
/// 純函式，只讀不寫。拆掉一塊地之後，別塊的來源會往前遞補，這是預期的。
extension TribeLand {
    /// 第 plot 塊地是哪幾顆番茄蓋的：新的在前。空地、對不到回空的。
    /// 紀錄變少（已花比累計多）時排後面的地塊會一顆都對不到，也是回空的。
    static func sources(
        _ state: AppState,
        plots: [Int: TribePlot],
        at plot: Int
    ) -> [TribeSource] {
        guard let target = plots[plot], let reach = span(of: plot, in: plots) else { return [] }
        let found = shares(state, typeId: target.typeId).compactMap { source($0, within: reach) }
        // 先後是照日期鍵走的，回傳要照收下的時刻：同一刻的，後收的在前
        return Array(found.stableSorted { $0.time }.reversed())
    }

    /// 這塊地在它那個標籤的累計線上佔哪一段：同一個標籤的地塊照動工時刻排，一樣就照 index，
    /// 前面幾塊付的加起來就是起點。標籤刪掉了也照算（只看地塊上記的標籤編號）。
    private static func span(of plot: Int, in plots: [Int: TribePlot]) -> TribeReach? {
        guard let target = plots[plot] else { return nil }
        let line = plots.keys.sorted().filter { plots[$0]?.typeId == target.typeId }
        let order = line.stableSorted { started(plots[$0]) }
        var from = 0.0
        for index in order {
            let paid = Double(max(0, plots[index]?.paid ?? 0))
            if index == plot {
                return TribeReach(from: from, upto: from + paid)
            }
            from += paid
        }
        return nil
    }

    /// 排序用的動工時刻。壞掉的（NaN、無限大）當 0，排序才不會亂。
    private static func started(_ plot: TribePlot?) -> Double {
        guard let time = plot?.startedAt, time.isFinite else { return 0 }
        return time
    }

    /// 這個標籤的每一顆各佔哪一段，照先進先出的順序。
    /// 走法跟 Tribe.powerByType 一模一樣：日期鍵由小到大、同一天照收下時刻、每日上限用 dayPower、
    /// 歸屬用 Tribe.owner，所以最後一顆的終點就是 powerByType 的那個數（取整數就是倉庫的累計）。
    /// 不用 Tribe.sortedBeans：它是全部照時刻排，跨日的邊界（換時區、手改的檔）先後可能跟這裡不同，
    /// 每日上限是照日期鍵那一格算的，順序不一樣累計就對不上。
    private static func shares(_ state: AppState, typeId: String) -> [TribeShare] {
        var found: [TribeShare] = []
        var total = 0.0
        for key in state.days.keys.sorted() {
            let beans = (state.days[key]?.beans ?? []).stableSorted { $0.keptAt }
            var used = 0.0
            for bean in beans {
                let add = Tribe.minutes(bean)
                let gain = Tribe.dayPower(used: used, add: add)
                used += add
                guard Tribe.owner(state, bean).id == typeId else { continue }
                let reach = TribeReach(from: total, upto: total + gain)
                found.append(TribeShare(bean: bean, reach: reach))
                total += gain
            }
        }
        return found
    }

    /// 這顆跟那塊地疊到的那一段；不到 sourceMin 份的不列（NaN 也過不了這一關）。
    private static func source(_ share: TribeShare, within reach: TribeReach) -> TribeSource? {
        let length = share.reach.overlap(reach)
        guard length >= TribeRule.sourceMin else { return nil }
        return TribeSource(
            key: Tribe.key(of: share.bean),
            time: share.bean.keptAt,
            doing: share.bean.doing,
            minutes: Tribe.minutes(share.bean),
            amount: max(1, TribeRule.whole(length))
        )
    }
}
