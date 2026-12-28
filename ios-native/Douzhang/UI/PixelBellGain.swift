import CoreGraphics

/// 鈴響時的幾個算式，都是純函式（PixelBellTests 逐條查）。
enum PixelBellMath {
    /// 收下之後那種物資倉庫有幾份：跟倉庫自己的算法一樣，進來的減出去的，不會是負的。
    static func stockAfter(earned: Int, spent: Int, amount: Int) -> Int {
        max(0, earned + max(0, amount) - spent)
    }
}

/// 「今天」那條放哪（場景的座標，點）：底邊在最後一排地的腳，最多蓋兩排地。
struct PixelBellSpot: Equatable {
    var foot: CGFloat
    var most: CGFloat

    /// 有人舉著籃子（這趟有包）時讓到籃子上面，不然籃子會躲在這條後面
    init(grid: PixelFieldGrid, hasSack: Bool = false) {
        let row = grid.foot(row: grid.rows - 1)
        let folk = Tokens.TribeArt.frontFoot + PixelArtPoses.villagerRaise.height
        let sack = folk + PixelArtKeeps.basket.height + Tokens.PixelBell.sackGap
        foot = CGFloat(hasSack ? min(row, grid.heightPx - sack * grid.unit) : row) / grid.scale
        most = CGFloat(grid.pitch * grid.unit * Tokens.PixelBell.todayRows) / grid.scale
    }
}

/// 這趟收下會換到什麼：鈴響時的大數字與下面那一行要的。
struct PixelBellGain: Equatable {
    var goods: TribeGoods
    var amount: Int
    /// 收下之後那種物資倉庫有幾份；那個標籤沒有倉庫（標籤刪掉了）是 nil，那一句不顯示
    var stock: Int?
    /// 帶回哪幾種、各幾份，照裝的順序；不含開包多帶的
    var shares: [GroveShare] = []

    /// 用部落自己的算法試算（HomeYield，每日上限與技術多給的都算進去）。
    /// 延長過的那一段也算：收下時這一趟的分鐘數是原本的長度加延長的。
    /// 算出 0 份（今天的物資領完了）回 nil，大數字改寫這趟的長度。
    static func find(
        _ state: AppState,
        run: FocusRun,
        plots: [Int: TribePlot] = [:],
        tree: TreeLog,
        stocks: [TribeStock],
        loads: [GroveLoad] = []
    ) -> PixelBellGain? {
        let type = Machine.typeOf(state, run.typeId)
        let trip = HomeYield.Trip(
            typeId: type.id,
            len: run.len + run.flowMin,
            dayKey: Machine.dayKey(of: run),
            keptAt: run.endAt
        )
        let amount = HomeYield.amount(state, plots: plots, tree: tree, trip: trip)
        guard amount > 0 else { return nil }
        let shares = Grove.shares(amount, typeId: type.id, loads: loads)
        // 帶兩種的時候不寫倉庫有幾份：一行放不下
        guard shares.count == 1, let only = shares.first else {
            return PixelBellGain(
                goods: shares.first?.goods ?? Grove.goods(typeId: type.id),
                amount: amount,
                shares: shares
            )
        }
        let after = stocks.first { $0.goods == only.goods }.map { stock in
            PixelBellMath.stockAfter(earned: stock.earned, spent: stock.spent, amount: amount)
        }
        return PixelBellGain(goods: only.goods, amount: amount, stock: after, shares: shares)
    }
}
