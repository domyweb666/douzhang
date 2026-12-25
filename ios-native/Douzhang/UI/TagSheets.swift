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
/// 只從主畫面的標籤半頁進來（TagPickSheet 的鉛筆與最下面那顆）；設定頁的標籤那一區 GG3 拿掉了。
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

/// 「這趟為誰專注」（GG3；部落關掉時是「這趟要做」）：一列一個標籤（TagPickRow），點一列就換成它並關掉。
/// 鉛筆：同一張半頁換成它的編輯，按好回清單、不順便選它。刪標籤也從那裡（編輯最下面那顆）。
/// 最下面那顆：加一個、同一張半頁換成它的編輯，按好之後選中它並關掉（跟原本「＋ 新標籤」一樣）。
/// 部落關掉：神名、換什麼、下一樣都不寫，只有色塊、名字、一趟幾分、鉛筆。
struct TagPickSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(TribeBook.self) private var book: TribeBook?
    @Environment(TribeDesk.self) private var desk: TribeDesk?
    @Environment(\.dismiss) private var dismiss
    @State private var editingId: String?
    /// 剛加的那一個：按好之後選中它並關掉。用鉛筆開的不是它，只回清單
    @State private var addedId: String?

    var body: some View {
        let settings = model.state.settings
        if let editingId, let type = settings.types.first(where: { $0.id == editingId }) {
            TagEditor(type: type, canDelete: settings.types.count > 1) {
                closeEditor(editingId)
            }
        } else {
            list
        }
    }

    private var list: some View {
        let settings = model.state.settings
        let shot = tribeShot
        let isTribe = shot != nil
        return SheetCard(title: isTribe ? WordsPixelSheet.godsTitle : Words.thisToDo) {
            VStack(spacing: Tokens.Cellar.godsGap) {
                ForEach(settings.types) { type in
                    TagPickRow(
                        type: type,
                        tint: model.state.tint(of: type),
                        len: model.idleLen(type),
                        selected: type.id == settings.typeId,
                        tribe: tribe(type, shot: shot),
                        onPick: { pick(type.id) },
                        onEdit: { Feel.change { editingId = type.id } }
                    )
                }
                PixelButton(
                    label: isTribe ? WordsPixelSheet.godsAdd : Words.newTag,
                    look: .paper,
                    size: .mid
                ) {
                    addTag()
                }
                .padding(.top, Tokens.Cellar.godsAddTop - Tokens.Cellar.godsGap)
            }
        }
    }

    /// 部落算好的那一份；部落關掉（或沒有那本小本子）是 nil，清單就只寫標籤自己的事。
    /// 首頁那一份（TribeDesk）傳得進來就用它；這張半頁掛在它外面、拿不到時，照小本子自己算一次
    /// （TribeBook.shot，跟首頁同一個算法、同一份搬回來的物資），數字才跟首頁那一顆對得上。
    private var tribeShot: TribeSnapshot? {
        guard let book, book.isOn else { return nil }
        return desk?.snapshot ?? book.shot(model.state, now: TimeText.nowMillis())
    }

    /// 這一列部落那一半：哪位神、這趟會換到幾份（跟首頁「換什麼」那一行同一個算法，HomeYield）、下一樣。
    /// 新手村民還在帶路時不寫下一樣：第一樣的價錢是帶路自己定的，跟首頁那一顆一樣先不出現。
    private func tribe(_ type: TagType, shot: TribeSnapshot?) -> TagPickTribe? {
        guard let book, let shot else { return nil }
        let len = model.idleLen(type)
        let trip = HomeYield.Trip(
            typeId: type.id,
            len: len,
            dayKey: model.todayKey,
            keptAt: TimeText.nowMillis() + len * Params.msPerMinute
        )
        return TagPickTribe(
            god: TribeRule.god(type.id),
            amount: HomeYield.amount(model.state, tree: book.tree, trip: trip),
            goal: shot.step == nil ? TribeGoal.find(shot, typeId: type.id) : nil
        )
    }

    private func pick(_ id: String) {
        model.pickType(id)
        dismiss()
    }

    private func addTag() {
        Feel.change {
            let made = model.addType()
            addedId = made
            editingId = made
        }
    }

    /// 編輯按了「好」（或刪掉）：剛加的那一個選中它並關掉半頁；鉛筆開的回清單，選著的不變。
    private func closeEditor(_ id: String) {
        guard id == addedId else {
            Feel.change { editingId = nil }
            return
        }
        pick(id)
    }
}
