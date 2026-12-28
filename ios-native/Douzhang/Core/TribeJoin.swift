import Foundation

/// 幾台的擺法合成一份。純函式。逐塊地「後改的贏」：每塊地各自比最後一次動的時刻，
/// 晚的那邊整塊拿過來，拆掉（空的）也算一種樣子。物資不在這裡，物資是從番茄算的。
/// 樹的狀態另外合（TreeJoin）：節點與換物資的紀錄取聯集。地塊、節點、換物資三樣各合各的。
/// 每一趟先裝什麼、釘的下一樣也另外合（GroveCarry，2026-12-28）。
enum TribeJoin {
    /// 一台眼裡的一塊地：最後一次動的時刻，與那時地上的東西（nil 是拆掉了）
    private struct Claim {
        var mark: Millis
        var plot: TribePlot?
    }

    /// 本機那份跟別台的每一份合起來。沒有別台就只是整理一次（清理過、整毫秒的不會變）。
    static func merged(_ local: TribeSheet, _ remotes: [TribeSheet]) -> TribeSheet {
        var next = whole(filled(local))
        for remote in remotes {
            next = joined(next, whole(filled(remote)))
        }
        return settled(next)
    }

    /// 整理成可以存、可以傳的樣子：時刻取整毫秒、範圍外的時刻丟掉、地塊過一次清理。
    /// 被清理丟掉的那幾塊留著原本的時刻、變成空的：別台才會跟著拿掉，不會又傳回來。
    /// 同一樣重複時丟的一定是比較舊的（TribeLand.unique），所以空的記號壓不到留下來的那一塊。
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

    // MARK: 一塊一塊比

    /// 兩份都要先補過時刻、取過整毫秒：有地塊就一定有時刻，比出來才不看左右順序。
    private static func joined(_ left: TribeSheet, _ right: TribeSheet) -> TribeSheet {
        var next = left
        next.tree = TreeJoin.joined(TreeJoin.settled(left.tree), TreeJoin.settled(right.tree))
        next.carry = GroveCarry.joined(left.carry, right.carry)
        next.pin = GroveCarry.joined(left.pin, right.pin)
        for (index, mark) in right.marks {
            let theirs = Claim(mark: mark, plot: right.plots[index])
            let mine = left.marks[index].map { Claim(mark: $0, plot: left.plots[index]) }
            if let mine, !isBehind(mine, theirs) {
                continue
            }
            next.marks[index] = theirs.mark
            next.plots[index] = theirs.plot
        }
        return next
    }

    /// 左邊輸給右邊。時刻晚的贏；同一刻空的贏（拆掉不會被同一刻的蓋回來）；
    /// 都有東西就照內容的字比、取大的：誰贏不重要，重要的是每台挑到同一個。
    private static func isBehind(_ left: Claim, _ right: Claim) -> Bool {
        if left.mark != right.mark {
            return left.mark < right.mark
        }
        guard let mine = left.plot else { return false }
        guard let theirs = right.plot else { return true }
        return SyncJoin.precedes(words(mine), words(theirs))
    }

    private static func words(_ plot: TribePlot) -> [String] {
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
