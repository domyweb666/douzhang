import Accessibility
import SwiftUI

/// 物資條（介面改版 DD2）：一條中階羊皮紙的像素框，一個標籤一格。每格上面是標籤色的色塊與物資名，
/// 下面是點陣數字的份數，花光了寫「用完了」。待機與休息在天空上、整頁部落在最上面。
/// 只列拿過物資的標籤（不出現一排 0），最多 chipMax 個；現在選著的標籤排第一個。一個都沒有就整條不畫。
/// 平常一排五格；輔助使用的大字級、或超過五種時一排三格（五種排成三加二）。不能點。
struct TribeStockRow: View {
    var stocks: [TribeStock]
    var bump: TribeBump?
    /// 收下的物資還在半空中的那幾份：先不算進去
    var owing: TribeOwing?
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let isBig = typeSize.isAccessibilitySize
        let lead = Grove.goods(typeId: model.state.settings.typeId).rawValue
        let count = stocks.filter { $0.earned >= 1 }.count
        let perRow = TribeStockRow.perRow(count: count, isBig: isBig)
        let rows = TribeStockRow.rows(stocks, first: lead, perRow: perRow)
        if !rows.isEmpty {
            // 只有一排而且沒排滿：有幾格就分幾格，不在右邊留空
            let columns = rows.count > 1 ? perRow : rows[0].count
            VStack(spacing: Tokens.Layout.tight) {
                ForEach(rows.indices, id: \.self) { index in
                    let blanks = max(0, columns - rows[index].count)
                    HStack(spacing: .zero) {
                        ForEach(rows[index]) { stock in
                            TribeStockCell(
                                stock: stock,
                                bump: bump,
                                left: owing?.left(stock.goods) ?? 0,
                                isBig: isBig
                            )
                            .frame(maxWidth: .infinity)
                        }
                        // 最後一排沒排滿：補看不見的空格，欄寬才跟上一排一樣
                        ForEach(0 ..< blanks, id: \.self) { _ in
                            Color.clear.frame(maxWidth: .infinity, maxHeight: .zero)
                        }
                    }
                }
            }
            .padding(.vertical, Tokens.Layout.tight)
            .frame(maxWidth: .infinity, minHeight: Tokens.Pixel.stockTall)
            .pixelFrame(fill: Tokens.Pixel.parch)
        }
    }

    /// 一排幾格。count 是要畫的有幾種
    static func perRow(count: Int, isBig: Bool) -> Int {
        isBig || count > Tokens.PixelHome.stockPerRow
            ? Tokens.PixelHome.stockPerRowBig : Tokens.PixelHome.stockPerRow
    }

    /// 要畫哪幾個、怎麼分排：選著的標籤在最前面，其他照設定的順序。
    static func rows(
        _ stocks: [TribeStock],
        first id: String,
        perRow: Int = Tokens.TribePage.chipPerRow
    ) -> [[TribeStock]] {
        let earned = stocks.filter { $0.earned >= 1 }
        let lead = earned.filter { $0.id == id }
        let rest = earned.filter { $0.id != id }
        let shown = Array((lead + rest).prefix(Tokens.TribePage.chipMax))
        return stride(from: 0, to: shown.count, by: max(1, perRow)).map { start in
            Array(shown[start ..< min(start + max(1, perRow), shown.count)])
        }
    }
}

/// 物資條的一格。份數用點陣數字，放不下（五位數）就退一階畫小一點，不切掉。
/// bump 對到自己，數字往上跳一格像素再回來（減少動態時不跳）。
/// left 是收下了還沒落地的幾份：畫的數字先扣掉，全在半空中就寫 0，不寫「用完了」。
/// 讀屏整格念一句，念的是真的數字，不跟著一直念。
struct TribeStockCell: View {
    var stock: TribeStock
    var bump: TribeBump?
    var left = 0
    var isBig: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var popped = false

    var body: some View {
        VStack(spacing: Tokens.Pixel.unit) {
            HStack(spacing: Tokens.Layout.tight) {
                PixelSwatch(
                    color: Tokens.Tomato.fill(stock.color),
                    size: isBig ? Tokens.Pixel.swatch : Tokens.PixelHome.stockSwatch
                )
                Text(WordsTribe.goodsName(stock.goods))
                    .font(Tokens.PixelHome.stockFont)
                    .foregroundStyle(Tokens.Pixel.inkSub)
                    .lineLimit(1)
                    .minimumScaleFactor(Tokens.TribePage.chipShrink)
            }
            count
                .offset(y: popped ? -cell : 0)
        }
        .task(id: bump) { await pulse() }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(WordsTribeUI.stockSpoken(stock))
    }

    private var cell: CGFloat {
        isBig ? Tokens.Pixel.digitMid : Tokens.Pixel.digitSmall
    }

    @ViewBuilder private var count: some View {
        if stock.balance >= 1 {
            ViewThatFits(in: .horizontal) {
                PixelDigits(text: amount, cell: cell)
                PixelDigits(
                    text: amount,
                    cell: isBig ? Tokens.Pixel.digitSmall : Tokens.PixelHome.digitTiny
                )
            }
        } else {
            // 跟數字一樣高：花光的那一下整條不變高，大時間不會跳；格子窄就把字縮小
            Color.clear
                .frame(maxWidth: .infinity)
                .frame(height: PixelDigitMath.size(amount, cell: cell).height)
                .overlay {
                    Text(WordsTribeGuide.usedUp)
                        .font(Tokens.PixelHome.stockFont)
                        .foregroundStyle(Tokens.Pixel.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(Tokens.TribePage.chipShrink)
                }
        }
    }

    private var amount: String {
        String(max(0, stock.balance - left))
    }

    /// 訊號跳完就會被收掉（TribeDesk.nudge），所以晚出現的那一格不會為了舊的訊號再跳。
    private func pulse() async {
        popped = false
        guard let bump, bump.goods.map({ $0 == stock.id }) ?? true, !reduceMotion else { return }
        popped = true
        try? await Task.sleep(for: .seconds(Tokens.Kneel.hopTime))
        // 下一包已經接著跳了：由那一次放下來，不然會少跳一下
        guard !Task.isCancelled else { return }
        popped = false
    }
}

/// 最上面那句話：一條亮階羊皮紙的像素框，過兩秒自己淡掉（TribeDesk 收）。
/// 減少動態時直接出現、直接消失。不擋點擊；讀屏由 TribeDesk 出現時念一次，這裡略過。
/// 介面改版 DD8：反色的圓角膠囊換成像素框，字換成粗字；整條多大跟原本一樣（線算在留白裡）。
struct TribeToastLine: View {
    var toast: TribeToast?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            if let toast {
                Text(toast.text)
                    .font(Tokens.PixelPatch.toastFont)
                    .foregroundStyle(Tokens.Pixel.ink)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, Tokens.Layout.cardPad - Tokens.Pixel.unit)
                    .padding(.vertical, Tokens.Layout.item - Tokens.Pixel.unit)
                    .pixelFrame(fill: Tokens.Pixel.parchHi)
                    .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, Tokens.Space.xs)
        .animation(reduceMotion ? nil : Tokens.Motion.transition, value: toast)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// 選地模式最上面那一條：淡金底的像素框（現在可以點的），不會自己消失，右邊一顆字鈕「取消」。
/// 進去時讀屏念一次。只有這一條收點擊，旁邊的空白照樣落到地上。
/// 介面改版 DD3：反色的圓角底換成像素框，字換成粗字。
struct TribePlantBar: View {
    var text: String
    var onCancel: () -> Void

    var body: some View {
        HStack(spacing: Tokens.Layout.item) {
            Text(text)
                .font(Tokens.PixelSheet.plantFont)
                .foregroundStyle(Tokens.Pixel.ink)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button(action: onCancel) {
                Text(Words.cancel)
            }
            .buttonStyle(PixelTextStyle())
            .accessibilityLabel(WordsTribeUI.plantCancel)
        }
        .padding(.leading, Tokens.Layout.cardPad)
        .padding(.trailing, Tokens.Layout.tight)
        .pixelFrame(fill: Tokens.Pixel.goldSoft)
        // 字再放大，這一條會蓋到地上
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .onAppear { AccessibilityNotification.Announcement(text).post() }
    }
}

/// 地塊半頁「這幾趟蓋的」那一區（TribeSourceList）要的資料：半頁打開時算一次留著。
/// 動工、送、拆成功後半頁滑下去的那一下不重算，才不會先閃掉（跟 TribePlotSheet.held 同一個理由）。
struct TribePlotSources: View {
    var plot: Int
    var tagName: String
    @Environment(AppModel.self) private var model
    @Environment(TribeBook.self) private var book: TribeBook?
    @Environment(TribeDesk.self) private var desk
    @State private var held: [TribeSource]?

    var body: some View {
        TribeSourceList(sources: held ?? found, tagName: tagName)
            .onAppear { held = found }
    }

    private var found: [TribeSource] {
        guard let book else { return [] }
        return desk.sources(at: plot, state: model.state, book: book)
    }
}
