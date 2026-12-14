import SwiftUI

/// 月檢視點一天，在那週正下方展開的當天面板（照蒜日子 DayPanel 與比較稿）：白卡加 2 點主色框。
/// 標頭「12/11 週五」，下一行幾顆多久（沒番茄就不寫，不出現 0）；右上收合。
/// 下面一顆一列：開始時刻、標籤色小方塊（作廢是虛線框）、標籤名＋在做什麼、多長，筆記露第一行。
/// 點一列開那天的收據（可以改字）。
struct RackDayPanel: View {
    var day: RackDay
    var state: AppState
    var onClose: () -> Void
    var onOpen: () -> Void

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Tokens.RackGrid.weekRadius)
        VStack(alignment: .leading, spacing: .zero) {
            header
            ForEach(Array(day.items.enumerated()), id: \.offset) { entry in
                if entry.offset > 0 {
                    Tokens.Colors.separator.frame(height: Tokens.Shape.hairline)
                }
                let item = entry.element
                RackPanelRow(
                    item: item,
                    type: Machine.typeOf(state, item.typeId),
                    tint: state.tint(typeId: item.typeId),
                    action: onOpen
                )
            }
        }
        .padding(.top, Tokens.Layout.group)
        .padding(.horizontal, Tokens.Layout.cardPad)
        .padding(.bottom, Tokens.Layout.cardPad)
        .background(Tokens.Colors.card, in: shape)
        .overlay(shape.strokeBorder(Tokens.Colors.accent, lineWidth: Tokens.RackGrid.panelStroke))
        .padding(.horizontal, Tokens.RackGrid.panelInset)
    }

    private var header: some View {
        HStack(alignment: .top, spacing: Tokens.Layout.item) {
            VStack(alignment: .leading, spacing: Tokens.RackGrid.rowGap) {
                Text(Words.rackPanelDay(day.key))
                    .font(Tokens.Fonts.title3)
                    .foregroundStyle(Tokens.Colors.textPrimary)
                if let sum = Receipt.daySum(dayRecord) {
                    Text(Words.daySumLine(sum.beans, sum.minutes))
                        .font(Tokens.Fonts.sub)
                        .foregroundStyle(Tokens.Colors.textSecondary)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            Spacer(minLength: .zero)
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(Tokens.Fonts.chipSmall)
                    .foregroundStyle(Tokens.Colors.textPrimary)
                    .frame(width: Tokens.Shape.tapMin, height: Tokens.Shape.tapMin)
                    .background(Tokens.Colors.fillButton, in: Circle())
            }
            .buttonStyle(PressStyle())
            .accessibilityLabel(Words.rackPanelClose)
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
    var action: () -> Void

    private var isVoid: Bool {
        item.kind == .voided
    }

    var body: some View {
        Button(action: action) {
            HStack(alignment: .top, spacing: Tokens.Layout.item) {
                Text(TimeText.hhmm(item.start))
                    .font(Tokens.Fonts.sub.monospacedDigit())
                    .foregroundStyle(Tokens.Colors.textSecondary)
                    .frame(width: Tokens.RackGrid.panelTime, alignment: .leading)
                square
                VStack(alignment: .leading, spacing: Tokens.RackGrid.rowGap) {
                    Text(head)
                        .font(Tokens.Fonts.sub)
                        .foregroundStyle(
                            isVoid ? Tokens.Colors.textSecondary : Tokens.Colors.textPrimary
                        )
                    if !note.isEmpty {
                        Text(note)
                            .font(Tokens.Fonts.caption)
                            .foregroundStyle(Tokens.Colors.textSecondary)
                    }
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                Text(isVoid ? Words.rackVoid : Words.lenWithFlow(item.len, flow: item.flow))
                    .font(Tokens.Fonts.sub)
                    .foregroundStyle(Tokens.Colors.textSecondary)
                    .fixedSize()
            }
            .padding(.vertical, Tokens.Layout.item)
            .contentShape(Rectangle())
        }
        .buttonStyle(FadeStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Words.rackRowA11y(item, name: type.name))
    }

    /// 標籤色小方塊；作廢是同色虛線框，不填色。
    private var square: some View {
        let shape = RoundedRectangle(cornerRadius: Tokens.RackGrid.squareRadius)
        let fill = Tokens.Tomato.mutedFill(tint)
        return Group {
            if isVoid {
                shape.strokeBorder(fill, style: Tokens.RackGrid.voidStroke)
            } else {
                shape.fill(fill)
            }
        }
        .frame(width: Tokens.RackGrid.square, height: Tokens.RackGrid.square)
        .padding(.top, Tokens.RackGrid.squareTop)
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
}
