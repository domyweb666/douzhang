import Accessibility
import SwiftUI

/// 物資列：一個標籤一個膠囊，標籤色的小方塊＋「石頭 120」。待機那頁在開始鈕下面，整頁部落在最上面。
/// 只列拿過物資的標籤（不出現一排 0），最多 chipMax 個、一排 chipPerRow 個；現在選著的標籤排第一個。
/// 一個都沒有就整列不畫。膠囊不能點；這一列的空白處不加 contentShape，點擊才會落到後面的地。
struct TribeStockRow: View {
    var stocks: [TribeStock]
    var bump: TribeBump?
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let rows = TribeStockRow.rows(
            stocks,
            first: model.state.settings.typeId,
            perRow: typeSize.isAccessibilitySize
                ? Tokens.TribePage.chipPerRowBig : Tokens.TribePage.chipPerRow
        )
        if !rows.isEmpty {
            VStack(spacing: Tokens.Layout.tight) {
                ForEach(rows.indices, id: \.self) { index in
                    HStack(spacing: Tokens.Layout.tight) {
                        ForEach(rows[index]) { stock in
                            TribeStockChip(stock: stock, bump: bump)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity)
        }
    }

    /// 要畫哪幾個、怎麼分排：選著的標籤在最前面，其他照設定的順序。
    static func rows(
        _ stocks: [TribeStock],
        first typeId: String,
        perRow: Int = Tokens.TribePage.chipPerRow
    ) -> [[TribeStock]] {
        let earned = stocks.filter { $0.earned >= 1 }
        let lead = earned.filter { $0.id == typeId }
        let rest = earned.filter { $0.id != typeId }
        let shown = Array((lead + rest).prefix(Tokens.TribePage.chipMax))
        return stride(from: 0, to: shown.count, by: perRow).map { start in
            Array(shown[start ..< min(start + perRow, shown.count)])
        }
    }
}

/// 一個物資膠囊。數字換值時一位一位滾；bump 對到自己就放大一下再縮回去（減少動態時不放大）。
struct TribeStockChip: View {
    var stock: TribeStock
    var bump: TribeBump?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var big = false

    var body: some View {
        HStack(spacing: Tokens.Layout.tight) {
            RoundedRectangle(cornerRadius: Tokens.TribePage.chipDotRadius)
                .fill(Tokens.Tomato.fill(stock.color))
                .frame(width: Tokens.TribePage.chipDot, height: Tokens.TribePage.chipDot)
            Text(WordsTribeUI.stockChip(stock))
                .font(Tokens.Fonts.chipSmall)
                .monospacedDigit()
                .foregroundStyle(Tokens.Colors.textPrimary)
                .lineLimit(1)
                // 份數不能被切成「…」：放不下就縮字
                .minimumScaleFactor(Tokens.TribePage.chipShrink)
                .modifier(NumberChange(value: stock.balance))
        }
        .padding(.horizontal, Tokens.Layout.item)
        .padding(.vertical, Tokens.Layout.tight)
        .background(Tokens.Colors.card, in: Capsule())
        .scaleEffect(big ? Tokens.TribePage.chipBump : 1)
        .animation(Tokens.Motion.change, value: big)
        .task(id: bump) { await pulse() }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(WordsTribeUI.stockSpoken(stock))
    }

    /// 訊號過兩秒就會被收掉（TribeDesk），所以晚出現的膠囊不會為了舊的訊號再跳。
    private func pulse() async {
        guard let bump, bump.typeId == stock.id, !reduceMotion else { return }
        big = true
        try? await Task.sleep(for: .seconds(Tokens.TribePage.chipBumpHold))
        big = false
    }
}

/// 最上面那句話：一條反色的膠囊（淺色模式是深底），過兩秒自己淡掉（TribeDesk 收）。
/// 減少動態時直接出現、直接消失。不擋點擊；讀屏由 TribeDesk 出現時念一次，這裡略過。
struct TribeToastLine: View {
    var toast: TribeToast?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            if let toast {
                Text(toast.text)
                    .font(Tokens.Fonts.sub)
                    .foregroundStyle(Tokens.Colors.background)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, Tokens.Layout.cardPad)
                    .padding(.vertical, Tokens.Layout.item)
                    .background(
                        Tokens.Colors.textPrimary,
                        in: RoundedRectangle(cornerRadius: Tokens.Shape.radiusCard)
                    )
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

/// 選地模式最上面那一條：跟那句話同一種反色的底，但不會自己消失，右邊一顆「取消」。
/// 進去時讀屏念一次。只有這一條收點擊，旁邊的空白照樣落到地上。
struct TribePlantBar: View {
    var text: String
    var onCancel: () -> Void

    var body: some View {
        HStack(spacing: Tokens.Layout.item) {
            Text(text)
                .font(Tokens.Fonts.sub)
                .foregroundStyle(Tokens.Colors.background)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button(action: onCancel) {
                Text(Words.cancel)
                    .font(Tokens.Fonts.chip)
                    .foregroundStyle(Tokens.Colors.background)
                    .frame(minHeight: Tokens.Shape.tapMin)
                    .padding(.horizontal, Tokens.Layout.cardPad)
                    .contentShape(Rectangle())
            }
            .buttonStyle(PressStyle())
            .accessibilityLabel(WordsTribeUI.plantCancel)
        }
        .padding(.leading, Tokens.Layout.cardPad)
        .background(
            Tokens.Colors.textPrimary,
            in: RoundedRectangle(cornerRadius: Tokens.Shape.radiusCard)
        )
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
