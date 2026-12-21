import Foundation

/// 舊版（tribe.v1.json）只記每條線蓋好幾棟、各在幾時；新版每一棟要有一塊地。只在第一次升級時用。
enum TribeUpgrade {
    /// v1 的 builtAt → 地塊。預設標籤（t1…t5）在前，其他照編號排；每條線照先後，
    /// 依序放進 index 0、1、2…。每一棟算付滿，動工與蓋好都是 v1 記的那一刻。
    /// 一條線最多 tiers 棟；地放不下的不放。
    static func plots(fromBuiltAt builtAt: [String: [Millis]]) -> [Int: TribePlot] {
        var plots: [Int: TribePlot] = [:]
        var index = 0
        for typeId in order(Array(builtAt.keys)) {
            let times = (builtAt[typeId] ?? []).prefix(TribeRule.tiers)
            for (offset, time) in times.enumerated() {
                guard index < TribeRule.plotCount else { return plots }
                guard let cost = TribeRule.cost(tier: offset + 1) else { break }
                plots[index] = TribePlot(
                    typeId: typeId,
                    tier: offset + 1,
                    paid: cost,
                    startedAt: time,
                    doneAt: time
                )
                index += 1
            }
        }
        return plots
    }

    /// 自訂標籤的編號也是 t 開頭（t 加毫秒），直接照字排會插在 t1 與 t2 中間。
    private static func order(_ typeIds: [String]) -> [String] {
        let known = typeIds.filter { !$0.isEmpty }
        let presets = known.filter { TribeRule.presetGods[$0] != nil }.sorted()
        let customs = known.filter { TribeRule.presetGods[$0] == nil }.sorted()
        return presets + customs
    }
}
