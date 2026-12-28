import Foundation

/// 以前科技樹留下來、現在還看的那幾樣（換物資在 TreeMoves.swift）。純函式，只讀不寫。
/// 三十樣蓋好沒、要幾份在 TribeSnapshot.grove。
enum Tree {
    static func shot(_ sheet: TribeSheet, tally: GroveTally, ready: Int) -> TreeShot {
        TreeShot(
            ready: ready,
            swapRate: tally.land.swapRate,
            shows: Grove.shows(tally.sacks, tree: sheet.tree)
        )
    }
}
