import SwiftUI

/// 左右兩頁（番茄架、設定）的大標題。
struct PageTitle: View {
    var text: String

    var body: some View {
        Text(text)
            .font(Tokens.Fonts.largeTitle)
            .foregroundStyle(Tokens.Colors.textPrimary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, Tokens.Layout.pageTop)
            .accessibilityAddTraits(.isHeader)
    }
}

/// 分段選擇的一個選項。
struct SegmentOption<Value: Hashable>: Identifiable {
    var value: Value
    var label: String

    var id: Value {
        value
    }
}

/// 分段選擇：幾個並排的小像素框，一次只能選一個。
/// 選中＝主題色的底＋上面的字色，另外加粗，不只靠顏色；沒選中的是暗階的紙。
/// 換選項帶著動畫：跟著出現、消失、換掉的東西（設定的列、番茄架的檢視）看得出去哪了。
/// 介面改版 DD3：膠囊換成細線的像素框，整顆多寬多高跟原本一樣（線算在裡面）。
struct Segmented<Value: Hashable>: View {
    var options: [SegmentOption<Value>]
    var value: Value?
    /// 小一號：放在卡片標題旁邊，不搶標題。膠囊看起來小，點得到的範圍照樣是手指那麼大
    var small = false
    var onChange: (Value) -> Void

    private var pill: CGFloat {
        small ? Tokens.Shape.buttonCompact : Tokens.Shape.tapMin
    }

    private func font(_ isOn: Bool) -> Font {
        if small {
            return isOn ? Tokens.Fonts.chipSmall : Tokens.Fonts.caption
        }
        return isOn ? Tokens.Fonts.chip : Tokens.Fonts.sub
    }

    var body: some View {
        let edge = Tokens.Pixel.unitSmall
        let side = (small ? Tokens.Space.m : Tokens.Space.card) - edge
        FlowRow(spacing: Tokens.Space.s) {
            ForEach(options) { option in
                let isOn = option.value == value
                let ink = isOn ? Tokens.Pixel.onMain : Tokens.Pixel.ink
                Button {
                    Feel.change { onChange(option.value) }
                } label: {
                    Text(option.label)
                        .font(font(isOn))
                        .foregroundStyle(ink)
                        .frame(minWidth: pill, minHeight: pill - edge * 2)
                        .padding(.horizontal, side)
                        .pixelFrame(
                            fill: isOn ? Tokens.Pixel.main : Tokens.Pixel.parchLo,
                            unit: edge
                        )
                        .frame(minHeight: Tokens.Shape.tapMin)
                        .contentShape(Rectangle())
                }
                .buttonStyle(FadeStyle())
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
        .haptic(.selection, trigger: value)
    }
}

/// 由左到右排，放不下就換行（分段選擇、番茄串、慶祝畫面那排小番茄）。
struct FlowRow: Layout {
    var spacing: CGFloat
    var centered = false

    private struct Line {
        var indexes: [Int] = []
        var width: CGFloat = 0
        var height: CGFloat = 0
    }

    private func lines(_ sizes: [CGSize], maxWidth: CGFloat) -> [Line] {
        var lines = [Line()]
        for (index, size) in sizes.enumerated() {
            var line = lines.removeLast()
            let wider = line.indexes.isEmpty ? size.width : line.width + spacing + size.width
            if !line.indexes.isEmpty, wider > maxWidth {
                lines.append(line)
                line = Line()
            }
            line.width = line.indexes.isEmpty ? size.width : line.width + spacing + size.width
            line.height = max(line.height, size.height)
            line.indexes.append(index)
            lines.append(line)
        }
        return lines
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache _: inout ()) -> CGSize {
        let sizes = subviews.map { $0.sizeThatFits(.unspecified) }
        let rows = lines(sizes, maxWidth: proposal.width ?? .infinity)
        let height = rows.reduce(0) { $0 + $1.height } + spacing * CGFloat(max(0, rows.count - 1))
        // 回報內容實際的寬：要撐滿的由呼叫端自己加 frame
        return CGSize(width: rows.map(\.width).max() ?? 0, height: height)
    }

    func placeSubviews(
        in bounds: CGRect,
        proposal _: ProposedViewSize,
        subviews: Subviews,
        cache _: inout ()
    ) {
        let sizes = subviews.map { $0.sizeThatFits(.unspecified) }
        var top = bounds.minY
        for line in lines(sizes, maxWidth: bounds.width) {
            var left = bounds.minX + (centered ? (bounds.width - line.width) / 2 : 0)
            for index in line.indexes {
                let size = sizes[index]
                let point = CGPoint(x: left, y: top + line.height - size.height)
                subviews[index].place(at: point, proposal: ProposedViewSize(size))
                left += size.width + spacing
            }
            top += line.height + spacing
        }
    }
}

/// 一行輸入框：白底、細框，打字時框換產品色。出現時自己拿到游標。
struct LineInput: View {
    var placeholder: String
    @Binding var text: String
    var maxLength: Int
    var onSubmit: () -> Void = {}

    @FocusState private var focused: Bool

    var body: some View {
        TextField(placeholder, text: $text)
            .submitLabel(.done)
            .focused($focused)
            .onSubmit(onSubmit)
            .onChange(of: text) { _, next in
                if next.count > maxLength {
                    text = String(next.prefix(maxLength))
                }
            }
            .modifier(FieldChrome(focused: focused))
            .onAppear { focused = true }
    }
}

/// 輸入框的樣子：亮階羊皮紙的細線像素框，游標在裡面時底下多一條主題色的線。
/// 介面改版 DD3：白底圓角換成像素框，整個多高跟原本一樣（線算在裡面）。
struct FieldChrome: ViewModifier {
    var focused: Bool

    func body(content: Content) -> some View {
        let edge = Tokens.Pixel.unitSmall
        return content
            .font(Tokens.Fonts.body)
            .foregroundStyle(Tokens.Pixel.ink)
            .tint(Tokens.Pixel.pick)
            .padding(.horizontal, Tokens.Space.card - edge)
            .padding(.vertical, Tokens.Space.m - edge)
            .frame(minHeight: Tokens.Shape.field - edge * 2)
            .overlay(alignment: .bottom) {
                Tokens.Pixel.pick
                    .frame(height: edge)
                    .opacity(focused ? 1 : 0)
                    .accessibilityHidden(true)
            }
            .pixelFrame(fill: Tokens.Pixel.parchHi, unit: edge)
    }
}
