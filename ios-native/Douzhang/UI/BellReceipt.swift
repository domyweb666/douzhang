import SwiftUI

/// 專注筆記，寫在橫線上：沒寫是提示與一支筆，寫過就是筆記；點了開整頁的筆記本。至少兩條線。
/// 筆記可以寫很長，這裡只露前幾行、結尾「…」，不把收據撐長；全文在筆記本裡看。
/// 不在這一頁打字：鍵盤會蓋住收據。紀錄「改這趟的字」用這一塊，跟鈴響時同一本筆記本。
/// 介面改版 DD8：字換成像素介面的字色，橫線換成分隔線那個色、跟分隔線一樣粗。
struct NoteLines: View {
    var draft: String
    var action: () -> Void

    @ScaledMetric(relativeTo: .body) private var pitch = Tokens.Bell.line

    private var isBlank: Bool {
        draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        Button(action: action) {
            HStack(alignment: .top, spacing: Tokens.Layout.item) {
                RuledText(
                    text: isBlank ? Words.noteTitle : draft,
                    color: isBlank ? Tokens.Pixel.inkSub : Tokens.Pixel.ink,
                    pitch: pitch,
                    lines: Tokens.Notebook.receiptLines
                )
                .frame(maxWidth: .infinity, alignment: .leading)
                // 裡面是 UIKit 的字：點擊交給整塊按鈕，不讓它擋在前面
                .allowsHitTesting(false)
                if isBlank {
                    LineIconView(kind: .pencil, size: Tokens.Home.sideIcon)
                        .foregroundStyle(Tokens.Pixel.inkSub)
                        .padding(.bottom, Tokens.Layout.tight)
                        .frame(height: pitch, alignment: .bottom)
                }
            }
            .frame(maxWidth: .infinity, minHeight: pitch * 2, alignment: .topLeading)
            .background {
                RuledLines(pitch: pitch)
                    .stroke(Tokens.Pixel.parchLo, lineWidth: Tokens.Pixel.unitSmall)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(FadeStyle())
        .accessibilityLabel(Words.noteTitle)
        .accessibilityValue(isBlank ? "" : draft)
    }
}

/// 計時中記的念頭與有人找：一筆一列，列在筆記本的橫線紙上面（NotebookSheet）。
/// 左邊小像素框裡一個線條圖示（念頭是燈泡、有人找是對話框），右邊上行種類、下行那句。
/// 清單空就什麼都不畫，不寫「沒有紀錄」。沒寫字的不列空行，合成一列「有人找 2 次」。
struct Jotted: View {
    var run: FocusRun

    var body: some View {
        let rows = Self.rows(.notes, run.notes) + Self.rows(.pings, run.pings)
        if !rows.isEmpty {
            VStack(alignment: .leading, spacing: Tokens.Layout.item) {
                ForEach(Array(rows.enumerated()), id: \.offset) { row in
                    BellJotRow(jot: row.element)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    /// 有寫字的一筆一列；沒寫字的那幾筆合成最後一列「有人找 2 次」（只有種類那行）。
    static func rows(_ kind: JotKind, _ all: [String]) -> [BellJot] {
        let label = kind == .notes ? Words.noteThought : Words.notePing
        let written = all.filter { !$0.isEmpty }.map { BellJot(kind: kind, label: label, text: $0) }
        let blank = all.count - written.count
        let merged = BellJot(kind: kind, label: Words.jotTimes(kind, blank), text: "")
        return blank > 0 ? written + [merged] : written
    }
}

/// 其中一列：哪一種、種類那行寫什麼、那句（合成的那列沒有）。
struct BellJot: Equatable {
    var kind: JotKind
    var label: String
    var text: String
}

/// 一筆：小圖框、種類、那句。讀屏一列念成一句「冒出念頭，很好」。
struct BellJotRow: View {
    var jot: BellJot

    var body: some View {
        HStack(alignment: .top, spacing: Tokens.Layout.group) {
            LineIconView(kind: jot.kind == .notes ? .bulb : .bubble, size: Tokens.Bell.jotIcon)
                .foregroundStyle(Tokens.Pixel.ink)
                .frame(width: Tokens.PixelBell.jotBox, height: Tokens.PixelBell.jotBox)
                .pixelFrame(fill: Tokens.Pixel.parch, unit: Tokens.Pixel.unitSmall)
            VStack(alignment: .leading, spacing: .zero) {
                Text(jot.label)
                    .font(Tokens.Fonts.chip)
                    .foregroundStyle(Tokens.Pixel.inkSub)
                if !jot.text.isEmpty {
                    Text(jot.text)
                        .font(Tokens.Fonts.body)
                        .foregroundStyle(Tokens.Pixel.ink)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(jot.text.isEmpty ? jot.label : "\(jot.label)，\(jot.text)")
    }
}
