import SwiftUI

/// 月檢視點一天，在那週正下方展開的當天面板（照蒜日子 DayPanel 與比較稿）。
/// 介面改版 DD7：白卡加主色框換成亮階羊皮紙的像素框（線落在原本的留白裡，面板一樣大）。
/// 標頭「12/11 週五」，下一行幾趟多久（沒紀錄就不寫，不出現 0）；右上收合。
/// 下面一趟一列：開始時刻（點陣數字）、標籤色的色塊（作廢是虛線框）、標籤名＋在做什麼、多長、
/// 這一趟換到幾份（有才寫），筆記露第一行。點一列開那天的收據（可以改字）。
struct RackDayPanel: View {
    var day: RackDay
    var state: AppState
    /// 每一趟換到幾份；nil 就不寫
    var got: PixelRackGot?
    var onClose: () -> Void
    var onOpen: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: .zero) {
            header
            ForEach(Array(day.items.enumerated()), id: \.offset) { entry in
                if entry.offset > 0 {
                    PixelDivider()
                }
                let item = entry.element
                RackPanelRow(
                    item: item,
                    type: Machine.typeOf(state, item.typeId),
                    tint: state.tint(typeId: item.typeId),
                    got: got?.amount(item, dayKey: day.key),
                    action: onOpen
                )
            }
        }
        .padding(.top, Tokens.Layout.group)
        .padding(.horizontal, Tokens.Layout.cardPad)
        .padding(.bottom, Tokens.Layout.cardPad)
        .background(PixelFrame(fill: Tokens.Pixel.parchHi))
        .padding(.horizontal, Tokens.RackGrid.panelInset)
    }

    private var header: some View {
        HStack(alignment: .top, spacing: Tokens.Layout.item) {
            VStack(alignment: .leading, spacing: Tokens.RackGrid.rowGap) {
                Text(Words.rackPanelDay(day.key))
                    .font(Tokens.Fonts.title3)
                    .foregroundStyle(Tokens.Pixel.ink)
                if let sum = Receipt.daySum(dayRecord) {
                    Text(Words.daySumLine(sum.beans, sum.minutes))
                        .font(Tokens.Fonts.sub)
                        .foregroundStyle(Tokens.Pixel.inkSub)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            Spacer(minLength: .zero)
            PixelRackIconButton(kind: .close, a11yLabel: Words.rackPanelClose, action: onClose)
        }
        .padding(.bottom, Tokens.Layout.item)
    }

    private var dayRecord: DayRecord? {
        state.days[day.key]
    }
}

/// 面板裡的一列。作廢整列字淡一階，右邊寫「作廢」，第二行是第幾分鐘、原因與寫的話。
struct RackPanelRow: View {
    var item: TimelineItem
    var type: TagType
    /// 這個標籤畫成什麼色（同色分深淺，AppState.tint）
    var tint: TagTint
    /// 這一趟換到幾份；nil 就不寫
    var got: Int?
    var action: () -> Void

    private var isVoid: Bool {
        item.kind == .voided
    }

    var body: some View {
        Button(action: action) {
            HStack(alignment: .top, spacing: Tokens.Layout.item) {
                PixelDigits(text: TimeText.hhmm(item.start), color: Tokens.Pixel.inkSub)
                    .frame(width: Tokens.PixelRack.rowTime, alignment: .leading)
                // 色塊往下推一條線寬，對齊第一行字的中間
                square.padding(.top, Tokens.Pixel.unit)
                VStack(alignment: .leading, spacing: Tokens.RackGrid.rowGap) {
                    Text(head)
                        .font(Tokens.Fonts.sub)
                        .foregroundStyle(isVoid ? Tokens.Pixel.inkSub : Tokens.Pixel.ink)
                    if !note.isEmpty {
                        Text(note)
                            .font(Tokens.Fonts.caption)
                            .foregroundStyle(Tokens.Pixel.inkSub)
                    }
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                Text(isVoid ? Words.rackVoid : Words.lenWithFlow(item.len, flow: item.flow))
                    .font(Tokens.Fonts.sub)
                    .foregroundStyle(Tokens.Pixel.inkSub)
                    .fixedSize()
                if let got {
                    PixelRackPlus(amount: got)
                }
            }
            .padding(.vertical, Tokens.Layout.item)
            .contentShape(Rectangle())
        }
        .buttonStyle(FadeStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
    }

    /// 標籤色的色塊；作廢是一樣大的虛線框，不填色。
    @ViewBuilder private var square: some View {
        if isVoid {
            let side = Tokens.Pixel.swatch + Tokens.Pixel.unitSmall * 2
            PixelRackTile(fill: nil).frame(width: side, height: side)
        } else {
            PixelSwatch(color: Tokens.Tomato.mutedFill(tint))
        }
    }

    /// 「**寫稿**　年終回顧第二段」：標籤名粗一點，在做什麼接在後面。
    private var head: AttributedString {
        var name = AttributedString(type.name)
        name.inlinePresentationIntent = .stronglyEmphasized
        guard !item.doing.isEmpty else { return name }
        return name + AttributedString(Words.rackDoingTail(item.doing))
    }

    /// 第二行：番茄是專注筆記第一行；作廢是第幾分鐘、原因、寫的話。
    private var note: String {
        if isVoid {
            return Words.rackVoidNote(minute: item.minute, reason: item.reason, text: item.text)
        }
        return RackWeeks.firstLine(item.clue)
    }

    /// 讀屏念的那一句照舊；換到幾份接在最後（「…，換到石頭 65 份」）。
    private var spoken: String {
        let line = Words.rackRowA11y(item, name: type.name)
        guard let got else { return line }
        let goods = TribeRule.goods(TribeRule.god(type.id))
        return line + WordsPixelRack.gotTail(goods: goods, amount: got)
    }
}
