import Foundation

/// 分析頁下半段的第 4、5 張：作廢停在哪裡、每個標籤現在的長度。純函式，只讀不寫。
extension Analysis {
    /// 第 4 張：最近四週每一筆作廢停在第幾分鐘，排到時間軸的格子裡；記一筆與原因沿用 jotTally。
    /// 時間軸全長是現在最長的標籤（或停得比它還晚的那一筆），一格 stopBin 分鐘、太長改 stopBinWide。
    static func stops(_ state: AppState, now: Millis) -> StopResult {
        let tally = Insights.jotTally(state, now: now)
        let voids = tally.items.compactMap(\.voided).stableSorted { $0.began }
        let longest = (state.settings.types.map(\.len) + voids.map { Double($0.minute + 1) }).max()
        let full = max(longest ?? 0, Double(Params.Analysis.earlyMinutes))
        let bin = full > Params.Analysis.stopWideFrom
            ? Params.Analysis.stopBinWide
            : Params.Analysis.stopBin
        var columns = Array(repeating: 0, count: Int((full / Double(bin)).rounded(.up)))
        for entry in voids {
            columns[min(entry.minute / bin, columns.count - 1)] += 1
        }
        let minutes = voids.map(\.minute)
        return StopResult(
            bin: bin,
            columns: columns,
            minutes: minutes,
            early: minutes.filter { $0 < Params.Analysis.earlyMinutes }.count,
            reason: voids.count == 1 ? voids[0].reason : "",
            tally: tally
        )
    }

    /// 第 5 張：現在的標籤裡，最近四週有收下或作廢過的（什麼長度都算），照設定裡的順序。
    /// 每一列的結果只算現在這個長度（Insights.lengthOutcome）：改過長度就從新長度重新數。
    static func lengthRows(_ state: AppState, now: Millis) -> [LengthRow] {
        let since = windowStart(now: now)
        var used = Set<String>()
        for (_, day) in recentRecords(state, since: since) {
            used.formUnion(day.beans.filter { $0.began >= since }.map(\.typeId))
            used.formUnion(day.voids.filter { $0.began >= since }.map(\.typeId))
        }
        return state.settings.types.filter { used.contains($0.id) }.map { type in
            LengthRow(type: type, outcome: Insights.lengthOutcome(state, type: type, now: now))
        }
    }

    /// 第 5 張第一行：延長最多、作廢最多的標籤（夠列的裡面挑，各至少 lengthLeadMin 次）。
    static func lengthLead(_ rows: [LengthRow]) -> LengthLead {
        let fair = rows.filter(\.enough)
        let least = Params.Analysis.lengthLeadMin
        let flowed = fair.filter { $0.outcome.flowed >= least }
            .max { $0.outcome.flowed < $1.outcome.flowed }
        let voided = fair.filter { $0.outcome.voidMinutes.count >= least }
            .max { $0.outcome.voidMinutes.count < $1.outcome.voidMinutes.count }
        return LengthLead(flowed: flowed, voided: voided, any: !fair.isEmpty)
    }
}
