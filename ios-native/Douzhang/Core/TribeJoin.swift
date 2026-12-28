import Foundation

/// 幾台的擺法合成一份。純函式。逐塊地「後改的贏」：每塊地各自比最後一次動的時刻，
/// 晚的那邊整塊拿過來，拆掉（空的）也算一種樣子。物資不在這裡，物資是從番茄算的。
/// 樹的狀態另外合（TreeJoin）：節點與換物資的紀錄取聯集。地塊、節點、換物資三樣各合各的。
/// 每一趟先裝什麼、釘的下一樣也另外合（GroveCarry，2026-12-28）。
enum TribeJoin {
    /// 本機那份跟別台的每一份合起來。沒有別台就只是整理一次（清理過、整毫秒的不會變）。
    static func merged(_ local: TribeSheet, _ remotes: [TribeSheet]) -> TribeSheet {
        let sheets = ([local] + remotes).map { whole(filled($0)) }
        var next = sheets[0]
        for sheet in sheets.dropFirst() {
            next.tree = TreeJoin.joined(TreeJoin.settled(next.tree), TreeJoin.settled(sheet.tree))
            next.carry = GroveCarry.joined(next.carry, sheet.carry)
            next.pin = GroveCarry.joined(next.pin, sheet.pin)
            next.marks.merge(sheet.marks) { max($0, $1) }
        }
        next.plots = picked(sheets, marks: next.marks)
        return settled(next)
    }

    /// 每塊地只看時刻最晚的那幾份。同一刻空的沒有意見：真的拆掉、搬走一定比原本那塊晚（stamp），
    /// 同一刻的空格只會是清理重複時留下的；還沒更新的那台留的可能是另一塊，空的贏的話兩塊會一起不見。
    /// 幾份一起挑，不先兩兩分勝負：同一塊地的贏家因為重複被丟掉時，輪到輸的那一樣，再合一次才不會變。
    private static func picked(_ sheets: [TribeSheet], marks: [Int: Millis]) -> [Int: TribePlot] {
        let lots = sheets.flatMap { sheet in
            sheet.plots.filter { sheet.marks[$0.key] == marks[$0.key] }
                .map { TribeLot(index: $0.key, plot: $0.value) }
        }
        return GroveItem.picked(lots, marks: marks)
    }

    /// 整理成可以存、可以傳的樣子：時刻取整毫秒、範圍外的時刻丟掉、地塊過一次清理。
    /// 被清理丟掉的那幾塊留著原本的時刻、變成空的：別台才會跟著拿掉，不會又傳回來。
    /// 同一樣重複時丟的一定是比較舊的（TribeLand.unique），空的記號留著原本的時刻，壓不到任何一塊有東西的。
    static func settled(_ sheet: TribeSheet) -> TribeSheet {
        let range = 0 ..< TribeRule.plotCount
        var tidy = whole(sheet)
        tidy.plots = GroveItem.clean(tidy.plots, marks: tidy.marks)
        tidy.marks = tidy.marks.filter { range.contains($0.key) }
        tidy.tree = TreeJoin.settled(tidy.tree)
        tidy.carry = GroveCarry.settled(tidy.carry)
        tidy.pin = GroveCarry.settled(tidy.pin)
        return tidy
    }

    /// 這一次改動要蓋的時刻：一定比這塊地上一次的大，手機時鐘往回調過也一樣。
    static func stamp(_ now: Millis, after old: Millis?) -> Millis {
        max(now, (old ?? 0) + 1).rounded(.down)
    }

    /// 有地塊沒時刻的（加這個欄位之前存的檔）補上：蓋好的那一刻，還在蓋就是動工那一刻。
    static func filled(_ sheet: TribeSheet) -> TribeSheet {
        var next = sheet
        for (index, plot) in sheet.plots where sheet.marks[index] == nil {
            next.marks[index] = (plot.doneAt ?? plot.startedAt).rounded(.down)
        }
        return next
    }

    // MARK: 比與取整

    /// 同一塊地同一刻兩樣不同時拿來比的字（TribeLand.unique）。
    static func words(_ plot: TribePlot) -> [String] {
        [
            plot.typeId,
            String(plot.tier),
            String(plot.paid),
            String(plot.startedAt),
            plot.doneAt.map { String($0) } ?? "",
            plot.cost.map { String($0) } ?? "",
            plot.item ?? "",
        ] + TribePurse.words(plot.parts ?? [:])
    }

    /// 時刻取整毫秒：本機帶小數、寫進檔的沒有，不取整同一塊地會一台一個樣。
    private static func whole(_ sheet: TribeSheet) -> TribeSheet {
        var next = sheet
        next.plots = sheet.plots.mapValues { whole($0) }
        next.marks = sheet.marks.mapValues { $0.rounded(.down) }
        return next
    }

    private static func whole(_ plot: TribePlot) -> TribePlot {
        var next = plot
        next.startedAt = plot.startedAt.rounded(.down)
        next.doneAt = plot.doneAt.map { $0.rounded(.down) }
        return next
    }
}
