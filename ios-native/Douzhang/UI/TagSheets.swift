import SwiftUI

/// 五個色塊並排選色（紅、黃、橘、綠、粉，鮮豔那組），選中的那個外面一圈主色。
/// 舊的紫、藍顯示成粉、綠，選中的圈照顯示的那色畫；沒點就不改存的值。
/// 介面改版 DD8：旗子換成色塊（顏色跟原本旗面同一個）。
struct TomatoColorRow: View {
    var value: TomatoColor
    var onChange: (TomatoColor) -> Void

    var body: some View {
        HStack {
            ForEach(TomatoColor.choices, id: \.self) { color in
                let isOn = color.tone == value.tone
                Button {
                    onChange(color)
                } label: {
                    PixelSwatch(
                        color: Tokens.Tomato.fill(color),
                        size: Tokens.PixelSheet.swatchPick
                    )
                    .frame(width: Tokens.Shape.tapPrimary, height: Tokens.Shape.tapPrimary)
                        .background(isOn ? Tokens.Pixel.parchHi : .clear)
                        .overlay {
                            Rectangle().strokeBorder(
                                isOn ? Tokens.Pixel.pick : .clear,
                                lineWidth: Tokens.Pixel.unit
                            )
                        }
                }
                .buttonStyle(FadeStyle())
                .accessibilityLabel(Words.tomatoColorName(color))
                .accessibilityAddTraits(isOn ? .isSelected : [])
                if color != TomatoColor.choices.last {
                    Spacer(minLength: .zero)
                }
            }
        }
    }
}

/// 一個標籤的編輯：改名、標籤色、滾輪選長度、最下面刪除（只剩一個時沒有）。
/// 改了立刻存，「好」只是關。
/// 主畫面的標籤半頁與設定頁共用。
struct TagEditor: View {
    @Environment(AppModel.self) private var model
    var type: TagType
    var canDelete: Bool
    var onClose: () -> Void

    @State private var name = ""
    @FocusState private var nameFocused: Bool

    var body: some View {
        SheetCard(title: type.name) {
            TextField(Words.typeNameA11y, text: $name)
                .submitLabel(.done)
                .focused($nameFocused)
                .modifier(FieldChrome(focused: nameFocused))
                .onSubmit(saveName)
                .onChange(of: nameFocused) { _, focused in
                    if !focused {
                        saveName()
                    }
                }
            TomatoColorRow(value: type.color) { model.setTypeColor(type.id, color: $0) }
                .padding(.top, Tokens.Space.m)
            lengthWheel
            BigButton(label: Words.confirm) {
                saveName()
                onClose()
            }
            if canDelete {
                TextButton(label: Words.deleteThisType, tone: .danger) {
                    onClose()
                    Feel.change { model.removeType(type.id) }
                }
                .frame(maxWidth: .infinity)
                .padding(.top, Tokens.Space.s)
            }
        }
        .onAppear { name = type.name }
        // 清空存成「未命名」時，框裡要跟著顯示新名字
        .onChange(of: type.name) { _, next in name = next }
    }

    /// 一分鐘一格、頭尾相接的滾輪。長度只能從刻度選。
    private var lengthWheel: some View {
        let selection = Binding(
            get: { SettingsLogic.nearestLen(type.len) },
            set: { model.setTypeLen(type.id, len: $0) }
        )
        return LoopWheel(
            label: Words.lengthA11y,
            values: Params.typeLengths,
            selection: selection,
            text: { Words.typeLen($0) }
        )
    }

    private func saveName() {
        if name != type.name {
            model.renameType(type.id, name: name)
        }
    }
}

/// 標籤格裡的一格：色塊、名字、長度。選中的有主色框與淡底。
/// 介面改版 DD8：小旗換成色塊（跟首頁土層上標籤鈕裡的一樣大）。
struct TagCell: View {
    var type: TagType
    /// 這個標籤畫成什麼色（同色分深淺，AppState.tint）
    var tint: TagTint
    var selected: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Tokens.Space.s) {
                PixelSwatch(color: Tokens.Tomato.fill(tint), size: Tokens.Pixel.swatchBig)
                VStack(alignment: .leading, spacing: .zero) {
                    Text(type.name)
                        .font(Tokens.Fonts.bodyStrong)
                        .foregroundStyle(Tokens.Pixel.ink)
                        .lineLimit(1)
                    Text(Words.typeLen(type.len))
                        .font(Tokens.Fonts.caption)
                        .foregroundStyle(Tokens.Pixel.inkSub)
                }
                Spacer(minLength: .zero)
            }
            .modifier(TagCellChrome(selected: selected))
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel("\(type.name)，\(Words.typeLen(type.len))")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// 標籤格每一格的外框與底：細線的像素框，選著的是亮階的紙、裡面再一圈主題色；沒選的是暗階的紙。
/// 介面改版 DD3：圓角換成像素框，整格多大跟原本一樣（線算在留白裡）。
struct TagCellChrome: ViewModifier {
    var selected: Bool

    func body(content: Content) -> some View {
        let edge = Tokens.Pixel.unitSmall
        return content
            .padding(.horizontal, Tokens.Space.m - edge)
            .padding(.vertical, Tokens.Space.s - edge)
            .frame(maxWidth: .infinity, minHeight: Tokens.Shape.tapPrimary - edge * 2)
            .overlay {
                Rectangle().strokeBorder(
                    selected ? Tokens.Pixel.pick : .clear,
                    lineWidth: Tokens.Pixel.unit
                )
            }
            .pixelFrame(fill: selected ? Tokens.Pixel.parchHi : Tokens.Pixel.parchLo, unit: edge)
    }
}

/// 「這趟要做」：兩欄排開，點一個標籤就換成它並關掉。
/// 點「＋ 新標籤」：加一個、同一張半頁換成它的編輯，按好之後選中它。
struct TagPickSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var editingId: String?

    private let columns = [
        GridItem(.flexible(), spacing: Tokens.Space.s),
        GridItem(.flexible(), spacing: Tokens.Space.s),
    ]

    var body: some View {
        let settings = model.state.settings
        if let editingId, let type = settings.types.first(where: { $0.id == editingId }) {
            TagEditor(type: type, canDelete: settings.types.count > 1) {
                model.pickType(editingId)
                dismiss()
            }
        } else {
            SheetCard(title: Words.thisToDo) {
                LazyVGrid(columns: columns, spacing: Tokens.Space.s) {
                    ForEach(settings.types) { type in
                        TagCell(
                            type: type,
                            tint: model.state.tint(of: type),
                            selected: type.id == settings.typeId
                        ) {
                            model.pickType(type.id)
                            dismiss()
                        }
                    }
                    Button {
                        Feel.change { editingId = model.addType() }
                    } label: {
                        Text(Words.newTag)
                            .font(Tokens.Fonts.bodyStrong)
                            .foregroundStyle(Tokens.Pixel.main)
                            .modifier(TagCellChrome(selected: false))
                    }
                    .buttonStyle(PressStyle())
                }
            }
        }
    }
}
