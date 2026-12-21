import SwiftUI

/// 進村子的小圓鈕：待機與休息畫面右上角一顆（HomeScreen 疊上去的）。
/// 設定裡把村子關掉就不畫；計時中不畫（鈴響是另一頁，本來就沒有這顆）。
/// 點了開村子那一整頁（休息畫面那張卡也開同一頁，所以開關由 HomeScreen 拿著）；開著的時候開始計時了（例如從卡片上的開始鈕），那一頁跟著收掉。
struct TribeDoor: View {
    @Environment(AppModel.self) private var model
    @Environment(TribeBook.self) private var book: TribeBook?
    @Binding var open: Bool

    /// 只有待機與休息進得去
    private var canEnter: Bool {
        model.phase == .idle || model.phase == .rest
    }

    var body: some View {
        ZStack {
            if let book, book.isOn, canEnter {
                button.task { await openForShot() }
            }
        }
        .fullScreenCover(isPresented: $open) {
            if let book {
                TribeScreen(book: book)
            }
        }
        .onChange(of: canEnter) { _, can in
            if !can {
                open = false
            }
        }
    }

    private var button: some View {
        Button {
            open = true
        } label: {
            Image(systemName: "tent")
                .font(Tokens.Fonts.body)
                .foregroundStyle(Tokens.Colors.textSecondary)
                .frame(width: Tokens.TribePage.door, height: Tokens.TribePage.door)
                .background(Tokens.Colors.card, in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(PressStyle())
        .padding(.top, Tokens.Space.m)
        .accessibilityLabel(WordsTribeUI.title)
    }

    /// 開發版截圖走查：排版好了再開，跟點那顆鈕同一條路。
    private func openForShot() async {
        guard LaunchOptions.opensTribe else { return }
        try? await Task.sleep(for: .milliseconds(Params.tickMs))
        open = true
    }
}
