import SwiftUI

/// 一天收下的排成一串方的色塊，50 分的那趟比較寬；作廢是虛線框、不填色，不靠顏色。
/// 介面改版 DD7：小三角旗換成色塊，跟紀錄頁當天清單前面那一塊同一種畫法、一樣大。
struct BuntingRow: View {
    var items: [PodItem]

    var body: some View {
        // 色塊連線的邊長（PixelSwatch 預設那一顆的外緣）
        let side = Tokens.Pixel.swatch + Tokens.Pixel.unitSmall * 2
        FlowRow(spacing: Tokens.Layout.tight) {
            ForEach(Array(items.enumerated()), id: \.offset) { entry in
                let item = entry.element
                if item.kind == .voided {
                    PixelRackTile(fill: nil)
                        .frame(width: side, height: side)
                        .accessibilityLabel(Words.voidA11y)
                } else if item.units > 1 {
                    PixelRackTile(fill: Tokens.Tomato.pod)
                        .frame(width: side * 2 + Tokens.Layout.tight, height: side)
                        .accessibilityHidden(true)
                } else {
                    PixelSwatch(color: Tokens.Tomato.pod)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// 一片掛著的旗：方的，底下切一個三角缺口。介面改版 DD7 之後沒有人掛（BuntingRow 改畫色塊），先留著。
struct BuntingFlag: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(
            x: rect.midX,
            y: rect.maxY - rect.height * Tokens.Flag.notch
        ))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

/// 一天的收據：時間、在做什麼、那句、作廢行、沒留話標記，由早到晚。
/// 收下的那一列可以點，開半頁改在做什麼與那句；作廢那列不能改。
/// 介面改版 DD7：一列列收進亮階羊皮紙的像素面板、列與列中間一條分隔線（跟鈴響頁的收據同一種），
/// 字換像素字色，右邊的箭頭換像素圖示。
struct DaySheet: View {
    var dayKey: String
    var day: DayRecord?

    @Environment(\.dismiss) private var dismiss
    @State private var editing: ReceiptRow?

    var body: some View {
        let rows = day.map(Receipt.rows) ?? []
        SheetCard(title: Words.dayReceiptTitle(dayKey)) {
            if let day {
                BuntingRow(items: Receipt.podItems(day))
            }
            PixelPanel {
                if rows.isEmpty {
                    line(time: nil, text: Words.leafDay, muted: true)
                }
                ForEach(Array(rows.enumerated()), id: \.offset) { entry in
                    if entry.offset > 0 {
                        PixelDivider()
                    }
                    row(entry.element)
                }
            }
            .padding(.top, Tokens.Layout.group)
            BigButton(label: Words.confirm, second: true) { dismiss() }
                .padding(.top, Tokens.Layout.section)
        }
        .sheet(item: $editing) { BeanWordsSheet(row: $0) }
    }

    @ViewBuilder
    private func row(_ row: ReceiptRow) -> some View {
        if row.kind == .bean {
            // 主字是在做什麼與標記，專注筆記退到下面一行；只有筆記的那列筆記就是主字
            let head = beanLine(row)
            // 整列是按鈕，右邊一個像素的箭頭（跟紀錄頁的 › 同一個圖示）：看得出點得開
            Button { editing = row } label: {
                HStack(spacing: Tokens.Layout.group) {
                    line(
                        time: row.time,
                        text: head.isEmpty ? row.clue : head,
                        sub: head.isEmpty ? "" : row.clue,
                        muted: row.doing.isEmpty && row.clue.isEmpty
                    )
                    PixelRackGlyph(kind: .forth)
                        .fill(Tokens.Pixel.inkSub)
                        .frame(width: Tokens.PixelRack.glyph, height: Tokens.PixelRack.glyph)
                        .accessibilityHidden(true)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(FadeStyle())
            .accessibilityElement(children: .combine)
            .accessibilityHint(Words.editWordsHint)
        } else {
            let text = Words.voidLine(
                minute: row.minute,
                reason: row.reason,
                text: row.text,
                doing: row.doing
            )
            line(time: row.time, text: text, muted: true)
        }
    }

    /// 在做什麼（沒寫、也沒筆記就是「沒留話」），後面帶延長、記過幾筆的標記。
    /// 50 分那顆不再寫「雙番茄」：一顆就是一顆（11-02 V4、12-09 定），那串色塊上它照舊寬一點。
    /// 筆記不放這一行：筆記可以很長，接在後面的標記會被「…」切掉。都沒有回空字串。
    private func beanLine(_ row: ReceiptRow) -> String {
        var marks: [String] = []
        if row.flow > 0 {
            marks.append(Words.flowMark(row.flow))
        }
        if row.notes > 0 || row.pings > 0 {
            marks.append(Words.jotMark(notes: row.notes, pings: row.pings))
        }
        let note = row.clue.isEmpty ? Words.noNoteMark : ""
        let text = row.doing.isEmpty ? note : row.doing
        return ([text] + marks).filter { !$0.isEmpty }.joined(separator: "　")
    }

    private func line(time: Millis?, text: String, sub: String = "", muted: Bool) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Tokens.Layout.group) {
            if let time {
                Text(TimeText.hhmm(time))
                    .font(Tokens.Fonts.sub)
                    .foregroundStyle(Tokens.Pixel.inkSub)
            }
            // 專注筆記可以很長：每樣最多露 listLines 行，結尾「…」，全文點進去看
            VStack(alignment: .leading, spacing: Tokens.Layout.tight) {
                Text(text)
                    .font(Tokens.Fonts.body)
                    .foregroundStyle(muted ? Tokens.Pixel.inkSub : Tokens.Pixel.ink)
                if !sub.isEmpty {
                    Text(sub)
                        .font(Tokens.Fonts.sub)
                        .foregroundStyle(Tokens.Pixel.inkSub)
                }
            }
            .lineLimit(Tokens.Notebook.listLines)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, Tokens.Layout.item)
    }
}

/// 改收下的那一顆：在做什麼（一行）、專注筆記（點了開整頁的筆記本，跟鈴響頁同一本）。
/// 按「好」才存。沒改過一滑就關；改過下滑不關，問「放棄修改／繼續改」（12-09 定 P01 方向甲）。
/// 筆記本只寫回這裡的草稿，存不存照舊由這張決定。
/// 不是人選的關（休息完自動開始、整疊半頁被收掉）一律先存：人沒說要放棄，字不准不見。
struct BeanWordsSheet: View {
    var row: ReceiptRow

    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var doing: String
    @State private var clue: String
    @State private var notebookOpen = false
    @State private var asking = false
    /// 按了「好」或「放棄修改」：關掉時不用再存
    @State private var settled = false

    private var edited: Bool {
        Self.isEdited(row, doing: doing, clue: clue)
    }

    /// 跟打開時不一樣才算改過：打了又刪回原樣算沒改
    static func isEdited(_ row: ReceiptRow, doing: String, clue: String) -> Bool {
        doing != row.doing || clue != row.clue
    }

    /// 字在一開始就放好，不在 onAppear 才填：填的那一下會觸發超過上限就切掉，
    /// 兩台合過、超過上限的那句沒動也會被切短。
    init(row: ReceiptRow) {
        self.row = row
        _doing = State(initialValue: row.doing)
        _clue = State(initialValue: row.clue)
    }

    var body: some View {
        SheetCard(title: Words.editWordsTitle) {
            label(Words.doing)
            LineInput(
                placeholder: Words.doingPlaceholder,
                text: $doing,
                maxLength: Params.doingMaxChars
            )
            // 不另外寫欄名：沒寫時橫線上就是「專注筆記」與筆，跟鈴響頁一樣，再寫一次會重複
            NoteLines(draft: clue) { notebookOpen = true }
                .padding(.top, Tokens.Layout.section)
            BigButton(label: Words.confirm) {
                settled = true
                model.editWords(id: row.id, doing: doing, clue: clue)
                dismiss()
            }
            .padding(.top, Tokens.Layout.group)
        }
        .sheet(isPresented: $notebookOpen) { NotebookSheet(text: $clue) }
        .dismissGuard(active: edited) { asking = true }
        .confirmationDialog(Words.editWordsTitle, isPresented: $asking, titleVisibility: .hidden) {
            Button(Words.discardEdits) {
                settled = true
                dismiss()
            }
            Button(Words.keepEditing, role: .cancel) {}
        }
        .onDisappear {
            if !settled, edited {
                model.editWords(id: row.id, doing: doing, clue: clue)
            }
        }
    }

    private func label(_ text: String) -> some View {
        Text(text)
            .font(Tokens.Fonts.sub)
            .foregroundStyle(Tokens.Pixel.inkSub)
            .padding(.bottom, Tokens.Layout.tight)
    }
}
